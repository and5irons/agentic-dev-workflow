#!/usr/bin/env bash
# SPEC-026 / T-026-02: grafo SVG inline delle dipendenze cross-repo in board-view.py.
# Autonomo: dati sintetici, niente repository né rete. Verifica nodi e colori di stato, layout
# topologico, frecce (cross-repo tratteggiate), legenda, casi limite (nessuna dipendenza, ID mancanti,
# cicli, molti nodi), filtro ?repo=, escape XSS, assenza di <script>, py_compile e identità con lo scaffold.
set -euo pipefail

HERE="$(cd "$(dirname "$0")/.." && pwd)"
BV="$HERE/tools/board-view.py"
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

python3 -m py_compile "$BV" || fail "py_compile board-view.py"
rm -rf "$HERE/tools/__pycache__" 2>/dev/null || true
diff -u "$BV" "$HERE/scaffold/common/tools/board-view.py" >/dev/null || fail "board-view.py diverge dallo scaffold"
if grep -qiE '<script[^>]*>[^<]' "$BV"; then fail "board-view.py contiene script inline"; fi

TZ=UTC BV="$BV" python3 - <<'PY' || fail "grafo dipendenze board-view.py"
import importlib.util, os, re, signal, sys
sys.dont_write_bytecode = True
spec = importlib.util.spec_from_file_location("board_view", os.environ["BV"])
bv = importlib.util.module_from_spec(spec); spec.loader.exec_module(bv)
signal.alarm(20)  # un ciclo non deve mai far girare il rendering all'infinito
def check(cond, msg):
    if not cond: sys.exit("FAIL: " + msg)

def task(tid, section, repo=None, deps=(), spec="SPEC-1", **kw):
    return dict({"id": tid, "title": "titolo " + tid, "spec": spec, "section": section, "status": section,
                 "repo": repo, "owner": "", "branch": "", "depends_on": list(deps)}, **kw)
def project(tasks, repos=(), specs=None):
    sections = {}
    for t in tasks:
        if t.get("section") and t.get("id"): sections.setdefault(t["section"], []).append(t["id"])
    specs = specs if specs is not None else [{"id": "SPEC-1", "title": "uno", "status": "frozen", "lane": "corrente",
                                              "tasks_total": len(tasks), "tasks_done": 0}]
    return [{"folder": "/x/prog", "data": {"source": {}, "sections": sections, "tasks": tasks,
                                           "repos": [{"name": n} for n in repos], "specs": specs}}]
def render(ents, query=None):
    page = bv.render_page(ents, 20, query)
    check("<script" not in page.replace('<script src="/board.js" defer></script>', "").lower(), "script inline presente")
    return page
def graph(page):
    m = re.search(r'<details( open)? class="card"[^>]*><summary><strong>Grafo dipendenze</strong>(.*?)</details>', page, re.S)
    return m
def nodes(text):
    return dict(re.findall(r'<g class="node" data-id="([^"]+)" data-state="([^"]+)"', text))
def edges(text):
    return re.findall(r'<path class="(edge(?: cross)?)" data-from="([^"]+)" data-to="([^"]+)"', text)
def node_x(text, tid):
    m = re.search(r'<g class="node" data-id="%s"[^>]*>.*?<rect x="(\d+)" y="(\d+)"' % re.escape(tid), text, re.S)
    return int(m.group(1)), int(m.group(2))

# AC-1: catena cross-repo config -> android -> ios, più un task hub e stati diversi
chain = [
    task("T-1-01", "fatti", "config"),
    task("T-1-02", "in_corso", "android", ["T-1-01"]),
    task("T-1-03", "lavorabili", "ios", ["T-1-02"]),
    task("T-1-04", "in_revisione", "ios", ["T-1-03"]),
    task("T-1-05", "bloccati", "android", ["T-1-02"]),
    task("T-1-06", "da_correggere", None, ["T-1-04"]),
]
page = render(project(chain, ["config", "android", "ios"]))
m = graph(page)
check(m and m.group(1) == " open", "sezione <details open class=card> Grafo dipendenze")
g = m.group(0)
check('<div class="scroll"><svg ' in g and ".scroll{overflow-x:auto}" in page, "svg inline in un contenitore overflow-x:auto")
check('xmlns="http://www.w3.org/2000/svg"' in g and 'role="img"' in g and "viewBox=" in g, "attributi svg")
check(nodes(g) == {"T-1-01": "fatti", "T-1-02": "in_corso", "T-1-03": "lavorabili", "T-1-04": "in_revisione",
                   "T-1-05": "bloccati", "T-1-06": "da_correggere"}, "nodi e stati: %r" % nodes(g))
