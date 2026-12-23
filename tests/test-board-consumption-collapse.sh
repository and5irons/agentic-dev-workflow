#!/usr/bin/env bash
# SPEC-048 / T-048-27: il riepilogo consumi della dashboard è chiudibile e la scelta sopravvive al ricaricamento.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd -P)"

cmp -s "$ROOT/tools/board-view.py" "$ROOT/scaffold/common/tools/board-view.py" || {
  echo "ERRORE: tools/board-view.py e scaffold/common/tools/board-view.py differiscono" >&2; exit 1;
}
PYTHONDONTWRITEBYTECODE=1 python3 -m py_compile "$ROOT/tools/board-view.py"

JS_OUT="$(mktemp)"
trap 'rm -f "$JS_OUT"' EXIT

PYTHONDONTWRITEBYTECODE=1 python3 - "$ROOT/tools/board-view.py" "$JS_OUT" <<'PY'
import importlib.util, re, sys

spec = importlib.util.spec_from_file_location("board_view", sys.argv[1])
bv = importlib.util.module_from_spec(spec)
spec.loader.exec_module(bv)

AGENTS = 40
tasks = [{
    "id": "T-009-%02d" % n, "spec": "SPEC-009", "title": "Task %d" % n, "status": "done", "section": "fatti",
    "owner": "p%d/worker@host%d" % (n, n), "model": "gemini-4-neon", "tokens": 1000,
} for n in range(1, AGENTS + 1)]
data = {
    "schema": 1, "factory_version": "0.7.7", "offline": False, "layers": {}, "repos": [],
    "workers": {"agentic": True, "active": 0, "max": 100, "full": False},
    "source": {"ref": "origin/develop", "kind": "remote", "commit": "abc", "commit_time": "2026-12-16T09:00Z"},
    "fetched_at": "2026-12-16T09:00Z",
    "specs": [{"id": "SPEC-009", "title": "Molti agenti", "status": "done", "lane": "corrente",
               "tasks_total": AGENTS, "tasks_done": AGENTS}],
    "tasks": tasks, "sections": {"fatti": [t["id"] for t in tasks]},
    "decisions": [], "attention": [], "non_collegati": [],
}
page = bv.render_page([{"folder": "/tmp/demo", "data": data}], every=20, query={"tab": ["consumi"]})

# AC-1: <details> nativo, chiuso di default, riga di sintesi, contenuto completo nel DOM.
m = re.search(r'<details class="consumption-summary" data-persist-key="consumption-summary"([^>]*)>\s*<summary>(.*?)</summary>',
              page, re.S)
assert m, "Riepilogo consumi non è un <details class=consumption-summary> con <summary>"
assert "open" not in m.group(1).split(), "Il riepilogo deve essere compatto (chiuso) per impostazione predefinita"
summary = m.group(2)
assert "Riepilogo consumi" in summary, "Titolo assente nella summary"
assert "Token netti: <b>40.000</b>" in summary, "Token netti totali assenti nella riga di sintesi"
assert "Agenti: <b>%d</b>" % AGENTS in summary, "Numero di agenti assente nella riga di sintesi"
body = page[m.end():page.index("</details>", m.end())]
assert "Per modello:" in body and "Per persona:" in body and "Per agente / macchina:" in body, "Contenuto del riepilogo incompleto"
assert body.count("Agente / macchina") == AGENTS, "Mancano agenti nel contenuto del riepilogo"
assert "host%d" % AGENTS in body, "Agente assente dal contenuto del riepilogo"

# AC-2: nessuno script inline, persistenza in /board.js, altri tab intatti.
assert "<script src=\"/board.js\" defer></script>" in page
assert not re.search(r"<script(?![^>]*\bsrc=)", page), "Script inline nella pagina"
js = bv.BOARD_JS
assert 'details[data-persist-key]' in js and "localStorage.getItem" in js and "localStorage.setItem" in js
for call in ("localStorage.getItem", "localStorage.setItem"):
    assert re.search(r"try\s*\{[^}]*%s[^}]*\}\s*catch" % re.escape(call), js), "%s senza try/catch" % call
assert '"toggle"' in js, "Il cambio di stato non viene salvato"
assert "state-hash" in js and "data-poll-ms" in js and "window.location.reload()" in js, "Ricarica automatica alterata"
for tab in bv.PORTAL_TABS:
    assert "ptab-btn-%s" % tab in page or tab == "repos", "Tab %s assente" % tab
assert "panel-consumi" in page and "portal-active-consumi" in page
open(sys.argv[2], "w").write(js)
print("PASS: riepilogo consumi chiudibile (details, sintesi, contenuto, persistenza statica)")
PY

if command -v node >/dev/null 2>&1; then
  node - "$JS_OUT" <<'JS'
// Esegue BOARD_JS con un DOM minimo: il ripristino da localStorage non si perde al "ricaricamento".
const fs = require("fs");
const code = fs.readFileSync(process.argv[2], "utf8");
function load(store, throwing) {
  const box = { open: false, listeners: {}, getAttribute: () => "consumption-summary",
    addEventListener(ev, fn) { this.listeners[ev] = fn; } };
  const body = { getAttribute: () => "" };
  const storage = throwing
    ? { getItem() { throw new Error("negato"); }, setItem() { throw new Error("negato"); } }
    : { getItem: (k) => (k in store ? store[k] : null), setItem: (k, v) => { store[k] = v; } };
  const document = { body, hidden: false, activeElement: null,
    getElementById: () => null, addEventListener() {},
    querySelectorAll: (sel) => (sel === "details[data-persist-key]" ? [box] : []) };
  const window = { localStorage: storage, location: { hash: "" }, setInterval() {}, history: {} };
  new Function("window", "document", "fetch", code)(window, document, () => Promise.resolve());
  return box;
}
const assert = require("assert");
const store = {};
let box = load(store, false);
assert.strictEqual(box.open, false, "predefinito: chiuso");
box.open = true; box.listeners.toggle();
assert.strictEqual(store["adw-open:consumption-summary"], "1");
box = load(store, false);                       // ricaricamento automatico
assert.strictEqual(box.open, true, "aperto perso al ricaricamento");
box.open = false; box.listeners.toggle();
box = load(store, false);
assert.strictEqual(box.open, false, "chiuso perso al ricaricamento");
box = load({}, true);                           // localStorage negato: nessuna eccezione
box.open = true; box.listeners.toggle();
console.log("PASS: persistenza localStorage con ricaricamento e storage negato (node)");
JS
else
  echo "SKIP: node non disponibile, verifica di runtime del JavaScript non eseguita"
fi
