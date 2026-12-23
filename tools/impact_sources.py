"""Fonti di Impact Explorer. Nessun accesso alla board o al disco all'import.

load_sources riceve la cartella configurata e il JSON già in memoria, non parametri
HTTP. read_version legge solo la revisione di stato, anche per lo storico. Radici
locali e testi sono dati interni, non un modello da serializzare nell'export.
"""
from __future__ import annotations

import hashlib
import os
import re
import shlex
import stat
import subprocess
from dataclasses import dataclass
from datetime import datetime, timezone
from pathlib import Path
from threading import Timer
from time import monotonic
from typing import NamedTuple, Optional, Tuple, Union

MAX_DOCUMENT = 512 * 1024
MAX_TOTAL = 8 * 1024 * 1024
MAX_TASKS = 256
MAX_ROWS = 20000
MAX_REPOS = 128
DEFAULT_TIMEOUT = 8
SPEC = re.compile(r"SPEC-[0-9]{1,8}")
SHA = re.compile(r"[0-9a-f]{40}|[0-9a-f]{64}")
REPO = re.compile(r"[a-zA-Z0-9_]{1,128}")


class SourceError(ValueError):
    """Fonte assente, ambigua o non sicura: non equivale a un insieme vuoto."""


def relative_path(path: str) -> str:
    if (not isinstance(path, str) or len(path) > 4096 or re.search(r'[\\:\x00-\x1f]', path)
            or '//' in path or any(part.lower() in ('', '.', '..', '.git')
                                  for part in path.rstrip('/').split('/'))):
        raise SourceError('percorso non consentito')
    return path


class Identity(NamedTuple):
    project: str
    spec: str
    repo: str
    module: str = ''
    path: str = ''
    symbol: str = ''


@dataclass(frozen=True)
class Fact:
    """revision è lo SHA o l'istante della *fonte*, non del codice implicato."""
    identity: Identity
    period: str
    kind: str
    value: Union[int, str, None]
    unit: str
    quality: str  # planned, observed, partial, unavailable
    source: str
    revision: str
    reason: str = ''
    tasks: Tuple[str, ...] = ()
    ac: Tuple[str, ...] = ()

    def __post_init__(self):
        i = self.identity
        if not all((i.project, i.spec, i.repo, self.period, self.kind, self.unit,
                    self.source, self.revision)):
            raise SourceError('provenienza incompleta')
        if i.path or i.symbol:
            relative_path(i.path)
        if self.quality not in ('planned', 'observed', 'partial', 'unavailable'):
            raise SourceError('qualità non valida')
        if (self.value is None) != (self.quality == 'unavailable'):
            raise SourceError('valore incoerente con la qualità')
        if self.quality in ('partial', 'unavailable') and (not self.reason or not self.reason.strip()
                                                           or self.value == 0):
            raise SourceError('dato incompleto senza motivo o zero non dimostrato')


@dataclass(frozen=True)
class Repository:
    root: Optional[Path]
    base: str
    reason: str = ''


@dataclass
class Version:
    commit: str
    spec: dict
    tasks: dict  # id -> campi, inclusi document, files, covers e depends_on
    documents: dict  # percorso relativo -> testo allo SHA di stato
    issues: dict  # riferimento -> motivo


@dataclass
class Sources:
    project: str
    source: dict
    version: Version
    repos: dict  # nome -> Repository; hub è anche il checkout mono-repo
    facts: list
    local_documents: dict  # Walden non versionato: solo presente, mai prova allo SHA
    observed_at: str

    def identity(self, repo, module='', path='', symbol=''):
        if repo not in self.repos:
            raise SourceError('repository non dichiarato')
        if path or symbol:
            relative_path(path)
        return Identity(self.project, self.version.spec['id'], repo, module, path, symbol)


