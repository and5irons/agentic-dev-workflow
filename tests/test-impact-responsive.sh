#!/usr/bin/env bash
# T-048-22: correzioni dal collaudo in un browser reale (Chrome/Chromium headless via DevTools protocol, Node):
#   D-1 a 375 e 320 px nessuno scorrimento orizzontale della pagina (revisioni a capo, menu «Livello» nella larghezza),
#       tastiera e tabella funzionanti; D-4 con un filtro attivo conteggi di piani e blocchi uguali agli elementi
#       mostrati, nessun piano vuoto, PNG e stampa con gli stessi conteggi; D-5 il documento salvato non ha link alla
#       postazione e, riaperto da file con il server spento, non fa richieste oltre al file.
# Fixture Git sintetica e dashboard reale su 127.0.0.1; nessun progetto reale.
# Senza browser o senza Node con WebSocket la prova NON gira: lo dichiara su stderr ("PROVA SALTATA", nessun "OK")
# ed esce 0; con IMPACT_REQUIRE_BROWSER=1 la mancanza è un errore. IMPACT_CHROME indica un browser specifico.
set -euo pipefail
cd "$(dirname "$0")/.."
ROOT=$PWD
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null GIT_ALLOW_PROTOCOL=''

skip() {
    echo "PROVA SALTATA: test-impact-responsive NON eseguito ($1): nessun esito positivo." >&2
    [ "${IMPACT_REQUIRE_BROWSER:-0}" = 1 ] && exit 1
    exit 0
}
CHROME=''
for candidate in "${IMPACT_CHROME:-}" '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome' \
        google-chrome google-chrome-stable chromium chromium-browser chrome; do
    [ -n "$candidate" ] || continue
    if [ -x "$candidate" ] || command -v "$candidate" >/dev/null 2>&1; then CHROME=$candidate; break; fi
done
[ -n "$CHROME" ] || skip 'nessun Chrome o Chromium trovato'
command -v node >/dev/null 2>&1 || skip 'node non disponibile'
node -e 'process.exit(typeof WebSocket === "function" ? 0 : 1)' || skip 'node senza WebSocket globale (serve Node 22 o successivo)'

WORK=$(mktemp -d)
SERVER_PID=''
cleanup() { [ -n "$SERVER_PID" ] && kill "$SERVER_PID" 2>/dev/null || true; rm -rf "$WORK"; }
trap cleanup EXIT

# Fixture: hub con due repository fratelli, spec congelata con tre task (vedi docs/collaudi/SPEC-048-browser.md).
cat > "$WORK/server.py" <<'PY'
import importlib.util, json, sys, threading
from http.server import ThreadingHTTPServer
from pathlib import Path
from subprocess import check_output

FACTORY, WORK = Path(sys.argv[1]), Path(sys.argv[2])
SID = 'SPEC-001'


def git(root, *args):
    return check_output(['git', '-c', 'user.name=test', '-c', 'user.email=test@example.org',
                         '-c', 'core.hooksPath=/dev/null', *args], cwd=root, text=True).strip()


def write(root, path, text):
    f = root / path
    f.parent.mkdir(parents=True, exist_ok=True)
    f.write_text(text, encoding='utf-8')


def commit(root):
    git(root, 'add', '--', *(p.name for p in root.iterdir() if p.name != '.git'))
    git(root, 'commit', '-qm', 'fixture')
    return git(root, 'rev-parse', 'HEAD')


WORK.mkdir(parents=True, exist_ok=True)
hub, alpha, beta = WORK / 'demo-hub', WORK / 'alpha-service', WORK / 'beta-client'
for r in (hub, alpha, beta):
    r.mkdir()
    git(r, 'init', '-q', '-b', 'develop')
write(hub, '.taskflow', 'BASE_BRANCH=develop\nAGENTIC=0\nREPOS="alpha=../alpha-service beta=../beta-client"\n')
write(alpha, 'README.md', 'alpha\n'); a0 = commit(alpha)
write(beta, 'README.md', 'beta\n'); b0 = commit(beta)


def task(tid, repo, files, status='todo', **fields):
    extra = ''.join(f'{k}: {v}\n' for k, v in fields.items())
    write(hub, f'tasks/{SID}/{tid}.md', f'---\nid: {tid}\nspec: {SID}\nrepo: {repo}\nstatus: {status}\ntitle: Lavoro {tid}\n{extra}---\n'
          '## File toccati\n' + ''.join(f'- `{f}`\n' for f in files) + '## Criteri di accettazione\n- [ ] AC-1: criterio sintetico\n')


