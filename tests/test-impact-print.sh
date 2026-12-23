#!/usr/bin/env bash
# T-048-13: esportazione PNG e stampa PDF dell'Explorer su Git sintetico. Controlli statici sul documento (pulsanti
# nascosti senza JS, foglio di stampa, tabella lunga, nessuna rete) e, se node è disponibile, esecuzione dello script
# con un DOM finto costruito dal documento reale: percorso PNG (titolo, periodo, filtri, fonti, legenda, limiti,
# download), assenza del canvas e testo del foglio di stampa. Nessun browser: PNG e PDF reali restano al collaudo
# T-048-17.
# node non è un requisito del task: se manca, la prova dello script NON gira e il test lo dichiara su stderr
# ("PROVA SALTATA") ma esce 0. Con IMPACT_REQUIRE_NODE=1 la mancanza è un errore.
set -euo pipefail
cd "$(dirname "$0")/.."
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null GIT_ALLOW_PROTOCOL=''
python3 -B - <<'PY'
import html as htmllib
import json
import os
import re
import shutil
import sys
from pathlib import Path
from subprocess import check_output, run
from tempfile import TemporaryDirectory
from time import monotonic

from tools import impact_export as export
from tools.impact_snapshot import build_snapshot

SID, A = 'SPEC-001', 'T-001-01'
TOKEN = 'ghp_' + 'a1B2c3D4e5' * 4
PROJECT = f'/Users/mario/progetto GITHUB_TOKEN={TOKEN}'
FILES = [f'app/modulo{n:02d}/servizio.py' for n in range(45)]  # tabella lunga: una riga per file dichiarato


def git(*args):
    return check_output(['git', '-c', 'user.name=test', '-c', 'user.email=test@example.org',
                         '-c', 'core.hooksPath=/dev/null', *args], cwd=root, text=True).strip()


def write(path, value):
    file = root / path
    file.parent.mkdir(parents=True, exist_ok=True)
    file.write_text(value, encoding='utf-8')


def commit():
    git('add', '--', *(p.name for p in root.iterdir() if p.name != '.git'))
    git('commit', '-qm', 'fixture')
    return git('rev-parse', 'HEAD')


def manifest(status):
    date = '' if status == 'draft' else '2026-12-21T15:16Z'
    write(f'specs/{SID}.md', f'---\nid: {SID}\nstatus: {status}\nfrozen_at: {date}\n---\n## Obiettivo\nDemo\n')


with TemporaryDirectory() as folder:
    root = Path(folder).resolve() / 'mono'
    root.mkdir()
    git('init', '-q', '-b', 'develop')
    write('.taskflow', 'BASE_BRANCH=develop\nAGENTIC=0\n')
    manifest('draft')
    commit()
    manifest('frozen')
    write(f'tasks/{SID}/{A}.md', f'---\nid: {A}\nspec: {SID}\nstatus: todo\ntitle: Demo\n---\n## File toccati\n'
          + ''.join(f'- `{file}`\n' for file in FILES))
    commit()
    for file in FILES[:5]:
        write(file, 'x = 1\n')
    commit()
    board = dict(source=dict(ref='develop', base_ref='develop', commit=git('rev-parse', 'HEAD')),
                 specs=[dict(id=SID, title='Demo')], tasks=[dict(id=A, spec=SID)])
    model = build_snapshot(root, board, SID, deadline=monotonic() + 12)


repo = sorted({fact.identity.repo for row in model.comparison.rows for fact in (row.observed or row.planned,)})[0]
FILTERS = {'view': 'plan', 'repo': repo}
doc = export.render_export(model, project_name=PROJECT, filters=FILTERS)
assert doc == export.render_export(model, project_name=PROJECT, filters=FILTERS)
tag = re.compile(r'<[^>]*>')


def text(fragment):
    return htmllib.unescape(tag.sub('', fragment))


def element(ident):
    found = re.findall(rf'<[a-z]+ [^>]*id="{ident}"[^>]*>', doc)
    assert len(found) == 1, ident
    return found[0]


