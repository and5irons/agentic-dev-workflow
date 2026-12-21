#!/usr/bin/env bash
# T-048-05: stato e codice sintetici, grafi facoltativi già presenti sul disco.
set -euo pipefail
cd "$(dirname "$0")/.."
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null GIT_ALLOW_PROTOCOL=''
python3 -B - <<'PY'
from copy import deepcopy
from hashlib import sha256
import json
import os
from pathlib import Path
from subprocess import check_output
from tempfile import TemporaryDirectory
from unittest.mock import patch

from tools import impact_links as links
from tools.impact_sources import MAX_DOCUMENT, MAX_ROWS, MAX_TOTAL, load_sources, read_version

SID = 'SPEC-001'
A, B = 'T-001-01', 'T-001-02'
APP, SHARED = 'app/Main.py', 'shared/Common.py'


def git(root, *args):
    return check_output(['git', '-c', 'user.name=test', '-c', 'user.email=t@example.org',
                         '-c', 'core.hooksPath=/dev/null', *args], cwd=root, text=True).strip()


def write(root, path, text):
    file = root / path
    file.parent.mkdir(parents=True, exist_ok=True)
    file.write_text(text, encoding='utf-8')
    return file


def fingerprint(root):
    return {p: sha256(p.read_bytes()).digest() if p.is_file() else None for p in root.rglob('*')}


def technical(result):
    return [e for e in result.edges if e.fact.kind == 'technical']