def read_local(root, path: str) -> str:
    """File regolare entro una radice autorizzata. Non segue link, nemmeno intermedi."""
    target = Path(root)
    if relative_path(path).endswith('/'):
        raise SourceError('file atteso')
    try:
        for part in path.split('/'):
            target /= part
            info = target.lstat()
            if stat.S_ISLNK(info.st_mode):
                raise SourceError('collegamento non consentito')
        if not stat.S_ISREG(info.st_mode) or info.st_size > MAX_DOCUMENT:
            raise SourceError('tipo o dimensione non consentiti')
        with target.open('rb') as stream:
            if not os.path.samestat(info, os.fstat(stream.fileno())):
                raise SourceError('documento cambiato durante la lettura')
            data = stream.read(MAX_DOCUMENT + 1)
        if len(data) > MAX_DOCUMENT:
            raise SourceError('documento troppo grande')
        return data.decode('utf-8')
    except (OSError, UnicodeError) as exc:
        raise SourceError('documento locale non leggibile') from exc


def _git(root, deadline, limit, *args):
    # Solo letture Git con argomenti costruiti qui. Non ereditare GIT_DIR,
    # alternates, trace su file o configurazioni della sessione del chiamante.
    env = {k: v for k, v in os.environ.items() if not k.startswith('GIT_')}
    env.update(GIT_OPTIONAL_LOCKS='0', GIT_NO_LAZY_FETCH='1', GIT_ALLOW_PROTOCOL='',
               GIT_TERMINAL_PROMPT='0', GIT_NO_REPLACE_OBJECTS='1',
               GIT_CONFIG_NOSYSTEM='1', GIT_CONFIG_GLOBAL=os.devnull)
    cmd = ['git', '--no-pager', '--git-dir=.git', '-c', 'core.hooksPath=' + os.devnull,
           '-c', 'core.fsmonitor=false', *args]
    remaining = deadline - monotonic()
    if remaining <= 0:
        raise SourceError('tempo esaurito')
    try:
        with subprocess.Popen(cmd, cwd=root, env=env, stdin=subprocess.DEVNULL,
                              stdout=subprocess.PIPE, stderr=subprocess.DEVNULL) as proc:
            timer = Timer(remaining, proc.kill)
            timer.start()
            try:
                data = proc.stdout.read(limit + 1)
                if len(data) > limit:
                    raise SourceError('output Git eccessivo')
                if proc.wait():
                    raise SourceError('oggetto Git non disponibile o tempo esaurito')
                return data.decode('utf-8')
            finally:
                timer.cancel()
                if proc.poll() is None:
                    proc.kill()
    except (OSError, UnicodeError) as exc:
        raise SourceError('fonte Git non leggibile') from exc


def _fields(text):
    fields = {}
    covers = []
    multiline = False
    lines = iter(text.splitlines())
    if next(lines, '').strip() == '---':
        for line in lines:
            if line.strip() == '---':
                if 'covers' in fields:
                    fields['covers'] = list(dict.fromkeys(token for token in covers if token))
                return fields
            if multiline:
                item = re.match(r'^\s+-\s+(.+)', line)
                if item:
                    covers.append(item.group(1).strip().strip("'\""))
                    continue
                multiline = False
            key, sep, value = line.partition(':')
            if not sep or line[0].isspace():
                continue
            key, value = key.strip(), value.strip()
            fields.setdefault(key, value)
            if key == 'covers':
                multiline = not value
                if value.startswith('[') and value.endswith(']'):
                    value = value[1:-1]
                covers.extend(part.strip("'\"") for part in re.split(r'[,\s]+', value))
    raise SourceError('front matter incompleto')


def _files(text):
    active = False
    for line in text.splitlines():
        if re.match(r'^##\s', line):
            active = bool(re.match(r'^##\s+File toccati', line))
        elif active and line.startswith('- `'):
            yield relative_path(line.split('`', 2)[1])


