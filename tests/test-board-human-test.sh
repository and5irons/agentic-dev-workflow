#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

cmp -s "$ROOT/tools/board-view.py" "$ROOT/scaffold/common/tools/board-view.py" || {
  echo "ERRORE: tools/board-view.py e scaffold/common/tools/board-view.py differiscono" >&2
  exit 1
}

python3 -m py_compile "$ROOT/tools/board-view.py"

# Crea un repo git con REQUIRE_HUMAN_TEST=1 e un task approvato in attesa di confirm-test
REPO="$TMP/proj"
git init -q "$REPO"
git -C "$REPO" symbolic-ref HEAD refs/heads/develop
git -C "$REPO" config user.name "test@mac"
git -C "$REPO" config user.email "test@example.invalid"
git -C "$REPO" config commit.gpgsign false
mkdir -p "$REPO/tools" "$REPO/specs" "$REPO/tasks/SPEC-000"
cp "$ROOT/tools/task.sh" "$REPO/tools/task.sh"
cat > "$REPO/.taskflow" <<'EOF'
BASE_BRANCH=develop
REMOTE=origin
BRANCH_PREFIX=task/
PUSH=0
BRANCHES=1
AGENTIC=1
REQUIRE_HUMAN_TEST=1
EOF
cat > "$REPO/specs/SPEC-000-demo.md" <<'EOF'
---
id: SPEC-000
title: Demo
status: frozen
author: test@mac
created_at: 2026-12-11T00:00Z
frozen_at: 2026-12-11T00:00Z
amends:
target: corrente
lane_branch:
---
# SPEC-000 — Demo
EOF
SHA="1111111111111111111111111111111111111111"
cat > "$REPO/tasks/SPEC-000/T-000-01-ui.md" <<EOF
---
id: T-000-01
spec: SPEC-000
title: Fix font grande
status: in-review
owner: dev/worker@mac
claimed_at: 2026-12-11T00:00Z
branch: task/T-000-01-ui
delivered_commit: $SHA
approved_commit: $SHA
review_round: 1
criteria_format: ids
depends_on:
level: base
requires:
external_spec:
external_id:
created_at: 2026-12-11T00:00Z
---
# T-000-01 — Fix font grande
## Criteri di accettazione
- [ ] AC-1: ok
## Log
EOF
git -C "$REPO" add -A && git -C "$REPO" commit -qm init

python3 - "$ROOT" "$REPO" "$SHA" <<'PY'
import http.client
import importlib.util
import re
import sys
import threading
import time
import urllib.parse
from http.server import HTTPServer
from pathlib import Path

root, repo, sha = Path(sys.argv[1]), Path(sys.argv[2]), sys.argv[3]
spec = importlib.util.spec_from_file_location("board_view", root / "tools" / "board-view.py")
bv = importlib.util.module_from_spec(spec)
spec.loader.exec_module(bv)

cache = bv.Cache([str(repo)], 60)
handler = bv.make_handler(cache, 60, allow_freeze=True)
srv = HTTPServer(("127.0.0.1", 0), handler)
port = srv.server_address[1]
threading.Thread(target=srv.serve_forever, daemon=True).start()

def req(method, path, body=None, headers=None):
    c = http.client.HTTPConnection("127.0.0.1", port, timeout=10)
    c.request(method, path, body=body, headers=headers or {"Host": f"127.0.0.1:{port}"})
    r = c.getresponse()
    data = r.read().decode("utf-8", "replace")
    c.close()
    return r.status, data

try:
    st, html = req("GET", "/")
    assert st == 200
    assert "Conferma test manuale T-000-01" in html, html
    assert sha[:10] in html
    assert "Conferma test manuale</button>" in html
    m = re.search(r'action="/action/confirm-test"><input type="hidden" name="csrf" value="([^"]+)">', html)
    assert m, "Manca form CSRF /action/confirm-test"
    csrf = m.group(1)

    # POST senza CSRF -> 403
    bad = urllib.parse.urlencode({"csrf": "wrong", "repo": "0", "task_id": "T-000-01"}).encode("ascii")
    st, _ = req("POST", "/action/confirm-test", body=bad, headers={
        "Host": f"127.0.0.1:{port}", "Origin": f"http://127.0.0.1:{port}",
        "Referer": f"http://127.0.0.1:{port}/",
        "Content-Type": "application/x-www-form-urlencoded", "Content-Length": str(len(bad)),
    })
    assert st == 403

    # POST valido -> 303 e aggiorna task file
    ok_form = urllib.parse.urlencode({"csrf": csrf, "repo": "0", "task_id": "T-000-01"}).encode("ascii")
    st, _ = req("POST", "/action/confirm-test", body=ok_form, headers={
        "Host": f"127.0.0.1:{port}", "Origin": f"http://127.0.0.1:{port}",
        "Referer": f"http://127.0.0.1:{port}/",
        "Content-Type": "application/x-www-form-urlencoded", "Content-Length": str(len(ok_form)),
    })
    assert st == 303

    tfile = repo / "tasks" / "SPEC-000" / "T-000-01-ui.md"
    deadline = time.time() + 10
    while time.time() < deadline:
        if f"manual_test_commit: {sha}" in tfile.read_text(encoding="utf-8"):
            break
        time.sleep(0.1)
    assert f"manual_test_commit: {sha}" in tfile.read_text(encoding="utf-8")

    # Dopo conferma, la decisione sparisce dalla dashboard
    cache.value = None
    st, html2 = req("GET", "/")
    assert st == 200
    assert "Conferma test manuale</button>" not in html2
finally:
    srv.shutdown()

print("OK: test-board-human-test superato")
PY
