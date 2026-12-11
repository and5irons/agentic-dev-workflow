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

# Crea mock graphify in PATH
mkdir -p "$TMP/bin"
cat > "$TMP/bin/graphify" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
mkdir -p graphify-out
cat > graphify-out/graph.json <<'JSON'
{"nodes":[{"id":"n1"},{"id":"n2"}],"links":[{"source":"n1","target":"n2"}]}
JSON
cat > graphify-out/graph.html <<'HTML'
<!doctype html><html><body><h1>Graph Mock</h1></body></html>
HTML
EOF
chmod +x "$TMP/bin/graphify"

# Crea hub + sottorepo locale android
HUB="$TMP/hub"
ANDROID="$TMP/android"
git init -q "$ANDROID"
git -C "$ANDROID" symbolic-ref HEAD refs/heads/develop
git -C "$ANDROID" config user.name Test
git -C "$ANDROID" config user.email test@example.invalid
git -C "$ANDROID" config commit.gpgsign false
echo "class Main" > "$ANDROID/Main.kt"
git -C "$ANDROID" add Main.kt && git -C "$ANDROID" commit -qm init

git init -q "$HUB"
git -C "$HUB" symbolic-ref HEAD refs/heads/develop
git -C "$HUB" config user.name Test
git -C "$HUB" config user.email test@example.invalid
git -C "$HUB" config commit.gpgsign false
mkdir -p "$HUB/tools" "$HUB/specs" "$HUB/tasks"
cp "$ROOT/tools/task.sh" "$HUB/tools/task.sh"
cat > "$HUB/.taskflow" <<EOF
BASE_BRANCH=develop
REMOTE=origin
BRANCH_PREFIX=task/
PUSH=0
BRANCHES=1
AGENTIC=1
REPOS="android=../android ios=git@github.com:org/ios-non-clonato.git"
EOF
git -C "$HUB" add -A && git -C "$HUB" commit -qm init

PATH="$TMP/bin:$PATH" python3 - "$ROOT" "$HUB" "$ANDROID" <<'PY'
import http.client
import importlib.util
import os
import re
import sys
import threading
import time
import urllib.parse
from http.server import HTTPServer
from pathlib import Path

root, hub, android = Path(sys.argv[1]), Path(sys.argv[2]), Path(sys.argv[3])
spec = importlib.util.spec_from_file_location("board_view", root / "tools" / "board-view.py")
bv = importlib.util.module_from_spec(spec)
spec.loader.exec_module(bv)

cache = bv.Cache([str(hub)], 60)
handler = bv.make_handler(cache, 60, allow_freeze=True)
srv = HTTPServer(("127.0.0.1", 0), handler)
port = srv.server_address[1]
th = threading.Thread(target=srv.serve_forever, daemon=True)
th.start()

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
    # Stato iniziale: nessun grafo generato automaticamente
    assert not (android / "graphify-out").exists(), "Non deve generare grafi automaticamente"
    assert "Grafi sottorepository (opt-in)" in html
    assert "repo android" in html
    assert "non generato" in html
    assert "repo ios" in html
    assert "URL remoto non clonato" in html

    # Estrai CSRF dal form di android
    m = re.search(r'<input type="hidden" name="csrf" value="([^"]+)">'
                  r'<input type="hidden" name="repo" value="0">'
                  r'<input type="hidden" name="mode" value="create">'
                  r'<input type="hidden" name="subrepo" value="android">', html)
    assert m, "Manca il form CSRF-safe per sottorepo android"
    csrf = m.group(1)

    # POST /action/graphify per sottorepo android
    form = urllib.parse.urlencode({"csrf": csrf, "repo": "0", "mode": "create", "subrepo": "android"}).encode("ascii")
    st, _ = req("POST", "/action/graphify", body=form, headers={
        "Host": f"127.0.0.1:{port}",
        "Origin": f"http://127.0.0.1:{port}",
        "Referer": f"http://127.0.0.1:{port}/",
        "Content-Type": "application/x-www-form-urlencoded",
        "Content-Length": str(len(form)),
    })
    assert st == 303, f"Atteso 303, ottenuto {st}"

    # Attendi completamento background
    deadline = time.time() + 10
    while time.time() < deadline:
        if (android / "graphify-out" / "graph.html").is_file():
            break
        time.sleep(0.1)
    assert (android / "graphify-out" / "graph.json").is_file(), "graph.json non generato in android"
    assert (android / "graphify-out" / "graph.html").is_file(), "graph.html non generato in android"
    assert "graphify-out/" in (android / ".gitignore").read_text(encoding="utf-8")

    # Ora la dashboard mostra il link "Apri grafo" per android e la route /graphify/html lo serve
    cache.value = None
    st, html2 = req("GET", "/")
    assert st == 200
    assert '/graphify/html?project=0&amp;repo=android' in html2, "Manca link Apri grafo per android"
    assert "2 nodi · 1 archi" in html2, html2

    st, ghtml = req("GET", "/graphify/html?project=0&repo=android")
    assert st == 200, f"Atteso 200 da /graphify/html, ottenuto {st}"
    assert "Graph Mock" in ghtml

    # Repo sconosciuto o path traversal -> 400/404
    st, _ = req("GET", "/graphify/html?project=0&repo=../etc")
    assert st == 400
    st, _ = req("GET", "/graphify/html?project=0&repo=inesistente")
    assert st == 404
finally:
    srv.shutdown()

print("OK: test-board-graphify-multirepo superato")
PY