def manifest(status):
    date = '' if status == 'draft' else '2026-12-21T15:16Z'
    write(hub, f'specs/{SID}.md', f'---\nid: {SID}\ntitle: Esempio neutro\nstatus: {status}\nfrozen_at: {date}\n---\n## Obiettivo\nDati sintetici.\n')


manifest('draft'); commit(hub)
manifest('frozen')
T1, T2, T3 = 'T-001-01', 'T-001-02', 'T-001-03'
task(T1, 'alpha', ['app/orders.py', 'config/settings.json'])
task(T2, 'beta', ['client/view.py', 'client/legacy.py'], depends_on=T1)
task(T3, 'alpha', ['app/billing.py'], depends_on=T1)
commit(hub)
write(alpha, 'app/orders.py', 'class OrderService:\n    pass\n\n\nclass OrderRepository:\n    pass\n')
write(alpha, 'config/settings.json', '{"valore": "riservato-sintetico"}\n')
tip_a = commit(alpha)
write(beta, 'client/view.py', 'class ListView:\n    pass\n')
write(beta, 'client/extra.py', 'class ExtraView:\n    pass\n')
tip_b = commit(beta)
task(T1, 'alpha', ['app/orders.py', 'config/settings.json'], 'done', delivered_commit=tip_a, approved_commit=tip_a,
     delivery_base=a0, review_round=1, review_report=f'reviews/{T1}/round-1.json', depends_on='')
task(T2, 'beta', ['client/view.py', 'client/legacy.py'], 'changes-requested', delivered_commit=tip_b, delivery_base=b0,
     review_round=1, review_report=f'reviews/{T2}/round-1.json', depends_on=T1)
write(hub, f'reviews/{T1}/round-1.json', json.dumps(dict(task=T1, round=1, sha=tip_a, reviewer='rev', verdict='approve',
      criteria=[dict(id='AC-1', outcome='passato', evidence='Eseguito su dati sintetici')])))
write(hub, f'reviews/{T2}/round-1.json', json.dumps(dict(task=T2, round=1, sha=tip_b, reviewer='rev', verdict='changes',
      criteria=[dict(id='AC-1', outcome='fallito', evidence='Filtro non applicato')],
      quality_findings=[dict(severity='blocking', category='qualita', location='client/view.py', evidence='Rilievo sintetico')])))
tip_h = commit(hub)
data = dict(source=dict(ref='develop', base_ref='develop', kind='local', commit=tip_h),
            specs=[dict(id=SID, title='Esempio neutro', status='frozen', lane='develop', tasks_total=3, tasks_done=1)],
            tasks=[dict(id=T1, spec=SID, title='Lavoro T-001-01', section='fatti', status='done', repo='alpha'),
                   dict(id=T2, spec=SID, title='Lavoro T-001-02', section='changes', status='changes-requested', repo='beta'),
                   dict(id=T3, spec=SID, title='Lavoro T-001-03', section='todo', status='todo', repo='alpha')],
            sections={}, decisions=[], repos=[dict(name='alpha', base_branch='develop'), dict(name='beta', base_branch='develop')],
            fetched_at='2026-12-21T16:00Z')
tools = FACTORY / 'tools'
spec = importlib.util.spec_from_file_location('board_view_responsive', tools / 'board-view.py')
sys.path.insert(0, str(tools))
mod = importlib.util.module_from_spec(spec); spec.loader.exec_module(mod)
mod.read_board = lambda folder: dict(folder=str(hub), data=data)
cache = mod.Cache([str(hub)], 3600, auto_graphify=False)
httpd = ThreadingHTTPServer(('127.0.0.1', 0), mod.make_handler(cache, 3600, readonly=True))
print(httpd.server_port, flush=True)
httpd.serve_forever()
PY

cat > "$WORK/driver.mjs" <<'JS'
import { spawn } from 'node:child_process';
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';

const [chrome, port, serverPid, saved] = process.argv.slice(2);
const LIVE = `http://127.0.0.1:${port}/impact?project=0&spec=SPEC-001&tab=specs`;
let failures = 0, passes = 0;
function check(name, ok, detail = '') {
  if (ok) { passes++; console.log(`  ok   ${name}`); } else { failures++; console.log(`  FAIL ${name} ${detail}`); }
}

const dir = mkdtempSync(join(tmpdir(), 'impact-chrome-'));
const proc = spawn(chrome, ['--headless=new', '--remote-debugging-port=0', `--user-data-dir=${dir}`, '--disable-extensions',
  '--disable-background-networking', '--no-first-run', '--disable-gpu', 'about:blank'], { stdio: 'ignore' });
