"""Modello interno dell'Explorer, in sola lettura.

build_snapshot(folder, board, spec_id, deadline=...) riceve gli stessi input di
load_sources. Deadline monotonic assoluta; SourceError se manca lo stato di base.
Snapshot.summary è la sintesi attuale. freeze e closing sono opzionali (issues);
comparison confronta freeze con closing se dimostrata, altrimenti con current.
Per le prove seguire Period.version, links, evidence e symbols.diff (per task e
stadio). Le rows allineano identità, non presenze cumulative: un file può avere
più stadi. I totals contano identità distinte per stadio, non commit; solo il
netto integrato è confrontato numericamente col piano. Un valore None è n/d.
Per i totali osservati senza revisione unica, seguire Fact.tasks nelle prove
symbols.diff.tasks; la revisione dell'aggregazione è quella dello stato hub.
Non serializzare documenti o metadati grezzi; fare escape nella vista.
"""
from __future__ import annotations

from collections import defaultdict
from dataclasses import dataclass, replace
from time import monotonic
from typing import Optional

if __package__:
    from . import impact_diff, impact_evidence, impact_history, impact_links
    from . import impact_sources as src, impact_summary, impact_symbols
else:
    import impact_diff, impact_evidence, impact_history, impact_links
    import impact_sources as src
    import impact_summary, impact_symbols


@dataclass(frozen=True)
class Period:
    name: str
    at: str
    version: src.Version
    links: impact_links.Links
    evidence: impact_evidence.Evidence
    summary: impact_summary.Summary
    symbols: Optional[impact_symbols.Symbols]  # nessun diff al freeze


@dataclass(frozen=True)
class Row:
    planned: Optional[src.Fact]
    observed: Optional[src.Fact]
    stage: str  # vuoto per righe di solo piano
    status: str  # matched, added, not_observed, not_comparable
    reason: str = ''


@dataclass(frozen=True)
class Total:
    """Cardinalità per repository, tipo e stadio. Non sommare stadi o tipi."""
    planned: Optional[src.Fact]
    observed: src.Fact
    stage: str
    delta: Optional[int]
    reason: str


@dataclass(frozen=True)
class Comparison:
    period: str
    revision: str
    partial: bool
    rows: tuple[Row, ...]
    totals: tuple[Total, ...]
    limits: tuple[str, ...]
    residuals: tuple[impact_summary.Statement, ...]


@dataclass(frozen=True)
class Snapshot:
    project: str
    ref: str
    freeze: Optional[Period]
    current: Period
    comparison: Comparison
    closing: Optional[Period]
    issues: dict[str, str]

    @property
    def summary(self):
        return self.current.summary


def _historical_config(root, commit, deadline):
    # Non risolvere un ref mobile per leggere il codice di fine spec. Serve
    # provare che la destinazione coincidesse col ramo di stato a quello SHA.
    try:
        entry = src._git(root, deadline, 128, 'ls-tree', '-z', commit, '--', '.taskflow')
        if not entry.startswith(('100644 blob ', '100755 blob ')):
            return None
        text = src._git(root, deadline, src.MAX_DOCUMENT, 'cat-file', 'blob', commit + ':.taskflow')
    except src.SourceError:
        return None
    fields = {}
    for line in text.splitlines():
        line = line.strip()
        if not line or line.startswith('#'):
            continue
        match = impact_links._LITERAL_ASSIGNMENT.fullmatch(line)
        if not match:
            return None
        fields[match[1]] = match[2].strip('"\'')
    return fields


def _historical(data, version, deadline):
    root = data.repos['hub'].root
    config = _historical_config(root, version.commit, deadline)
    base = config.get('BASE_BRANCH', 'develop') if config is not None else ''
    state = (config or {}).get('STATE_BRANCH') or base
    spec = version.spec
    default_hub = spec.get('repo') == 'hub' or (
        not spec.get('repo') and not any(t.get('repo') for t in version.tasks.values())
        and impact_links._historical_mono(root, version.commit, deadline))
    tasks = {tid: dict(task, repo=task.get('repo') or ('hub' if default_hub else ''))
             for tid, task in version.tasks.items()}
    # Nemmeno una radice, un allegato locale o un campo della board odierna
    # entra nel modello storico. Il solo checkout ammesso è quello dello stato.
    return src.Sources(data.project, dict(ref=state, base_ref=base, commit=version.commit),
                       replace(version, tasks=tasks), {'hub': src.Repository(root, state)}, [], {}, '')


