#!/usr/bin/env bash
# SPEC-026 / T-026-01: dettaglio multi-repo in board-view.py (Repo fratelli, pill repo su Spec e Chi lavora,
# filtro ?repo= combinabile con done_sort/done_author). Autonomo: dati sintetici, niente repository né rete.
set -euo pipefail

HERE="$(cd "$(dirname "$0")/.." && pwd)"
BV="$HERE/tools/board-view.py"
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

python3 -m py_compile "$BV" || fail "py_compile board-view.py"
rm -rf "$HERE/tools/__pycache__" 2>/dev/null || true
cmp -s "$BV" "$HERE/scaffold/common/tools/board-view.py" || fail "board-view.py diverge dallo scaffold"
if grep -qE '<script[^>]*>[^<]' "$BV"; then fail "board-view.py contiene script inline"; fi

TZ=UTC BV="$BV" python3 - <<'PY' || fail "rendering multi-repo board-view.py"
import importlib.util, os, re, sys
sys.dont_write_bytecode = True
spec = importlib.util.spec_from_file_location("board_view", os.environ["BV"])
bv = importlib.util.module_from_spec(spec); spec.loader.exec_module(bv)
def check(cond, msg):
    if not cond: sys.exit("FAIL: " + msg)

def task(tid, section, repo="", owner="", branch="", spec="SPEC-1", **kw):
    return dict({"id": tid, "title": "titolo " + tid, "spec": spec, "section": section, "status": section,
                 "repo": repo, "owner": owner, "branch": branch}, **kw)
tasks = [
    task("T-1-01", "in_corso", "android", "ann@mac", "task/T-1-01-a", claimed_at="2026-12-10T10:00Z", estimate="30m",
         estimated_end="2026-12-10T10:30Z"),
    task("T-1-02", "in_revisione", "android", "bob@mac", "task/T-1-02-b"),
    task("T-1-03", "lavorabili", "android"),
    task("T-1-04", "bloccati", "ios"),
    task("T-1-05", "da_correggere", "ios", "ann@mac", "task/T-1-05-c"),
    task("T-1-06", "in_corso", "", "cid@mac", "task/T-1-06-hub"),
    task("T-1-07", "fatti", "android", "ann@mac", completed_at="2026-12-01T10:00Z"),
    task("T-1-08", "fatti", "ios", "bob@mac", completed_at="2026-12-02T10:00Z"),
    task("T-1-09", "fatti", "", "ann@mac", completed_at="2026-12-03T10:00Z"),
    task("T-2-01", "lavorabili", "ios", spec="SPEC-2"),
    task("T-3-01", "lavorabili", "", spec="SPEC-3"),
]
sections = {}
for t in tasks: sections.setdefault(t["section"], []).append(t["id"])
repos = [{"name": "android", "base_branch": "main", "finish_mode": "pr", "prs": {"available": True, "provider": "github"}},
         {"name": "ios", "base_branch": "develop", "finish_mode": "merge", "prs": {"available": False}}]
specs = [{"id": "SPEC-1", "title": "uno", "status": "frozen", "lane": "corrente", "tasks_total": 9, "tasks_done": 3},
         {"id": "SPEC-2", "title": "due", "status": "frozen", "lane": "corrente", "tasks_total": 1, "tasks_done": 0},
         {"id": "SPEC-3", "title": "tre", "status": "frozen", "lane": "corrente", "tasks_total": 1, "tasks_done": 0}]
data = {"source": {}, "sections": sections, "tasks": tasks, "repos": repos, "specs": specs}
entries = [{"folder": "/x/prog", "data": data}]
def render(query=None, ents=entries):
    page = bv.render_page(ents, 20, query)
    check("<script" not in page.replace('<script src="/board.js" defer></script>', "").lower(), "script inline presente")
    return page
def box(page, title):
    m = re.search(r"<h2>%s</h2>(.*?)</section>" % title, page, re.S)
    check(m, "box %s assente" % title)
    return m.group(1)
def sec(page, title):
    start = page.index(title + " ")
    return page[start:page.index("</section>", start)]
def ids(text):
    return re.findall(r"T-\d+-\d+", re.sub(r'href="[^"]*"', "", text))

