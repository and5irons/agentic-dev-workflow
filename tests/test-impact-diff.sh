#!/usr/bin/env bash
# T-048-03: checkout sintetici, senza rete né motore Taskflow.
set -euo pipefail
cd "$(dirname "$0")/.."
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null GIT_ALLOW_PROTOCOL=''
python3 -B - <<'PY'
from hashlib import sha256
import os
from shutil import which
from pathlib import Path
from subprocess import check_output
from tempfile import TemporaryDirectory

from tools.impact_sources import load_sources
from tools.impact_diff import read_diff, read_blob

SID = 'SPEC-001'
A, B, C, D, E = (f'T-001-0{i}' for i in range(1, 6))


def git(root, *args):
    return check_output(['git', '-c', 'user.name=test', '-c', 'user.email=test@example.org',
                         '-c', 'core.hooksPath=/dev/null', *args], cwd=root, text=True).strip()


def write(root, path, text):
    file = root / path
    file.parent.mkdir(parents=True, exist_ok=True)
    file.write_text(text, encoding='utf-8')


def commit(root):
    git(root, 'add', '--', *(p.name for p in root.iterdir() if p.name != '.git'))
    git(root, 'commit', '-qm', 'fixture')
    return git(root, 'rev-parse', 'HEAD')


def snapshot(root, rows, branch='develop', policy=''):
    write(root, f'specs/{SID}-demo.md', f'---\nid: {SID}\nstatus: frozen\n{policy}---\n')
    board = []
    for tid, fields in rows.items():
        data = ''.join(f'{key}: {value}\n' for key, value in fields.items())
        write(root, f'tasks/{SID}/{tid}-demo.md', f'---\nid: {tid}\nspec: {SID}\n{data}---\n')
        board.append(dict(id=tid, spec=SID))
    source = dict(ref=branch, base_ref='develop', commit=commit(root), kind='local')
    return load_sources(root, dict(source=source, tasks=board, specs=[dict(id=SID)]), SID)


def delivered(base, tip, **extra):
    return dict(status='done', delivery_base=base, delivered_commit=tip, approved_commit=tip, **extra)


def merge_change(root, branch, value):
    base = git(root, 'rev-parse', 'HEAD')
    git(root, 'checkout', '-q', '--detach')
    write(root, 'shared', value)
    tip = commit(root)
    git(root, 'checkout', '-q', branch)
    git(root, 'merge', '-q', '--no-ff', '-m', 'integration', tip)
    return delivered(base, tip)


def fingerprint(root):
    return {p: sha256(p.read_bytes()).digest() for p in root.rglob('*') if p.is_file()}