# colori di stato su riempimento e bordo
colors = {"T-1-01": "#4ADE80", "T-1-02": "#60A5FA", "T-1-03": "#22D3EE", "T-1-04": "#C084FC", "T-1-05": "#6B7280",
          "T-1-06": "#FBBF24"}
for tid, color in colors.items():
    node = re.search(r'<g class="node" data-id="%s".*?</g>' % tid, g, re.S).group(0)
    check('fill="%s" fill-opacity' % color in node and 'stroke="%s"' % color in node, "colore %s %s" % (tid, color))
    check('rx="8"' in node, "rettangolo arrotondato " + tid)
# etichette repo (hub per i task senza repo in un progetto multi-repo)
for tid, tag in (("T-1-01", "config"), ("T-1-02", "android"), ("T-1-03", "ios"), ("T-1-06", "hub")):
    node = re.search(r'<g class="node" data-id="%s".*?</g>' % tid, g, re.S).group(0)
    check('font-size="11">%s</text>' % tag in node, "etichetta repo %s %s" % (tid, tag))
# frecce dipendenza -> task, cross-repo tratteggiate con marker distinto
got = sorted(edges(g), key=lambda x: (x[1], x[2]))
check(got == [("edge cross", "T-1-01", "T-1-02"), ("edge cross", "T-1-02", "T-1-03"), ("edge", "T-1-02", "T-1-05"),
              ("edge", "T-1-03", "T-1-04"), ("edge cross", "T-1-04", "T-1-06")], "archi: %r" % got)
check('<marker id="dg-arrow-0"' in g and '<marker id="dg-cross-0"' in g and 'orient="auto"' in g, "marker freccia")
cross = re.search(r'<path class="edge cross" data-from="T-1-01".*?</path>', g, re.S).group(0)
check('stroke-dasharray="6 4"' in cross and 'marker-end="url(#dg-cross-0)"' in cross and "#F59E0B" in cross, "cross-repo evidenziato")
check("cross-repo config → android" in cross, "titolo cross-repo")
plain = re.search(r'<path class="edge" data-from="T-1-02" data-to="T-1-05".*?</path>', g, re.S).group(0)
check("stroke-dasharray" not in plain and 'marker-end="url(#dg-arrow-0)"' in plain, "arco stesso repo pieno")
check("· 6 task · 5 collegamenti · 3 cross-repo" in g, "riepilogo")
# layout topologico da sinistra a destra: config -> android -> ios -> ios -> hub
xs = {tid: node_x(g, tid)[0] for tid in colors}
check(xs["T-1-01"] < xs["T-1-02"] < xs["T-1-03"] < xs["T-1-04"] < xs["T-1-06"] and xs["T-1-05"] == xs["T-1-03"],
      "livelli topologici: %r" % xs)
check(node_x(g, "T-1-05")[1] < node_x(g, "T-1-03")[1], "righe ordinate per (repo, id)")
# legenda compatta: stati e collegamenti cross-repo
legend = g[g.index("</summary>"):g.index('<div class="scroll">')]
for label in ("done", "in corso", "in revisione", "lavorabili", "bloccati", "da correggere", "cross-repo", "dipendenza → task"):
    check(">%s</span>" % label in legend, "legenda " + label)
check("in integrazione" not in legend and "border-top:2px dashed #F59E0B" in legend, "legenda solo stati presenti + tratteggio")
# deterministico
check(render(project(chain, ["config", "android", "ios"])) .split("<header>")[1].split("</header>")[1] ==
      page.split("<header>")[1].split("</header>")[1], "rendering deterministico")

# AC-2: nessuna dipendenza e nessun repo fratello -> nessun grafo, nessun svg
none = render(project([task("T-2-01", "lavorabili"), task("T-2-02", "in_corso")]))
check("Grafo dipendenze" not in none and "<svg" not in none, "senza dipendenze nessun grafo")
check("Grafo dipendenze" not in render(project([])), "progetto vuoto")
# progetto multi-repo con task ma senza dipendenze: nodi raggruppati per repo, nessun arco
multi = graph(render(project([task("T-3-01", "lavorabili", "android"), task("T-3-02", "fatti", "ios")], ["android", "ios"])))
check(multi and nodes(multi.group(0)) == {"T-3-01": "lavorabili", "T-3-02": "fatti"} and not edges(multi.group(0)),
      "multi-repo senza dipendenze")