let debugPort;
for (let i = 0; i < 100 && !debugPort; i++) {
  await new Promise(r => setTimeout(r, 100));
  try { debugPort = readFileSync(join(dir, 'DevToolsActivePort'), 'utf8').split('\n')[0]; } catch {}
}
if (!debugPort) { proc.kill(); throw new Error('browser non avviato'); }
const { webSocketDebuggerUrl } = await (await fetch(`http://127.0.0.1:${debugPort}/json/version`)).json();
const ws = new WebSocket(webSocketDebuggerUrl);
await new Promise((res, rej) => { ws.onopen = res; ws.onerror = rej; });
let nextId = 0; const pending = new Map(); const events = [];
ws.onmessage = ev => {
  const msg = JSON.parse(ev.data);
  if (msg.id && pending.has(msg.id)) {
    const { res, rej } = pending.get(msg.id); pending.delete(msg.id);
    msg.error ? rej(new Error(msg.error.message)) : res(msg.result);
  } else events.push(msg);
};
const send = (method, params = {}, sessionId) => new Promise((res, rej) => {
  pending.set(++nextId, { res, rej }); ws.send(JSON.stringify({ id: nextId, method, params, sessionId }));
});
const { targetId } = await send('Target.createTarget', { url: 'about:blank' });
const { sessionId } = await send('Target.attachToTarget', { targetId, flatten: true });
const call = (method, params) => send(method, params, sessionId);
for (const domain of ['Page', 'Runtime', 'Network']) await call(`${domain}.enable`);

const sleep = ms => new Promise(r => setTimeout(r, ms));
async function evaluate(expression) {
  const r = await call('Runtime.evaluate', { expression, returnByValue: true, awaitPromise: true });
  if (r.exceptionDetails) throw new Error(r.exceptionDetails.exception?.description || r.exceptionDetails.text);
  return r.result.value;
}
function requests() {
  return events.filter(e => e.sessionId === sessionId && e.method === 'Network.requestWillBeSent').map(e => e.params.request.url);
}
async function open(url, width, height = 700) {
  await call('Emulation.setDeviceMetricsOverride', { width, height, deviceScaleFactor: 1, mobile: false });
  events.length = 0;
  await call('Page.navigate', { url });
  for (let i = 0; i < 100; i++) {
    await sleep(100);
    if (await evaluate('document.readyState') === 'complete' && await evaluate('document.body !== null')) return;
  }
  throw new Error(`pagina non caricata: ${url}`);
}
async function key(name, code, vk, text) {
  await call('Input.dispatchKeyEvent', { type: 'keyDown', key: name, code, windowsVirtualKeyCode: vk, text });
  await call('Input.dispatchKeyEvent', { type: 'keyUp', key: name, code, windowsVirtualKeyCode: vk });
}

// Elementi che escono dalla larghezza della finestra, esclusi i contenitori scorrevoli per costruzione (tabelle, scena, pannello).
const OVERFLOWING = `[...document.querySelectorAll('body *')].filter(n => !n.closest('svg,.scroll,.ie-viewport,.ie-panel')
  && n.getBoundingClientRect().width > 0 && n.getBoundingClientRect().right > document.documentElement.clientWidth + 0.5)
  .map(n => n.tagName.toLowerCase() + (n.id ? '#' + n.id : '') + ':' + Math.round(n.getBoundingClientRect().right))`;
const NO_HORIZONTAL_SCROLL = `[document.documentElement.scrollWidth, document.documentElement.clientWidth, innerWidth, ${OVERFLOWING}]`;

async function noHorizontalScroll(label, width) {
  // clientWidth è la larghezza della finestra senza l'eventuale barra di scorrimento verticale.
  const [scrollWidth, clientWidth, innerWidth, ...over] = (await evaluate(`JSON.stringify(${NO_HORIZONTAL_SCROLL})`).then(JSON.parse)).flat();
  check(`${label}: scrollWidth ${scrollWidth} = larghezza finestra ${clientWidth}`, innerWidth === width && scrollWidth === clientWidth);
  check(`${label}: nessun elemento oltre la larghezza`, over.length === 0, over.join(' '));
}