with TemporaryDirectory() as tmp:
    parent = Path(tmp).resolve()
    hub, mobile = parent / 'state', parent / 'mobile'
    for root in (hub, mobile):
        root.mkdir()
        git(root, 'init', '-q')
    write(mobile, APP, 'import shared.Common')
    write(mobile, SHARED, 'import app.Main')
    git(mobile, 'add', '--', 'app', 'shared')
    git(mobile, 'commit', '-qm', 'codice')
    sha = git(mobile, 'rev-parse', 'HEAD')
    write(hub, '.taskflow', 'REPOS="mobile=../mobile"\nSTATE_BRANCH=state\n')
    write(hub, f'specs/{SID}-demo.md', f'---\nid: {SID}\nstatus: frozen\nrepo: hub\n---\n')
    for tid, paths, deps in ((A, [APP, APP], ''), (B, ['shared/'], f'{A}, {A}')):
        write(hub, f'tasks/{SID}/{tid}-demo.md',
              f'---\nid: {tid}\nspec: {SID}\nrepo: mobile\ndepends_on: {deps}\n---\n'
              '## File toccati\n' + ''.join(f'- `{path}`\n' for path in paths))
    git(hub, 'add', '--', '.taskflow', 'specs', 'tasks')
    git(hub, 'commit', '-qm', 'piano')
    state = git(hub, 'rev-parse', 'HEAD')
    board = dict(source=dict(ref='state', commit=state), specs=[dict(id=SID)],
                 tasks=[dict(id=tid, spec=SID) for tid in (A, B)])
    sources = load_sources(hub, board, SID)
    original = deepcopy(sources)
    write(parent, 'graphify', f'#!/bin/sh\ntouch "{parent}/invoked"\nexit 1\n').chmod(0o755)
    os.environ['PATH'] = str(parent) + os.pathsep + os.environ['PATH']
    revisions = {'mobile': sha}
    graph = mobile / links.GRAPH

    def collect(**kwargs):
        return links.collect_links(sources, revisions=revisions, **kwargs)

    before = fingerprint(parent)
    absent = collect()
    assert before == fingerprint(parent) and not graph.parent.exists()
    assert len(absent.edges) == 3 and len(absent.nodes) == 4
    dependency, = [e for e in absent.edges if e.fact.kind == 'depends_on']
    assert (dependency.source.task, dependency.target.task) == (B, A)
    assert dependency.fact.revision == state and dependency.fact.source == f'tasks/{SID}/{B}-demo.md'
    assert dependency.fact.quality == 'planned' and dependency.fact.identity.repo == 'hub'
    declared = [e for e in absent.edges if e.fact.kind == 'declared_path']
    assert [(e.source.task, e.target.identity.path) for e in declared] == [(A, APP), (B, 'shared/')]
    assert declared[1].target.module_from_path and declared[1].target.identity.module == 'shared'
    assert declared[1].target.identity.repo == 'mobile'

    def unavailable(result):
        assert not technical(result) and result.nodes == absent.nodes and result.edges == absent.edges
        limit, = result.limits
        assert limit.reason and limit.quality == 'unavailable' and limit.value is None
        assert limit.identity.repo == 'mobile' and limit.source == links.GRAPH

    unavailable(absent)
    nodes = [dict(id='a', source_file=APP), dict(id='s', source_file=SHARED),
             dict(id='x', source_file='extra/X'), dict(id='y', source_file='extra/Y')]
    calls = dict(source='s', target='a', relation='calls', source_file=APP, confidence='EXTRACTED')
    imports = dict(source='s', target='a', relation='imports', source_file=SHARED, confidence='EXTRACTED')
    graphify = dict(built_at_commit=sha, directed=False, nodes=nodes,
                    links=[calls, calls, imports, dict(calls, source='x', target='y', source_file='extra/X')])

    def install(value):
        write(mobile, links.GRAPH, json.dumps(value))

    install(graphify)
    before = fingerprint(parent)
    cycle = collect()
    assert cycle == collect() and sources == original and before == fingerprint(parent)
    assert not cycle.limits and len(cycle.nodes) == len(set(cycle.nodes)) == 5
    outward, back = technical(cycle)
    assert outward.source == back.target == declared[0].target and outward.target == back.source
    assert outward.target.identity == sources.identity('mobile', 'shared', SHARED)
    assert (outward.fact.value, back.fact.value) == ('calls', 'imports')
    for edge in technical(cycle):
        assert edge.direction == 'reconstructed_from_source_file'
        assert edge.fact.source == links.GRAPH and edge.fact.revision == sha
        assert edge.fact.identity == edge.source.identity and edge.fact.quality == 'observed'
    directed = dict(repo='mobile', commit=sha, directed=True,
                    nodes=[dict(id=1, module='app'), dict(id=2, module='shared')],
                    edges=[dict(source=1, target=2, relation='imports'),
                           dict(source=2, target=1, relation='calls')])
    install(directed)
    forward, reverse = technical(collect())
    assert forward.direction == 'directed' and forward.source == reverse.target
    assert forward.target == reverse.source and not forward.target.module_from_path
    assert forward.target.identity == sources.identity('mobile', 'shared')
    print('AC-1 OK: dipendenza task, percorsi e moduli distinti, ciclo diretto e Graphify con estremi invertiti, fonti e deduplica')

    for invalid in (None, [], {}, dict(graphify, repo='hub'), dict(graphify, graph={'repo': 'hub'}),
                    dict(graphify, built_at_commit=state),
                    dict(graphify, built_at_commit=sha[:8]), dict(graphify, commit=state),
                    {k:v for k,v in graphify.items() if k != 'built_at_commit'},
                    dict(graphify, nodes=nodes + nodes), dict(graphify, nodes=nodes * (MAX_ROWS // 4 + 1)),
                    dict(graphify, nodes=[dict(nodes[0], source_file='../escape')] + nodes[1:]),
                    dict(graphify, weight=float('nan')),
                    dict(graphify, nodes=[nodes[0], dict(nodes[1], source_file='shared/\ud800')] + nodes[2:]),
                    dict(graphify, links=[calls, dict(imports, source='absent')]),
                    dict(graphify, links=[dict(calls, target=[])]), dict(graphify, links=[]),
                    dict(graphify, links=[dict(calls, source_file='unknown'), dict(imports, source_file=''),
                                           dict(imports, confidence='INFERRED'), dict(calls, relation='contains')]),
                    dict(graphify, nodes=[nodes[0], dict(nodes[1], source_file=APP)], links=[calls])):
        install(invalid)
        unavailable(collect())
    for invalid in ('{', '[' * 2000, '{"directed":true,"directed":false}'):
        graph.write_text(invalid)
        unavailable(collect())
    install(dict(graphify, links=[calls, dict(imports, confidence='INFERRED')]))
    partial = collect()
    assert technical(partial) == [outward] and partial.limits[0].reason
    install(graphify)
    unavailable(links.collect_links(sources, revisions={'hub': sha}))
    unavailable(collect(deadline=0))
    historical = read_version(hub, state, SID)
    write(hub, f'tasks/{SID}/T-001-03-demo.md',
          f'---\nid: T-001-03\nspec: {SID}\nrepo: hub\n---\n## File toccati\n- `{APP}`\n')
    git(hub, 'add', '--', 'tasks')
    git(hub, 'commit', '-qm', 'dopo il piano')
    after = git(hub, 'rev-parse', 'HEAD')
    board['source']['commit'] = after
    board['tasks'].append(dict(id='T-001-03', spec=SID))
    later = load_sources(hub, board, SID)
    write(hub, links.GRAPH, json.dumps(dict(graphify, built_at_commit=after)))
    both = dict(mobile=sha, hub=after)
    combined = links.collect_links(later, revisions=both)
    assert len(technical(combined)) == 4
    assert {n.identity.repo for n in combined.nodes if n.identity.path == APP} == {'mobile', 'hub'}
    with patch.object(links.src, 'MAX_ROWS', len(nodes) + len(graphify['links'])):
        limited = links.collect_links(later, revisions=both)
        assert technical(limited) == [outward, back] and limited.limits[0].identity.repo == 'hub'
    with patch.object(links, '_read_graph', side_effect=AssertionError('grafo odierno nello storico')):
        for period in ('freeze', 'closure'):
            result = links.collect_links(later, revisions=both, version=historical, period=period)
            assert not technical(result) and len(result.edges) == 3 and result.limits[0].reason
            assert result.limits[0].revision == state
            assert all(e.fact.period == period and e.fact.revision == state for e in result.edges)
    with graph.open('ab') as stream:
        stream.write(b' ' * MAX_DOCUMENT)
    if hasattr(os, 'O_NOFOLLOW') and os.open in os.supports_dir_fd:
        assert collect() == cycle
    with graph.open('ab') as stream:
        stream.truncate(MAX_TOTAL + 1)
    unavailable(collect())
    graph.unlink()
    target = write(parent, 'outside/graph.json', json.dumps(graphify))
    graph.symlink_to(target)
    unavailable(collect())
    graph.unlink()
    graph.parent.rmdir()
    graph.parent.symlink_to(target.parent, target_is_directory=True)
    unavailable(collect())
    # Senza repo sui task, solo la spec esplicita o il mono-repo provato allo SHA
    # consentono di attribuire i percorsi all'hub, anche cambiando checkout.
    def plan(message):
        git(hub, 'add', '--', '.taskflow', 'specs', 'tasks')
        git(hub, 'commit', '-qm', message)
        return read_version(hub, git(hub, 'rev-parse', 'HEAD'), SID)

    for task in later.version.tasks.values():
        path = task['document']
        write(hub, path, ''.join(line for line in (hub / path).read_text().splitlines(True)
                                 if not line.startswith('repo:')))
    explicit = plan('repo hub sul manifest')
    write(hub, f'specs/{SID}-demo.md', f'---\nid: {SID}\nstatus: frozen\n---\n')
    ambiguous = plan('hub senza attribuzione')
    board['source']['commit'] = ambiguous.commit
    unresolved = load_sources(hub, board, SID)
    assert set(unresolved.version.issues) == set(ambiguous.tasks)
    write(hub, '.taskflow', 'BASE_BRANCH=develop\n# REPOS="mobile=../mobile"\n')
    mono = plan('mono-repo')
    today = load_sources(hub, board, SID)
    assert today.version.tasks[A]['repo'] == 'hub'
    write(hub, '.taskflow', 'REPOS=$(touch invoked)\n')
    dynamic = plan('configurazione non letterale')
    (hub / '.taskflow').unlink()
    missing = plan('configurazione assente')
    (hub / '.taskflow').symlink_to('BASE_BRANCH=develop')
    symlink = plan('configurazione non regolare')
    (hub / '.taskflow').unlink()
    write(hub, '.taskflow', 'REPOS="mobile=../mobile"\n')

    for period in ('freeze', 'closure'):
        for version in (ambiguous, today.version, dynamic, missing, symlink):
            result = links.collect_links(today, version=version, period=period)
            assert {n.task for n in result.nodes} == set(version.tasks)
            assert [e.fact.kind for e in result.edges] == ['depends_on']
            assert {f.tasks for f in result.limits} == {(tid,) for tid in version.tasks}
            assert all(f.kind == 'declared_path' and f.quality == 'unavailable' and f.reason
                       and f.revision == version.commit and f.period == period for f in result.limits)
        for version in (mono, explicit):
            result = links.collect_links(unresolved, version=version, period=period)
            paths = [e for e in result.edges if e.fact.kind == 'declared_path']
            assert len(paths) == 3 and all(e.target.identity.repo == 'hub' for e in paths)
            assert all(e.fact.revision == version.commit and e.fact.quality == 'planned' for e in paths)
    assert not (hub / 'invoked').exists()
    assert sources == original and not (parent / 'invoked').exists()
    print('AC-2 OK: piano intatto; attribuzione storica hub/mono-repo; grafi assenti, malformati, obsoleti, ambigui, non datati e storici; limiti, symlink e sola lettura')
PY