def _diff(data, period, deadline):
    version = data.version
    eligible, excluded = {}, {}
    for tid, task in version.tasks.items():
        if task.get('block_profile') and not task.get('delivered_commit'):
            continue  # verifica di blocco, non consegna di codice
        if period == 'done':
            target = (task.get('merge_into') or version.spec.get('merge_into')
                      or version.spec.get('lane_branch') or data.source['base_ref'])
            if (task['repo'] != 'hub' or not data.source['ref']
                    or target.partition(',')[0].strip() != data.source['ref']):
                excluded[tid] = 'revisione della destinazione non dimostrata alla chiusura'
                continue
        eligible[tid] = task
    scoped = replace(data, version=replace(version, tasks=eligible))
    diff = impact_diff.read_diff(scoped, deadline=deadline)
    diff.issues.update(excluded)
    for tid in excluded:
        task = version.tasks[tid]
        diff.tasks[tid] = impact_diff.TaskDiff(task['repo'], task.get('delivered_commit', ''),
                                              task.get('approved_commit', ''))
    if len(diff.deltas) > src.MAX_ROWS:
        raise src.SourceError('troppi delta nel periodo')
    return diff


def _period(data, name, at, deadline):
    version = data.version
    diff = symbols = None
    configs = set()
    revisions = defaultdict(set)
    if name != 'freeze':
        diff = _diff(data, name, deadline)
        symbols = impact_symbols.collect_symbols(data, diff, period=name, deadline=deadline)
        # La sintesi legge solo delta.identity. Se una rinomina perde il tipo
        # JSON, darle anche il lato rimosso senza alterare il netto in symbols.
        configs = {i._replace(module='') for i in symbols.configurations}
        removed = [replace(c.delta, identity=i._replace(module=''), new=None)
                   for i, group in symbols.configurations.items() for c in group
                   if c.fact.value == 'deleted' and c.delta.status == 'R']
        if removed:
            diff = replace(diff, deltas=diff.deltas + removed)
        for proof in diff.tasks.values():
            if proof.revision:
                revisions[proof.repo].add(proof.revision)
        if data.source['ref'] == data.source.get('base_ref'):
            revisions['hub'].add(version.commit)
    links = impact_links.collect_links(data, version=version, period=name, deadline=deadline,
                                      revisions={k: next(iter(v)) for k, v in revisions.items() if len(v) == 1})
    evidence = impact_evidence.collect_evidence(data, version=version, period=name, deadline=deadline)
    summary = impact_summary.build_summary(data, evidence, diff=diff, configurations=configs, period=name)
    return Period(name, at, version, links, evidence, summary, symbols)


def _file(identity, path):
    return identity._replace(path=path, module=path.partition('/')[0] if '/' in path else '')


def _plan(freeze):
    planned, gaps = {}, {}
    if not freeze:
        return planned, gaps
    for tid, task in freeze.version.tasks.items():
        if not src.REPO.fullmatch(task['repo']):
            gaps[''] = f'{tid}: repository del piano non identificato'
        elif not task['files'] and not task.get('block_profile'):
            gaps[task['repo']] = f'{tid}: perimetro dei file non dichiarato'
    # Il limite è sul documento del task (hub), non su un repo di codice noto.
    for limit in freeze.links.limits:
        if limit.kind == 'declared_path':
            gaps[''] = f'{", ".join(limit.tasks)}: {limit.reason}'
    for link in freeze.links.edges:
        fact = link.fact
        if fact.kind != 'declared_path':
            continue
        identity = fact.identity
        path = identity.path
        if path.endswith('/') or any(c in path for c in '*?['):
            gaps[identity.repo] = 'directory o pattern non equivalenti a un elenco di file'
            kind = 'directory' if path.endswith('/') else 'pattern'
        else:
            kind = 'file'
        categories = [kind]
        if kind == 'file' and path.lower().endswith('.json'):
            categories.append('configuration')
        for category in categories:
            key = (identity, category)
            previous = planned.get(key)
            tasks = (previous.tasks if previous else ()) + fact.tasks
            planned[key] = replace(fact, kind=category, unit=kind, tasks=tasks)
    return planned, gaps


