#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cmp "$ROOT/tools/board-view.py" "$ROOT/scaffold/common/tools/board-view.py"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
PYTHONPYCACHEPREFIX="$TMP" python3 -m py_compile "$ROOT/tools/board-view.py"
PYTHONDONTWRITEBYTECODE=1 python3 - "$ROOT/tools/board-view.py" <<'PY'
import importlib.util
import re
import sys

module = importlib.util.spec_from_file_location('board_view', sys.argv[1])
view = importlib.util.module_from_spec(module)
module.loader.exec_module(view)


def spec(number, **kwargs):
    return dict(id=f'SPEC-{number:03}', title=f'Spec {number}', status='frozen', lane='corrente', **kwargs)


def render(specs, decisions, **fields):
    data = {'source': {'kind': 'remote', 'ref': 'origin/workflow/state', 'base_ref': 'origin/develop'},
            'specs': specs, 'decisions': decisions, **fields}
    return view.render_page([{'folder': '/tmp/fixture', 'data': data}], 20)


specs = [spec(1), spec(2, spec_type='standard', base_branch='develop', merge_into='develop'),
         spec(3, spec_type='hotfix', base_branch='release/qa', merge_into='release/qa,develop'),
         spec(4, spec_type='standalone', base_branch='develop', merge_into='none'),
         spec(5, spec_type='custom', base_branch='release/<x>', merge_into=''),
         spec(6, spec_type='custom', merge_into='maintenance'),
         spec(7, spec_type='standard', base_branch='release/qa', merge_into='release/qa')]
backports = [{'kind': 'backport', 'spec': 'SPEC-003', 'task': 'T-003-01', 'target': 'develop'},
             {'kind': 'backport', 'spec': 'SPEC-003', 'target': 'release/<x>'}]
page = render(specs, backports, repos=[{'name': 'app', 'base_branch': 'release/qa'}],
              tasks=[{'id': 'T-007-01', 'spec': 'SPEC-007', 'repo': 'app'}])
rows = re.search(r'<h2>Spec</h2>(.*?)</section>', page, re.S).group(1)
labels = re.findall(r'title="Flusso rami">([^<]+)</span>', rows)
assert labels == ['release/qa → release/qa, develop', 'standalone', 'Base: release/&lt;x&gt;',
                  'Destinazione: maintenance'], labels
assert 'repo app' in rows
assert 'release/<x>' not in page
section = re.search(r'<h2>Decisioni tue</h2>(.*?)</section>', page, re.S).group(1)
assert 'Riallineare SPEC-003 su develop (task.sh backport SPEC-003) · task T-003-01' in section
assert 'Riallineare SPEC-003 su release/&lt;x&gt; (task.sh backport SPEC-003)' in section
assert '"kind"' not in section and '&quot;kind&quot;' not in section
assert view.DECISION_TEXT['backport']({'kind': 'backport'}) == 'Riallineare la consegna'
assert 'Flusso rami' not in render([spec(1)], [])
print('OK: badge del flusso rami e decisioni di backport leggibili')
PY
