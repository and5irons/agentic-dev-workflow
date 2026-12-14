#!/usr/bin/env bash
# SPEC-024 / T-024-01: decisioni retro leggibili e tempistiche (preso, da Xm, stima, fine) in board-view.py.
# Autonomo: importa board-view.py e ne rende la pagina con dati sintetici.
set -euo pipefail

HERE="$(cd "$(dirname "$0")/.." && pwd)"
BV="$HERE/tools/board-view.py"
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

python3 -m py_compile "$BV" || fail "py_compile board-view.py"
cmp -s "$BV" "$HERE/scaffold/common/tools/board-view.py" || fail "board-view.py diverge dallo scaffold"
if grep -qE '<script[^>]*>[^<]' "$BV"; then fail "board-view.py contiene script inline"; fi

TZ=UTC BV="$BV" python3 - <<'PY' || fail "rendering board-view.py"
import datetime, importlib.util, os, re

spec = importlib.util.spec_from_file_location("board_view", os.environ["BV"])
bv = importlib.util.module_from_spec(spec); spec.loader.exec_module(bv)

now = datetime.datetime.now(datetime.timezone.utc)
def iso(delta):
    return (now + delta).strftime("%Y-%m-%dT%H:%M:%SZ")

def check(cond, msg):
    if not cond:
        raise SystemExit("FAIL: " + msg)

def render(tasks, decisions=()):
    sections = {"in_corso": [t["id"] for t in tasks if t["section"] == "in_corso"]}
    data = {"source": {}, "sections": sections, "tasks": tasks, "decisions": list(decisions)}
    return bv.render_page([{"folder": "/x/p", "data": data}], 20)

def side(page):
    m = re.search(r'<h2>Chi lavora</h2>(.*?)</section>', page, re.S)
    check(m, "box Chi lavora assente")
    return m.group(1)

tasks = [
    {"id": "T-9-01", "title": "Con stima", "section": "in_corso", "owner": "ann@mac",
     "claimed_at": iso(-datetime.timedelta(minutes=70)), "estimate": "15m",
     "estimated_end": iso(-datetime.timedelta(minutes=55))},
    {"id": "T-9-02", "title": "Senza stima", "section": "in_corso", "owner": "bob@mac",
     "claimed_at": iso(-datetime.timedelta(minutes=5))},
    {"id": "T-9-03", "title": "Senza presa", "section": "in_corso", "owner": "cleo@mac"},
]
page = render(tasks, [{"kind": "retro", "spec": "SPEC-003"}])

# 1) decisione retro leggibile
check("Rivedere retrospettiva SPEC-003 (docs/retrospettive/SPEC-003.md)" in page, "testo retro")
check('{"kind"' not in page and "&quot;kind&quot;" not in page, "JSON grezzo della decisione retro")
check("Rivedere retrospettiva" in bv.DECISION_TEXT["retro"]({"kind": "retro"}), "retro senza spec")
check("None" not in bv.DECISION_TEXT["retro"]({"kind": "retro", "spec": None}), "retro spec None")

# 2) Chi lavora
w = side(page)
ann = w[w.index("ann@mac"):w.index("bob@mac")]
check("preso" in ann and "da 1h 10m" in ann, "ann: preso / da 1h 10m")
check("stima 15m" in ann and "fine ~" in ann and 'class="late mono"' in ann, "ann: stima, fine ~, late")
bob = w[w.index("bob@mac"):w.index("cleo@mac")]
check("preso" in bob and "da 5m" in bob, "bob: preso / da 5m")
check("stima" not in bob and "fine ~" not in bob, "bob: niente stima")
cleo = w[w.index("cleo@mac"):]
check("T-9-03" in cleo and "preso" not in cleo and "da " not in cleo.replace("T-9-03", ""), "cleo: niente tempi")
for bad in ("None", "NaN", "undefined"):
    check(bad not in w, bad + " nel box Chi lavora")

# 3) In corso
m = re.search(r'In corso.*?T-9-01.*?(da 1h 10m)', page, re.S)
check(m, "In corso senza 'da 1h 10m'")
check(page.count("da 5m") >= 2, "'da 5m' in In corso e Chi lavora")

# helper
t0 = now - datetime.timedelta(seconds=20)
check(bv.elapsed_text(t0, now) == "da <1m", "da <1m")
check(bv.elapsed_text(now + datetime.timedelta(minutes=3), now) is None, "tempo negativo nascosto")
check(bv.elapsed_text(now - datetime.timedelta(minutes=90), now) == "da 1h 30m", "da 1h 30m")
print("ok")
PY

printf 'OK: test-board-ui-polish\n'
