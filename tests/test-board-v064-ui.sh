#!/usr/bin/env bash
# v0.6.4 UI + Live polling (/state-hash, /board.js, CSP script-src 'self', zero meta refresh),
# dashboard 100% sola lettura di default in avvia.sh (--every default 15, zero form, zero banner giallo),
# auto-aggiornamento Graphify in background, e consultazione modelli/token nel tab Completati.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

for f in board-view.py avvia.sh; do
  cmp -s "$ROOT/tools/$f" "$ROOT/scaffold/common/tools/$f" || {
    echo "ERRORE: tools/$f e scaffold/common/tools/$f differiscono" >&2
    exit 1
  }
done
PYTHONPYCACHEPREFIX="$TMP/pycache" python3 -m py_compile "$ROOT/tools/board-view.py"
bash -n "$ROOT/tools/avvia.sh"
if grep -qiE '<script[^>]*>[^<]' "$ROOT/tools/board-view.py"; then
  echo "ERRORE: board-view.py contiene script inline" >&2
  exit 1
fi

export TASKFLOW_ME=test/worker@local GIT_TERMINAL_PROMPT=0

# --- 1. Test unitari: live polling, sola lettura pulita, tab, modelli & token in Completati ---
PYTHONDONTWRITEBYTECODE=1 python3 - "$ROOT/tools/board-view.py" <<'PY'
import importlib.util
import re
import sys

spec = importlib.util.spec_from_file_location("board_view", sys.argv[1])
bv = importlib.util.module_from_spec(spec)
spec.loader.exec_module(bv)

def strip_board_js(html_text):
    return html_text.replace('<script src="/board.js" defer></script>', "")

def make_entry():
    return {
        "folder": "/tmp/hub",
        "freeze_documents": {"SPEC-000": "# SPEC-000\nContenuto test"},
        "graphify": {"installed": True, "exists": True, "nodes": 42, "edges": 80, "communities": 5,
                     "updated_at": "2026-12-10T10:00:00Z", "html": True},
        "data": {
            "source": {"ref": "develop", "kind": "local", "commit": "a" * 40},
            "sections": {"lavorabili": ["T-000-01"], "fatti": ["T-000-02", "T-000-03", "T-000-04"]},
            "decisions": [{"kind": "freeze", "spec": "SPEC-000", "title": "Bozza"}],
            "repos": [
                {
                    "name": "android",
                    "base_branch": "develop",
                    "finish_mode": "pr",
                    "branch_dev": "develop",
                    "branch_release": "release",
                    "branch_store": "main",
                    "hotfix_merge_into": ["release", "develop"],
                    "branch_keys": {
                        "BRANCH_DEV": "develop",
                        "BRANCH_RELEASE": "release",
                        "BRANCH_STORE": "main",
                        "HOTFIX_MERGE_INTO": "release, develop",
                    },
                },
                {
                    "name": "ios",
                    "base_branch": "develop",
                    "finish_mode": "pr",
                    "branch_keys": {},
                },
            ],
            "specs": [
                {"id": "SPEC-000", "title": "Bozza", "status": "draft", "lane": "corrente",
                 "tasks_total": 4, "tasks_done": 3},
            ],
            "tasks": [
                {"id": "T-000-01", "spec": "SPEC-000", "title": "Task aperto", "section": "lavorabili",
                 "repo": "android"},
                {"id": "T-000-02", "spec": "SPEC-000", "title": "Task fatto esplicito", "section": "fatti",
                 "repo": "ios", "owner": "ada@mac", "model": "gemini-4-neon",
                 "review_model": "claude-sonnet-4", "tokens": 124500, "completed_at": "2026-12-10T12:00:00Z"},
                {"id": "T-000-03", "spec": "SPEC-000", "title": "Task fatto bis", "section": "fatti",
                 "repo": "android", "owner": "ada@mac", "model": "gemini-4-neon",
                 "tokens": 1295500, "completed_at": "2026-12-10T11:00:00Z"},
                {"id": "T-000-04", "spec": "SPEC-000", "title": "Task stimato da owner", "section": "fatti",
                 "repo": "ios", "owner": "andrea/github-copilot-gpt-5@mac",
                 "tokens": 850, "completed_at": "2026-12-10T10:00:00Z"},
            ],
        },
    }

def dialog(page, dialog_id):
    start = page.index('<div class="spec-dialog" id="{}"'.format(dialog_id))
    return page[start:page.index('</div></div>', start)]

