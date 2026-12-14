#!/usr/bin/env bash
# SPEC-020 / T-020-01: viste e filtro autore dei task fatti in board-view.py (query string GET, nessuno script).
# Autonomo: usa dati sintetici, non tocca repository né rete.
set -euo pipefail

HERE="$(cd "$(dirname "$0")/.." && pwd)"
BV="$HERE/tools/board-view.py"
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

python3 -m py_compile "$BV" || fail "py_compile board-view.py"
rm -rf "$HERE/tools/__pycache__" 2>/dev/null || true
cmp -s "$BV" "$HERE/scaffold/common/tools/board-view.py" || fail "board-view.py diverge dallo scaffold"

TZ=UTC BV="$BV" python3 - <<'PY' || fail "viste e filtri board-view.py"
import importlib.util, os, re, sys, threading, urllib.request
sys.dont_write_bytecode = True
spec = importlib.util.spec_from_file_location("board_view", os.environ["BV"])
bv = importlib.util.module_from_spec(spec); spec.loader.exec_module(bv)
def check(cond, msg):
    if not cond: sys.exit("FAIL: " + msg)

def task(tid, owner, claimed="", completed="", estimate="", **kw):
    return dict({"id": tid, "title": "titolo", "section": "fatti", "status": "done", "owner": owner,
                 "claimed_at": claimed, "completed_at": completed, "estimate": estimate}, **kw)
tasks = [
    task("T-1-01", "luca/m@x", "2026-12-01T10:00Z", "2026-12-01T10:12Z"),           # 12m effettivi
    task("T-1-02", "andrea/s@x", "2026-12-02T10:00Z", "2026-12-02T11:05Z"),         # 1h 05m effettivi
    task("T-1-03", "luca/m@x", "", "2026-12-03T10:00Z", "20m"),                      # stima 20m
    task("T-1-04", "andrea/s@x", "2026-12-04T10:00Z", "2026-12-04T10:45Z", "2h"),    # 45m effettivi (prevale su stima)
    task("T-1-10", "", "", "2026-12-05T10:00Z"),                                     # senza autore né durata
    task("T-0-05", "luca/m@x", "2026-12-06T10:00Z", "2026-12-06T10:30Z"),            # 30m, SPEC con numero minore
]
ids = [t["id"] for t in tasks]
data = {"source": {}, "sections": {"fatti": ids}, "tasks": tasks}
entries = [{"folder": "/x/prog", "data": data}]
def section(query):
    page = bv.render_page(entries, 20, query)
    check("<script" not in page.replace('<script src="/board.js" defer></script>', "").lower(), "script inline presente")
    start = page.index("Fatti")
    return page, page[start:page.index("</section>", start)]
def order(query):
    _, sec = section(query)
    return re.findall(r"T-\d+-\d+", re.sub(r'href="[^"]*"', "", sec))

# Default = più recenti (SPEC-019)
recent = ["T-0-05", "T-1-10", "T-1-04", "T-1-03", "T-1-02", "T-1-01"]
check(order({}) == recent, "default: %r" % order({}))
check(order({"done_sort": ["recent"]}) == recent, "recent")
check(order({"done_sort": ["boh"]}) == recent, "vista sconosciuta ignorata")
# Alfabetica (ID crescente)
check(order({"done_sort": ["alpha"]}) == ["T-0-05", "T-1-01", "T-1-02", "T-1-03", "T-1-04", "T-1-10"], "alpha: %r" % order({"done_sort": ["alpha"]}))
# Per autore: raggruppati per owner (senza autore incluso), dentro il gruppo i più recenti prima
got = order({"done_sort": ["author"]})
check(got == ["T-1-10", "T-1-04", "T-1-02", "T-0-05", "T-1-03", "T-1-01"], "author: %r" % got)
_, sec = section({"done_sort": ["author"]})
check(sec.count('class="group') == 3, "tre gruppi autore")
# Per tempistiche: durata decrescente, poi senza durata; durata visibile
got = order({"done_sort": ["duration"]})
check(got == ["T-1-02", "T-1-04", "T-0-05", "T-1-03", "T-1-01", "T-1-10"], "duration: %r" % got)
_, sec = section({"done_sort": ["duration"]})
for text in ("durata 1h 05m", "durata 12m", "durata 45m", "durata 30m", "stima 20m"):
    check(text in sec, "manca '%s'" % text)
check("stima 2h" not in sec and "durata 2h" not in sec, "la stima non deve prevalere sulla durata effettiva")
_, sec = section({})
check("durata " not in sec, "la durata compare solo nella vista tempistiche")
# Controlli: 4 viste + Tutti + autori, tutti link tranne l'attivo
_, sec = section({})
for label in ("Più recenti", "Alfabetica (ID)", "Per autore", "Per tempistiche", "Tutti", "luca/m@x", "andrea/s@x"):
    check(label in sec, "manca controllo " + label)