# progetto a repo singolo: niente etichetta hub, stato come etichetta, archi non cross
single = graph(render(project([task("T-4-01", "fatti"), task("T-4-02", "lavorabili", None, ["T-4-01"])])))
check(single and edges(single.group(0)) == [("edge", "T-4-01", "T-4-02")] and "cross-repo</span>" in single.group(0), "repo singolo")
check('font-size="11">lavorabili</text>' in single.group(0) and ">hub<" not in single.group(0), "etichetta stato")
check("· 0 cross-repo" in single.group(0), "nessun cross-repo")

# ID mancanti, auto-dipendenze, duplicati, depends_on come stringa e cicli: nessun loop infinito
odd = [
    task("T-5-01", "lavorabili", None, ["T-5-99", "T-5-01", "", None]),
    task("T-5-02", "bloccati", None, ["T-5-01", "T-5-01"]),
    task("T-5-03", "bloccati", None, ["T-5-04"]),
    task("T-5-04", "bloccati", None, ["T-5-03"]),
    task("T-5-05", "bloccati", None, depends_on="T-5-04, T-5-02"),
    {"id": None, "section": "fatti"}, {"title": "senza id"},
]
o = graph(render(project(odd)))
check(o, "grafo con casi limite")
og = o.group(0)
check(set(nodes(og)) == {"T-5-01", "T-5-02", "T-5-03", "T-5-04", "T-5-05"}, "nodi casi limite: %r" % nodes(og))
check(sorted((a, b) for _, a, b in edges(og)) == [("T-5-01", "T-5-02"), ("T-5-02", "T-5-05"), ("T-5-03", "T-5-04"),
                                                    ("T-5-04", "T-5-03"), ("T-5-04", "T-5-05")], "archi casi limite")
check("Dipendenze verso ID non trovati: T-5-99 → T-5-01" in og, "ID mancante segnalato")
check("Dipendenze circolari (o a valle di un ciclo): T-5-03, T-5-04, T-5-05" in og, "ciclo segnalato")
level, cyclic = bv.graph_levels({"a", "b", "c"}, [("a", "b"), ("b", "c"), ("c", "a")])
check(sorted(cyclic) == ["a", "b", "c"] and set(level) == {"a", "b", "c"}, "graph_levels su un ciclo puro")

# molti nodi: layout deterministico, svg con dimensioni esplicite, sezione chiusa oltre la soglia
many = [task("T-6-%02d" % i, "fatti" if i % 2 else "lavorabili", None, ["T-6-%02d" % (i - 1)] if i % 5 != 1 else [])
        for i in range(1, 61)]
big = graph(render(project(many)))
check(big and big.group(1) is None, "oltre %d nodi la sezione parte chiusa" % bv.GRAPH_OPEN_MAX)
check(len(nodes(big.group(0))) == 60, "tutti i nodi")
w = int(re.search(r'<svg [^>]*width="(\d+)"', big.group(0)).group(1))
check(w == 2 * bv.GRAPH_PAD + 5 * bv.GRAPH_NODE_W + 4 * bv.GRAPH_COL_GAP, "larghezza = 5 livelli: %d" % w)
check(big.group(0) == graph(render(project(list(reversed(many))))).group(0), "ordine dei dati irrilevante")

# spec chiuse: i loro task restano fuori, salvo come dipendenza diretta di un task incluso
closed_specs = [{"id": "SPEC-1", "status": "frozen", "tasks_total": 1, "tasks_done": 0},
                {"id": "SPEC-0", "status": "done", "tasks_total": 3, "tasks_done": 3}]
hist = [task("T-0-01", "fatti", None, [], "SPEC-0"), task("T-0-02", "fatti", None, ["T-0-01"], "SPEC-0"),
        task("T-0-03", "fatti", None, ["T-0-02"], "SPEC-0"), task("T-1-01", "lavorabili", None, ["T-0-03"])]
