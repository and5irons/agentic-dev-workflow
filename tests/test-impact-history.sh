#!/usr/bin/env bash
# T-048-02: solo repository Git sintetici locali.
set -euo pipefail
cd "$(dirname "$0")/.."
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null GIT_ALLOW_PROTOCOL=file
python3 -B - <<'PY'
from copy import deepcopy
from pathlib import Path
from subprocess import check_output
from tempfile import TemporaryDirectory
from time import monotonic

from tools.impact_history import load_history
from tools.impact_sources import MAX_DOCUMENT, load_sources

SID = 'SPEC-001'
DATE = '2026-12-21T15:16Z'
OLD = 'specs/SPEC-001-prima.md'
NEW = 'specs/SPEC-001-dopo.md'
REQ = 'specs/SPEC-001/requirements.md'
DESIGN = 'specs/SPEC-001/design.md'
TASK = 'tasks/SPEC-001/T-001-01-prima.md'
RENAMED = 'tasks/SPEC-001/T-001-01-dopo.md'
EXTRA = 'tasks/SPEC-001/T-001-02-extra.md'


def git(root, *args):
    return check_output(['git', '-c', 'user.name=test', '-c', 'user.email=test@example.org',
                         '-c', 'core.hooksPath=/dev/null', *args], cwd=root, text=True).strip()


def write(path, text):
    file = hub / path
    file.parent.mkdir(parents=True, exist_ok=True)
    file.write_text(text, encoding='utf-8')


def manifest(status, date=DATE, path=NEW):
    write(path, f'---\nid: {SID}\nstatus: {status}\nfrozen_at: {date}\nspec_engine: sdd\n---\n')


def task(path, file, number='01'):
    write(path, f'---\nid: T-001-{number}\nspec: {SID}\nrepo: mobile\ncovers: R1.AC1\n---\n'
          f'## File toccati\n- `{file}`\n')


def commit(message='aggiornamento'):
    git(hub, 'add', '--', 'specs', 'tasks')
    git(hub, 'commit', '-qm', message)
    return git(hub, 'rev-parse', 'HEAD')


def observed(root, sha, count=2):
    return load_sources(root, {'source': {'ref': 'state', 'commit': sha, 'base_ref': 'main'},
                               'specs': [{'id': SID}],
                               'tasks': [{'id': f'T-001-{n:02}', 'spec': SID}
                                         for n in range(1, count + 1)]}, SID)


def unavailable(data, reason, **kwargs):
    history = load_history(data, **kwargs)
    assert history.freeze is history.done is history.done_at is None
    assert reason in history.issues['freeze'] and history.issues['done'], history.issues


with TemporaryDirectory() as tmp:
    folder = Path(tmp).resolve()
    hub = folder / 'hub'
    git(folder, 'init', '-q', 'hub')
    git(folder, 'init', '-q', 'mobile')
    git(hub, 'checkout', '-qb', 'state')
    manifest('draft', '', OLD)
    write(REQ, 'piano originale')
    write(DESIGN, 'design originale')
    task(TASK, 'src/Old.py')
    draft = commit('spec(SPEC-001): freeze')  # messaggio fuorviante
    (hub / OLD).rename(hub / NEW)
    manifest('frozen')
    freeze = commit()
    (hub / NEW).rename(hub / OLD)
    (hub / TASK).rename(hub / RENAMED)
    task(RENAMED, 'src/New.py')
    task(EXTRA, 'src/Extra.py', '02')
    write(REQ, 'requisiti modificati')
    write(DESIGN, 'design modificato')
    modified = commit('freeze')
    manifest('ready', path=OLD)
    ready = commit('done')
    # Chiusura in un merge come in promote: i due genitori sono ancora ready.
    git(hub, 'checkout', '-qb', 'lane')
    git(hub, 'commit', '-q', '--allow-empty', '-m', 'lavoro')
    git(hub, 'checkout', '-q', 'state')
    git(hub, 'merge', '-q', '--no-commit', '--no-ff', 'lane')
    manifest('done', path=OLD)
    done = commit()
    write(REQ, 'dopo la chiusura')
    task(RENAMED, 'src/After.py')
    tip = commit()
    git(folder, 'clone', '-q', '--depth=1', hub.as_uri(), 'shallow')
    git(hub, 'checkout', '-qb', 'main', draft)
    write('.taskflow', 'STATE_BRANCH=state\nREPOS="mobile=../mobile"\n')
    write(REQ, 'working tree: non usare')
    current = observed(hub, tip)
    before = deepcopy(current)
    history = load_history(current)
    assert current == before and not history.issues
    plan = history.freeze
    assert plan.commit == freeze and plan.spec['frozen_at'] == DATE
    assert plan.spec['document'] == NEW and plan.spec['status'] == 'frozen'
    assert plan.documents[REQ] == 'piano originale' and plan.documents[DESIGN] == 'design originale'
    assert list(plan.tasks) == ['T-001-01']
    original = plan.tasks['T-001-01']
    assert original['document'] == TASK and original['files'] == ['src/Old.py']
    assert original['repo'] == 'mobile' and original['covers'] == ['R1.AC1']
    assert freeze not in str(original) and done not in str(history.done.tasks)
    assert history.done.commit == done != freeze and history.done.spec['status'] == 'done'
    assert history.done_at == git(hub, 'show', '-s', '--format=%cI', done)
    assert history.done.documents[REQ] == 'requisiti modificati'
    assert history.done.tasks['T-001-01']['files'] == ['src/New.py']
    assert history.done.tasks['T-001-02']['files'] == ['src/Extra.py']
    for revision in (modified, ready):
        open_history = load_history(observed(hub, revision))
        assert open_history.freeze == plan and open_history.done is None and open_history.issues['done']
    print('AC-1 OK: piano, SHA, data, percorsi e documenti al freeze; ready e done distinti e stabili')

    unavailable(observed(hub, draft, 1), 'bozza')
    unavailable(observed(folder / 'shallow', tip), 'shallow')
    unavailable(current, 'tempo', deadline=monotonic() - 1)
    assert (hub / REQ).read_text() == 'working tree: non usare'
    commit('solo sul ramo di codice')
    git(hub, 'checkout', '-qb', 'data', modified)
    manifest('frozen', '2026-12-22T15:16Z', OLD)
    unavailable(observed(hub, commit()), 'incoerente')
    git(hub, 'checkout', '-qb', 'secondo', modified)
    manifest('draft', '', OLD)
    commit()
    manifest('frozen', path=OLD)
    unavailable(observed(hub, commit()), 'ambigua')

    git(hub, 'checkout', '-qb', 'duplicato', freeze)
    manifest('frozen', path=OLD)
    commit()
    (hub / OLD).unlink()
    unavailable(observed(hub, commit(), 1), 'ambiguo')

    # Un freeze sul ramo laterale non autorizza a scegliere lo SHA del merge.
    git(hub, 'checkout', '-qb', 'discordante', draft)
    git(hub, 'merge', '-q', '--no-ff', '-m', 'importazione', freeze)
    unavailable(observed(hub, git(hub, 'rev-parse', 'HEAD'), 1), 'discordanti')

    git(hub, 'checkout', '-qb', 'limite', draft)
    manifest('frozen', path=OLD)
    write(REQ, 'x' * (MAX_DOCUMENT + 1))
    big = commit()
    write(REQ, 'non usare come ripiego')
    partial = load_history(observed(hub, commit(), 1)).freeze
    assert partial.commit == big and REQ in partial.issues and REQ not in partial.documents
    print('AC-2 OK: bozza, shallow, timeout, data incoerente, doppio freeze, duplicato e limiti; solo SHA di stato')
PY