for sort in ("alpha", "author", "duration"):
    check('href="?done_sort=%s"' % sort in sec, "link vista " + sort)
# Filtro autore, combinato con la vista
q = {"done_author": ["luca/m@x"], "done_sort": ["alpha"]}
check(order(q) == ["T-0-05", "T-1-01", "T-1-03"], "filtro+alpha: %r" % order(q))
q = {"done_author": ["luca/m@x"], "done_sort": ["duration"]}
check(order(q) == ["T-0-05", "T-1-03", "T-1-01"], "filtro+duration: %r" % order(q))
check(order({"done_author": ["andrea/s@x"]}) == ["T-1-04", "T-1-02"], "filtro recent")
_, sec = section({"done_author": ["luca/m@x"], "done_sort": ["alpha"]})
check('href="?done_sort=duration&amp;done_author=luca%2Fm%40x"' in sec, "i link vista mantengono il filtro")
check('href="?done_sort=alpha"' in sec, "Tutti mantiene la vista")
check('<span class="pill on" aria-current="true">luca/m@x</span>' in sec, "autore attivo evidenziato")
# Autore sconosciuto → Tutti; nessun XSS
check(order({"done_author": ["nessuno"]}) == recent, "autore sconosciuto ignorato")
evil = '"><img src=x onerror=alert(1)>'
page, sec = section({"done_author": [evil], "done_sort": [evil]})
check("<img" not in page, "XSS dai parametri query")
tasks.append(task("T-2-01", evil, "", "2026-12-07T10:00Z"))
data["sections"]["fatti"] = ids + ["T-2-01"]
page, sec = section({"done_author": [evil]})
check("<img" not in page and "&lt;img" in page, "XSS dall'owner")
check(order({"done_author": [evil]}) == ["T-2-01"], "filtro su owner con markup")
tasks.pop(); data["sections"]["fatti"] = ids
# Altre sezioni invariate e senza controlli
other = [task("T-3-01", "o", section="lavorabili", status="todo"), task("T-3-02", "o", section="lavorabili", status="todo")]
page = bv.render_page([{"folder": "/x/p", "data": {"source": {}, "sections": {"lavorabili": ["T-3-01", "T-3-02"]}, "tasks": other}}], 20, {"done_sort": ["alpha"]})
check("done_sort" not in page and page.index("T-3-01") < page.index("T-3-02"), "lavorabili invariate")
# Stime
check([bv.estimate_minutes(x) for x in ("20m", "1h", "1h30m", "45", "", "x", "0m", None)] == [20, 60, 90, 45, None, None, None, None], "estimate_minutes")
check([bv.minutes_text(x) for x in (0, 12, 59, 60, 65, 120)] == ["0m", "12m", "59m", "1h 00m", "1h 05m", "2h 00m"], "minutes_text")

# HTTP reale: la query arriva alla pagina, il refresh meta non perde l'URL, CSP invariata
class FakeCache:
    def get(self): return entries
srv = bv.ThreadingHTTPServer((bv.HOST, 0), bv.make_handler(FakeCache(), 20))
threading.Thread(target=srv.serve_forever, daemon=True).start()
try:
    url = "http://%s:%d/?done_sort=alpha&done_author=luca%%2Fm%%40x" % (bv.HOST, srv.server_address[1])
    resp = urllib.request.urlopen(url)
    body = resp.read().decode()
    check("default-src 'none'" in resp.headers["Content-Security-Policy"] and "script-src 'self'" in resp.headers["Content-Security-Policy"], "CSP")
    check('http-equiv="refresh"' not in body, "nessun meta refresh")
    check('<script src="/board.js" defer></script>' in body and 'data-state-hash="' in body, "live polling via board.js")
    check("<script" not in body.replace('<script src="/board.js" defer></script>', "").lower(), "script inline nella pagina servita")
    check(re.findall(r"T-\d+-\d+", re.sub(r'href="[^"]*"', "", body[body.index("Fatti"):body.index("</section>", body.index("Fatti"))])) == ["T-0-05", "T-1-01", "T-1-03"], "ordine via HTTP")
    check(urllib.request.urlopen("http://%s:%d/?done_sort=%%ff&done_author=%%ff" % (bv.HOST, srv.server_address[1])).status == 200, "query non valida")
finally:
    srv.shutdown(); srv.server_close()
PY

grep -qE '<script[^>]*>[^<]' "$BV" && fail "board-view.py contiene script inline" || true
echo "OK: test-board-filters"
