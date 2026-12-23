"""Relazioni dirette dell'Explorer, senza generazione né attraversamento del grafo."""
from __future__ import annotations

import json
import os
import re
import stat
from contextlib import ExitStack
from time import monotonic
from typing import Mapping, NamedTuple, Optional, Tuple

if __package__:
    from . import impact_sources as src
else:
    import impact_sources as src

GRAPH = 'graphify-out/graph.json'
_LITERAL_ASSIGNMENT = re.compile(
    r'''([A-Za-z_][A-Za-z_0-9]*)=([\w./@:+,-]*|'[^']*'|"[^"$`\\]*")(?:[ \t]+#.*)?''')


class Node(NamedTuple):
    identity: src.Identity
    task: str = ''  # i documenti dei task appartengono allo stato (hub)

    @property
    def module_from_path(self):
        return bool(self.identity.path and self.identity.module)


class Link(NamedTuple):
    source: Node
    target: Node
    fact: src.Fact
    direction: str  # declared, directed, reconstructed_from_source_file


class Links(NamedTuple):
    nodes: Tuple[Node, ...]
    edges: Tuple[Link, ...]
    limits: Tuple[src.Fact, ...]


def _file(repo, path):
    path = src.relative_path(path)
    module = path.partition('/')[0] if '/' in path else ''
    return Node(repo._replace(module=module, path=path))


def _read_graph(root, remaining):
    # I grafi possono superare MAX_DOCUMENT. Aprire solo i due nomi fissi,
    # senza seguire link né restare in attesa su una FIFO.
    if not hasattr(os, 'O_NOFOLLOW') or os.open not in os.supports_dir_fd:
        if root.is_symlink() or remaining < src.MAX_DOCUMENT:
            raise src.SourceError('radice o budget di lettura non disponibile')
        return src.read_local(root, GRAPH).encode('utf-8')
    flags = os.O_RDONLY | os.O_NOFOLLOW
    with ExitStack() as stack:
        base = os.open(root, flags | os.O_DIRECTORY)
        stack.callback(os.close, base)
        directory = os.open('graphify-out', flags | os.O_DIRECTORY, dir_fd=base)
        stack.callback(os.close, directory)
        fd = os.open('graph.json', flags | os.O_NONBLOCK, dir_fd=directory)
        stack.callback(os.close, fd)
        info = os.fstat(fd)
        if not stat.S_ISREG(info.st_mode) or info.st_size > remaining:
            raise src.SourceError('tipo o dimensione del grafo non consentiti')
        with open(fd, 'rb', closefd=False) as stream:
            return stream.read(remaining + 1)


def _unique_fields(pairs):
    fields = dict(pairs)
    if len(fields) != len(pairs):
        raise src.SourceError('campi duplicati nel grafo')
    return fields


def _invalid_number(_):
    raise src.SourceError('numero JSON non valido')


def _check_time(deadline):
    if monotonic() >= deadline:
        raise src.SourceError('tempo di analisi del grafo esaurito')