# 1a. Live polling: zero meta refresh, <script src="/board.js" defer></script>, data-state-hash, data-poll-ms
ro = bv.render_page([make_entry()], 15)
assert 'http-equiv="refresh"' not in ro
assert '<script src="/board.js" defer></script>' in ro
assert "<script" not in strip_board_js(ro).lower()
expected_hash = bv.compute_state_hash([make_entry()])
assert re.fullmatch(r"[0-9a-f]{16}", expected_hash), expected_hash
assert f'data-state-hash="{expected_hash}"' in ro
assert 'data-poll-ms="15000"' in ro
assert "Live (aggiorna su modifiche)" in ro
assert 'id="live-update-banner"' in ro and "Nuovi dati disponibili · Aggiorna" in ro
assert "⏸ Pausa" not in ro and ">60s<" not in ro and ">2m<" not in ro and ">5m<" not in ro
# poll_ms clamp: min 3000, max 15000
assert 'data-poll-ms="3000"' in bv.render_page([make_entry()], 1)
assert 'data-poll-ms="15000"' in bv.render_page([make_entry()], 120)

# state_hash cambia se cambia lo stato, resta stabile altrimenti
e1, e2 = make_entry(), make_entry()
assert bv.compute_state_hash([e1]) == bv.compute_state_hash([e2])
e2["data"]["tasks"][1]["tokens"] = 999999
assert bv.compute_state_hash([e1]) != bv.compute_state_hash([e2])

# 1b. Sola lettura pulita: niente banner giallo in header, zero <form>, Configura rami sempre visibile
header_ro = re.search(r"<header>(.*?)</header>", ro, re.S).group(1)
assert "Modalità sola lettura" not in header_ro
assert "<form" not in ro
assert '<a class="pill" href="#repo-dialog-0-android">Configura rami</a>' in ro
assert '<a class="pill" href="#repo-dialog-0-ios">Configura rami</a>' in ro
assert 'href="#repo-dialog-0-android">Configura rami · android</a>' in ro
ro_and = dialog(ro, "repo-dialog-0-android")
assert "<form" not in ro_and and "BRANCH_STORE_android" in ro_and and "main" in ro_and
ro_ios = dialog(ro, "repo-dialog-0-ios")
assert "(default globale)" in ro_ios
assert "⏸ Metti in pausa" not in ro

# Con --allow-freeze: form POST presente nel dialog Configura rami
rw = bv.render_page([make_entry()], 15, token="tok", freeze_token="tok")
rw_and = dialog(rw, "repo-dialog-0-android")
assert '<form method="POST" action="/action/repo-branches" class="config-form">' in rw_and
assert "tools/avvia.sh --allow-freeze" not in rw_and

# 1c. Helper format_tokens & task_model_name
assert bv.format_tokens(850) == "850 tok"
assert bv.format_tokens(124500) == "124.5k tok"
assert bv.format_tokens(620000) == "620k tok"
assert bv.format_tokens(1420000) == "1.42M tok"
assert bv.format_tokens(None) == "" and bv.format_tokens(-1) == "" and bv.format_tokens(True) == ""
assert bv.task_model_name({"model": "gemini-4-neon", "owner": "x/y@z"}) == "gemini-4-neon"
assert bv.task_model_info({"owner": "andrea/github-copilot-gemini-4-neon@mac"}) == ("gemini-4-neon", True)
assert bv.task_model_info({"owner": "test/worker@local"}) == ("", False)

# 1d. Tab Completati: .metrics-summary + pillole model, review_model, tokens su ogni task
done_panel = ro[ro.index('class="portal-panel panel-done'):ro.index('class="side"')]
assert 'class="metrics-summary small"' in done_panel
# 124500 + 1295500 + 850 = 1420850 -> 1.42M tok
assert "1.42M tok" in done_panel
assert "gemini-4-neon · 2 task · 1.42M tok" in done_panel
assert "~gpt-5 · 1 task · 850 tok" in done_panel
assert 'class="pill mono model-pill" title="Modello">gemini-4-neon<' in done_panel
assert 'class="pill mono review-model-pill" title="Modello revisione">review: claude-sonnet-4<' in done_panel
assert 'class="pill mono tok-pill" title="Token consumati">124.5k tok<' in done_panel
assert 'class="pill mono model-pill" title="Modello (stimato da owner)">~gpt-5<' in done_panel
assert 'class="pill mono tok-pill" title="Token consumati">850 tok<' in done_panel

# Completati senza tokens/model mostra n/d
e_nd = make_entry()
e_nd["data"]["tasks"] = [{"id": "T-000-99", "spec": "SPEC-000", "title": "Legacy", "section": "fatti", "owner": "ada@mac"}]
e_nd["data"]["sections"] = {"fatti": ["T-000-99"]}
p_nd = bv.render_page([e_nd], 15)
assert "n/d" in p_nd[p_nd.index('class="metrics-summary'):p_nd.index('T-000-99')]

