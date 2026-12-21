#!/usr/bin/env bash
# T-048-08: solo oggetti Git e board sintetiche, nessuna rete né Taskflow.
set -euo pipefail
cd "$(dirname "$0")/.."
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null GIT_ALLOW_PROTOCOL=''
python3 -B - <<'PY'
from copy import deepcopy
from hashlib import sha256
from pathlib import Path
from subprocess import check_output
from tempfile import TemporaryDirectory
from time import monotonic
from unittest.mock import patch

from tools import impact_sources as src
from tools.impact_snapshot import build_snapshot

SID, A, B, C = 'SPEC-001', 'T-001-01', 'T-001-02', 'T-001-03'
APP, CONFIG, LEFT = 'app/Main.py', 'app/demo.JSON', 'app/Absent.py'


def git(*args):
    return check_output(['git', '-c', 'user.name=test', '-c', 'user.email=test@example.org',
                         '-c', 'core.hooksPath=/dev/null', *args], cwd=root, text=True).strip()


def write(path, value):
    file = root / path
    file.parent.mkdir(parents=True, exist_ok=True)
    file.write_text(value, encoding='utf-8')


def commit():
    git('add', '--', *(p.name for p in root.iterdir() if p.name != '.git'))
    git('commit', '-qm', 'fixture')
    return git('rev-parse', 'HEAD')


def manifest(status, goal='Obiettivo originale'):
    date = '' if status == 'draft' else '2026-12-21T15:16Z'
    write(f'specs/{SID}.md', f'---\nid: {SID}\nstatus: {status}\nfrozen_at: {date}\n'
          f'---\n## Obiettivo\n{goal}\n')


def task(tid, files, status='todo', **fields):
    extra = ''.join(f'{key}: {value}\n' for key, value in fields.items())
    write(f'tasks/{SID}/{tid}.md', f'---\nid: {tid}\nspec: {SID}\nstatus: {status}\n{extra}'
          '---\n## File toccati\n' + ''.join(f'- `{file}`\n' for file in files))


def fixture(folder, name, config='BASE_BRANCH=develop\nAGENTIC=0\n'):
    global root
    root = Path(folder).resolve() / name
    root.mkdir()
    git('init', '-q', '-b', 'develop')
    write('.taskflow', config)
    manifest('draft')
    commit()


def fingerprint():
    return {p: sha256(p.read_bytes()).digest() for p in root.rglob('*') if p.is_file()}


def snapshot(*tasks, ref='develop'):
    board = dict(source=dict(ref=ref, base_ref='develop', commit=git('rev-parse', 'HEAD')),
                 specs=[dict(id=SID)], tasks=[dict(id=t, spec=SID) for t in tasks])
    original, before = deepcopy(board), fingerprint()
    deadline = monotonic() + 12
    with patch.object(src, '_git', wraps=src._git) as calls:
        result = build_snapshot(root, board, SID, deadline=deadline)
        assert calls.call_count and all(call[0][1] == deadline for call in calls.call_args_list)
    assert board == original and before == fingerprint()
    return result


def total(model, kind, stage='integrated', repo='hub'):
    item, = [t for t in model.comparison.totals if t.observed.kind == kind
             and t.observed.identity.repo == repo and t.stage == stage]
    return item


def rows(model, kind):
    return [r for r in model.comparison.rows if (r.observed or r.planned).kind == kind]