def _graph_edges(data, repo, revision, scope, period, deadline, row_limit):
    _check_time(deadline)
    graph = json.loads(data.decode('utf-8'), object_pairs_hook=_unique_fields,
                       parse_constant=_invalid_number)
    if not isinstance(graph, dict):
        raise src.SourceError('struttura del grafo non valida')
    for meta in (graph, graph.get('graph', {})):
        if not isinstance(meta, dict) or meta.get('repo', repo.repo) != repo.repo:
            raise src.SourceError('grafo non riferibile al repository')
        if any(meta.get(key, revision) != revision for key in ('built_at_commit', 'commit')):
            raise src.SourceError('grafo obsoleto o con revisioni discordanti')
    if 'built_at_commit' not in graph and 'commit' not in graph:
        raise src.SourceError('grafo senza revisione verificabile')
    directed = graph.get('directed')
    nodes = graph.get('nodes')
    rows = graph.get('links', graph.get('edges'))
    if (not isinstance(directed, bool) or not isinstance(nodes, list) or not isinstance(rows, list)
            or ('links' in graph and 'edges' in graph) or len(nodes) + len(rows) > row_limit):
        raise src.SourceError('struttura del grafo non valida o eccessiva')

    files = {p for p in scope if not p.endswith('/')}
    directories = tuple(p for p in scope if p.endswith('/'))
    modules = {p.partition('/')[0] for p in scope if '/' in p}
    by_id, selected = {}, set()
    for item in nodes:
        _check_time(deadline)
        if not isinstance(item, dict) or item.get('repo', repo.repo) != repo.repo:
            raise src.SourceError('nodo non valido o di altro repository')
        key = item.get('id')
        if type(key) not in (str, int) or key == '' or key in by_id:
            raise src.SourceError('identità di nodo assente o ambigua')
        path = item.get('source_file')
        if item.get('external'):
            by_id[key] = None
        elif path:
            by_id[key] = _file(repo, path)
            path.encode('utf-8')  # JSON può contenere surrogate isolate in escape
            if path in files or path.startswith(directories):
                selected.add(key)
        elif item.get('module'):
            module = src.relative_path(item['module'])
            module.encode('utf-8')
            by_id[key] = Node(repo._replace(module=module))
            if module in modules:
                selected.add(key)
        else:
            by_id[key] = None

    edges, omitted = {}, False
    for row in rows:
        _check_time(deadline)
        if not isinstance(row, dict) or row.get('repo', repo.repo) != repo.repo:
            raise src.SourceError('arco non valido o di altro repository')
        a, b = row.get('source'), row.get('target')
        if any(type(k) not in (str, int) or k not in by_id for k in (a, b)):
            raise src.SourceError('estremo del grafo non risolto')
        if a not in selected and b not in selected:
            continue
        left, right = by_id[a], by_id[b]
        relation = row.get('relation')
        if (not left or not right or left == right or not isinstance(relation, str)
                or not re.fullmatch('[A-Za-z][A-Za-z0-9_-]{0,63}', relation)
                or row.get('confidence', 'EXTRACTED') != 'EXTRACTED'):
            omitted = True
            continue
        direction = 'directed'
        if not directed:
            # Graphify può invertire gli estremi durante la serializzazione.
            origin = row.get('source_file')
            if (relation not in ('calls', 'imports') or row.get('confidence') != 'EXTRACTED'
                    or not origin or left.identity.path == right.identity.path
                    or origin not in (left.identity.path, right.identity.path)):
                omitted = True
                continue
            if origin == right.identity.path:
                left, right = right, left
            direction = 'reconstructed_from_source_file'
        fact = src.Fact(left.identity, period, 'technical', relation, 'relation', 'observed',
                        GRAPH, revision)
        edges[Link(left, right, fact, direction)] = None
    return edges, omitted, len(nodes) + len(rows)


def _historical_mono(root, commit, deadline):
    """Solo il blob regolare di stato può dimostrare il default senza REPOS."""
    if root is None or (root / '.git').is_symlink() or not src.SHA.fullmatch(commit):
        return False
    try:
        entry = src._git(root, deadline, 128, 'ls-tree', '-z', commit, '--', '.taskflow')
        if not entry.startswith(('100644 blob ', '100755 blob ')):
            return False
        config = src._git(root, deadline, src.MAX_DOCUMENT, 'cat-file', 'blob', commit + ':.taskflow')
    except src.SourceError:
        return False
    # Accettare solo assegnazioni letterali, senza eseguire la configurazione
    # né usare i suoi percorsi per accedere ad altri checkout.
    for line in config.split('\n'):
        line = line.strip(' \t')
        if not line or line.startswith('#'):
            continue
        match = _LITERAL_ASSIGNMENT.fullmatch(line)
        if not match or (match[1] == 'REPOS' and match[2] not in ('', "''", '""')):
            return False
    return True