# 1e. Portale a tab navigabili via URL (?tab=...)
assert '<nav class="portal-nav"' in ro
assert 'class="portal portal-active-board"' in ro
for key, label, expected_href in (
    ("board", "Board", "/"),
    ("specs", "Spec &amp; Grafo", "?tab=specs"),
    ("repos", "Repo &amp; Rami", "?tab=repos"),
    ("done", "Completati", "?tab=done"),
    ("team", "Team &amp; Strumenti", "?tab=team"),
    ("all", "Vista completa", "?tab=all"),
):
    assert f'<a class="ptab-btn ptab-btn-{key}" href="{expected_href}"' in ro and label in ro, (key, expected_href)
for done_q in ({"done_sort": ["alpha"]}, {"done_author": ["ada@mac"]}):
    pd = bv.render_page([make_entry()], 15, query=done_q)
    assert 'class="portal portal-active-done"' in pd, done_q
for tk in ("specs", "repos", "done", "team", "all"):
    pt = bv.render_page([make_entry()], 15, query={"tab": [tk]})
    assert f'class="portal portal-active-{tk}"' in pt, tk
    assert f'href="?tab={tk}">↻ Aggiorna<' in pt, tk
pt_bad = bv.render_page([make_entry()], 15, query={"tab": ["<script>alert(1)</script>"]})
assert "<script" not in strip_board_js(pt_bad).lower()
assert 'class="portal portal-active-board"' in pt_bad

print("OK: unit test UI v0.6.4 + live polling + modelli/token")
PY

# --- 2. Test end-to-end: avvia.sh default (--readonly, --every 15), /state-hash, /board.js, CSP, auto-graphify ---
BARE="$TMP/origin.git"
REPO="$TMP/repo"
git init -q --bare "$BARE"
git init -q "$REPO"
git -C "$REPO" symbolic-ref HEAD refs/heads/develop
bash "$ROOT/install.sh" --ci none "$REPO" >/dev/null
git -C "$REPO" add --all
git -C "$REPO" -c user.name=Test -c user.email=test@example.invalid -c commit.gpgsign=false -c core.hooksPath=/dev/null commit -qm "init"
git -C "$REPO" remote add origin "$BARE"
git -C "$REPO" push -qu origin develop

assert_every_err() {
  local expected="$1"; shift
  local err=""
  if err="$(cd "$REPO" && SSH_CONNECTION=fixture bash tools/avvia.sh "$@" 2>&1 >/dev/null)"; then
    echo "ERRORE: avvia.sh doveva rifiutare: $*" >&2
    exit 1
  fi
  if [[ "$err" != *"$expected"* ]]; then
    echo "ERRORE: messaggio inatteso per ($*): $err (atteso: $expected)" >&2
    exit 1
  fi
}

assert_every_err "Manca il valore di --every." --port 0 --every
assert_every_err "--every deve essere un intero tra 1 e 3600." --every --port
for bad_every in 0 0000 00000 "" 3601 abc -5; do
  assert_every_err "--every deve essere un intero tra 1 e 3600." --port 0 --every "$bad_every"
done

# Fake graphify per testare auto-aggiornamento in background senza dipendere da tool esterni
MOCK_BIN="$TMP/mock-bin"
mkdir -p "$MOCK_BIN"
COUNT_FILE="$TMP/graphify-runs"
cat > "$MOCK_BIN/graphify" <<MOCK
#!/usr/bin/env bash
echo run >> "$COUNT_FILE"
mkdir -p graphify-out
printf '{"nodes":[{"id":1},{"id":2},{"id":3}],"links":[{},{}]}' > graphify-out/graph.json
printf '<html><body>graph</body></html>' > graphify-out/graph.html
MOCK
chmod +x "$MOCK_BIN/graphify"

PYTHONDONTWRITEBYTECODE=1 python3 - "$REPO" "$MOCK_BIN" "$COUNT_FILE" <<'PY'
import http.client
import json
import os
import re
import subprocess
import sys
import time
from urllib.parse import urlsplit

repo, mock_bin, count_file = sys.argv[1:4]
base_path = "/usr/bin:/bin:/usr/local/bin:/opt/homebrew/bin"

