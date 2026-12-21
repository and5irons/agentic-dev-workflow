"""Delta netti locali. Gli SHA di stato, di consegna e di integrazione sono distinti.

read_diff usa solo Sources e oggetti Git. Le revisioni di FileDelta sono gli
estremi del confronto; TaskDiff conserva anche la prova di ciascun task.
"""
from __future__ import annotations

import re
from dataclasses import dataclass, replace
from time import monotonic
from typing import NamedTuple, Optional, Tuple

if __package__:
    from . import impact_sources as src
else:
    import impact_sources as src


class FileVersion(NamedTuple):
    path: str
    blob: str
    mode: str


@dataclass(frozen=True)
class FileDelta:
    identity: src.Identity
    before: str
    after: str
    old: Optional[FileVersion]
    new: Optional[FileVersion]
    tasks: Tuple[str, ...]
    stage: str  # delivered, approved, integrated
    source: str = 'git diff-tree'

    @property
    def status(self):
        if not self.old:
            return 'A'
        if not self.new:
            return 'D'
        return 'R' if self.old.path != self.new.path else 'M'


@dataclass
class TaskDiff:
    repo: str
    delivered: str
    approved: str
    target: str = ''
    revision: str = ''  # punta osservata della destinazione
    base: str = ''     # base comune verificata della consegna
    integrated: str = ''  # commit sulla destinazione, non il flag della board


@dataclass
class ImpactDiff:
    tasks: dict[str, TaskDiff]
    deltas: list[FileDelta]
    issues: dict[str, str]  # id -> motivo di copertura parziale


def read_blob(sources: src.Sources, delta: FileDelta, side: str, *, deadline=None):
    """Testo interno per impact_symbols; None solo se il lato è assente."""
    if side not in ('old', 'new'):
        raise src.SourceError('lato del confronto non valido')
    version = getattr(delta, side)
    if version is None:
        return None
    repo = sources.repos.get(delta.identity.repo)
    if (not repo or not repo.root or not src.SHA.fullmatch(version.blob)
            or delta.identity != sources.identity(delta.identity.repo, path=(delta.new or delta.old).path)):
        raise src.SourceError('fonte del blob non valida')
    if deadline is None:
        deadline = monotonic() + src.DEFAULT_TIMEOUT
    return src._git(repo.root, deadline, src.MAX_DOCUMENT, 'cat-file', 'blob', version.blob)


def _branch_settings(sources):
    """Solo assegnazioni letterali dell'hub, senza eseguire .taskflow."""
    if len(sources.repos) == 1 or sources.version.spec.get('spec_type') not in ('hotfix', 'standard'):
        return {}
    try:
        text = src.read_local(sources.repos['hub'].root, '.taskflow')
    except src.SourceError:
        return None
    settings = {}
    for line in text.splitlines():
        assignment = re.fullmatch(r'(?:export\s+)?((?:HOTFIX_MERGE_INTO|BRANCH_RELEASE|BRANCH_DEV|BASE_BRANCH)\w*)(.*)',
                                  line.strip())
        if not assignment:
            continue
        key, value = assignment.groups()
        literal = re.fullmatch(r'''=([\w.,/-]*|"[\w.,/ \t-]*"|'[\w.,/ \t-]*')(?:[ \t]+#.*)?''', value)
        # Una chiave dinamica invalida solo i task che ne dipendono.
        settings[key] = literal[1].strip('"\'') if literal else None
    return settings


def _merge_policy(spec, task, settings):
    # task_effective_merge_targets in task.sh: interessa solo il primo ramo, non i backport.
    if task.get('merge_into'):
        return task['merge_into']
    default = spec.get('merge_into') or ''
    name = task['repo']
    if name == 'hub':
        return default or spec.get('lane_branch') or ''
    if spec.get('spec_type') == 'hotfix':
        keys = ('HOTFIX_MERGE_INTO_' + name, 'BRANCH_RELEASE_' + name,
                'HOTFIX_MERGE_INTO', 'BRANCH_RELEASE')
    elif spec.get('spec_type') == 'standard' and not default:
        keys = ('BRANCH_DEV_' + name, 'BASE_BRANCH_' + name, 'BRANCH_DEV')
    else:
        return default
    for key in keys:
        value = settings.get(key, '') if settings is not None else None
        if value is None:
            raise src.SourceError('politica di destinazione non verificabile')
        if value.strip():
            return value
    return default