h = graph(render(project(hist, specs=closed_specs)))
check(h and set(nodes(h.group(0))) == {"T-0-03", "T-1-01"}, "spec chiuse: %r" % (h and nodes(h.group(0))))
check(graph(render(project(hist[:3], specs=closed_specs))) is None, "solo storia chiusa: nessun grafo")

# filtro ?repo=: task del repo scelto + dipendenze e dipendenti diretti degli altri repo
ents = project(chain, ["config", "android", "ios"])
f = graph(render(ents, {"repo": ["android"]})).group(0)
check(set(nodes(f)) == {"T-1-01", "T-1-02", "T-1-03", "T-1-05"}, "filtro android: %r" % nodes(f))
check(("edge cross", "T-1-01", "T-1-02") in edges(f) and ("edge cross", "T-1-02", "T-1-03") in edges(f), "cross-repo conservati")
check("Filtro repo android" in f, "nota filtro")
fh = graph(render(ents, {"repo": ["hub"]})).group(0)
check(set(nodes(fh)) == {"T-1-04", "T-1-06"}, "filtro hub: %r" % nodes(fh))
check(graph(render(ents, {"repo": ["nope"]})).group(0) == g, "repo non valido = Tutti")

# XSS: id, titoli, repo e dipendenze con markup sono escapati
evil = [task("T-7-01\"><img src=x onerror=1>", "fatti", "<script>alert(1)</script>"),
        task("T-7-02", "in_corso", "<b>r</b>", ["T-7-01\"><img src=x onerror=1>", "<i>missing</i>"],
             title="<svg onload=alert(1)>")]
x = render(project(evil, ["<script>alert(1)</script>", "<b>r</b>"]))
xg = graph(x).group(0)
check("<img" not in x and "<b>r</b>" not in x and "<i>missing" not in x and "<svg onload" not in x, "markup non escapato")
check("&lt;svg onload=alert(1)&gt;" in xg and "&lt;i&gt;missing&lt;/i&gt;" in xg and "&quot;&gt;&lt;img" in xg, "dati escapati")
check(len(edges(xg)) == 1 and edges(xg)[0][0] == "edge cross", "arco con id escapato")

# più progetti nella stessa pagina: marker con id distinti
two = bv.render_page(project(chain, ["config", "android", "ios"]) + project(chain, ["config", "android", "ios"]), 20)
check('id="dg-arrow-0"' in two and 'id="dg-arrow-1"' in two and 'url(#dg-cross-1)' in two, "marker per progetto")
PY

# Via HTTP la CSP resta senza script e il grafo arriva nella pagina.
TZ=UTC BV="$BV" python3 - <<'PY' || fail "server GET con grafo"
import importlib.util, os, sys, threading, urllib.request
sys.dont_write_bytecode = True
spec = importlib.util.spec_from_file_location("board_view", os.environ["BV"])
bv = importlib.util.module_from_spec(spec); spec.loader.exec_module(bv)
class Cache:
    def get(self):
        return [{"folder": "/x/p", "data": {"source": {}, "sections": {"lavorabili": ["T-2"]}, "specs": [],
                 "tasks": [{"id": "T-1", "section": "fatti", "repo": "config"},
                           {"id": "T-2", "section": "lavorabili", "repo": "ios", "depends_on": ["T-1"]}],
                 "repos": [{"name": "config"}, {"name": "ios"}]}}]
srv = bv.ThreadingHTTPServer(("127.0.0.1", 0), bv.make_handler(Cache(), 20))
threading.Thread(target=srv.serve_forever, daemon=True).start()
try:
    r = urllib.request.urlopen("http://127.0.0.1:%d/?repo=ios" % srv.server_address[1])
    body = r.read().decode()
    csp = r.headers["Content-Security-Policy"]
finally:
    srv.shutdown(); srv.server_close()
assert "script-src 'self'" in csp and "connect-src 'self'" in csp and "unsafe-inline" not in csp.split("script-src")[1].split(";")[0], csp
assert "Grafo dipendenze" in body and '<path class="edge cross" data-from="T-1" data-to="T-2"' in body, "grafo via HTTP"
assert '<script src="/board.js" defer></script>' in body
assert "<script" not in body.replace('<script src="/board.js" defer></script>', "").lower()
PY

printf 'OK: board-view grafo dipendenze (SVG inline, stati, frecce cross-repo, casi limite)\n'