# AC-1: PNG dalla scena. Pulsanti e messaggio nascosti senza JavaScript, collegamento alla tabella sempre presente.
exportbox = element('ie-export')
assert ' hidden' in exportbox and 'role="group"' in exportbox, exportbox
assert re.findall(r'<button type="button" id="(ie-png|ie-print)">', doc) == ['ie-png', 'ie-print']
msg = doc[doc.index('<p id="ie-export-msg"'):]
msg = msg[:msg.index('</p>')]
assert ' hidden' in msg and 'role="status"' in msg and '<a href="#confronto">Vai alla tabella di confronto</a>' in msg
assert '<section id="confronto"' in doc and '<p id="ie-print-view" class="ie-print-only"></p>' in doc
# Un solo foglio di stile e uno script di esportazione, dopo quelli dei controlli e prima dei dati.
assert doc.count(export._SCRIPT) == 1 and doc.count(export._STYLE) == 1
assert doc.index(export._SCRIPT) < doc.index('<script type="application/json" id="ie-data">')
for needle in ("getContext('2d')", 'toBlob', "'image/png'", 'XMLSerializer', "'.ie-off'", 'createObjectURL', 'beforeprint'):
    assert needle in export._SCRIPT, needle
# Locale e minimizzato: niente rete né namespace (l'SVG serializzato lo aggiunge il browser) e nessuna scrittura.
assert not re.search(r'(?i)https?:|://|xmlns|\bwww\.|(?<!:)//[a-z]|@import|(?<![A-Za-z])url\(', export._SCRIPT + export._STYLE)
assert not re.search(r'(?i)\b(?:fetch|XMLHttpRequest|WebSocket|EventSource|sendBeacon|importScripts|import|eval)\s*\(',
                     export._SCRIPT)
assert not re.search(r'localStorage|sessionStorage|indexedDB|document\.cookie|\bopen\s*\(', export._SCRIPT)
for leak in (TOKEN, '/Users/mario', 'GITHUB_TOKEN='):
    assert leak not in doc, leak
print('AC-1: pulsante PNG e messaggio senza canvas con collegamento alla tabella, nascosti senza JavaScript; solo codice locale')

# AC-2: foglio di stampa. Il blocco @media print nasconde i controlli e non taglia contenuti.
block = doc[doc.index('@media print{'):]
block = block[:block.index('\n}\n')]
for rule in ('@page{size:A4 landscape;margin:12mm}', 'body{background:#fff;color:#000', 'thead{display:table-header-group}',
             'tr{break-inside:avoid}', '.scroll{overflow:visible', '.ie-viewport{overflow:visible;max-height:none',
             'table{min-width:0', 'overflow-wrap:anywhere', '.ie-scene{width:100%!important;max-height:165mm',
             'print-color-adjust:exact'):
    assert rule in block, rule
hidden = re.search(r'(\.skip[^{]*)\{display:none!important\}', block).group(1).split(',')
assert set(hidden) == {'.skip', 'nav[aria-label=Sezioni]', '#ie-toolbar', '#ie-status', '#ie-panel', '.ie-export'}, hidden
for kept in ('uso-interno', 'limiti', 'confronto', 'esplora'):
    assert not re.search(rf'#{kept}\b[^{{]*\{{[^}}]*display:none', block), kept
assert not re.search(r'overflow:hidden|position:fixed|nth-child|height:\d+(?:px|mm)(?!;)', block.replace('max-height:165mm', ''))
assert 'aria-label="Sezioni"' in doc and 'aria-label="Percorso"' in doc  # il percorso (progetto, spec, ramo) resta in stampa
# Tabella lunga: tutte le righe e le intestazioni nel documento, con righe non spezzate e intestazione ripetuta.
assert len(re.findall(r'<tr id="confronto-\d+"', doc)) == len(FILES) == 45 and '<thead>' in doc
# Periodo, provenienza e avvertenze si stampano: avviso interno, legenda con provenienza e dati parziali, limiti.
notice = doc[doc.index('<aside id="uso-interno"'):doc.index('</aside>')]
period = f'Stato attuale al {model.current.at}'
assert period in notice and 'Piano (Freeze)' in notice and '<dt>Fonti</dt>' in notice and 'Uso interno' in notice
svg = re.search(r'<svg .*?</svg>', doc, re.S).group(0)
assert 'Legenda' in svg and 'Provenienza:' in svg
assert model.comparison.partial and 'Attenzione: dati parziali o non confrontabili' in svg
limits = [text(li) for li in re.findall(r'<li>(.*?)</li>', doc[doc.index('<section id="limiti"'):])]
assert limits and all(limit for limit in limits)
print('AC-2: foglio di stampa senza controlli né tagli, intestazione ripetibile su 45 righe, periodo, provenienza e limiti presenti')