def read_version(root, commit: str, spec_id: str, *, deadline=None) -> Version:
    """Manifest, task e documenti canonici versionati; deadline assoluta monotonic."""
    if not isinstance(spec_id, str) or not SPEC.fullmatch(spec_id):
        raise SourceError('ID spec non valido')
    if not isinstance(commit, str) or not SHA.fullmatch(commit):
        raise SourceError('revisione non valida')
    if (Path(root) / '.git').is_symlink():
        raise SourceError('directory Git non consentita')
    if deadline is None:
        deadline = monotonic() + DEFAULT_TIMEOUT
    documents, issues, tasks = {}, {}, {}
    remaining = MAX_TOTAL

    def tree(*paths):
        raw = _git(root, deadline, 2 * MAX_DOCUMENT, 'ls-tree', '-rz', commit, '--', *paths)
        if raw.count('\0') > MAX_ROWS:
            raise SourceError('troppi oggetti Git')
        result = {}
        for row in raw.split('\0')[:-1]:
            meta, path = row.split('\t', 1)
            mode, kind, oid = meta.split()
            if mode in ('100644', '100755') and kind == 'blob':
                result[path] = oid
            else:
                result[path] = None
        return result

    def read(path):
        nonlocal remaining
        if not objects.get(relative_path(path)):
            raise SourceError('documento assente o non regolare')
        text = _git(root, deadline, min(MAX_DOCUMENT, remaining), 'cat-file', 'blob', objects[path])
        remaining -= len(text.encode('utf-8'))
        documents[path] = text
        return text

    # Il filtro tasks/<spec> non mostra un eventuale blob al posto del padre.
    parent = _git(root, deadline, 128, 'ls-tree', '-z', commit, '--', 'tasks')
    if parent and not parent.startswith('040000 tree '):
        raise SourceError('directory tasks non regolare')
    task_dir = 'tasks/' + spec_id
    objects = tree('specs', task_dir)
    # ls-tree -r elenca le foglie, non le directory.
    if task_dir in objects:
        raise SourceError('directory task non regolare')
    manifests = [p for p in objects if re.fullmatch(rf'specs/{spec_id}(?:-[^/]+)?\.md', p)]
    if len(manifests) != 1:
        raise SourceError('manifest assente o ambiguo')
    manifest = manifests[0]
    spec = _fields(read(manifest))
    if spec.get('id') != spec_id:
        raise SourceError('manifest incoerente')
    spec['document'] = manifest
    feature = spec.get('walden_feature')
    engine = 'walden' if feature else spec.get('spec_engine')
    if not engine:
        engine = 'sdd' if any(p.startswith(f'specs/{spec_id}/') for p in objects) else 'legacy'
    spec['engine'] = engine
    if engine == 'sdd':
        paths = [f'specs/{spec_id}/{name}.md' for name in ('requirements', 'design')]
    elif engine == 'walden':
        if not feature or '..' in feature or not re.fullmatch('[A-Za-z0-9][A-Za-z0-9._-]*', feature):
            raise SourceError('feature Walden non valida')
        paths = [relative_path(f'.walden/specs/{feature}/{name}.md')
                 for name in ('requirements', 'design', 'tasks')]
        objects.update(tree(*paths))
    else:
        paths = []
    for path in paths:
        try:
            read(path)
        except SourceError as exc:
            issues[path] = str(exc)

    items = 0
    for path in objects:
        if not re.fullmatch(rf'tasks/{spec_id}/T-[^/]+\.md', path):
            continue
        if len(tasks) >= MAX_TASKS:
            raise SourceError('troppi task')
        text = read(path)
        task = _fields(text)
        tid = task.get('id', '')
        if (not re.fullmatch(r'T-[0-9]+-[0-9]+', tid) or tid in tasks
                or task.get('spec') != spec_id):
            raise SourceError('task ambiguo o incoerente')
        task['document'] = path
        task['files'] = list(_files(text))
        task.setdefault('covers', [])
        task['depends_on'] = task.get('depends_on', '').replace(',', ' ').split()
        items += sum(len(task[k]) for k in ('files', 'covers', 'depends_on'))
        if items > MAX_ROWS:
            raise SourceError('troppi riferimenti')
        tasks[tid] = task
    return Version(commit, spec, tasks, documents, issues)