// ===== D-1: larghezza ridotta, con server attivo =====
for (const width of [375, 320]) {
  console.log(`--- ${width} px`);
  await open(LIVE, width);
  await noHorizontalScroll(`${width} px`, width);
  check(`${width} px: la tabella di confronto ha 11 righe`, await evaluate(`document.querySelectorAll('#confronto tbody tr').length`) === 11);
  // Tastiera: Tab raggiunge un link riga della tabella e Invio la seleziona.
  let reached = false;
  for (let i = 0; i < 120 && !reached; i++) {
    await key('Tab', 'Tab', 9);
    reached = await evaluate(`document.activeElement.matches('#confronto tbody th a')`);
  }
  check(`${width} px: Tab raggiunge i link della tabella`, reached);
  if (reached) {
    await key('Enter', 'Enter', 13, '\r');
    const status = await evaluate(`document.getElementById('ie-status').textContent`);
    check(`${width} px: Invio su una riga la seleziona`, !/Selezione: nessuna/.test(status), status);
  }
}

// ===== D-4: conteggi con filtro attivo (1440 px) =====
console.log('--- filtro Repository = beta, vista «Stato attuale»');
await open(LIVE, 1440, 900);
await evaluate(`(() => { document.querySelector('[data-view=observed]').click();
  const s = document.getElementById('ie-repo'); s.value = 'beta'; s.dispatchEvent(new Event('change', {bubbles: true})); })()`);
const COUNTS = `(() => {
  const shown = new Set([...document.querySelectorAll('#confronto tbody tr')].filter(tr => getComputedStyle(tr).display !== 'none').map(tr => tr.id));
  const elements = n => n + (n === 1 ? ' elemento' : ' elementi');
  const out = {rows: shown.size, layers: [], blocks: [], problems: []};
  document.querySelectorAll('g.ie-layer').forEach(g => {
    const off = getComputedStyle(g).display === 'none';
    const own = [...document.querySelectorAll('a.ie-block')].filter(a => a.dataset.plane === g.dataset.plane);
    const n = own.reduce((sum, a) => sum + a.dataset.rows.split(' ').filter(id => shown.has(id)).length, 0);
    const heading = g.querySelector('text.ie-heading').textContent;
    out.layers.push([g.dataset.plane, off, n, heading]);
    if (off !== (n === 0)) out.problems.push('piano ' + g.dataset.plane + (off ? ' nascosto con ' : ' disegnato con ') + n + ' elementi');
    if (!off && !heading.endsWith(' — ' + elements(n))) out.problems.push('titolo «' + heading + '» ≠ ' + elements(n));
  });
  document.querySelectorAll('a.ie-block').forEach(a => {
    if (getComputedStyle(a).display === 'none') return;
    const n = a.dataset.rows.split(' ').filter(id => shown.has(id)).length;
    const labels = [...a.querySelectorAll(':scope > text:not(.ie-badge-sign)')].map(t => t.textContent), line = labels[0];
    out.blocks.push(line);
    if (!/ — \\d+ elementi?$/.test(line) && n > 1) out.problems.push('etichetta senza conteggio: ' + line);
    else if (/ — \\d+ elementi?$/.test(line) && !line.endsWith(' — ' + elements(n))) out.problems.push('etichetta «' + line + '» ≠ ' + elements(n));
    const lines = labels.slice(1).join(' | ');
    const total = (lines.match(/Modifiche: ([^|]*)/) || [, ''])[1].split(', ').filter(Boolean).reduce((s, p) => s + parseInt(p), 0);
    if (n > 1 && total !== n) out.problems.push('riga Modifiche «' + lines + '» somma ' + total + ' ≠ ' + n);
  });
  return out;
})()`;
const counts = await evaluate(`JSON.stringify(${COUNTS})`).then(JSON.parse);
check('filtro: 4 righe mostrate in tabella', counts.rows === 4, JSON.stringify(counts));
check('filtro: conteggi di piani e blocchi uguali agli elementi mostrati, nessun piano vuoto', counts.problems.length === 0, counts.problems.join('; '));
check('filtro: il piano Configurazioni non è disegnato', counts.layers.some(l => l[0] === 'configurazioni' && l[1]), JSON.stringify(counts.layers));
const status = await evaluate(`document.getElementById('ie-status').textContent`);

// PNG: la scena serializzata per l'immagine ha gli stessi conteggi e nessun piano vuoto.
await evaluate(`(() => { window.__svg = ''; const ser = XMLSerializer.prototype.serializeToString;
  XMLSerializer.prototype.serializeToString = function (n) { const s = ser.call(this, n); window.__svg = s; return s; }; })()`);