# Script: logica pura e DOM finto costruito dal documento reale.
CHECK = r'''
const assert = require('assert');
const scriptPath = process.argv[2];
const input = JSON.parse(require('fs').readFileSync(0, 'utf8'));

// Logica pura: caricata senza document, come nel test dei controlli.
const core = require(scriptPath);
const measure = (text) => text.length;
assert.deepEqual(core.wrapText('uno due tre quattro', 9, measure), ['uno due', 'tre', 'quattro']);
assert.deepEqual(core.wrapText('abcdefghij kl', 4, measure), ['abcd', 'efgh', 'ij', 'kl']);
assert.deepEqual(core.wrapText('', 10, measure), ['']);
const laid = core.layoutText([{style: 'title', text: 'a b'}, {style: 'body', text: 'c'}], 1, (t) => t.length);
assert.deepEqual(laid.rows.map((r) => [r.style, r.text]), [['title', 'a'], ['title', 'b'], ['body', 'c']]);
assert(laid.rows.every((r, i) => i === 0 || r.y > laid.rows[i - 1].y) && laid.height === 30 + 30 + 20);
assert.equal(core.fitScale(1000, 1000), 2);
assert(core.fitScale(8000, 8000) < 1 && 8000 * 8000 * core.fitScale(8000, 8000) ** 2 <= 16000000 + 1);
assert.equal(core.fileName('SPEC-048'), 'impact-explorer-SPEC-048.png');
assert.equal(core.fileName('/a b/<x>'), 'impact-explorer-a-b-x.png');
assert.equal(core.fileName(''), 'impact-explorer-vista.png');
assert.equal(core.viewDescription('Vista: A', []), 'Vista: A \u00b7 Filtri: nessuno');
assert.equal(core.viewDescription('Vista: A', ['Repository: r', 'Livello: L']), 'Vista: A \u00b7 Filtri: Repository: r; Livello: L');
assert.deepEqual(core.limitLines([], 2), ['Nessun limite dichiarato dal modello.']);
assert.deepEqual(core.limitLines(['a', 'b', 'c', 'd'], 2).slice(2), ['\u2026 e altri 2 limiti: vedere la sezione Limiti.']);
assert.equal(core.makeCanvas({createElement: () => ({})}), null);
assert.equal(core.makeCanvas({createElement: () => ({getContext: () => null, toBlob() {}})}), null);
assert.equal(core.makeCanvas({createElement: () => ({getContext: () => ({}), })}), null);
assert.notEqual(core.makeCanvas({createElement: () => ({getContext: () => ({}), toBlob() {}})}), null);

// DOM finto: stessi testi del documento esportato, nessuna rete.
const tick = () => new Promise((resolve) => setTimeout(resolve, 5));
function build({canvas = true, scene = true, blob = true, image = true} = {}) {
  const env = {texts: [], drawn: [], anchors: [], removed: [], attrs: {}, windowListeners: {}, printed: 0, el: {}};
  const node = (extra) => Object.assign({textContent: '', hidden: true, disabled: false, listeners: {},
    addEventListener(type, fn) { this.listeners[type] = fn; }}, extra);
  ['ie-status', 'ie-export', 'ie-png', 'ie-print', 'ie-export-msg', 'ie-export-text', 'ie-print-view']
    .forEach((id) => { env.el[id] = node({}); });
  env.el['ie-status'].textContent = 'Vista: Freeze \u00b7 3 di 45 elementi mostrati \u00b7 Selezione: nessuna';
  const ctx = {font: '', fillStyle: '', scale() {}, fillRect() {}, fillText(text) { env.texts.push(text); },
    measureText: (text) => ({width: text.length * 7}), drawImage(...args) { env.drawn.push(args); }};
  env.canvas = {getContext: () => ctx, toBlob(done) { done(blob ? {size: 1} : null); }};
  const clone = {attrs: {}, off: [{remove() { env.removed.push('off'); }}], style: 'width:200%',
    querySelectorAll: (sel) => (sel === '.ie-off' ? clone.off : []),
    setAttribute(name, value) { clone.attrs[name] = value; }};
  env.clone = clone;
  const svg = {getAttribute: () => input.viewBox, cloneNode: () => clone};
  const dts = input.rows.map(([name, value]) => ({textContent: name, nextElementSibling: {textContent: value}}));
  const selects = [{id: 'ie-repo', value: input.repo, options: [{textContent: 'Tutti'}, {textContent: input.repo}], selectedIndex: 1},
                   {id: 'ie-layer', value: '', options: [{textContent: 'Tutti'}], selectedIndex: 0}];
  const labels = {'ie-repo': 'Repository', 'ie-layer': 'Livello'};
  const lists = {'#uso-interno dt': dts, '#ie-toolbar select[data-filter]': selects,
                 '#limiti li': input.limits.map((textContent) => ({textContent}))};
  const singles = {h1: {textContent: input.title}, '#uso-interno h2': {textContent: input.noticeHeading},
                   '#uso-interno p': {textContent: input.noticeText}, 'svg.ie-scene': scene ? svg : null};
  global.document = {readyState: 'complete', body: {appendChild() {}},
    getElementById: (id) => env.el[id],
    querySelector(sel) {
      const label = /^label\[for="(.+)"\]$/.exec(sel);
      return label ? {textContent: labels[label[1]]} : singles[sel];
    },
    querySelectorAll: (sel) => lists[sel],
    createElement(tagName) {
      if (tagName === 'canvas') return canvas ? env.canvas : {getContext: () => null};
      const anchor = {click() { env.anchors.push(anchor); }, remove() {}};
      return anchor;
    }};
  global.window = {addEventListener(type, fn) { env.windowListeners[type] = fn; }, print() { env.printed += 1; }};
  global.Image = function () {
    const picture = this;
    Object.defineProperty(picture, 'src', {set(value) { picture.address = value;
      setTimeout(() => (image ? picture.onload() : picture.onerror()), 0); }});
  };
  global.XMLSerializer = function () { this.serializeToString = (node) => '<svg ' + JSON.stringify(node.attrs) + '/>'; };
  global.URL = {createObjectURL: () => 'blob:test', revokeObjectURL() {}};
  delete require.cache[require.resolve(scriptPath)];
  require(scriptPath);
  env.picture = () => env.drawn[0] && env.drawn[0][0];
  return env;
}

async function main() {
  const flat = (env) => env.texts.join(' ').replace(/\s+/g, ' ');
  // Percorso completo: tutto ciò che compare nel PNG arriva dal documento minimizzato.
  let env = build();
  assert.equal(env.el['ie-export'].hidden, false);
  assert.equal(env.el['ie-png'].disabled, false);
  assert.equal(env.el['ie-export-msg'].hidden, true);
  env.el['ie-png'].listeners.click();
  await tick();
  const text = flat(env);
  assert(text.includes(input.title), 'titolo');
  input.rows.filter(([name]) => !/^Filtri/.test(name)).forEach(([name, value]) => {
    assert(text.includes(name + ': ' + value), name);
  });
  assert(text.includes('Confronto con: Stato attuale al') && text.includes('Fonti: ') && text.includes('Piano (Freeze): '));
  assert(text.includes('Vista esportata: Vista: Freeze \u00b7 3 di 45 elementi mostrati \u00b7 Selezione: nessuna \u00b7 Filtri: Repository: ' + input.repo));
  assert(!text.includes('Filtri all'), 'i filtri iniziali non si ripetono: vale la vista esportata');
  assert(text.includes(input.noticeHeading + ': ' + input.noticeText));
  assert(text.includes('Limiti') && input.limits.every((limit) => text.includes('\u2022 ' + limit)));
  assert(!/\/Users|ghp_|GITHUB_TOKEN=/.test(text), 'nessun testo riservato nel PNG');
  assert.deepEqual(env.removed, ['off'], 'i nodi nascosti dai filtri non entrano nell\u2019immagine');
  const [, , width, height] = input.viewBox.split(' ').map(Number);
  assert.deepEqual(env.clone.attrs, {width, height, style: 'width:' + width + 'px;height:' + height + 'px'});
  assert.equal(env.drawn.length, 1);
  assert(env.picture().address.startsWith('data:image/svg+xml;charset=utf-8,'), 'scena come immagine locale, senza rete');
  assert(env.canvas.width > 0 && env.canvas.height > 0);
  assert.equal(env.anchors.length, 1);
  assert.equal(env.anchors[0].download, 'impact-explorer-SPEC-001.png');
  assert.equal(env.anchors[0].href, 'blob:test');
  assert.equal(env.el['ie-export-text'].textContent, 'Immagine impact-explorer-SPEC-001.png scaricata.');
  // Stampa: pulsante e testo della vista, ripulito dopo la stampa.
  env.el['ie-print'].listeners.click();
  assert.equal(env.printed, 1);
  env.windowListeners.beforeprint();
  assert.equal(env.el['ie-print-view'].textContent,
    'Vista stampata: Vista: Freeze \u00b7 3 di 45 elementi mostrati \u00b7 Selezione: nessuna \u00b7 Filtri: Repository: ' + input.repo);
  env.windowListeners.afterprint();
  assert.equal(env.el['ie-print-view'].textContent, '');

  // Senza canvas o senza scena: PNG disattivato, messaggio e stampa ancora disponibile.
  for (const options of [{canvas: false}, {scene: false}]) {
    env = build(options);
    assert.equal(env.el['ie-png'].disabled, true);
    assert.equal(env.el['ie-export-msg'].hidden, false);
    assert(env.el['ie-export-text'].textContent.startsWith('Esportazione PNG non disponibile') &&
      env.el['ie-export-text'].textContent.includes('La tabella resta disponibile'));
    assert.equal(env.el['ie-png'].listeners.click, undefined);
    assert.equal(env.el['ie-export'].hidden, false);
    env.el['ie-print'].listeners.click();
    assert.equal(env.printed, 1);
  }
  // Disegno rifiutato dal browser: messaggio, nessun download.
  for (const options of [{blob: false}, {image: false}]) {
    env = build(options);
    env.el['ie-png'].listeners.click();
    await tick();
    assert(env.el['ie-export-text'].textContent.startsWith('Immagine non generata'));
    assert.equal(env.el['ie-export-msg'].hidden, false);
    assert.equal(env.anchors.length, 0);
  }
  console.log('PNG: titolo, periodo, provenienza, filtri della vista, fonti, avviso, legenda (nella scena) e limiti; download locale');
  console.log('PNG senza canvas o scena: pulsante disattivato con messaggio e tabella raggiungibile; stampa e rifiuti del browser gestiti');
  console.log('ok');
}
main().catch((error) => { console.error(error); process.exit(1); });
'''
if shutil.which('node') is None:
    print('PROVA SALTATA: node assente, script di esportazione non eseguito; solo controlli statici. '
          'Impostare IMPACT_REQUIRE_NODE=1 per far fallire il test senza node.', file=sys.stderr)
    assert os.environ.get('IMPACT_REQUIRE_NODE') != '1', 'node richiesto (IMPACT_REQUIRE_NODE=1) ma assente'
    sys.exit(0)
