#!/usr/bin/env bash
# T-048-25: l'Explorer sui dati della dashboard reale (task.sh board, read_board e add_branches), senza sostituzioni.
set -euo pipefail
cd "$(dirname "$0")/.."
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null GIT_ALLOW_PROTOCOL=file TASKFLOW_NO_UPDATE_CHECK=1
unset TASKFLOW_ME
python3 -B - <<'PY'
import importlib.util
import subprocess
from pathlib import Path
from tempfile import TemporaryDirectory

from tools.impact_diff import read_diff
from tools.impact_sources import load_sources

loader = importlib.util.spec_from_file_location('board_view', 'tools/board-view.py')
bv = importlib.util.module_from_spec(loader)
loader.loader.exec_module(bv)
SID, TASKS = 'SPEC-000', ('T-000-01', 'T-000-02', 'T-000-03')


def git(root, *args):
    return subprocess.run(['git', '-c', 'core.hooksPath=/dev/null', *args], cwd=root, check=True,
                          capture_output=True, text=True).stdout.strip()


def commit(root):
    git(root, 'add', '-A')
    git(root, 'commit', '-qm', 'fixture')
    return git(root, 'rev-parse', 'HEAD')


with TemporaryDirectory() as tmp:
    root = Path(tmp).resolve() / 'progetto'
    root.mkdir()
    git(root, 'init', '-q', '-b', 'develop')
    git(root, 'config', 'user.name', 'test')
    git(root, 'config', 'user.email', 'test@example.org')
    subprocess.run(['bash', 'install.sh', '--local', '--ci', 'none', '--spec-engine', 'legacy', str(root)],
                   check=True, capture_output=True)
    base = commit(root)
    git(root, 'checkout', '-q', '--detach')
    (root / 'app.py').write_text('class Ordini:\n    pass\n', encoding='utf-8')
    tip = commit(root)
    git(root, 'checkout', '-q', 'develop')
    git(root, 'merge', '-q', '--no-ff', '-m', 'integra', tip)
    (root / 'tasks' / SID).mkdir(parents=True)
    (root / 'specs' / f'{SID}-demo.md').write_text(
        f'---\nid: {SID}\ntitle: Demo\nstatus: frozen\n---\n# Demo\n', encoding='utf-8')
    # Nessun merge_into, merge_into esplicito e merge_into non valido nel front matter.
    for tid, extra in zip(TASKS, ('', 'merge_into: develop\n', 'merge_into: ../fuori\n')):
        (root / 'tasks' / SID / f'{tid}-demo.md').write_text(
            f'---\nid: {tid}\nspec: {SID}\ntitle: Demo\nstatus: done\ndelivery_base: {base}\n'
            f'delivered_commit: {tip}\napproved_commit: {tip}\n{extra}---\n'
            '## File toccati\n- `app.py`\n', encoding='utf-8')
    commit(root)

    entry = bv.read_board(str(root))
    assert 'data' in entry, entry
    rows = {row['id']: row for row in entry['data']['tasks']}
    assert rows[TASKS[0]]['merge_into'] == ['develop'], 'la dashboard non risolve più i rami: rivedere il test'
    sources = load_sources(root, entry['data'], SID)
    result = read_diff(sources)
    changed = {tid: [d.identity.path for d in result.deltas if tid in d.tasks] for tid in TASKS}
    issues = result.issues
    for tid in TASKS[:2]:
        assert changed[tid] and tid not in issues, (tid, issues)
    assert not changed[TASKS[2]] and 'destinazione' in str(issues), issues
    assert rows[TASKS[0]]['merge_into'] == ['develop'], 'i dati della dashboard non vanno modificati'
print('AC-1/2 OK: dashboard reale, destinazione dal solo front matter, valore non valido rifiutato')
PY