with TemporaryDirectory() as tmp:
    folder = Path(tmp).resolve()
    for concurrent in (False, True):
        root = folder / ('gap' if concurrent else 'chain')
        git(folder, 'init', '-q', '-b', 'develop', root.name)
        write(root, 'shared', 'x')
        start = commit(root)
        rows = {A: merge_change(root, 'develop', 'y'), B: merge_change(root, 'develop', 'x')}
        cancelled = read_diff(snapshot(root, rows))
        assert not cancelled.deltas and not cancelled.issues, cancelled
        if concurrent:
            write(root, 'shared', 'foreign')
            commit(root)
        rows[C] = merge_change(root, 'develop', 'z')
        data = snapshot(root, rows)
        chain = read_diff(data)
        assert all(task.integrated for task in chain.tasks.values()), chain
        if concurrent:
            assert not chain.deltas and set(chain.issues) == {A, B, C}, chain
        else:
            assert not chain.issues, chain
            delta, = chain.deltas
            assert (delta.before, delta.after, delta.tasks) == (start, rows[C]['delivered_commit'], (A, B, C))
            assert (read_blob(data, delta, 'old'), read_blob(data, delta, 'new')) == ('x', 'z')
    print('AC-1 OK: tre merge, annullamento intermedio, provenienza e discontinuità concorrente')

    git(folder, 'init', '-q', '-b', 'develop', 'hotfix')
    hotfix = folder / 'hotfix'
    rows = {}
    for tid, name, branch in ((A, 'android', 'release'), (B, 'ios', 'develop-4.0.n')):
        root = folder / name
        git(folder, 'init', '-q', '-b', 'develop', name)
        write(root, 'shared', 'base')
        commit(root)
        git(root, 'checkout', '-qb', branch)
        rows[tid] = dict(merge_change(root, branch, name), repo=name)
        git(root, 'checkout', '-q', 'develop')
    config = ('BASE_BRANCH=develop\nREPOS="android=../android ios=../ios"\n'
              'HOTFIX_MERGE_INTO="global, develop"\nBRANCH_RELEASE_android=other\n'
              'HOTFIX_MERGE_INTO_android="release, develop"\nBRANCH_RELEASE_ios=develop-4.0.n\n')
    write(hotfix, '.taskflow', config)
    data = snapshot(hotfix, rows, policy='spec_type: hotfix\nmerge_into: develop\n')
    diff = read_diff(data)
    assert not diff.issues and len(diff.deltas) == 2, diff
    assert diff.tasks[A].target == 'refs/heads/release'
    assert diff.tasks[B].target == 'refs/heads/develop-4.0.n'
    assert all(d.stage == 'integrated' and read_blob(data, d, 'new') == d.identity.repo for d in diff.deltas)
    # Una politica dinamica non è una prova e non deve essere eseguita o sostituita dalla base.
    write(hotfix, '.taskflow', config + f'HOTFIX_MERGE_INTO_android=$(touch "{folder}/unsafe")\n')
    before = fingerprint(folder)
    unknown = read_diff(data)
    assert set(unknown.issues) == {A} and not unknown.tasks[A].target and unknown.tasks[B].integrated, unknown
    assert fingerprint(folder) == before
    data.version.tasks[A]['merge_into'] = 'release, develop'
    assert not read_diff(data).issues
    # Senza override locali, la politica hotfix globale precede merge_into della spec.
    write(hotfix, '.taskflow', config + 'BRANCH_RELEASE_ios=\nHOTFIX_MERGE_INTO="develop-4.0.n, develop"\n')
    assert not read_diff(data).issues
    data.version.spec.update(spec_type='standard', merge_into='')
    write(hotfix, '.taskflow', config + 'BRANCH_DEV_ios=develop-4.0.n\n')
    assert not read_diff(data).issues
    print('AC-1 OK: hotfix multirepo, precedenza per task e repo, politica non letterale')

    hub = folder / 'hub'
    git(folder, 'init', '-q', '-b', 'develop', 'hub')
    write(hub, 'old name.py', 'class Before: pass\n')
    write(hub, 'removed', 'deleted')
    write(hub, 'shared', 'original')
    base = commit(hub)
    git(hub, 'checkout', '-qb', 'task-a')
    git(hub, 'mv', 'old name.py', 'new name.py')
    git(hub, 'rm', '-q', 'removed')
    write(hub, 'new', 'added')
    write(hub, 'shared', 'round one')
    commit(hub)
    write(hub, 'shared', 'approved')
    tip = commit(hub)
    git(hub, 'checkout', '-q', 'develop')
    write(hub, 'concurrent', 'foreign')
    commit(hub)
    git(hub, 'merge', '-q', '--no-ff', '--no-commit', tip)
    write(hub, 'finish', 'state only')
    merge = commit(hub)
    git(hub, 'branch', '-D', 'task-a')
    data = snapshot(hub, {A: delivered(base, tip), B: dict(status='todo')})
    write(hub, 'shared', 'not part of snapshot')
    commit(hub)
    write(hub, 'new', 'dirty')
    before = fingerprint(folder)
    diff = read_diff(data)
    assert not diff.issues and len(diff.deltas) == 4, diff
    proof = diff.tasks[A]
    assert (proof.base, proof.delivered, proof.approved, proof.integrated) == (base, tip, tip, merge)
    assert proof.revision == data.version.commit and not diff.tasks[B].integrated
    changes = {d.status: d for d in diff.deltas}
    assert changes['R'].old.path == 'old name.py' and changes['R'].new.path == 'new name.py'
    assert changes['D'].old.path == 'removed' and changes['D'].new is None
    assert changes['A'].new.path == 'new' and changes['A'].old is None
    for delta in diff.deltas:
        assert delta.tasks == (A,) and delta.stage == 'integrated' and delta.source == 'git diff-tree'
        assert (delta.before, delta.after) == (base, tip) and delta.identity.repo == 'hub'
    assert read_blob(data, changes['D'], 'old') == 'deleted' and read_blob(data, changes['D'], 'new') is None
    assert read_blob(data, changes['A'], 'new') == 'added'
    assert read_blob(data, changes['M'], 'old') == 'original'
    assert read_blob(data, changes['M'], 'new') == 'approved'
    assert fingerprint(folder) == before
    # Senza delivery_base la coppia dei genitori dimostra ancora l'intervallo.
    data.version.tasks[A].pop('delivery_base')
    data.version.tasks[B].update(delivered(base, tip))
    duplicate = read_diff(data)
    assert not duplicate.issues and len(duplicate.deltas) == 4
    assert all(d.tasks == (A, B) for d in duplicate.deltas)
    # Due task consecutivi sullo stesso file: solo gli estremi, entrambi gli ID.
    git(hub, 'checkout', '-qb', 'task-b', data.version.commit)
    write(hub, 'new', 'added')
    write(hub, 'shared', 'last')
    second = commit(hub)
    git(hub, 'checkout', '-q', 'develop')
    git(hub, 'checkout', '-qb', 'clean', data.version.commit)
    git(hub, 'merge', '-q', '--no-ff', '-m', 'second', second)
    rows = {A: delivered(base, tip, merge_into='clean'),
            B: delivered(data.version.commit, second, merge_into='clean')}
    clean = snapshot(hub, rows, 'clean')
    net = read_diff(clean)
    assert not net.issues and len(net.deltas) == 4, net
    shared, = (d for d in net.deltas if d.identity.path == 'shared')
    assert (shared.before, shared.after, shared.tasks) == (base, second, (A, B))
    assert read_blob(clean, shared, 'new') == 'last'
    git(hub, 'checkout', '-q', 'develop')
    # Una modifica concorrente sullo stesso path rende invece il netto incerto.
    later = git(hub, 'rev-parse', 'HEAD')
    write(hub, 'shared', 'after foreign')
    third = commit(hub)
    gap = read_diff(snapshot(hub, {A: delivered(base, tip), B: delivered(later, third)}))
    assert A in gap.issues and B in gap.issues and not any(d.identity.path == 'shared' for d in gap.deltas)
    # La sola parentela non basta quando l'integrazione scarta il risultato.
    git(hub, 'checkout', '-qb', 'discard', data.version.commit)
    git(hub, 'merge', '-q', '-s', 'ours', '--no-ff', '-m', 'discard', second)
    rows = {A: dict(status='todo'), B: delivered(data.version.commit, second, merge_into='discard')}
    discarded = read_diff(snapshot(hub, rows, 'discard'))
    assert B in discarded.issues and not discarded.deltas and not discarded.tasks[B].integrated
    git(hub, 'checkout', '-q', 'develop')
    print('AC-1 OK: merge concorrente, ramo eliminato, A/M/D/R, estremi, fonte, netto e lacune')

    mobile = folder / 'mobile'
    git(folder, 'init', '-q', '-b', 'main', 'mobile')
    write(mobile, 'base', 'base')
    start = commit(mobile)
    git(mobile, 'checkout', '-qb', 'work')
    write(mobile, 'new', 'mobile')
    work = commit(mobile)
    git(mobile, 'checkout', '-qb', 'pr', start)
    git(mobile, 'merge', '-q', '--no-ff', '-m', 'stage', work)
    staged = git(mobile, 'rev-parse', 'HEAD')
    git(mobile, 'checkout', '-q', 'main')
    write(mobile, 'concurrent', 'foreign')
    commit(mobile)
    git(mobile, 'merge', '-q', '--no-ff', '-m', 'merge PR', staged)
    merged = git(mobile, 'rev-parse', 'HEAD')
    git(mobile, 'checkout', '-qb', 'other')
    write(mobile, 'unmerged', 'pending')
    pending = commit(mobile)
    git(hub, 'checkout', '-qb', 'state')
    write(hub, '.taskflow', 'BASE_BRANCH=develop\nSTATE_BRANCH=state\n'
          'REPOS="mobile=../mobile remote=git@example.org:demo/remote.git"\nBASE_BRANCH_mobile=main\n')
    rows = {A: delivered(start, work, repo='mobile', integration_commit=staged),
            B: delivered(base, tip, repo='remote'), C: delivered(base, 'f' * 40, repo='hub'),
            D: dict(status='approved', approved_commit=tip, repo='hub'),
            E: dict(status='approved', delivery_base=merged, delivered_commit=pending,
                    approved_commit=pending, repo='mobile')}
    hub_data = snapshot(hub, rows, 'state')
    # Controllare anche i tentativi di rete falliti, non solo l'assenza di scritture.
    os.environ['REAL_GIT'] = which('git')
    os.environ['UNSAFE_GIT'] = str(folder / 'unsafe')
    write(folder, 'git', """#!/bin/sh
case " $* " in *' fetch '*|*' clone '*|*' pull '*) touch "$UNSAFE_GIT";; esac
[ "$GIT_NO_LAZY_FETCH" = 1 ] && [ "$GIT_ALLOW_PROTOCOL" = '' ] || touch "$UNSAFE_GIT"
exec "$REAL_GIT" "$@"
""")
    (folder / 'git').chmod(0o755)
    os.environ['PATH'] = str(folder) + os.pathsep + os.environ['PATH']
    before = fingerprint(folder)
    diff = read_diff(hub_data)
    assert set(diff.issues) == {B, C, D} and all(diff.issues.values()), diff
    assert diff.tasks[A].integrated == merged and diff.tasks[A].revision == merged
    assert not diff.tasks[D].integrated and not diff.tasks[E].integrated
    assert {(d.identity.repo, d.identity.path, d.stage) for d in diff.deltas} == {
        ('mobile', 'new', 'integrated'), ('mobile', 'unmerged', 'approved')}
    assert fingerprint(folder) == before and not (folder / 'hub.worktrees').exists()
    assert set(read_diff(hub_data, deadline=0).issues) == set(rows)
    hub_data.version.tasks[E].update(status='in-review', approved_commit='')
    delivery = read_diff(hub_data)
    assert not delivery.tasks[E].integrated and any(d.stage == 'delivered' for d in delivery.deltas)
    # Flag PR e stato done non dimostrano il merge sul target; né lo SHA dell'hub nel fratello.
    hub_data.version.tasks[E].update(status='done', integration={'commit': pending, 'merged': True})
    hub_data.version.tasks[A]['delivery_base'] = base
    incomplete = read_diff(hub_data)
    assert set(incomplete.issues) == set(rows) and not any(t.integrated for t in incomplete.tasks.values())
    print('AC-2 OK: fratello e SHA mancanti, stato separato, PR, approvazione distinta, timeout e sola lettura')
PY