page = render()
# AC-1: Repo fratelli
rf = box(page, "Repo fratelli")
android = rf[rf.index(">android<"):rf.index(">ios<")]
ios = rf[rf.index(">ios<"):]
for label, n in (("in corso", 1), ("in revisione", 1), ("lavorabili", 1), ("bloccati", 0)):
    check(">%s %d<" % (label, n) in android, "android %s %d" % (label, n))
for label, n in (("in corso", 0), ("in revisione", 0), ("lavorabili", 1), ("bloccati", 1)):
    check(">%s %d<" % (label, n) in ios, "ios %s %d" % (label, n))
for text in ("task/T-1-01-a", "ann@mac", "T-1-01", "task/T-1-02-b", "bob@mac", "T-1-02"):
    check(text in android, "branch android: " + text)
check("T-1-03" not in android and "T-1-07" not in android, "solo i branch attivi")
for text in ("task/T-1-05-c", "ann@mac", "T-1-05", "da_correggere"):
    check(text in ios, "branch ios: " + text)
check("task/T-1-06-hub" not in rf, "il task hub non è in un repo fratello")
# AC-1: Spec con pill repo
sp = box(page, "Spec")
row = lambda sid: sp[sp.index(sid):].split('<div class="bar"')[0]
check("repo android" in row("SPEC-1") and "repo ios" in row("SPEC-1") and "repo hub" in row("SPEC-1"), "pill repo SPEC-1")
check("repo ios" in row("SPEC-2") and "repo android" not in row("SPEC-2") and "repo hub" not in row("SPEC-2"), "pill repo SPEC-2")
check("repo hub" in row("SPEC-3") and "repo ios" not in row("SPEC-3"), "pill repo SPEC-3")
# AC-1: Chi lavora
cw = box(page, "Chi lavora")
line = re.search(r"T-1-01</span>(.*?)</div>", cw, re.S).group(1)
for text in ("repo android", "task/T-1-01-a", "preso", "da ", "stima 30m", "fine ~"):
    check(text in line, "Chi lavora T-1-01: " + text)
line = re.search(r"T-1-06</span>(.*?)</div>", cw, re.S).group(1)
check("task/T-1-06-hub" in line and "repo " not in line, "Chi lavora senza repo: " + line)
# Senza repos: nessuna barra, nessuna pill repo hub, nessun box
plain = render(ents=[{"folder": "/x/p", "data": dict(data, repos=[])}])
check("Repo fratelli" not in plain and 'href="?repo=' not in plain and "repo hub" not in plain, "senza repos nessuna UI multi-repo")

# AC-2: barra filtro
bar = page[page.index(">Repo<"):page.index("</div>", page.index(">Repo<"))]
check('aria-current="true">Tutti<' in bar, "Tutti attivo di default")
for name in ("hub", "android", "ios"):
    check('href="?repo=%s">%s<' % (name, name) in bar, "link repo " + name)
check(page.index(">Repo<") < page.index('class="kpis"'), "barra in cima al progetto")
check('http-equiv="refresh"' not in page and '<script src="/board.js" defer></script>' in page, "live polling")
for q, expect in (({"repo": ["android"]}, ["T-1-01", "T-1-02", "T-1-03", "T-1-07"]),
                  ({"repo": ["ios"]}, ["T-1-04", "T-1-05", "T-1-08", "T-2-01"]),
                  ({"repo": ["hub"]}, ["T-1-06", "T-1-09", "T-3-01"])):
    p = render(q)
    main = p[p.index('<div class="main">'):p.index('<div class="side">')]
    got = sorted(set(ids(main)))
    check(got == sorted(expect), "filtro %r: %r" % (q, got))
    check('aria-current="true">%s<' % q["repo"][0] in p, "pill attiva " + q["repo"][0])
# i box laterali restano completi
check("T-1-06" in box(render({"repo": ["android"]}), "Chi lavora"), "Chi lavora non filtrato")
# Tutti = nessun filtro
check(sorted(set(ids(render({"repo": [""]})[render({"repo": [""]}).index('<div class="main">'):]))) ==
      sorted(set(ids(page[page.index('<div class="main">'):]))), "Tutti = default")