def collect_links(sources: src.Sources, *, version: Optional[src.Version] = None,
                  period='current', revisions: Optional[Mapping[str, str]] = None,
                  deadline=None) -> Links:
    """Version dello stato per il periodo; revisions: SHA di codice provati per repo.

    Solo nel presente si consultano i grafi locali, limitati agli archi incidenti
    sui percorsi dichiarati. Per lo storico passare la Version di quel periodo.
    L'assenza di archi tecnici non dimostra mai indipendenza.
    """
    if deadline is None:
        deadline = monotonic() + src.DEFAULT_TIMEOUT
    if version is None:
        if period != 'current':
            raise src.SourceError('versione storica richiesta')
        version = sources.version
    if version.spec['id'] != sources.version.spec['id']:
        raise src.SourceError('specifica discordante')
    hub = sources.identity('hub')
    current = period == 'current' and version.commit == sources.version.commit

    def repo_field(record):
        # load_sources può aver completato i campi con board e config correnti.
        if not current:
            record = src._fields(version.documents[record['document']])
        return record.get('repo')

    spec_repo = repo_field(version.spec)
    task_repos = {tid: repo_field(task) for tid, task in version.tasks.items()}
    default_hub = spec_repo == 'hub' or (
        not current and not spec_repo and bool(task_repos) and not any(task_repos.values())
        and _historical_mono(sources.repos['hub'].root, version.commit, deadline))
    nodes, edges, limits, scopes = {}, {}, [], {}
    for tid, task in version.tasks.items():
        start = Node(hub, tid)
        nodes[start] = None
        for dep in task['depends_on']:
            if not re.fullmatch(r'T-[0-9]+-[0-9]+', dep):
                limits.append(src.Fact(hub, period, 'depends_on', None, 'relation', 'unavailable',
                                       task['document'], version.commit, 'dipendenza non valida', (tid,)))
                continue
            fact = src.Fact(hub, period, 'depends_on', dep, 'relation', 'planned',
                            task['document'], version.commit, tasks=(tid, dep))
            edges[Link(start, Node(hub, dep), fact, 'declared')] = None
        name = task_repos[tid]
        if not name and default_hub:
            name = 'hub'
        if (not isinstance(name, str) or not src.REPO.fullmatch(name)
                or (current and name not in sources.repos)):
            limits.append(src.Fact(hub, period, 'declared_path', None, 'relation', 'unavailable',
                                   task['document'], version.commit, 'repository non identificato', (tid,)))
            continue
        repo = hub._replace(repo=name)
        for path in task['files']:
            end = _file(repo, path)
            fact = src.Fact(end.identity, period, 'declared_path', path, 'relation', 'planned',
                            task['document'], version.commit, tasks=(tid,))
            edges[Link(start, end, fact, 'declared')] = None
            scopes.setdefault(repo, set()).add(path)

    remaining, row_limit = src.MAX_TOTAL, src.MAX_ROWS
    for repo, scope in scopes.items():
        if not current:
            limits.append(src.Fact(repo, period, 'technical', None, 'relation', 'unavailable',
                                   version.spec['document'], version.commit,
                                   'grafo locale non utilizzabile come prova storica'))
            continue
        local = sources.repos.get(repo.repo)
        revision = (revisions or {}).get(repo.repo)
        try:
            if not local or not local.root:
                raise src.SourceError('repository locale non disponibile')
            if not isinstance(revision, str) or not src.SHA.fullmatch(revision):
                raise src.SourceError('revisione del codice non dimostrata')
            _check_time(deadline)
            data = _read_graph(local.root, remaining)
            remaining -= len(data)
            if remaining < 0:
                raise src.SourceError('dimensione complessiva dei grafi eccessiva')
            found, omitted, count = _graph_edges(data, repo, revision, scope, period, deadline, row_limit)
            row_limit -= count
            edges.update(found)
            if not omitted and found:
                continue
            reason = ('archi omessi: estremi, tipo o direzione non verificabili' if omitted
                      else 'nessuna relazione tecnica dimostrata nel perimetro')
        except src.SourceError as exc:
            reason = str(exc)
        except (OSError, ValueError, RecursionError):
            reason = 'grafo locale assente, illeggibile o non valido'
        limits.append(src.Fact(repo, period, 'technical', None, 'relation', 'unavailable',
                               GRAPH, sources.observed_at, reason))
    for edge in edges:
        nodes[edge.source] = nodes[edge.target] = None
    return Links(tuple(nodes), tuple(edges), tuple(limits))
