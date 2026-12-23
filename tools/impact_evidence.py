"""Evidenze alla revisione di stato: nessuna decisione di merge o release.

collect_evidence restituisce fatti e ostacoli, non un semaforo. revision indica
la fonte nell'hub, sha il codice oggetto della singola prova. ac contiene gli AC
spec dichiarati dal task, non una corrispondenza uno-a-uno con criterion.
"""
from __future__ import annotations

import json
import re
from collections import defaultdict
from dataclasses import dataclass
from time import monotonic

if __package__:
    from . import impact_sources as src
else:
    import impact_sources as src


@dataclass(frozen=True)
class Check(src.Fact):
    round: int = 0
    sha: str = ''
    criterion: str = ''
    proof: str = ''
    location: str = ''

    @property
    def status(self):
        return self.value or 'unknown'


@dataclass(frozen=True)
class Evidence:
    facts: tuple[Check, ...]

    @property
    def obstacles(self):
        return tuple(f for f in self.facts if f.status not in
                     ('covered', 'passed', 'not_applicable', 'done'))


def _sha(value):
    return value if isinstance(value, str) and src.SHA.fullmatch(value) else ''


def _round(task):
    value = str(task.get('review_round', ''))
    return int(value) if re.fullmatch('[1-9][0-9]{0,7}', value) else 0


def _report_path(task):
    return f"reviews/{task['id']}/round-{_round(task)}.json"


def _reader(root, version, deadline):
    """Solo percorsi canonici e blob regolari; budget condiviso fra i referti."""
    paths = ['.taskflow'] + [_report_path(t) for t in version.tasks.values() if _round(t)]
    remaining = src.MAX_TOTAL
    blobs = {}
    try:
        tree = src._git(root, deadline, src.MAX_DOCUMENT, 'ls-tree', '-z', version.commit, '--', *paths)
        for row in tree.split('\0')[:-1]:
            meta, path = row.split('\t', 1)
            mode, kind, oid = meta.split()
            if mode in ('100644', '100755') and kind == 'blob':
                blobs[path] = oid
    except src.SourceError:
        blobs = None

    def read(path):
        nonlocal remaining
        if blobs is None or path not in blobs:
            raise src.SourceError('fonte assente, non regolare o non leggibile')
        text = src._git(root, deadline, min(remaining, src.MAX_DOCUMENT), 'cat-file', 'blob', blobs[path])
        remaining -= len(text.encode('utf-8'))
        return text
    return read


def _gates(read):
    try:
        config = read('.taskflow')
    except src.SourceError:
        return None, None
    # Default Taskflow; non interpretare espressioni shell.
    flags = {'AGENTIC': False, 'REQUIRE_HUMAN_TEST': False}
    for line in config.splitlines():
        line = line.partition('#')[0].strip()
        for key in flags:
            if re.search(rf'\b{key}\b', line):
                match = re.fullmatch(rf"""(?:export\s+)?{key}=(["']?)([01])\1""", line)
                flags[key] = match[2] == '1' if match else None
    return flags['AGENTIC'], flags['REQUIRE_HUMAN_TEST']


def _requirements(text, engine):
    # validate-spec e trace richiedono un elemento di elenco per ogni AC SDD.
    marker = r'(?:[-*+]\s+)?' if engine == 'walden' else r'[-*+]\s+'
    ac_line = re.compile(marker + r'(?:\*\*|`)?(R\d+\.AC\d+)(?:(?:\*\*|`)?\s*[:—–-]|:\*\*)')
    fence = ''
    for line in text.splitlines():
        stripped = line.strip()
        if stripped.startswith(('```', '~~~')):
            if not fence:
                fence = stripped[0]
            elif stripped[0] == fence:
                fence = ''
        elif not fence:
            match = ac_line.match(stripped)
            if match:
                yield match[1]


def _coverage(version, add):
    spec = version.spec
    if spec['engine'] == 'legacy':
        add('coverage', 'not_applicable', spec['document'], 'nessuna matrice SDD')
        return
    path = (f".walden/specs/{spec['walden_feature']}/requirements.md" if spec['engine'] == 'walden'
            else f"specs/{spec['id']}/requirements.md")
    ids = list(_requirements(version.documents.get(path, ''), spec['engine']))
    if not ids or len(ids) != len(set(ids)):
        add('coverage', None, path, 'AC assenti o ambigui alla revisione')
        return
    links = defaultdict(list)
    for tid, task in version.tasks.items():
        for ac in task['covers']:
            links[ac].append(tid)
    for ac in ids:
        tasks = tuple(links.pop(ac, ()))
        add('coverage', 'covered' if tasks else 'missing', path,
            'copertura dichiarata' if tasks else 'AC scoperto', tasks=tasks, ac=(ac,))
    for ac, tasks in links.items():
        add('coverage', None, path, 'AC dichiarato non riscontrato', tasks=tuple(tasks), ac=(ac,))