def avvia_raw(*args, extra_path=""):
    path = (extra_path + ":" + base_path) if extra_path else base_path
    return subprocess.run(
        ["bash", "tools/avvia.sh", "--port", "0", *args],
        cwd=repo, capture_output=True, text=True,
        env={"PATH": path, "SSH_CONNECTION": "fixture", "GIT_TERMINAL_PROMPT": "0", "HOME": "/tmp"},
    )

def avvia(*args, extra_path=""):
    r = avvia_raw(*args, extra_path=extra_path)
    assert r.returncode == 0, (args, r.stdout, r.stderr)
    return r.stdout

def req(url, path="/", method="GET"):
    u = urlsplit(url)
    c = http.client.HTTPConnection(u.hostname, u.port, timeout=30)
    try:
        c.request(method, path)
        resp = c.getresponse()
        return resp.status, dict(resp.getheaders()), resp.read().decode("utf-8")
    finally:
        c.close()

# 2a. Default avvia.sh -> --readonly + --every 15, CSP script-src 'self', /state-hash, /board.js
try:
    out = avvia()
    url = re.search(r"http://127\.0\.0\.1:\d+/", out).group()
    code, headers, body = req(url, "/")
    assert code == 200
    assert 'http-equiv="refresh"' not in body
    assert '<script src="/board.js" defer></script>' in body
    assert "<script" not in body.replace('<script src="/board.js" defer></script>', "").lower()
    assert "<form" not in body, "avvia.sh di default deve essere 100% sola lettura senza form"
    assert 'data-poll-ms="15000"' in body
    expected_csp = (
        "default-src 'none'; script-src 'self'; style-src 'unsafe-inline'; "
        "connect-src 'self'; form-action 'self'; frame-ancestors 'none'; base-uri 'none'"
    )
    assert headers["Content-Security-Policy"] == expected_csp, headers["Content-Security-Policy"]
    # POST rifiutato con 405 in default readonly
    assert req(url, "/align-develop", "POST")[0] == 405
    # /state-hash
    code, h_sh, sh_body = req(url, "/state-hash")
    assert code == 200 and "application/json" in h_sh["Content-Type"]
    assert h_sh.get("Cache-Control") == "no-store"
    sh = json.loads(sh_body)["hash"]
    assert re.fullmatch(r"[0-9a-f]{16}", sh)
    assert f'data-state-hash="{sh}"' in body
    # /board.js
    code, h_js, js_body = req(url, "/board.js")
    assert code == 200 and "application/javascript" in h_js["Content-Type"]
    assert "/state-hash" in js_body and "eval(" not in js_body
finally:
    avvia("--stop")

# 2b. Custom --every 0045 + rifiuto cambio --every o policy su porta attiva
try:
    out = avvia("--every", "0045")
    url = re.search(r"http://127\.0\.0\.1:\d+/", out).group()
    assert url in avvia("--every", "45")
    assert url in avvia("--every", "45", "--readonly")
    diff_pol = avvia_raw("--every", "45", "--allow-freeze")
    assert diff_pol.returncode != 0 and "modalità diversa" in diff_pol.stderr
    diff = avvia_raw("--every", "60")
    assert diff.returncode != 0 and "con --every diverso" in diff.stderr
finally:
    avvia("--stop")

# 2c. Auto-graphify in background (readonly di default!): genera graphify-out, deduplica, non sporca git status
try:
    out = avvia("--every", "1", extra_path=mock_bin)
    url = re.search(r"http://127\.0\.0\.1:\d+/", out).group()
    code, _, _ = req(url, "/")
    assert code == 200
    deadline = time.monotonic() + 15
    while time.monotonic() < deadline:
        _, _, b = req(url, "/")
        if "3 nodi" in b and "2 archi" in b:
            break
        time.sleep(0.25)
    assert "3 nodi" in b and "2 archi" in b, "auto-graphify non ha popolato il grafo"
    assert "Apri grafo" in b and "<form" not in b
    # Verifica deduplicazione: attendi >1s e richiedi /state-hash, non deve rilanciare graphify in loop
    time.sleep(1.3)
    req(url, "/state-hash")
    time.sleep(0.5)
    runs = open(count_file).read().splitlines()
    assert len(runs) == 1, f"auto-graphify eseguito {len(runs)} volte invece di 1"
    # Checkout git completamente pulito (graphify-out/ ignorato via .git/info/exclude)
    status = subprocess.check_output(["git", "-C", repo, "status", "--porcelain"], text=True)
    assert status == "", f"auto-graphify ha sporcato il checkout: {status!r}"
finally:
    avvia("--stop")

print("OK: e2e avvia.sh default readonly, /state-hash, /board.js, CSP e auto-graphify")
PY

echo "OK: test-board-v064-ui superato"