def _main_checkout(root, deadline):
    # Come main_checkout in task.sh: la prima worktree ancora REPOS e la cache.
    try:
        listing = _git(root, deadline, MAX_DOCUMENT, 'worktree', 'list', '--porcelain', '-z')
        key, _, path = listing.split('\0', 1)[0].partition(' ')
        main = Path(path)
        if key == 'worktree' and main.is_absolute() and main.resolve(strict=True) == main:
            return main
    except (SourceError, OSError, RuntimeError, ValueError):
        pass
    return None


def _repos(root, board_repos, base, deadline):
    # Solo il checkout configurato può autorizzare altre radici, mai uno SHA
    # storico, un campo del task, un URL esterno o uno script della dashboard.
    config = {}
    if os.path.lexists(root / '.taskflow'):
        for line in read_local(root, '.taskflow').splitlines():
            key, sep, value = line.strip().partition('=')
            if sep and (key == 'REPOS' or key.startswith('BASE_BRANCH')):
                try:
                    words = shlex.split(value, comments=True)
                except ValueError as exc:
                    raise SourceError('configurazione non leggibile') from exc
                if len(words) > 1 or any(re.search(r'[$`;|&]', word) for word in words):
                    raise SourceError('configurazione non letterale')
                config[key] = words[0] if words else ''
    base = base or config.get('BASE_BRANCH', '')
    repos = {'hub': Repository(root, base)}
    locations = {}
    for item in config.get('REPOS', '').split():
        name, _, src = item.partition('=')
        if not src or name in locations or len(locations) >= MAX_REPOS:
            raise SourceError('mappatura REPOS non valida')
        locations[name] = src
    main = _main_checkout(root, deadline) if locations else None
    bases = {}
    for item in board_repos:
        name = item.get('name')
        if not isinstance(name, str) or name in bases:
            raise SourceError('repository ambiguo')
        bases[name] = item.get('base_branch')
    for name in sorted(locations.keys() | bases.keys()):
        if not REPO.fullmatch(name) or name == 'hub':
            raise SourceError('nome repository non valido')
        branch = bases.get(name) or config.get('BASE_BRANCH_' + name) or config.get('BASE_BRANCH', '')
        src = locations.get(name)
        target = None
        if src and (main is not None or Path(src).is_absolute()):
            if Path(src).is_absolute():
                candidate = Path(os.path.abspath(src))
            elif re.match(r'^[^/]+:', src) or '://' in src:
                candidate = Path(str(main) + '.worktrees') / '.repos' / name
            else:
                candidate = Path(os.path.abspath(main / src))
            try:
                git_dir = candidate / '.git'
                if (candidate.resolve(strict=True) == candidate and not candidate.samefile(root)
                        and (main is None or not candidate.samefile(main))
                        and not git_dir.is_symlink() and git_dir.is_dir()):
                    target = candidate
            except (OSError, RuntimeError, ValueError):
                pass  # Non sostituire un checkout mancante o non risolvibile con l'hub.
        repos[name] = Repository(target, branch, '' if target else 'checkout locale non disponibile')
    return repos


def _rows(data, key, limit):
    rows = data.get(key)
    if not isinstance(rows, list) or len(rows) > limit or not all(isinstance(r, dict) for r in rows):
        raise SourceError('elenco assente, non valido o eccessivo: ' + key)
    return rows