# Filtro combinato repo + done_sort + done_author
p = render({"repo": ["android"], "done_sort": ["alpha"], "done_author": ["ann@mac"]})
check('href="?repo=ios&amp;done_sort=alpha&amp;done_author=ann%40mac">ios<' in p, "barra repo preserva done_sort/done_author")
check('href="?repo=android&amp;done_sort=author&amp;done_author=ann%40mac"' in p, "link vista preserva repo e autore")
check('href="?repo=android&amp;done_sort=alpha">Tutti<' in p, "link autore Tutti preserva repo e vista")
check('href="?done_sort=alpha&amp;done_author=ann%40mac">Tutti<' in p, "link Tutti-repo preserva vista e autore")
check('href="?repo=hub&amp;done_sort=alpha&amp;done_author=ann%40mac">hub<' in p, "link hub preserva vista e autore")
done = sec(p, "Fatti")
got = sorted(set(ids(done)))
check(got == ["T-1-07"], "fatti filtrati per repo e autore: %r" % got)

# Valori invalidi / XSS: ricadono su Tutti, nulla di non escapato
for bad in ("<script>alert(1)</script>", "nope", "ANDROID", "android\"onmouseover=\"x", "../etc", "javascript:alert(1)"):
    p = render({"repo": [bad], "done_sort": ["<u>zz"], "done_author": ["<i>x"]})
    check("<script" not in p.replace('<script src="/board.js" defer></script>', "").lower() and "<u>zz" not in p and "<i>x" not in p and "onmouseover" not in p.replace("&quot;", ""), "XSS " + bad)
    check('aria-current="true">Tutti<' in p, "repo invalido → Tutti: " + bad)
    check(sorted(set(ids(p[p.index('<div class="main">'):p.index('<div class="side">')]))) ==
          sorted(set(ids(page[page.index('<div class="main">'):page.index('<div class="side">')]))), "invalido = default")
# Repo di un altro progetto non vale in questo (nome sconosciuto)
check('aria-current="true">Tutti<' in render({"repo": ["web"]}), "repo sconosciuto → Tutti")
# Nomi con markup nei dati: escapati
evil = dict(data, repos=[{"name": "<script>x</script>", "base_branch": "m", "finish_mode": "pr"}],
            tasks=[task("T-9-01", "in_corso", "<script>x</script>", "o@m", "<b>br</b>")],
            sections={"in_corso": ["T-9-01"]}, specs=[])
p = render({"repo": ["<script>x</script>"]}, [{"folder": "/x/e", "data": evil}])
check("&lt;script&gt;x&lt;/script&gt;" in p and "&lt;b&gt;br&lt;/b&gt;" in p, "dati escapati")
PY

# Il server inoltra la query string alla pagina e il refresh la conserva (la pagina non ha script).
TZ=UTC BV="$BV" python3 - <<'PY' || fail "server GET ?repo="
import importlib.util, os, sys, threading, urllib.request
sys.dont_write_bytecode = True
spec = importlib.util.spec_from_file_location("board_view", os.environ["BV"])
bv = importlib.util.module_from_spec(spec); spec.loader.exec_module(bv)
class Cache:
    def get(self):
        return [{"folder": "/x/p", "data": {"source": {}, "sections": {"in_corso": ["T-1"]},
                 "tasks": [{"id": "T-1", "section": "in_corso", "repo": "ios"}, {"id": "T-2", "section": "in_corso", "repo": "web"}],
                 "repos": [{"name": "ios"}, {"name": "web"}]}}]
srv = bv.ThreadingHTTPServer(("127.0.0.1", 0), bv.make_handler(Cache(), 20))
threading.Thread(target=srv.serve_forever, daemon=True).start()
try:
    r = urllib.request.urlopen("http://127.0.0.1:%d/?repo=ios&done_sort=alpha" % srv.server_address[1])
    body = r.read().decode()
    csp = r.headers["Content-Security-Policy"]
finally:
    srv.shutdown(); srv.server_close()
assert csp == "default-src 'none'; script-src 'self'; style-src 'unsafe-inline'; connect-src 'self'; form-action 'self'; frame-ancestors 'none'; base-uri 'none'", csp
assert "T-1" in body.split('<div class="side">')[0] and "T-2" not in body.split('<div class="side">')[0].split('class="main"')[1], "filtro via HTTP"
assert 'http-equiv="refresh"' not in body and '<script src="/board.js" defer></script>' in body
assert "<script" not in body.replace('<script src="/board.js" defer></script>', "").lower()
PY

printf 'OK: board-view multi-repo (Repo fratelli, pill Spec/Chi lavora, filtro ?repo=)\n'
