#!/usr/bin/env bash
# SPEC-039 / T-039-02: badge modalità sola lettura, nota carattere locale di Graphify
# e pillola/badge external_id con link opzionale sicuro su Spec e Task in board-view.py.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

cmp -s "$ROOT/tools/board-view.py" "$ROOT/scaffold/common/tools/board-view.py" || {
  echo "ERRORE: tools/board-view.py e scaffold/common/tools/board-view.py differiscono" >&2
  exit 1
}
PYTHONPYCACHEPREFIX="$TMP/pycache" python3 -m py_compile "$ROOT/tools/board-view.py"
if grep -qiE '<script[^>]*>[^<]' "$ROOT/tools/board-view.py"; then
  echo "ERRORE: board-view.py contiene script inline" >&2
  exit 1
fi

export TASKFLOW_ME=test/worker@local GIT_TERMINAL_PROMPT=0

# --- 1. Test unitari di rendering e validazione URL (XSS/schema) ---
PYTHONDONTWRITEBYTECODE=1 python3 - "$ROOT/tools/board-view.py" <<'PY'
import importlib.util
import re
import sys

spec = importlib.util.spec_from_file_location("board_view", sys.argv[1])
bv = importlib.util.module_from_spec(spec)
spec.loader.exec_module(bv)

READONLY_TEXT = "Modalità sola lettura"
GRAPHIFY_NOTE_RO = "Grafo locale (non versionato su Git): aggiornato automaticamente in background"
GRAPHIFY_NOTE_RW = "Grafo locale (non versionato su Git): ogni postazione lo genera con «Crea grafo»"

def make_entry(ext_url="", spec_ext="SIP-1492702", task_ext="SIP-1492702", graph_exists=False):
    return {
        "folder": "/tmp/demo",
        "graphify": {"installed": True, "exists": graph_exists, "nodes": 3, "edges": 2} if graph_exists
        else {"installed": False, "exists": False},
        "data": {
            "source": {"ref": "develop", "kind": "local"},
            "external_id_url": ext_url,
            "sections": {"lavorabili": ["T-001-01"], "fatti": ["T-001-02"]},
            "decisions": [],
            "specs": [
                {"id": "SPEC-001", "title": "Spec con ticket", "status": "frozen",
                 "lane": "corrente", "external_id": spec_ext, "tasks_total": 2, "tasks_done": 1},
                {"id": "SPEC-002", "title": "Spec senza ticket", "status": "frozen",
                 "lane": "corrente", "external_id": "", "tasks_total": 0, "tasks_done": 0},
            ],
            "tasks": [
                {"id": "T-001-01", "spec": "SPEC-001", "title": "Task aperto con ticket",
                 "section": "lavorabili", "external_id": task_ext},
                {"id": "T-001-02", "spec": "SPEC-001", "title": "Task fatto con ticket",
                 "section": "fatti", "owner": "ada@mac", "external_id": task_ext},
            ],
        },
    }

# Modalità sola lettura pulita: nessun banner giallo nell'header né in sola lettura né con --allow-freeze
ro_page = bv.render_page([make_entry()], 20)
rw_page = bv.render_page([make_entry()], 20, token="tok", freeze_token="tok")
header_ro = re.search(r"<header>(.*?)</header>", ro_page, re.S).group(1)
header_rw = re.search(r"<header>(.*?)</header>", rw_page, re.S).group(1)
assert READONLY_TEXT not in header_ro, header_ro
assert READONLY_TEXT not in header_rw, header_rw

# Nota Graphify presente sia senza grafo sia con grafo esistente
for exists in (False, True):
    p = bv.render_page([make_entry(graph_exists=exists)], 20)
    card = re.search(r"<h2>Knowledge Graph \(Graphify\)</h2>(.*?)</section>", p, re.S).group(1)
    assert GRAPHIFY_NOTE_RO in card, card
    p_rw = bv.render_page([make_entry(graph_exists=exists)], 20, token="tok", freeze_token="tok")
    card_rw = re.search(r"<h2>Knowledge Graph \(Graphify\)</h2>(.*?)</section>", p_rw, re.S).group(1)
    assert GRAPHIFY_NOTE_RW in card_rw, card_rw

# Pillola external_id senza URL -> <span> su Spec e Task, nessun <a> per SIP-1492702
assert '<span class="pill ext-id mono" title="Ticket esterno SIP-1492702">SIP-1492702</span>' in ro_page
assert ro_page.count('class="pill ext-id mono"') >= 3, ro_page  # 1 Spec (+ card Specifiche in corso) + 2 Task
assert '<a href="' not in ro_page.split("<h2>Spec</h2>")[1].split("</section>")[0]

# Con URL https://{id} -> <a href="https://tickets.example.com/browse/SIP-1492702" target="_blank" rel="noopener noreferrer"...>
linked = bv.render_page([make_entry(ext_url="https://tickets.example.com/browse/{id}")], 20)
expected_a = '<a href="https://tickets.example.com/browse/SIP-1492702" target="_blank" rel="noopener noreferrer"'
assert linked.count(expected_a) >= 3, linked

# Con URL http:// senza {id} -> appende id quotato
appended = bv.render_page([make_entry(ext_url="http://tickets.example.com/id/", spec_ext="SIP 1/2", task_ext="SIP 1/2")], 20)
assert '<a href="http://tickets.example.com/id/SIP%201%2F2" target="_blank" rel="noopener noreferrer"' in appended