def load_sources(folder, board: dict, spec_id: str, *, deadline=None) -> Sources:
    """Seleziona una sola spec. Non modifica né conserva riferimenti alla cache."""
    if not isinstance(board, dict) or not isinstance(spec_id, str) or not SPEC.fullmatch(spec_id):
        raise SourceError('snapshot o ID non valido')
    specs = [s for s in _rows(board, 'specs', MAX_ROWS) if s.get('id') == spec_id]
    tasks = [t for t in _rows(board, 'tasks', MAX_ROWS) if t.get('spec') == spec_id]
    if len(specs) != 1 or len(tasks) > MAX_TASKS:
        raise SourceError('spec assente, ambigua o troppo grande')
    budget = MAX_TOTAL

    def copy(value, depth=0):
        nonlocal budget
        budget -= 32 + (len(value) if isinstance(value, str) else 0)
        if budget < 0 or depth > 12:
            raise SourceError('snapshot eccessivo')
        if isinstance(value, dict):
            return {copy(k, depth + 1): copy(v, depth + 1) for k, v in value.items()}
        if isinstance(value, list):
            return [copy(v, depth + 1) for v in value]
        if value is None or isinstance(value, (str, int, float)):
            return value
        raise SourceError('snapshot non valido')

    source = copy(board.get('source'))
    if not isinstance(source, dict) or not isinstance(source.get('ref'), str) or not source['ref']:
        raise SourceError('riferimento di stato assente')
    root = Path(folder).resolve()
    project = hashlib.sha256(os.fsencode(root)).hexdigest()
    if deadline is None:
        deadline = monotonic() + DEFAULT_TIMEOUT
    version = read_version(root, source.get('commit'), spec_id, deadline=deadline)
    version.spec = {**copy(specs[0]), **version.spec}
    if (len(tasks) != len(version.tasks) or specs[0].get('tasks_total', len(tasks)) != len(tasks)
            or not all(isinstance(t.get('id'), str) for t in tasks)
            or set(version.tasks) != {t['id'] for t in tasks}):
        raise SourceError('task discordanti tra board e revisione')
    repos = _repos(root, copy(_rows(board, 'repos', MAX_REPOS)) if 'repos' in board else [],
                   source.get('base_ref'), deadline)
    result = Sources(project, source, version, repos, [], {}, datetime.now(timezone.utc).isoformat())
    # Gli allegati mancanti allo SHA restano tali anche se presenti nel checkout.
    if version.spec['engine'] == 'walden':
        for path in version.issues:
            try:
                result.local_documents[path] = read_local(root, path)
            except SourceError:
                continue
    result.facts.append(Fact(result.identity('hub'), 'current', 'task_count', len(tasks),
                             'task', 'observed', 'board', version.commit, tasks=tuple(version.tasks)))
    if version.spec['engine'] in ('sdd', 'walden'):
        count = len(version.documents) - len(tasks) - 1  # esclusi task e manifest
        quality = 'observed' if not version.issues else ('partial' if count else 'unavailable')
        reason = '; '.join(f'{path}: {error}' for path, error in version.issues.items())
        result.facts.append(Fact(result.identity('hub'), 'current', 'versioned_attachments',
                                 count or None, 'document', quality, version.spec['document'],
                                 version.commit, reason=reason))
    for row in tasks:
        tid = row['id']
        row = copy(row)
        # Rami già risolti dalla dashboard (merge_into è una lista): qui conta solo il front matter versionato.
        for derived in ('base_branch', 'merge_into'):
            row.pop(derived, None)
        if not isinstance(row.get('files', []), list):
            raise SourceError('elenco file non valido')
        for path in row.get('files', []):
            relative_path(path)
        task = version.tasks[tid] = {**row, **version.tasks[tid]}
        name = task.get('repo')
        if not name and (len(repos) == 1 or version.spec.get('repo') == 'hub'):
            name = 'hub'
        task['repo'] = name
        if not isinstance(name, str) or name not in repos:
            version.issues[tid] = 'repository assente o non dichiarato'
            continue
        if repos[name].reason:
            version.issues[tid] = repos[name].reason
        ac = tuple(task['covers'])
        for path in task['files']:
            unit = 'directory' if path.endswith('/') else 'file'
            result.facts.append(Fact(result.identity(name, path=path), 'current', 'declared_path',
                                     path, unit, 'planned', task['document'], version.commit,
                                     tasks=(tid,), ac=ac))
    return result