def _observations(period):
    symbols = period.symbols
    for d in symbols.diff.deltas:
        identity = _file(d.identity, d.identity.path)
        previous = _file(identity, d.old.path) if d.old else None
        fact = src.Fact(identity, period.name, 'file', d.status, 'file', 'observed', d.source,
                        d.after, tasks=d.tasks)
        yield fact, d.stage, previous
    for group in symbols.configurations.values():
        for change in group:
            yield change.fact, change.delta.stage, change.previous
    for change in symbols.classes:
        if change.fact.value != 'unchanged':
            yield change.fact, change.delta.stage, change.previous


_STAGE_PROOF = {'delivered': 'delivered', 'approved': 'approved', 'integrated': 'revision'}


def _count(identity, kind, period, count, reason, proofs=None, stage=''):
    unit = 'file' if kind == 'configuration' else kind
    quality = 'planned' if period.name == 'freeze' else 'observed'
    if reason:
        quality = 'partial' if count else 'unavailable'
        count = count or None
    source, revision = period.version.spec['document'], period.version.commit
    tasks = ()
    if proofs is not None:
        # Lo stadio sceglie l'estremo del confronto: la consegna per delivered
        # e approved, la punta della destinazione solo per integrated.
        field = _STAGE_PROOF.get(stage, 'revision')
        revisions = {getattr(proof, field) for proof in proofs.values() if getattr(proof, field)}
        if len(revisions) == 1:
            source, revision = 'git diff-tree', revisions.pop()
        else:
            source, tasks = 'aggregazione per task (stato hub)', tuple(proofs)
    return src.Fact(identity, period.name, kind, count, unit, quality, source, revision, reason, tasks)


def _coverage(freeze, period):
    diff = period.symbols.diff
    missing, targets = {}, defaultdict(set)
    if freeze:
        for tid, task in freeze.version.tasks.items():
            if task.get('block_profile'):
                continue
            repo = task['repo'] if src.REPO.fullmatch(task['repo']) else ''
            if tid not in diff.tasks or repo != diff.tasks[tid].repo:
                missing[repo] = f'{tid}: task assente o repository cambiato rispetto al piano'
                if tid in diff.tasks and diff.tasks[tid].target:
                    missing[diff.tasks[tid].repo] = missing[repo]
    for tid, proof in diff.tasks.items():
        if tid in diff.issues:
            repo = proof.repo if isinstance(proof.repo, str) and src.REPO.fullmatch(proof.repo) else ''
            missing[repo] = f'{tid}: {diff.issues[tid]}'
        if proof.target:
            targets[proof.repo].add(proof.target)
    for repo, refs in targets.items():
        if len(refs) > 1:
            missing[repo] = 'destinazioni diverse: netto comune non dimostrato'
    return missing


