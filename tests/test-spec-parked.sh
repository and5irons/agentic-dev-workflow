#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
for file in tools/task.sh tools/board-view.py; do cmp "$ROOT/$file" "$ROOT/scaffold/common/$file"; done

repo="$TMP/project"
git init -q "$repo"
cd "$repo"
git symbolic-ref HEAD refs/heads/develop
git config user.name Test
git config user.email test@example.invalid
git config commit.gpgsign false
git commit -qm init --allow-empty
bash "$ROOT/install.sh" --local --agentic --ci none . >/dev/null
git add -- .
git commit -qm install

for label in 'Sviluppo futuro' 'Bozza ordinaria' 'Sviluppo corrente'; do
  bash tools/task.sh new-spec "$label" > /dev/null
done
bash tools/task.sh new-task SPEC-000 'Non ancora da fare' >/dev/null
bash tools/task.sh new-task SPEC-001 'In attesa di freeze' >/dev/null
bash tools/task.sh new-task SPEC-002 'Pronto adesso' >/dev/null
git add -- specs tasks
git commit -qm 'Spec e task di prova'
bash tools/task.sh freeze SPEC-002 >/dev/null

set_spec_status() {
  python3 - "$1" "$2" "$3" <<'PY'
from pathlib import Path
import sys
path = Path(sys.argv[1])
text = path.read_text(encoding='utf-8')
for key, value in zip(('status', 'target'), sys.argv[2:]):
    lines = text.splitlines()
    text = '\n'.join(f'{key}: {value}' if line.startswith(key + ':') else line for line in lines) + '\n'
path.write_text(text, encoding='utf-8')
PY
}
parked=(specs/SPEC-000-*.md)
set_spec_status "${parked[0]}" parked futura
git add -- "${parked[0]}"
bash tools/task.sh check --staged
git commit -qm 'Parcheggia la spec non congelata'
parked_base="$(git rev-parse HEAD)"
printf '\nNote alla proposta ancora modificabile.\n' >> "${parked[0]}"
git add -- "${parked[0]}"
bash tools/task.sh check --staged
git commit -qm 'Aggiorna la spec parcheggiata'
bash tools/task.sh check --against "$parked_base"

head_before="$(git rev-parse HEAD)"
if bash tools/task.sh claim T-000-01 > "$TMP/claim" 2>&1; then
  echo 'Il claim di un task parcheggiato doveva fallire.' >&2; exit 1
fi
grep -Fq 'SPEC-000 è parcheggiata (parked)' "$TMP/claim"
[[ "$(git rev-parse HEAD)" == "$head_before" && -z "$(git status --porcelain)" ]]
bash tools/task.sh available --all > "$TMP/available"
grep -q '^T-002-01 ' "$TMP/available"
! grep -q '^T-000-01 ' "$TMP/available"

bash tools/task.sh board > "$TMP/board.txt"
bash tools/task.sh board --json > "$TMP/board.json"
PYTHONDONTWRITEBYTECODE=1 python3 - "$TMP" <<'PY'
import importlib.util
import json
import re
import sys
from pathlib import Path
root = Path(sys.argv[1])
data = json.loads((root / 'board.json').read_text())
sections = data['sections']
assert sections['parcheggiati'] == ['T-000-01'], sections
assert sections['bloccati'] == ['T-001-01'], sections
assert sections['lavorabili'] == ['T-002-01'], sections
assert {s['id']: s['status'] for s in data['specs']}['SPEC-000'] == 'parked'
assert [d['spec'] for d in data['decisions'] if d['kind'] == 'freeze'] == ['SPEC-001']
text = (root / 'board.txt').read_text()
assert 'congelare SPEC-000' not in text and 'congelare SPEC-001' in text
assert re.search(r'^parcheggiati\n +T-000-01 ', text, re.M), text

module = importlib.util.spec_from_file_location('board_view', 'tools/board-view.py')
view = importlib.util.module_from_spec(module)
module.loader.exec_module(view)
html = view.render_project({'folder': 'project', 'data': data})
left, found, details = html.partition('<details class="card"')
assert found and '<details open' not in html
assert 'SPEC-000' not in left and 'T-000-01' not in left
assert 'Sviluppi futuri / Nice to have' in details
assert 'SPEC-000' in details and 'T-000-01' in details
assert 'T-001-01' in left and 'T-002-01' in left
PY

# Non è una scorciatoia per aggirare il freeze di una spec senza task ancora prenotati.
frozen=(specs/SPEC-002-*.md)
set_spec_status "${frozen[0]}" parked corrente
git add -- "${frozen[0]}"
if bash tools/task.sh check --staged > "$TMP/check" 2>&1; then
  echo 'Una spec congelata non può diventare parked.' >&2; exit 1
fi
grep -Fq 'non può tornare parked' "$TMP/check"

printf 'OK: spec parked modificabile, claim rifiutato e postazione separata (testo/JSON/HTML)\n'