dl = doc[doc.index('<dl>', doc.index('<aside id="uso-interno"')):doc.index('</dl>')]
notice_h2 = text(re.search(r'<h2 id="uso-interno-h">(.*?)</h2>', notice).group(1))
data = dict(title=text(re.search(r'<h1>(.*?)</h1>', doc).group(1)), viewBox=re.search(r'viewBox="([^"]+)"', svg).group(1),
            rows=[[text(k), text(v)] for k, v in re.findall(r'<dt>(.*?)</dt><dd>(.*?)</dd>', dl)],
            noticeHeading=notice_h2, noticeText=text(re.search(r'<p>(.*?)</p>', notice).group(1)),
            limits=limits, repo=repo)
assert data['rows'][0] == ['Progetto', '[percorso omesso] GITHUB_[credenziale omessa]'], data['rows'][0]
with TemporaryDirectory() as folder:
    script = Path(folder) / 'export.cjs'
    script.write_text(export._SCRIPT, encoding='utf-8')
    check = Path(folder) / 'check.cjs'
    check.write_text(CHECK, encoding='utf-8')
    done = run(['node', str(check), str(script)], input=json.dumps(data), text=True, capture_output=True, timeout=30)
    assert done.returncode == 0 and done.stdout.strip().endswith('ok'), done.stdout + done.stderr
print(done.stdout.strip().rsplit('\n', 1)[0])
PY