def _target(sources, task, repo, settings):
    policy = _merge_policy(sources.version.spec, task, settings)
    base = sources.source.get('base_ref') or ''
    if not all(isinstance(value, str) for value in (policy, repo.base, base)):
        raise src.SourceError('destinazione non valida')
    # La board distingue ad esempio origin/develop da develop. Non cercare
    # mai un tag omonimo, né ripiegare su HEAD o sullo SHA dell'hub per un fratello.
    remote = base.partition('/')[0] if sources.source.get('kind') == 'remote' else ''
    branch = policy.partition(',')[0].strip() if policy else repo.base
    if remote and branch.startswith(remote + '/'):
        branch = branch[len(remote) + 1:]
    if (branch == 'none' or not re.fullmatch(r'[\w][\w./-]{0,255}', branch)
            or '..' in branch or branch.endswith('/') or '//' in branch
            or (remote and not re.fullmatch(r'[\w.-]+', remote))):
        raise src.SourceError('destinazione non verificabile')
    ref = remote + '/' + branch if remote else branch
    if task['repo'] == 'hub' and ref == sources.source['ref'] == repo.base:
        return ref, sources.version.commit
    return ('refs/remotes/' if remote else 'refs/heads/') + ref, ''


def _changes(git, before, after):
    raw = git('diff-tree', '-r', '--raw', '-z', '--no-commit-id', '--no-abbrev',
              '--no-ext-diff', '--no-textconv', '--ignore-submodules=none', '-M', '-l200',
              before, after, '--')
    fields = iter(raw.split('\0')[:-1])
    changes = []
    for header in fields:
        old_mode, new_mode, old_id, new_id, status = header[1:].split()
        if (old_mode not in ('100644', '100755', '000000') or
                new_mode not in ('100644', '100755', '000000') or status[0] not in 'AMDR'):
            raise src.SourceError('variazione di tipo non supportato')
        path = src.relative_path(next(fields))
        dest = src.relative_path(next(fields)) if status.startswith('R') else path
        old = None if status == 'A' else FileVersion(path, old_id, old_mode)
        new = None if status == 'D' else FileVersion(dest, new_id, new_mode)
        changes.append((old, new))
        if len(changes) > src.MAX_ROWS:
            raise src.SourceError('troppi file nel diff')
    return changes


def _interval(git, task, proof, history):
    """Cerca l'ingresso sulla prima linea del target, anche dopo la rimozione del ramo."""
    tip = proof.delivered
    integration = task.get('integration') or {}
    if not isinstance(integration, dict):
        raise src.SourceError('riferimento PR non valido')
    staged = task.get('integration_commit') or integration.get('commit')
    if staged and (not isinstance(staged, str) or not src.SHA.fullmatch(staged)):
        raise src.SourceError('SHA di integrazione non valido')
    # finish diretto: merge(base, consegna). PR: lo stesso merge può essere
    # il secondo genitore di un ulteriore merge sul ramo di destinazione.
    matches = [(i, row) for i, row in enumerate(history)
               if len(row) == 3 and row[2] in (tip, staged)]
    parent = proof.revision
    head = staged or tip
    merge = ''
    order = -1
    if matches:
        if len(matches) != 1:
            raise src.SourceError('merge ambiguo')
        order, (merge, parent, head) = matches[0]
        if staged and staged not in (merge, head):
            raise src.SourceError('merge discordante dalla PR')
    if head != tip:
        parents = git('rev-list', '--parents', '-1', head, '--').split()
        if (len(parents) != 3 or parents[0] != head or parents[2] != tip
                or git('merge-base', '--all', parent, head).strip() != parents[1]):
            raise src.SourceError('PR non riconducibile alla consegna')
    base = git('merge-base', '--all', parent, tip).strip()
    if not src.SHA.fullmatch(base):
        raise src.SourceError('base comune ambigua')
    recorded = task.get('delivery_base')
    if base == tip:
        # Fast-forward: senza estremi registrati la sola raggiungibilità
        # potrebbe includere altre consegne o risoluzioni di conflitti.
        line = {row[0]: i for i, row in enumerate(history)}
        if (merge or staged or tip not in line or not isinstance(recorded, str)
                or recorded not in line or line[recorded] <= line[tip]):
            raise src.SourceError('intervallo di integrazione non dimostrato')
        order, merge, base = line[tip], tip, recorded
    if not merge and not recorded:
        raise src.SourceError('base di consegna mancante e merge non dimostrato')
    if recorded and recorded != base:
        raise src.SourceError('base di consegna discordante')
    # Tolti gli antenati della base sono ammessi i riallineamenti con la
    # base, non l'importazione di un secondo ramo concorrente del task.
    interval = git('rev-list', '--parents', base + '..' + tip, '--').splitlines()
    if len(interval) > src.MAX_ROWS:
        raise src.SourceError('troppi commit nella consegna')
    commits = [row.split() for row in interval]
    own = {row[0] for row in commits}
    if tip not in own or any(p in own for row in commits for p in row[2:]):
        raise src.SourceError('intervallo di consegna ambiguo')
    proof.base = base
    changes = _changes(git, base, tip)
    if merge and merge != tip:
        # finish può modificare i metadati nel merge. Solo transizioni identiche
        # anche sul target sono prova: mai sommare il diff completo del merge.
        if not set(changes).issubset(_changes(git, parent, merge)):
            raise src.SourceError('delta del merge discordante dalla consegna')
    proof.integrated = merge
    return order, changes