# XSS / schemi malevoli: mai <a href="javascript:... o data:... o attributi iniettati
for bad_url in (
    "javascript:alert(1)",
    "JAVASCRIPT:alert({id})",
    "  javascript:alert(1)",
    "data:text/html,<script>alert(1)</script>",
    "vbscript:msgbox(1)",
    "ftp://example.com/{id}",
    "https://",
    "https://example.com/a b/{id}",
):
    bad_page = bv.render_page([make_entry(ext_url=bad_url)], 20)
    assert "<script" not in bad_page.replace('<script src="/board.js" defer></script>', "").lower(), bad_url
    assert 'href="javascript:' not in bad_page.lower(), bad_url
    assert 'href="data:' not in bad_page.lower(), bad_url
    assert 'href="vbscript:' not in bad_page.lower(), bad_url
    assert '<span class="pill ext-id mono"' in bad_page, bad_url
    assert bad_page.count('class="pill ext-id mono"') >= 3, bad_url

# Caratteri pericolosi in external_id vengono quotati nell'URL ed HTML-escapati nel testo
xss_id = 'SIP-1"<script>alert(1)</script>'
safe_page = bv.render_page([make_entry(ext_url="https://tickets.example.com/browse/{id}", spec_ext=xss_id, task_ext=xss_id)], 20)
assert "<script" not in safe_page.replace('<script src="/board.js" defer></script>', "").lower()
assert 'href="https://tickets.example.com/browse/SIP-1%22%3Cscript%3Ealert%281%29%3C%2Fscript%3E"' in safe_page
assert "&lt;script&gt;alert(1)&lt;/script&gt;" in safe_page
PY

# --- 2. Test end-to-end con repository git, task.sh board --json e server HTTP board-view.py ---
repo="$TMP/project"
git init -q "$repo"
git -C "$repo" symbolic-ref HEAD refs/heads/develop
git -C "$repo" config user.name Test
git -C "$repo" config user.email test@example.invalid
git -C "$repo" config commit.gpgsign false
git -C "$repo" commit -qm init --allow-empty
cd "$repo"
bash "$ROOT/install.sh" --local --agentic --ci none --spec-engine legacy . >/dev/null
bash tools/task.sh new-spec 'Spec ticket esterno' >/dev/null
bash tools/task.sh new-task SPEC-000 'Task ticket esterno' >/dev/null

set_external_id() {
  python3 - "$1" "$2" <<'PY'
import pathlib, re, sys
p = pathlib.Path(sys.argv[1])
text = p.read_text(encoding="utf-8")
if re.search(r"^external_id:", text, re.M):
    text = re.sub(r"^external_id:.*$", f"external_id: {sys.argv[2]}", text, count=1, flags=re.M)
else:
    text = text.replace("\n---\n", f"\nexternal_id: {sys.argv[2]}\n---\n", 1)
p.write_text(text, encoding="utf-8")
PY
}

set_external_id specs/SPEC-000-*.md SIP-1492702
set_external_id tasks/SPEC-000/T-000-01-*.md SIP-1492702
printf '\nEXTERNAL_ID_URL="https://tickets.example.com/browse/{id}"\n' >> .taskflow
git add -- .
git commit -qm 'fixture external_id'
bash tools/task.sh freeze SPEC-000 >/dev/null

PYTHONDONTWRITEBYTECODE=1 python3 - "$ROOT" "$repo" <<'PY'
import http.client
import re
import subprocess
import sys
from urllib.parse import urlsplit

root, repo = sys.argv[1:3]

def fetch(*flags):
    proc = subprocess.Popen(
        [sys.executable, root + "/tools/board-view.py", "--port", "0", "--every", "60", *flags, repo],
        stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True,
    )
    try:
        url = urlsplit(proc.stdout.readline().strip())
        assert url.scheme == "http" and url.hostname == "127.0.0.1", url
        conn = http.client.HTTPConnection(url.hostname, url.port, timeout=30)
        try:
            conn.request("GET", "/")
            resp = conn.getresponse()
            body = resp.read().decode("utf-8")
            assert resp.status == 200, resp.status
            return body
        finally:
            conn.close()
    finally:
        proc.terminate()
        _, err = proc.communicate(timeout=10)
        assert "Traceback" not in err, err

# Senza --allow-freeze: modalità lettura pulita (niente banner giallo), nota Graphify auto, link external_id presente
ro_html = fetch("--readonly", "--no-auto-graphify")
assert "<script" not in ro_html.replace('<script src="/board.js" defer></script>', "").lower()
assert "Modalità sola lettura" not in ro_html and "<form" not in ro_html
assert "Grafo locale (non versionato su Git): aggiornato automaticamente in background" in ro_html
expected = '<a href="https://tickets.example.com/browse/SIP-1492702" target="_blank" rel="noopener'
assert ro_html.count(expected) >= 2, ro_html  # Spec + Task

# Con --allow-freeze: nota Graphify manuale e link external_id presenti
rw_html = fetch("--allow-freeze", "--no-auto-graphify")
assert "Modalità sola lettura" not in rw_html
assert "Grafo locale (non versionato su Git): ogni postazione lo genera con «Crea grafo»" in rw_html
assert rw_html.count(expected) >= 2, rw_html

# Verifica con EXTERNAL_ID_URL malevolo (javascript:alert(1)) su .taskflow committato
subprocess.run(
    ["bash", "-c", 'printf \'\\nEXTERNAL_ID_URL="javascript:alert(1)"\\n\' >> .taskflow && git add -- .taskflow && git commit -qm "xss url"'],
    cwd=repo, check=True,
)
xss_html = fetch()
assert 'href="javascript:' not in xss_html.lower(), xss_html
assert '<span class="pill ext-id mono" title="Ticket esterno SIP-1492702">SIP-1492702</span>' in xss_html
assert xss_html.count('class="pill ext-id mono"') >= 2, xss_html
PY

echo "OK: test-board-v062-ux superato"
