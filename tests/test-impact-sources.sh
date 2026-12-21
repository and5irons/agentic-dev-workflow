#!/usr/bin/env bash
# T-048-01: solo fixture Git temporanee, senza task.sh, dashboard o CLI Walden.
set -euo pipefail
cd "$(dirname "$0")/.."
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null GIT_ALLOW_PROTOCOL=''
python3 -B - <<'PY'
from copy import deepcopy
from dataclasses import replace
from hashlib import sha256
import os
from pathlib import Path
from subprocess import check_output
from tempfile import TemporaryDirectory

from tools.impact_sources import (MAX_DOCUMENT, MAX_TASKS, MAX_TOTAL, SourceError,
                                  load_sources, read_local, read_version, relative_path)

SID = 'SPEC-001'
FILE = 'shared/src/Same.py'
TASK = 'T-001-01'


def reject(fn, *args, **kwargs):
    try:
        fn(*args, **kwargs)
    except SourceError:
        return
    raise AssertionError(f'{fn.__name__}: fonte non rifiutata')


def git(root, *args):
    return check_output(['git', '-c', 'user.name=test', '-c', 'user.email=test@example.org',
                         '-c', 'core.hooksPath=/dev/null', *args], cwd=root, text=True).strip()


def write(root, path, text):
    file = root / path
    file.parent.mkdir(parents=True, exist_ok=True)
    file.write_text(text, encoding='utf-8')
    return file


def fingerprint(folder):
    return {p: sha256(p.read_bytes()).digest() for p in folder.rglob('*') if p.is_file()}


def fixture(folder, engine, names):
    root = folder / 'project'
    root.mkdir(parents=True)
    git(root, 'init', '-q')
    extra = ''
    if engine == 'sdd':
        git(folder, 'init', '-q', 'mobile')
        write(root, '.taskflow', 'BASE_BRANCH=develop\nSTATE_BRANCH=state\n'
              'REPOS="mobile=../mobile remote=git@example.org:org/remote.git"\n'
              'BASE_BRANCH_mobile=main\ntouch NOT_EXECUTED\n')
        extra = 'spec_engine: sdd\nrepo: hub\n'
        write(root, f'specs/{SID}/requirements.md', 'R1.AC1: <b>dato</b>')
        write(root, f'specs/{SID}/design.md', 'design originale')
    elif engine == 'walden':
        extra = 'walden_feature: Demo.v1\nexternal_spec: .walden/specs/Demo.v1/\n'
        write(root, '.walden/specs/Demo.v1/design.md', 'design Walden')
    write(root, f'specs/{SID}-example.md', f'---\nid: {SID}\nstatus: frozen\n{extra}---\n')
    rows = []
    for i, name in enumerate(names, 1):
        tid = f'T-001-{i:02}'
        write(root, f'tasks/{SID}/{tid}-example.md',
              f'---\nid: {tid}\nspec: {SID}\nrepo: {name}\ncovers: R1.AC1, R2.AC1\n---\n'
              f'## File toccati\n- `{FILE}`\n- `assets/`\n## Note\n- `non-un-file`\n')
        rows.append(dict(id=tid, spec=SID, repo=name or None, files=[FILE, 'assets/'],
                         integration={'merged': False}))
    git(root, 'add', '--', 'specs', *(['tasks'] if names else []),
        *(['.taskflow'] if engine == 'sdd' else ['.walden'] if engine == 'walden' else []))
    git(root, 'commit', '-qm', 'stato')
    source = dict(ref='origin/state', commit=git(root, 'rev-parse', 'HEAD'), base_ref='origin/develop')
    return root, dict(source=source, specs=[dict(id=SID, tasks_total=len(rows))], tasks=rows)