def _combine(result, ordered):
    # Per una destinazione comune, dal merge più vecchio al più recente.
    net = {}
    ambiguous = set()
    unique = {}
    for order, delta in ordered:
        unique.setdefault((order, replace(delta, tasks=())), []).extend(delta.tasks)
    for (_, delta), tasks in sorted(unique.items(), key=lambda item: item[0][0], reverse=True):
        delta = replace(delta, tasks=tuple(tasks))
        key = (delta.stage, (delta.old or delta.new).path)
        dest = (delta.stage, delta.identity.path)
        previous = net.get(key)
        if previous and delta.stage == 'integrated' and previous.new == delta.old:
            del net[key]
            delta = replace(delta, old=previous.old, before=previous.before,
                            tasks=previous.tasks + delta.tasks)
            if not delta.new and delta.old:
                delta = replace(delta, identity=delta.identity._replace(path=delta.old.path))
                dest = (delta.stage, delta.identity.path)
        if key in ambiguous or dest in ambiguous or key in net or dest in net:
            ambiguous.update((key, dest))
            for item in (delta, net.pop(key, None), net.pop(dest, None)):
                if item:
                    result.issues.update(dict.fromkeys(item.tasks, 'sovrapposizione senza estremi continui'))
        else:
            # Anche un annullamento conserva estremi e provenienza per il merge successivo.
            net[dest] = delta
    result.deltas.extend(delta for delta in net.values() if delta.old != delta.new)


def read_diff(sources: src.Sources, *, deadline=None) -> ImpactDiff:
    """Una sola lettura per destinazione. Le lacune restano locali al task."""
    if deadline is None:
        deadline = monotonic() + src.DEFAULT_TIMEOUT
    result = ImpactDiff({}, [], {})
    groups = {}
    settings = _branch_settings(sources)
    for tid, task in sources.version.tasks.items():
        name = task.get('repo')
        proof = result.tasks[tid] = TaskDiff(name, task.get('delivered_commit') or '',
                                             task.get('approved_commit') or '')
        if not isinstance(name, str) or name not in sources.repos or not sources.repos[name].root:
            result.issues[tid] = sources.version.issues.get(tid, 'repository non disponibile')
            continue
        if not proof.delivered and not proof.approved and task.get('status') in ('todo', 'in-progress'):
            continue
        if (not isinstance(proof.delivered, str) or not src.SHA.fullmatch(proof.delivered)
                or (proof.approved and proof.approved != proof.delivered)):
            result.issues[tid] = 'SHA di consegna mancante, non valido o discordante'
            continue
        try:
            target, revision = _target(sources, task, sources.repos[name], settings)
            groups.setdefault((name, target, revision), []).append(tid)
        except src.SourceError as exc:
            result.issues[tid] = str(exc)

    remaining = src.MAX_TOTAL
    for (name, target, revision), ids in groups.items():
        def git(*args):
            nonlocal remaining
            data = src._git(sources.repos[name].root, deadline, remaining, *args)
            remaining -= len(data.encode('utf-8'))
            return data

        try:
            revision = revision or git('show-ref', '--verify', '--hash', target).strip()
            history = [row.split() for row in git('rev-list', '--first-parent', '--parents',
                       '--max-count=' + str(src.MAX_ROWS), revision, '--').splitlines()]
        except src.SourceError as exc:
            result.issues.update(dict.fromkeys(ids, str(exc)))
            continue
        ordered = []
        for tid in ids:
            task, proof = sources.version.tasks[tid], result.tasks[tid]
            proof.target, proof.revision = target, revision
            try:
                order, changes = _interval(git, task, proof, history)
            except src.SourceError as exc:
                result.issues[tid] = str(exc)
                continue
            if not proof.integrated and task.get('status') == 'done':
                result.issues[tid] = 'integrazione non dimostrata sul ramo di destinazione'
            stage = 'integrated' if proof.integrated else 'approved' if proof.approved else 'delivered'
            for old, new in changes:
                identity = sources.identity(name, path=(new or old).path)
                ordered.append((order, FileDelta(identity, proof.base, proof.delivered,
                                                old, new, (tid,), stage)))
        _combine(result, ordered)
    return result