def _criteria(task, text):
    ids = set()
    active = False
    for line in text.splitlines():
        if re.match(r'^##\s', line):
            active = line.strip() == '## Criteri di accettazione'
        if active and re.match(r'^\s*[-*+]\s+\[[ xX]\]', line):
            match = re.match(r'\s*(AC-[0-9]+)(?=[:\s]|$)', line.partition(']')[2])
            if not match and task.get('criteria_format') == 'ids':
                raise ValueError
            key = match[1] if match else f'AC-{len(ids) + 1}'
            if key in ids:
                raise ValueError
            ids.add(key)
    return ids


def _unique(pairs):
    result = dict(pairs)
    if len(result) != len(pairs):
        raise ValueError
    return result


OUTCOMES = {'passato': 'passed', 'fallito': 'failed', 'non verificabile': None}


def _text(value):
    return isinstance(value, str) and value.strip()


def _validate(report, task, expected):
    reviewer = report['reviewer']
    owner = task.get('owner') or ''
    if (set(report) - {'task', 'round', 'sha', 'reviewer', 'criteria', 'quality_findings', 'verdict'}
            or report['task'] != task['id'] or type(report['round']) is not int
            or report['round'] != _round(task) or not _sha(report['sha'])
            or not _text(reviewer) or reviewer.strip() != reviewer or reviewer == owner
            or re.search(r'[\x00-\x1f\x7f]', reviewer) or re.split('[/@]', reviewer, 1)[0] == owner
            or report['verdict'] not in ('approve', 'changes')
            or not expected or not isinstance(report['criteria'], list)
            or not isinstance(report.get('quality_findings', []), list)):
        raise ValueError
    passed = True
    for item in report['criteria']:
        expected.remove(item['id'])
        if (set(item) != {'id', 'outcome', 'evidence'} or item['outcome'] not in OUTCOMES
                or not _text(item['evidence'])):
            raise ValueError
        passed = passed and item['outcome'] == 'passato'
    for finding in report.get('quality_findings', []):
        if (set(finding) != {'severity', 'category', 'location', 'evidence'}
                or finding['severity'] not in ('blocking', 'advisory') or not _text(finding['location'])
                or finding['category'] not in ('qualita', 'complessita', 'duplicazione', 'dead-code', 'architettura')
                or not _text(finding['evidence'])):
            raise ValueError
        passed = passed and finding['severity'] != 'blocking'
    if expected or passed != (report['verdict'] == 'approve'):
        raise ValueError


def _proof(text):
    # Il formato del referto è libero: riconoscere solo dichiarazioni esplicite.
    text = text.strip().lower()
    if re.match(r'^(?:test |verifica |prova )?runtime (?:eseguit[oa]|superat[oa]|fallit[oa])\b', text):
        return 'runtime'
    if re.match(r'^(?:solo |sola )?(?:build|(?:verifica |prova )?statica)\b', text):
        return 'static'
    return 'unknown'


def _review(task, text, read, check, agentic):
    path = _report_path(task)
    if not task.get('review_report'):
        if task.get('review_mode') == 'report' or _round(task) or agentic:
            check('review', 'missing', 'referto mancante')
        elif agentic is False:
            check('review', 'not_applicable', 'modalità non agentica', source='.taskflow')
        else:
            check('review', None, 'modalità di revisione non verificabile')
        return
    if not _round(task) or task['review_report'] != path:
        check('review', None, 'riferimento o giro incoerente')
        return
    try:
        report = json.loads(read(path), object_pairs_hook=_unique)
        _validate(report, task, _criteria(task, text))
    except src.SourceError as exc:
        check('review', None, str(exc), source=path)
        return
    except (KeyError, TypeError, ValueError, RecursionError):
        check('review', None, 'referto non valido o incompleto', source=path)
        return
    sha = report['sha']
    if sha != task.get('delivered_commit') or (task.get('approved_commit') and sha != task['approved_commit']):
        check('review', 'stale', 'referto non riferito allo SHA corrente', source=path, sha=sha)
        return
    approved = report['verdict'] == 'approve'
    if approved != (sha == task.get('approved_commit')):
        check('review', None, 'verdetto e approvazione discordanti', source=path, sha=sha)
    else:
        check('review', 'passed' if approved else 'failed', report['verdict'], source=path, sha=sha)
    for item in report['criteria']:
        check('criterion', OUTCOMES[item['outcome']], item['outcome'], source=path, sha=sha,
              criterion=item['id'], proof=_proof(item['evidence']))
    for finding in report.get('quality_findings', []):
        if finding['severity'] == 'blocking':
            check('quality', 'failed', finding['category'], source=path, sha=sha, location=finding['location'])