with TemporaryDirectory() as temp:
    tmp = Path(temp).resolve()
    for group in ('one', 'two'):
        root, board = fixture(tmp / group, 'sdd', ['hub', 'mobile', 'remote', '', 'unknown'])
        write(root, f'specs/{SID}/design.md', 'non versionato')
        board['tasks'].append(dict(id='T-002-01', spec='SPEC-002'))
        original = deepcopy(board)
        before = fingerprint(root.parent)
        data = load_sources(root, board, SID)
        assert fingerprint(root.parent) == before
        assert data.source == board['source'] and data.repos['hub'].base == 'origin/develop'
        assert data.repos['hub'].root == root and data.repos['mobile'].root == root.parent / 'mobile'
        assert data.repos['mobile'].base == 'main'
        assert data.repos['remote'].root is None and data.repos['remote'].reason
        assert data.version.tasks['T-001-04']['repo'] == 'hub'
        assert data.version.tasks['T-001-05']['repo'] == 'unknown' and 'T-001-05' in data.version.issues
        assert data.version.documents[f'specs/{SID}/design.md'] == 'design originale'
        assert data.version.spec['engine'] == 'sdd' and data.facts[0].value == 5
        assert (data.facts[1].value, data.facts[1].quality) == (2, 'observed')
        files = [f for f in data.facts if f.unit == 'file']
        assert len(files) == 4 and files[0].identity != files[1].identity
        assert files[0].identity == files[3].identity and files[0].tasks != files[3].tasks
        assert files[1].tasks == ('T-001-02',) and files[1].ac == ('R1.AC1', 'R2.AC1')
        assert files[1].source.startswith('tasks/') and files[1].revision == board['source']['commit']
        assert files[1].quality == 'planned' and files[1].identity.path == FILE
        symbol = data.identity('mobile', 'shared', FILE, 'pkg.Same')
        assert symbol != data.identity('hub', 'shared', FILE, 'pkg.Same')
        assert symbol != data.identity('mobile', 'other', FILE, 'pkg.Same')
        assert symbol != data.identity('mobile', 'shared', FILE, 'other.Same')
        reject(data.identity, 'shared')
        if group == 'one':
            first = symbol
        else:
            assert first != symbol and first[1:] == symbol[1:]
        data.source['ref'] = 'changed'
        data.version.tasks[TASK]['integration']['merged'] = True
        assert board == original
        assert load_sources(root, board, SID).identity('mobile', 'shared', FILE, 'pkg.Same') == symbol

    hub, snapshot = fixture(tmp / 'linked', 'sdd', ['hub', 'mobile', 'remote'])
    dependencies = ['T-001-01', 'T-001-02']
    snapshot['tasks'][2]['depends_on'] = dependencies
    for i, value in enumerate(("[R1.AC1, 'R2.AC1']", '\n  - "R1.AC1"\n  - R2.AC1',
                               'R1.AC1 R2.AC1 R1.AC1'), 1):
        path = hub / f'tasks/{SID}/T-001-{i:02}-example.md'
        fields = 'covers: ' + value
        if i == 3:
            fields += '\ndepends_on: T-001-01 T-001-02'
        path.write_text(path.read_text().replace('covers: R1.AC1, R2.AC1', fields))
    git(hub, 'commit', '-qm', 'forme Taskflow', '--', 'tasks')
    snapshot['source']['commit'] = git(hub, 'rev-parse', 'HEAD')
    linked = hub.parent / 'project.worktrees' / 'task'
    git(hub, 'worktree', 'add', '-q', '--detach', str(linked))
    cache = linked.parent / '.repos' / 'remote'
    for repo in (cache, linked.parent / 'mobile', Path(str(linked) + '.worktrees') / '.repos' / 'remote'):
        git(hub, 'init', '-q', str(repo))
    before = fingerprint(hub.parent)
    version = read_version(linked, snapshot['source']['commit'], SID)
    assert version.tasks['T-001-03']['depends_on'] == dependencies
    observed = load_sources(linked, snapshot, SID)
    assert fingerprint(hub.parent) == before
    assert observed.repos['hub'].root == linked
    assert observed.repos['mobile'].root == hub.parent / 'mobile'
    assert observed.repos['remote'].root == cache
    assert observed.version.tasks['T-001-03']['depends_on'] == dependencies
    assert [f.ac for f in observed.facts if f.unit == 'file'] == [('R1.AC1', 'R2.AC1')] * 3

    mono, legacy = fixture(tmp / 'legacy', 'legacy', [''])
    old = load_sources(mono, legacy, SID)
    assert old.version.spec['engine'] == 'legacy' and old.version.tasks[TASK]['repo'] == 'hub'
    assert old.repos['hub'].root == mono and len(old.version.documents) == 2
    wal, wboard = fixture(tmp / 'wal', 'walden', [])
    local = '.walden/specs/Demo.v1/tasks.md'
    write(wal, local, 'solo locale')
    (wal / '.walden/specs/Demo.v1/requirements.md').symlink_to(mono / f'specs/{SID}-example.md')
    stub = write(tmp, 'walden', '#!/bin/sh\ntouch "' + str(tmp / 'invoked') + '"\nexit 1\n')
    stub.chmod(0o755)
    os.environ['PATH'] = str(tmp) + os.pathsep + os.environ['PATH']
    before = fingerprint(tmp)
    w = load_sources(wal, wboard, SID)
    assert w.version.spec['engine'] == 'walden' and w.local_documents == {local: 'solo locale'}
    assert local not in w.version.documents and local in w.version.issues and w.observed_at
    assert w.version.documents['.walden/specs/Demo.v1/design.md'] == 'design Walden'
    assert before == fingerprint(tmp) and not (tmp / 'invoked').exists()
    print('AC-1 OK: progetti e repo omonimi, hub, moduli, simboli, riferimenti, legacy/SDD/Walden, sola lettura')

    zero, partial = w.facts
    assert zero.value == 0 and zero.quality == 'observed' and zero.unit == 'task'
    assert partial.value == 1 and partial.quality == 'partial' and partial.reason and partial.unit == 'document'
    git(wal, 'rm', '-q', '.walden/specs/Demo.v1/design.md')
    git(wal, 'commit', '-qm', 'allegati mancanti')
    wboard['source']['commit'] = git(wal, 'rev-parse', 'HEAD')
    missing = load_sources(wal, wboard, SID).facts[1]
    assert missing.value is None and missing.quality == 'unavailable' and missing.reason
    empty, empty_board = fixture(tmp / 'empty', 'sdd', [])
    parent = write(empty, 'tasks', 'non è una directory')
    git(empty, 'add', '--', 'tasks')
    git(empty, 'commit', '-qm', 'tasks file ordinario')
    file_commit = git(empty, 'rev-parse', 'HEAD')
    parent.unlink()
    parent.symlink_to('specs', target_is_directory=True)
    git(empty, 'commit', '-qm', 'tasks symlink', '--', 'tasks')
    link_commit = git(empty, 'rev-parse', 'HEAD')
    parent.unlink()
    write(empty, 'tasks/SPEC-002/other.md', 'altra spec')
    git(empty, 'add', '--', 'tasks')
    git(empty, 'commit', '-qm', 'solo task di altra spec')
    for revision in (empty_board['source']['commit'], git(empty, 'rev-parse', 'HEAD')):
        empty_board['source']['commit'] = revision
        count = load_sources(empty, empty_board, SID).facts[0]
        assert (count.kind, count.value, count.quality) == ('task_count', 0, 'observed')
    for revision in (file_commit, link_commit):
        empty_board['source']['commit'] = revision
        reject(load_sources, empty, empty_board, SID)

    invalid_board = deepcopy(wboard)
    (wal / 'tasks').mkdir()
    (wal / 'tasks' / SID).symlink_to('../specs', target_is_directory=True)
    git(wal, 'add', '--', f'tasks/{SID}')
    git(wal, 'commit', '-qm', 'symlink invece della directory task')
    invalid_board['source']['commit'] = git(wal, 'rev-parse', 'HEAD')
    reject(load_sources, wal, invalid_board, SID)
    git(wal, 'rm', '-q', f'tasks/{SID}')
    manifest = wal / f'specs/{SID}-example.md'
    manifest.write_text(manifest.read_text().replace('Demo.v1', 'Demo..v1'))
    git(wal, 'add', '--', 'specs')
    git(wal, 'commit', '-qm', 'slug Walden non valido')
    reject(read_version, wal, git(wal, 'rev-parse', 'HEAD'), SID)
    reject(replace, missing, reason='')
    reject(replace, zero, revision='')
    reject(replace, partial, value=0)
    reject(replace, partial, value=None)
    reject(load_sources, wal, dict(wboard, tasks=None), SID)
    reject(load_sources, wal, dict(wboard, specs=[dict(id=SID, tasks_total=1)]), SID)
    reject(load_sources, wal, wboard, 'SPEC-002')
    reject(read_version, wal, 'HEAD', SID)
    reject(read_version, wal, w.version.commit, SID, deadline=0)
    for bad in ('../escape', '/tmp/file', 'a/../b', 'C:\\dir', '.git/config', 'a\x00b', 'a//b'):
        reject(relative_path, bad)
    (mono / 'escape').symlink_to(wal, target_is_directory=True)
    reject(read_local, mono, 'escape/' + local)
    write(mono, 'big', 'x' * (MAX_DOCUMENT + 1))
    reject(read_local, mono, 'big')
    bad_row = dict(legacy['tasks'][0], files=['../outside'])
    reject(load_sources, mono, dict(legacy, tasks=[bad_row]), SID)
    reject(load_sources, mono, dict(legacy, tasks=legacy['tasks'] * (MAX_TASKS + 1)), SID)
    reject(load_sources, mono, dict(legacy, source=dict(legacy['source'], ref='x' * MAX_TOTAL)), SID)
    path = f'tasks/{SID}/{TASK}-example.md'
    for invalid in ((mono / path).read_text().replace(FILE, '../outside'), 'x' * (MAX_DOCUMENT + 1)):
        write(mono, path, invalid)
        git(mono, 'commit', '-qm', 'input non valido', '--', path)
        reject(read_version, mono, git(mono, 'rev-parse', 'HEAD'), SID)
    assert load_sources(mono, legacy, SID).version.tasks[TASK]['files'][0] == FILE
    print('AC-2 OK: zero completo, parziale e n/d motivato; limiti, path, symlink e revisione di stato')
PY