with TemporaryDirectory() as folder:
    fixture(folder, 'mono')
    manifest('frozen')
    task(A, [APP, APP, LEFT])
    task(B, [APP], depends_on=A)
    freeze = commit()
    write(APP, 'class Demo: pass\n')
    first = commit()
    write(APP, 'class Demo: value = 1\nclass Second: pass\n')
    write(CONFIG, '{"key":"non mostrare"}')
    write('new.py', 'class Demo: pass\n')
    second = commit()
    task(A, [APP], 'done', delivered_commit=first, delivery_base=freeze)
    task(B, [APP, CONFIG], 'done', delivered_commit=second, delivery_base=first)
    task(C, ['post.py'])
    manifest('ready')
    ready = commit()
    model = snapshot(A, B, C)
    assert model.freeze.version.commit == freeze and model.closing is None
    assert model.comparison.partial and model.comparison.revision == ready and model.comparison.limits
    assert any(s.proof.tasks == (C,) for s in model.comparison.residuals)
    assert C not in model.freeze.version.tasks and model.freeze.symbols is None
    assert any(e.fact.kind == 'depends_on' for e in model.freeze.links.edges)
    assert any(s.proof.kind == 'configuration' for s in model.summary.ready)
    assert len(rows(model, 'file')) == 4
    files = {(r.observed or r.planned).identity.path: r for r in rows(model, 'file')}
    assert files[APP].status == 'matched' and files[APP].observed.tasks == files[APP].planned.tasks == (A, B)
    assert files[LEFT].status == 'not_observed' and files[LEFT].observed is None
    assert files[CONFIG].status == files['new.py'].status == 'added'
    f, c, k = (total(model, kind) for kind in ('file', 'configuration', 'class'))
    assert (f.planned.value, f.observed.value, f.delta) == (2, 3, 1)
    assert (c.planned.value, c.observed.value, c.delta) == (0, 1, 1)
    assert k.observed.value == 3 and k.planned.value is k.delta is None
    assert all(r.status == 'not_comparable' and r.reason for r in rows(model, 'class'))
    print('AC-2: netto sovrapposto, task conservati, aggiunto, non riscontrato, file/config/classi')

    write('post.py', 'pass\n')
    tip = commit()
    task(C, ['post.py'], 'done', delivered_commit=tip, delivery_base=ready)
    manifest('done')
    done = commit()
    closed = snapshot(A, B, C)
    assert closed.closing.version.commit == done == closed.comparison.revision
    assert closed.comparison.period == 'done' and not closed.comparison.partial
    assert not closed.comparison.residuals and total(closed, 'file').delta == 2
    assert all(p.revision == done for p in closed.closing.symbols.diff.tasks.values())
    assert all(f.period == 'done' and f.revision == done for f in closed.closing.evidence.facts)
    # Cambiano codice, task, documenti, config locale e grafo dopo la chiusura.
    write(APP, 'class Other: pass\n')
    task(A, ['other.py'])
    manifest('done', 'Altro obiettivo')
    write('.taskflow', 'REPOS="other=../other"\nREQUIRE_HUMAN_TEST=1\n')
    commit()
    write('graphify-out/graph.json', 'non valido')
    later = snapshot(A, B, C)
    assert later.summary.change != closed.summary.change and later.current.summary.missing
    assert later.freeze == closed.freeze and later.closing == closed.closing
    assert later.comparison == closed.comparison
    print('AC-1: ready parziale e residui, poi consuntivo ed evidenze immutati allo SHA di fine')

    fixture(folder, 'stages')
    task(A, ['app/'])
    task(B, [APP])
    manifest('frozen')
    base = commit()
    git('checkout', '-qb', 'work')
    write(APP, 'class Demo: pass\n')
    tip = commit()
    git('checkout', '-q', 'develop')
    task(A, [APP], 'approved', approved_commit=tip, delivery_base=base, delivered_commit=tip)
    task(B, [APP], 'in-review', delivery_base=base, delivered_commit=tip)
    destination = commit()
    stages = snapshot(A, B)
    assert {r.stage for r in rows(stages, 'file')} == {'approved', 'delivered'}
    integrated = total(stages, 'file')
    assert integrated.observed.value == 0
    # Nessuna consegna raggiunge la destinazione: la punta osservata resta
    # quella dello stato, distinta dallo SHA di consegna dei due stadi.
    assert integrated.observed.source == 'git diff-tree' and integrated.observed.revision == destination
    assert destination != tip
    for stage in ('delivered', 'approved'):
        t = total(stages, 'file', stage)
        assert t.observed.value == 1 and t.planned.quality == 'partial' and t.delta is None
        # La fonte del totale intermedio è lo SHA della consegna, non la punta di develop.
        assert t.observed.source == 'git diff-tree' and t.observed.revision == tip
    assert rows(stages, 'directory')[0].status == 'not_comparable'
    task(C, ['lost.py'], 'done', delivered_commit='a' * 40)
    commit()
    partial = snapshot(A, B, C)
    assert total(partial, 'file').observed.value is None
    approved = total(partial, 'file', 'approved')
    assert approved.observed.quality == 'partial' and approved.observed.revision == tip
    assert all(t.delta is None and t.reason for t in partial.comparison.totals)
    print('AC-2: stadi distinti, directory, copertura parziale e n/d non diventano zero o scarto')

    fixture(folder, 'gap')
    task(A, [APP])
    task(B, [LEFT])
    manifest('frozen')
    base = commit()
    write(APP, 'class Demo: pass\n')
    tip = commit()
    task(A, [APP], 'done', delivered_commit=tip, delivery_base=base)
    (root / f'tasks/{SID}/{B}.md').unlink()
    manifest('done')
    commit()
    gap = snapshot(A)
    assert gap.closing and gap.comparison.partial
    assert total(gap, 'file').planned.value == 2 and total(gap, 'file').delta is None
    assert total(gap, 'file').observed.quality == 'partial' and total(gap, 'file').observed.value == 1
    assert {r.status for r in rows(gap, 'file')} == {'matched', 'not_comparable'}
    print('AC-2: piano completo, task sparito prima di done, nessuno scarto dal subtotale')

    fixture(folder, 'split', 'BASE_BRANCH=develop\nSTATE_BRANCH=state\nREPOS="mobile=../mobile"\n')
    git('checkout', '-qb', 'state')
    task(A, [APP], repo='hub')
    task(B, [APP], repo='mobile')
    manifest('frozen')
    base = commit()
    write(APP, 'class Demo: pass\n')
    tip = commit()
    for tid, repo in ((A, 'hub'), (B, 'mobile')):
        task(tid, [APP], 'done', repo=repo, delivered_commit=tip, delivery_base=base)
    manifest('done')
    commit()
    split = snapshot(A, B, ref='state')
    assert len(rows(split, 'file')) == 2 and split.comparison.partial
    assert not split.closing.symbols.diff.deltas and set(split.closing.symbols.diff.issues) == {A, B}
    for repo in ('hub', 'mobile'):
        t = total(split, 'file', repo=repo)
        assert t.planned.value == 1 and t.delta is t.observed.value is None
        assert t.observed.source != 'git diff-tree' and t.observed.revision == split.comparison.revision
        assert t.observed.tasks == ((A,) if repo == 'hub' else (B,))
    git('branch', '-f', 'develop', tip)
    after = snapshot(A, B, ref='state')
    assert after.current.symbols.diff.deltas and after.closing == split.closing
    assert after.comparison == split.comparison
    print('AC-1/2: stato separato e fratello assente, nessuna attribuzione da base mobile o SHA hub')

    for name, config in [('repeated', 'REPOS="mobile=../mobile"\nREPOS=""\n'),
                         ('crlf', 'BASE_BRANCH=develop\r\nREPOS=""\r\n')]:
        fixture(folder, name, config)
        task(A, [CONFIG])
        manifest('frozen')
        base = commit()
        write(CONFIG, '{}\n')
        tip = commit()
        task(A, [CONFIG], 'done', delivered_commit=tip, delivery_base=base)
        commit()
        uncertain = snapshot(A)
        limit, = [f for f in uncertain.freeze.links.limits if f.kind == 'declared_path']
        for kind in ('file', 'configuration'):
            row, = rows(uncertain, kind)
            assert row.status == 'not_comparable' and limit.reason in row.reason and row.observed
            t = total(uncertain, kind)
            assert t.planned.quality == 'unavailable' and t.planned.value is t.delta is None
        assert not uncertain.freeze.version.tasks[A]['repo']
    print('AC-2: REPOS ripetuto e CRLF, attribuzione storica incerta non equivale a piano vuoto')

    fixture(folder, 'mobile')
    mobile_base = git('rev-parse', 'HEAD')
    write(APP, 'class Mobile: pass\n')
    mobile_tip = commit()
    write('extra.txt', 'estraneo')
    mobile_revision = commit()
    fixture(folder, 'hub', 'BASE_BRANCH=develop\nSTATE_BRANCH=state\nREPOS="mobile=../mobile"\n')
    hub_base = git('rev-parse', 'HEAD')
    write(APP, 'class Hub: pass\n')
    hub_revision = commit()
    git('checkout', '-qb', 'state', hub_base)
    task(A, [APP], repo='hub')
    task(B, [APP], repo='mobile')
    manifest('frozen')
    frozen = commit()
    task(A, [APP], 'done', repo='hub', delivered_commit=hub_revision, delivery_base=hub_base)
    task(B, [APP], 'done', repo='mobile', delivered_commit=mobile_tip, delivery_base=mobile_base)
    state = commit()
    multi = snapshot(A, B, ref='state')
    assert multi.comparison.revision == state and len({state, hub_revision, mobile_revision, mobile_tip}) == 4
    for repo, revision in [('hub', hub_revision), ('mobile', mobile_revision)]:
        for kind in ('file', 'configuration', 'class'):
            t = total(multi, kind, repo=repo)
            assert t.observed.source == 'git diff-tree' and t.observed.revision == revision
            assert t.planned.revision == frozen
        assert total(multi, 'file', repo=repo).delta == 0
    print('AC-2: totali osservati alle revisioni del codice di hub e fratello, distinte dallo stato')

    fixture(folder, 'rename')
    old, new = 'app/old.json', 'app/new.txt'
    task(A, [old])
    write(old, '{}\n')
    manifest('frozen')
    base = commit()
    git('mv', old, new)
    tip = commit()
    task(A, [new], 'done', delivered_commit=tip, delivery_base=base)
    commit()
    renamed = snapshot(A)
    file, = rows(renamed, 'file')
    config, = rows(renamed, 'configuration')
    assert file.observed.identity.path == new and file.observed.value == 'R'
    assert config.observed.identity.path == old and config.observed.value == 'deleted'
    assert [s.proof.identity.path for s in renamed.summary.ready if s.proof.kind == 'configuration'] == [old]
    assert [s.proof.identity.path for s in renamed.summary.ready if s.proof.kind == 'file'] == [new]
    print('AC-2: rinomina JSON in TXT, la configurazione resta sul percorso storico anche in sintesi')

    fixture(folder, 'unknown')
    base = git('rev-parse', 'HEAD')
    write(APP, 'class Demo: pass\n')
    tip = commit()
    task(A, [APP], 'done', delivery_base=base, delivered_commit=tip)
    manifest('done')  # transizione diretta dalla bozza, senza freeze
    commit()
    unknown = snapshot(A)
    assert unknown.freeze is unknown.closing is None and unknown.comparison.partial
    assert rows(unknown, 'file')[0].status == 'not_comparable'
    assert total(unknown, 'file').planned is total(unknown, 'file').delta is None
    print('AC-1/2: done senza storia valida non è un consuntivo, piano ignoto non è piano vuoto')
PY
