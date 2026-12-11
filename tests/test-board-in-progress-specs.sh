#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"

cmp -s "$ROOT/tools/board-view.py" "$ROOT/scaffold/common/tools/board-view.py" || {
  echo "ERRORE: tools/board-view.py e scaffold/common/tools/board-view.py differiscono" >&2
  exit 1
}

python3 -m py_compile "$ROOT/tools/board-view.py"

python3 - "$ROOT" <<'PY'
import importlib.util
import sys
from pathlib import Path

root = Path(sys.argv[1])
spec = importlib.util.spec_from_file_location("board_view", root / "tools" / "board-view.py")
bv = importlib.util.module_from_spec(spec)
spec.loader.exec_module(bv)

entry = {
    "name": "telemedicina-hub",
    "folder": "/tmp/hub",
    "data": {
        "source": {"kind": "local", "ref": "develop", "commit": "abc1234567890"},
        "external_id_url": "https://tickets.example.com/browse/{id}",
        "repos": [
            {"name": "android", "base_branch": "develop", "finish_mode": "merge"},
            {"name": "ios", "base_branch": "develop", "finish_mode": "merge"},
        ],
        "specs": [
            {
                "id": "SPEC-000",
                "title": "Hotfix misurazioni",
                "status": "frozen",
                "lane": "corrente",
                "external_id": "SIP-1492702",
                "tasks_total": 4,
                "tasks_done": 2,
                "spec_type": "hotfix",
                "base_branch": "release",
                "merge_into": "release,develop",
                "by_repo": [
                    {"repo": "android", "total": 2, "done": 2, "in_progress": 0, "in_review": 0, "todo": 0, "backport_pending": 1},
                    {"repo": "ios", "total": 2, "done": 0, "in_progress": 1, "in_review": 0, "todo": 1, "backport_pending": 0},
                ],
                "missing_to_close": [
                    {"kind": "backport", "task": "T-000-01", "repo": "android", "target": "develop", "label": "T-000-01 (android): backport su develop"},
                    {"kind": "task", "task": "T-000-03", "repo": "ios", "status": "in-progress", "label": "T-000-03 (ios): in-progress"},
                    {"kind": "task", "task": "T-000-04", "repo": "ios", "status": "todo", "label": "T-000-04 (ios): todo"},
                ],
            },
            {
                "id": "SPEC-001",
                "title": "Specifica chiusa",
                "status": "done",
                "lane": "corrente",
                "tasks_total": 1,
                "tasks_done": 1,
                "by_repo": [{"repo": "android", "total": 1, "done": 1, "backport_pending": 0}],
                "missing_to_close": [],
            },
        ],
        "tasks": [],
        "sections": {},
        "decisions": [],
        "team": {"confirmed": False, "members": []},
    },
}

html = bv.render_page([entry], 10)
assert "Specifiche in corso" in html, "Manca la sezione Specifiche in corso"
assert "SPEC-000" in html and "Hotfix misurazioni" in html
assert "android: 2/2 done + 1 backport pendente" in html, html
assert "ios: 1 in-progress, 1 todo" in html, html
assert "Cosa manca alla chiusura:" in html
assert "T-000-01 (android): backport su develop" in html
assert "T-000-03 (ios): in-progress" in html
assert "T-000-04 (ios): todo" in html
assert "https://tickets.example.com/browse/SIP-1492702" in html

# Estrai solo il blocco "Specifiche in corso" e verifica che SPEC-001 (done senza backport) non sia lì
section = bv.render_in_progress_specs(entry["data"]["specs"], [], "https://tickets.example.com/browse/{id}")
assert "SPEC-000" in section
assert "SPEC-001" not in section, "SPEC-001 chiusa non deve apparire in Specifiche in corso"

# Verifica anche stato con solo spec done -> stringa vuota
empty = bv.render_in_progress_specs([entry["data"]["specs"][1]], [])
assert empty == "", f"Atteso vuoto, ottenuto: {empty}"

print("OK: test-board-in-progress-specs superato")
PY