await evaluate(`document.getElementById('ie-png').click()`);
for (let i = 0; i < 50 && !(await evaluate('window.__svg')); i++) await sleep(100);
const svg = await evaluate('window.__svg');
const headings = [...svg.matchAll(/class="ie-heading"[^>]*>([^<]*)</g)].map(m => m[1]).filter(t => / — \d+ element/.test(t));
const expected = counts.layers.filter(l => !l[1]).map(l => l[3]);
check('PNG: titoli dei piani e conteggi uguali a quelli mostrati', headings.join('|') === expected.join('|'), `${headings} <> ${expected}`);
check('PNG: nessun piano vuoto nella scena esportata', !svg.includes('data-plane="configurazioni"'));

// Stampa/PDF: stessa pagina con il foglio di stampa, stessi conteggi, e un PDF reale prodotto.
await call('Emulation.setEmulatedMedia', { media: 'print' });
const printed = await evaluate(`JSON.stringify(${COUNTS})`).then(JSON.parse);
check('stampa: conteggi uguali a quelli dello schermo', JSON.stringify(printed.layers) === JSON.stringify(counts.layers) && printed.problems.length === 0, printed.problems.join('; '));
const pdf = await call('Page.printToPDF', { landscape: true, preferCSSPageSize: true });
check('stampa: PDF generato', Buffer.from(pdf.data, 'base64').subarray(0, 4).toString() === '%PDF');
await call('Emulation.setEmulatedMedia', { media: '' });
check('filtro: riga di stato coerente con le righe mostrate', /4 di 11 elementi mostrati/.test(status), status);

// ===== D-5: documento salvato =====
console.log('--- documento salvato e riaperto a server spento');
const html = await (await fetch(LIVE)).text();
const markup = html.replace(/<script\b[^>]*>[\s\S]*?<\/script>/g, '');  // gli script sono solo logica locale: il controllo riguarda il markup
const hrefs = [...markup.matchAll(/\b(?:href|src|action|poster|data)\s*=\s*["']([^"']*)["']/gi)].map(m => m[1]);
check('documento: ogni riferimento è un frammento interno', hrefs.every(h => h.startsWith('#')), hrefs.filter(h => !h.startsWith('#')).join(' '));
check('documento: nessun <a href> verso la postazione', !/<a\b[^>]*href=["']\/(?!\/)/.test(markup));
check('documento: nessun URL assoluto, @import o url()', !/https?:\/\/|@import|url\((?!#)/i.test(markup.replace(/xmlns="[^"]*"/g, '')));
await open(LIVE, 1440, 900);
check('con la dashboard attiva il ritorno alla dashboard è presente', await evaluate(`!!document.querySelector('nav.ie-back a[href="/?tab=specs"]')`));
writeFileSync(saved, html);
process.kill(Number(serverPid));
await sleep(500);
let refused = false;
try { await fetch(`http://127.0.0.1:${port}/`, { signal: AbortSignal.timeout(2000) }); } catch { refused = true; }
check('server spento: connessione rifiutata', refused);
for (const width of [1440, 375, 320]) {
  const file = `file://${saved}`;
  await open(file, width, 900);
  const seen = requests();
  check(`file ${width} px: una sola richiesta, il file stesso`, seen.length === 1 && seen[0] === file, seen.join(' '));
  check(`file ${width} px: nessun ritorno alla dashboard`, await evaluate(`!document.querySelector('nav.ie-back, a[href^="/"]')`));
  check(`file ${width} px: scena attiva`, await evaluate(`document.getElementById('esplora').classList.contains('ie-active')`));
  if (width < 1000) await noHorizontalScroll(`file ${width} px`, width);
}

ws.close(); proc.kill(); await sleep(500);
rmSync(dir, { recursive: true, force: true, maxRetries: 5, retryDelay: 200 });
console.log(`${passes} controlli superati, ${failures} falliti`);
process.exit(failures ? 1 : 0);
JS

python3 -B "$WORK/server.py" "$ROOT" "$WORK/repos" > "$WORK/port" 2> "$WORK/server.err" &
SERVER_PID=$!; disown "$SERVER_PID"
for _ in $(seq 100); do [ -s "$WORK/port" ] && break; kill -0 "$SERVER_PID" 2>/dev/null || break; sleep 0.1; done
[ -s "$WORK/port" ] || { cat "$WORK/server.err" >&2; echo 'FAIL: server non avviato' >&2; exit 1; }
PORT=$(head -1 "$WORK/port")
curl -fsS "http://127.0.0.1:$PORT/" >/dev/null  # popola la cache come nell'uso reale
node "$WORK/driver.mjs" "$CHROME" "$PORT" "$SERVER_PID" "$WORK/impact-salvato.html"
SERVER_PID=''
echo 'OK: test-impact-responsive'