def _compare(freeze, period, issues):
    planned, gaps = _plan(freeze)
    if not freeze:
        gaps[''] = issues['freeze']
    missing = _coverage(freeze, period)
    symbols = period.symbols
    limits = list(gaps.values()) + list(missing.values())
    if period.version.spec.get('status') == 'ready':
        limits.append('corsia ready: promozione e chiusura non dimostrate')
    elif period.name != 'done':
        limits.append(issues['done'])
    elif period.summary.missing:
        limits.append('chiusura con attività o verifiche residue')
    for source in (freeze, period):
        if source:
            limits.extend(f'{source.name}: {key}: {reason}' for key, reason in source.version.issues.items())
    rows, matched = [], set()
    actual = defaultdict(dict)
    class_limits = {(c.fact.identity.repo, c.delta.stage): c.fact.reason
                    for c in (*symbols.unclassified, *symbols.classes) if c.fact.reason}
    limits.extend(class_limits.values())
    for fact, stage, previous in _observations(period):
        identity, kind = fact.identity, fact.kind
        group = actual[identity.repo, kind, stage]
        if identity in group:
            # Più destinazioni possono provare la stessa identità, non un unico delta.
            pos = group[identity]
            old = rows[pos]
            reason = 'identità osservata su più destinazioni'
            limits.append(reason)
            missing[identity.repo] = reason
            tasks = tuple(dict.fromkeys(old.observed.tasks + fact.tasks))
            combined = replace(fact, tasks=tasks, value=None, quality='unavailable', reason=reason,
                               revision=period.version.commit, source='aggregazione per task (stato hub)')
            rows[pos] = Row(old.planned, combined, stage, 'not_comparable', reason)
            continue
        group[identity] = len(rows)
        key = (identity, kind)
        if key not in planned and (previous, kind) in planned:
            key = previous, kind
        item = planned.get(key)
        if item:
            matched.add(key)
        reason = ('classi non dichiarate dal piano dei file' if kind == 'class' else
                  '' if item else gaps.get('') or gaps.get(identity.repo, ''))
        status = 'not_comparable' if reason else 'matched' if item else 'added'
        rows.append(Row(item, fact, stage, status, reason))
    for key, item in planned.items():
        if key in matched:
            continue
        reason = missing.get('') or missing.get(item.identity.repo, '')
        if item.unit != 'file':
            reason = gaps[item.identity.repo]
        rows.append(Row(item, None, '', 'not_comparable' if reason else 'not_observed', reason))

    totals = _totals(freeze, period, planned, actual, gaps, missing, class_limits)
    return Comparison(period.name, period.version.commit, bool(limits), tuple(rows), tuple(totals),
                      tuple(dict.fromkeys(limits)), period.summary.missing)


def _totals(freeze, period, planned, actual, gaps, missing, class_limits):
    proofs = defaultdict(dict)
    for tid, proof in period.symbols.diff.tasks.items():
        if isinstance(proof.repo, str):
            proofs[proof.repo][tid] = proof
    counts = defaultdict(int)
    for identity, kind in planned:
        counts[identity.repo, kind] += 1
    hub = period.summary.change.proof.identity
    repos = {i.repo for i, _ in planned} | {r for r, _, _ in actual} | set(missing) | set(gaps)
    groups = set(actual) | {(repo, kind, 'integrated') for repo in repos if repo
                            for kind in ('file', 'configuration', 'class')}
    for repo, kind, stage in sorted(groups):
        identity = hub._replace(repo=repo)
        left = gaps.get('') or gaps.get(repo, '')
        right = missing.get('') or missing.get(repo, '')
        if kind == 'class':
            left = 'classi non dichiarate dal piano dei file'
            right = right or class_limits.get((repo, stage), '')
        plan = _count(identity, kind, freeze, counts[repo, kind], left) if freeze else None
        found = _count(identity, kind, period, len(actual[repo, kind, stage]), right, proofs[repo], stage)
        reason = left or right
        if not reason and stage != 'integrated':
            reason = 'stadio intermedio, non il netto integrato'
        delta = None if reason else found.value - plan.value
        yield Total(plan, found, stage, delta, reason)


def build_snapshot(folder, board: dict, spec_id: str, *, deadline=None) -> Snapshot:
    """Una sola richiesta, un solo budget per tutti i lettori e i periodi."""
    if deadline is None:
        deadline = monotonic() + src.DEFAULT_TIMEOUT
    data = src.load_sources(folder, board, spec_id, deadline=deadline)
    history = impact_history.load_history(data, deadline=deadline)
    freeze = closing = None
    if history.freeze:
        freeze = _period(_historical(data, history.freeze, deadline), 'freeze',
                         history.freeze.spec['frozen_at'], deadline)
    if history.done:
        closing = _period(_historical(data, history.done, deadline), 'done', history.done_at, deadline)
    current = _period(data, 'current', data.observed_at, deadline)
    comparison = _compare(freeze, closing or current, history.issues)
    if monotonic() >= deadline:
        raise src.SourceError('tempo di analisi esaurito')
    return Snapshot(data.project, data.source['ref'], freeze, current, comparison, closing, history.issues)