def _block(task, check):
    status = task.get('block_check_status')
    sha = _sha(task.get('block_check_commit'))
    if status == 'failed':
        check('block_check', 'failed', 'verifica di blocco fallita', sha=sha)
    elif not status:
        check('block_check', 'missing', 'verifica di blocco assente')
    elif status == 'running':
        check('block_check', 'pending', 'verifica di blocco in corso', sha=sha)
    elif status == 'passed' and sha and task.get('block_check_exit') == '0':
        check('block_check', 'passed', 'esito registrato', sha=sha)
        check('block_validity', None, 'validità su input e ambiente correnti non verificata', sha=sha)
    else:
        check('block_check', None, 'esito di blocco non verificabile', sha=sha)


def collect_evidence(sources: src.Sources, *, version=None, period='current', deadline=None) -> Evidence:
    """Usare version e period insieme per il consuntivo; deadline assoluta monotonic."""
    version = version or sources.version
    if version.spec['id'] != sources.version.spec['id'] or not _sha(version.commit):
        raise src.SourceError('revisione o spec incoerente')
    if deadline is None:
        deadline = monotonic() + src.DEFAULT_TIMEOUT
    read = _reader(sources.repos['hub'].root, version, deadline)
    agentic, gate = _gates(read)
    facts = []

    def add(kind, value, source, reason, **refs):
        if len(facts) >= src.MAX_ROWS:
            raise src.SourceError('troppe evidenze')
        facts.append(Check(sources.identity('hub'), period, kind, value, 'status',
                           'observed' if value else 'unavailable', source, version.commit, reason, **refs))

    _coverage(version, add)
    for tid, task in version.tasks.items():
        ac = tuple(task['covers'])
        review_round = _round(task)
        delivered = _sha(task.get('delivered_commit'))
        approved = _sha(task.get('approved_commit'))
        integration = _sha(task.get('integration_commit'))

        def check(kind, value, reason, *, source=task['document'], sha=delivered, **refs):
            add(kind, value, source, reason, tasks=(tid,), ac=ac, round=review_round, sha=sha, **refs)

        status = task.get('status')
        if status == 'done':
            check('task', 'done', 'task chiuso')
        elif status == 'integrating':
            check('pr', 'pending', 'PR in attesa di integrazione', sha=integration)
        elif status == 'in-review' and task.get('integration_commit'):
            check('pr', 'failed', 'PR chiusa senza merge', sha=integration)
        elif status in ('todo', 'in-progress', 'in-review', 'changes-requested', 'suspended', 'approved'):
            check('task', 'pending', 'task non chiuso')
        else:
            check('task', None, 'stato assente o non riconosciuto')
        if task.get('backport_pending'):
            check('backport', 'pending', 'backport pendente')
        if task.get('block_profile'):
            _block(task, check)
            continue
        _review(task, version.documents[task['document']], read, check, agentic)
        if gate is None:
            check('manual_test', None, 'configurazione del gate non verificabile', source='.taskflow')
        elif not gate:
            check('manual_test', 'not_applicable', 'gate disattivato', source='.taskflow')
        elif not approved or approved != delivered:
            check('manual_test', None, 'SHA approvato mancante o incoerente', sha=approved)
        elif not task.get('manual_test_commit'):
            check('manual_test', 'missing', 'conferma umana mancante', sha=approved)
        elif task['manual_test_commit'] != approved:
            check('manual_test', 'stale', 'conferma su SHA diverso', sha=_sha(task['manual_test_commit']))
        else:
            check('manual_test', 'passed', 'conferma sullo SHA approvato', sha=approved)
    return Evidence(tuple(facts))
