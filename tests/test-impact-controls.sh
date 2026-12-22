#!/usr/bin/env bash
# T-048-11: interazioni dell'Explorer su Git sintetico. Controlli statici sull'HTML composto
# (id univoci, controlli nascosti senza JS, dati incorporati coerenti con tabella e scena) e,
# se node è disponibile, esecuzione della logica pura dello script (selezione, filtri, livelli,
# zoom, reset) su blocchi e connettori reali. Nessuna rete e nessun browser: la prova
# interattiva a runtime resta a T-048-17.
# node non è un requisito del task (requires: git, python3): se manca, la parte AC-2 eseguita con node
# NON gira e il test lo dichiara in modo evidente su stderr ("PROVA SALTATA") ma esce 0. Per rendere la
# mancanza un errore (gate, CI) impostare IMPACT_REQUIRE_NODE=1.
set -euo pipefail
cd "$(dirname "$0")/.."
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null GIT_ALLOW_PROTOCOL=''
python3 -B - <<'PY'
import json
import os
import re
import shutil
import sys
import xml.etree.ElementTree as ET
from html.parser import HTMLParser
from pathlib import Path
from subprocess import check_output, run
from tempfile import TemporaryDirectory
from time import monotonic

from dataclasses import replace

from tools import impact_controls as controls
from tools.impact_controls import render_explorer
from tools.impact_links import Link, Links, Node
from tools.impact_page import _comparison_rows, render_page
from tools.impact_snapshot import build_snapshot
from tools.impact_sources import Fact

SID, A, B = 'SPEC-001', 'T-001-01', 'T-001-02'
HOSTILE = '<img src=x onerror=alert(1)>'
PATH, CONFIG, PLANNED = 'app/<u>&amp;.py', 'app/demo.json', 'app/plan_only.py'
PROJECT = '<script>alert(1)</script>\x00\u202e'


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
    write(f'specs/{SID}.md', f'---\nid: {SID}\nstatus: {status}\nfrozen_at: {date}\n'
          f'---\n## Obiettivo\nRisultato {HOSTILE} atteso\n')


def task(tid, files, status='todo', **fields):
    extra = ''.join(f'{key}: {value}\n' for key, value in fields.items())
    write(f'tasks/{SID}/{tid}.md', f'---\nid: {tid}\nspec: {SID}\nstatus: {status}\ntitle: {HOSTILE}\n{extra}'
          '---\n## File toccati\n' + ''.join(f'- `{file}`\n' for file in files))


class Document(HTMLParser):
    """Id, riferimenti interni, script e attributi nell'HTML generato."""

    def __init__(self, html):
        super().__init__(convert_charrefs=True)
        self.ids, self.refs, self.scripts, self.tags, self.stack = [], [], [], [], []
        self.feed(html)

    def handle_starttag(self, tag, attrs):
        attrs = dict(attrs)
        self.tags.append((tag, attrs))
        if 'id' in attrs:
            self.ids.append(attrs['id'])
        if tag == 'a' and attrs.get('href', '').startswith('#'):
            self.refs.append(attrs['href'][1:])
        for key in ('aria-labelledby', 'for'):
            if key in attrs:
                self.refs.append(attrs[key])
        if tag == 'script':
            self.scripts.append([attrs, ''])
            self.stack.append(tag)

    def handle_endtag(self, tag):
        if tag == 'script':
            self.stack.pop()

    def handle_data(self, data):
        if self.stack:
            self.scripts[-1][1] += data

    def find(self, ident):
        found = [attrs for tag, attrs in self.tags if attrs.get('id') == ident]
        assert len(found) == 1, ident
        return found[0]


with TemporaryDirectory() as folder:
    root = Path(folder).resolve() / 'mono'
    root.mkdir()
    git('init', '-q', '-b', 'develop')
    write('.taskflow', 'BASE_BRANCH=develop\nAGENTIC=0\n')
    manifest('draft')
    commit()
    manifest('frozen')
    task(A, [PATH, CONFIG, PLANNED])
    task(B, [PATH], depends_on=A)
    base = commit()
    write(PATH, 'class Demo: pass\nclass Second: pass\n')
    write(CONFIG, '{"segreto":"non mostrare"}')
    tip = commit()
    task(A, [PATH, CONFIG, PLANNED], 'done', delivered_commit=tip, approved_commit=tip, delivery_base=base)
    manifest('ready')
    commit()
    board = dict(source=dict(ref='develop', base_ref='develop', commit=git('rev-parse', 'HEAD')),
                 specs=[dict(id=SID, title='Demo')], tasks=[dict(id=t, spec=SID) for t in (A, B)])
    model = build_snapshot(root, board, SID, deadline=monotonic() + 12)

# Una relazione tecnica fra due componenti dello stesso piano, oltre alle appartenenze ai moduli.
facts = {f.identity.path: f for _, f, _ in _comparison_rows(model) if f.kind != 'configuration'}
imports = Fact(facts[PATH].identity, 'current', 'technical', 'imports', 'relation', 'observed', 'graphify-out/graph.json',
               'r' * 40)
edges = Links((), (Link(Node(facts[PATH].identity), Node(facts[PLANNED].identity), imports, 'directed'),), ())
model = replace(model, current=replace(model.current, links=edges))

html = render_explorer(model, project_name=PROJECT)
assert html == render_explorer(model, project_name=PROJECT)
doc = Document(html)

# Senza JavaScript restano scena e tabella: controlli e pannello sono nascosti, mai inerti a vista.
plain = render_page(model, project_name=PROJECT)
assert 'esplora' not in plain and 'ie-scene' not in plain and '<script' not in plain
for ident in ('ie-toolbar', 'ie-status', 'ie-panel'):
    assert 'hidden' in doc.find(ident), ident
assert 'ie-scene' in html and '<table>' in html and '<tr id="confronto-1">' in html
assert '<li><a href="#esplora">Esplora</a></li><li><a href="#sintesi">' in html
assert re.search(r'\[hidden\]\{display:none!important\}', controls.STYLE)

# Id univoci nel documento composto e ogni riferimento interno raggiunge un elemento.
assert len(doc.ids) == len(set(doc.ids)), sorted(i for i in set(doc.ids) if doc.ids.count(i) > 1)
assert not [ref for ref in doc.refs if ref not in doc.ids], [r for r in doc.refs if r not in doc.ids]

# Locale e sicuro: due script (JSON e logica), nessuna rete, nessun markup dal modello.
kinds = [attrs.get('type') for attrs, _ in doc.scripts]
assert kinds == [None, 'application/json'], kinds
code, blob = doc.scripts[0][1], doc.scripts[1][1]
assert code == controls.SCRIPT
for forbidden in ('innerHTML', 'outerHTML', 'insertAdjacent', 'eval(', 'Function(', 'fetch(', 'XMLHttpRequest',
                  'WebSocket', 'sendBeacon', 'document.write', 'localStorage', 'sessionStorage', 'location.href',
                  'location.reload', 'import(', 'http:', 'https:', '</script'):
    assert forbidden not in code, forbidden
assert not re.search(r'[<>&]', blob), 'JSON incorporato con caratteri di markup'
for tag, attrs in doc.tags:
    assert not any(k.startswith('on') or k in ('src', 'srcset') for k in attrs), (tag, attrs)
    assert not attrs.get('href', '#').startswith(('http', 'javascript', '//')), attrs
assert '<img' not in html and 'onerror=' not in html.replace('onerror=alert(1)&gt;', '')
assert '\x00' not in html and 'segreto' not in html

# Dati: stesse righe, stessi id e stessi esiti della tabella; prove che esistono davvero.
data = json.loads(blob)
table_ids = re.findall(r'<tr id="(confronto-\d+)">', html)
assert [r['id'] for r in data['rows']] == table_ids and len(table_ids) == 6
assert {r['status'] for r in data['rows']} == {'matched', 'not_observed', 'not_comparable'}
assert any(not r['observed'] for r in data['rows']) and all(r['planned'] or r['observed'] for r in data['rows'])
assert data['filters'] == {} and data['words']['status']['added'] == 'fuori piano' and data['words']['stage']['none'] == 'nessuno'
proofs = {p['id'] for items in data['proofs'].values() for p in items}
assert proofs and proofs <= set(doc.ids) and all(p.startswith('prove-') for p in proofs)
assert set(data['proofs']) <= {A, B} and all(set(r['tasks']) <= {A, B} for r in data['rows'])
by_path = {r['label']: r for r in data['rows']}
assert by_path[f'hub:{PLANNED}']['planned'] and not by_path[f'hub:{PLANNED}']['observed']
assert f'hub:{PATH}' in by_path  # testo con markup conservato come dato, mai interpretato

# Scena: blocchi, livelli e connettori espongono quanto serve a isolare e a riallineare.
svg = re.search(r'<svg .*?</svg>', html, re.S).group(0)
root_svg = ET.fromstring(svg.replace(' xmlns="http://www.w3.org/2000/svg"', '', 1))
layers = [g for g in root_svg.iter('g') if g.get('class') == 'ie-layer']
assert [g.get('data-plane') for g in layers] == ['moduli', 'componenti', 'configurazioni']
tops = [int(g.get('data-top')) for g in layers]
heights = [int(g.get('data-height')) for g in layers]
assert tops[0] == 0 and all(t + h == n for t, h, n in zip(tops, heights, tops[1:]))
legend, = [g for g in root_svg.iter('g') if g.get('class') == 'ie-legend']
assert int(legend.get('data-top')) == tops[-1] + heights[-1]
assert all(g.get('data-label') for g in layers)
blocks = [a for a in root_svg.iter('a')]
assert blocks and all(a.get('data-label') and a.get('data-plane') and a.get('data-rows') for a in blocks)
assert {row for a in blocks for row in a.get('data-rows').split()} == set(table_ids)
lines = [e for e in root_svg.iter('line') if e.get('data-from')]
by_id = {a.get('id'): a for a in blocks}
assert lines and all(e.get('data-from') in by_id and e.get('data-to') in by_id for e in lines)
for e in lines:
    same = by_id[e.get('data-from')].get('data-plane') == by_id[e.get('data-to')].get('data-plane')
    assert (e.get('data-plane') is not None) == same
assert any(e.get('data-plane') is None for e in lines) and any(e.get('data-plane') for e in lines)

# Controlli: periodi, filtri e livelli con valori presi dal modello, zoom e ritorno alla sintesi.
views = [(a['data-view'], a['aria-pressed']) for t, a in doc.tags if t == 'button' and 'data-view' in a]
assert views == [('all', 'true'), ('plan', 'false'), ('observed', 'false')]
assert re.search(r'data-view="observed" aria-pressed="false">Stato attuale<', html)
for ident, name in (('ie-repo', 'repo'), ('ie-status-filter', 'status'), ('ie-criticality', 'criticality'),
                    ('ie-layer', 'layer')):
    assert doc.find(ident)['data-filter'] == name and f'<label for="{ident}">' in html
assert '<option value="hub">hub</option>' in html and '<option value="non valutata">non valutata</option>' in html
assert '<option value="not_comparable">non confrontabile</option>' in html
for ident in ('ie-zoom-in', 'ie-zoom-out', 'ie-reset', 'ie-zoom-level', 'ie-panel-body', 'ie-panel-h', 'ie-data'):
    doc.find(ident)
assert 'Torna alla sintesi' in html and doc.find('ie-panel-h')['tabindex'] == '-1'
assert doc.find('ie-viewport')['tabindex'] == '0' and doc.find('ie-viewport')['role'] == 'region'
for rule in ('.ie-block.ie-selected', '.ie-related-line', 'focus-visible', 'max-width:60rem', 'tr.ie-selected-row'):
    assert rule in controls.STYLE, rule
for hook in ("'aria-current'", "'Escape'", "'hashchange'", "'ie-off'", "preventDefault"):
    assert hook in code, hook
# Selezione da tabella: anche il clic sul link riga (non solo hashchange), senza preventDefault sull'ancora.
click = re.search(r"document\.addEventListener\('click', function \(e\) \{(.*?)\n    \}\);", code, re.S).group(1)
assert "closest('tr th a')" in click and 'rowLinkAction' in click and 'dispatch(action)' in click
assert 'preventDefault' not in click
# Focus: Esc dal pannello e zoom al limite non lasciano il focus su body.
assert "panel.contains(document.activeElement)" in code and 'zoomOut.focus()' in code and 'zoomIn.focus()' in code
# Terminologia unica fra filtro, pannello, tabella e scena.
from tools import impact_scene
assert impact_scene._PLAN_WORDS == data['words']['status'] and 'aggiunto' not in data['words']['status'].values()
empty = replace(model, comparison=replace(model.comparison, rows=(), totals=()))
none = Document(render_explorer(empty, project_name='p'))
assert len(none.ids) == len(set(none.ids)) and none.find('ie-data') and not [r for r in none.refs if r not in none.ids]
print('AC-1: HTML composto con tabella e scena, controlli nascosti senza JS, id univoci e dati coerenti (controlli statici)')

# Logica pura dello script, eseguita da node sui blocchi e sui connettori della scena reale.
if shutil.which('node') is None:
    print('PROVA SALTATA: node assente, logica dello script (AC-2) non eseguita; solo controlli statici. '
          'Impostare IMPACT_REQUIRE_NODE=1 per far fallire il test senza node.', file=sys.stderr)
    assert os.environ.get('IMPACT_REQUIRE_NODE') != '1', 'node richiesto (IMPACT_REQUIRE_NODE=1) ma assente'
else:
    scene_model = dict(
        rows=data['rows'],
        blocks=[dict(id=a.get('id'), plane=a.get('data-plane'), rows=a.get('data-rows').split()) for a in blocks],
        lines=[dict(**{'from': e.get('data-from'), 'to': e.get('data-to')}) for e in lines],
        layers=[dict(plane=g.get('data-plane'), top=int(g.get('data-top')), height=int(g.get('data-height')))
                for g in layers])
    with TemporaryDirectory() as folder:
        script = Path(folder) / 'controls.cjs'
        script.write_text(code, encoding='utf-8')
        check = Path(folder) / 'check.cjs'
        check.write_text(r'''
const assert = require('assert');
const core = require(process.argv[2]);
const model = JSON.parse(require('fs').readFileSync(0, 'utf8'));
const {reduce, visible, focusOf, layout, rowLinkAction, proofsOf, INITIAL, ZOOMS} = core;
const step = (state, action) => reduce(state, action, model);
const block = (plane, n) => model.blocks.filter(b => b.plane === plane)[n];
const planned = model.rows.find(r => !r.observed).id;
const observed = model.rows.find(r => r.observed).id;
const total = model.rows.length;

// Stato iniziale: tutte le righe e tutti i blocchi, nessuna selezione.
let s = INITIAL;
assert.equal(visible(model, s).rows.length, total);
assert.equal(visible(model, s).blocks.length, model.blocks.length);
assert.equal(focusOf(model, s).rows.length, 0);

// Dal blocco del modulo alle righe, poi alla classe e alla prova: selezione e relazioni coerenti.
const mod = block('moduli', 0), klass = model.blocks.find(b => b.plane === 'componenti' && b.rows.length === 1);
s = step(s, {type: 'select', kind: 'block', id: mod.id});
let focus = focusOf(model, s);
assert.deepEqual(focus.selected, [mod.id]);
assert.equal(focus.rows.length, mod.rows.length);
assert(model.blocks.filter(b => b.plane === 'componenti').every(b => focus.related.includes(b.id)));
assert(focus.lines.length > 0 && focus.lines.every(i => [model.lines[i].from, model.lines[i].to]
  .every(id => id === mod.id || focus.related.includes(id))));
s = step(s, {type: 'select', kind: 'block', id: klass.id});
focus = focusOf(model, s);
assert.deepEqual(focus.rows, klass.rows);
assert(focus.related.includes(mod.id), 'il modulo che contiene la classe è collegato');
s = step(s, {type: 'select', kind: 'row', id: observed});
focus = focusOf(model, s);
assert.deepEqual(focus.selected, []);
assert.deepEqual(focus.rows, [observed]);
assert(model.blocks.filter(b => b.rows.includes(observed)).every(b => focus.related.includes(b.id)));

// Riselezione della stessa riga: Invio sul link, Esc, Invio sullo stesso link (hash invariato, nessun
// hashchange). L'azione dipende solo dal link, non dall'hash, quindi seleziona di nuovo; idempotente.
const rowIds = new Set(model.rows.map(r => r.id));
const link = '#' + observed;
const enter = st => { const a = rowLinkAction(rowIds, link); return a ? step(st, a) : st; };
s = enter(INITIAL);
assert.deepEqual(s.selected, {kind: 'row', id: observed});
assert.deepEqual(focusOf(model, s).rows, [observed]);
s = step(s, {type: 'clear'});
assert.equal(s.selected, null, 'Esc');
s = enter(s);
assert.deepEqual(s.selected, {kind: 'row', id: observed}, 'secondo Invio sulla stessa riga');
assert.deepEqual(enter(s), s, 'idempotente con hashchange dopo il clic');
s = step(s, {type: 'select', kind: 'block', id: klass.id});
s = step(s, {type: 'reset'});
assert.deepEqual(enter(s).selected, {kind: 'row', id: observed}, 'dopo reset');
assert.equal(rowLinkAction(rowIds, 'http://x/y#' + observed).id, observed, 'href assoluto');
for (const bad of ['', '#', '#prove-1', '#constructor', undefined, null]) assert.equal(rowLinkAction(rowIds, bad), null, String(bad));

// Validazione di kind e id: azioni malformate non producono selezioni né errori in focusOf.
for (const kind of ['constructor', 'proof', undefined, '__proto__']) {
  const t = step(INITIAL, {type: 'select', kind, id: observed});
  assert.deepEqual(t, INITIAL, String(kind));
  assert.deepEqual(focusOf(model, t).rows, []);
}
assert.equal(step(INITIAL, {type: 'select', kind: 'row', id: 'assente'}).selected, null);
// Prove per task: solo chiavi proprie, senza duplicati, ordine stabile.
const byTask = JSON.parse('{"T-1":[{"id":"p1"},{"id":"p2"}],"T-2":[{"id":"p2"},{"id":"p3"}],"__proto__":[{"id":"px"}]}');
assert.deepEqual(proofsOf(byTask, ['T-1', 'T-2']).map(p => p.id), ['p1', 'p2', 'p3']);
assert.deepEqual(proofsOf(byTask, ['constructor', 'toString', 'hasOwnProperty', 'T-9']), []);
assert.deepEqual(proofsOf({}, ['__proto__', 'constructor']), []);

// Cambio vista: la selezione resta solo se la riga è ancora visibile; mai una selezione invalida.
s = step(s, {type: 'select', kind: 'row', id: planned});
assert.equal(s.selected.id, planned);
s = step(s, {type: 'view', value: 'observed'});
assert.equal(s.selected, null, 'riga solo prevista fuori dalla vista osservata');
assert(!visible(model, s).rows.includes(planned) && visible(model, s).rows.includes(observed));
s = step(s, {type: 'select', kind: 'row', id: observed});
s = step(s, {type: 'view', value: 'plan'});
assert.equal(s.selected && s.selected.id, model.rows.find(r => r.id === observed).planned ? observed : null);
s = step(step(s, {type: 'view', value: 'all'}), {type: 'select', kind: 'row', id: planned});
s = step(s, {type: 'view', value: 'plan'});
assert.equal(s.selected.id, planned, 'la riga prevista resta nella vista freeze');
assert.equal(step(s, {type: 'view', value: 'inesistente'}).view, 'plan', 'vista sconosciuta ignorata');

// Filtri: ogni filtro restringe righe e blocchi; selezioni escluse cadono, valori sconosciuti non lasciano nulla.
s = step(INITIAL, {type: 'select', kind: 'block', id: klass.id});
const other = model.rows.find(r => r.status !== model.rows.find(x => x.id === klass.rows[0]).status);
s = step(s, {type: 'filter', name: 'status', value: other.status});
assert.equal(s.selected, null, 'filtro per stato che esclude la selezione');
assert(visible(model, s).rows.every(id => model.rows.find(r => r.id === id).status === other.status));
assert(visible(model, s).blocks.every(id => model.blocks.find(b => b.id === id).rows.some(r => visible(model, s).rows.includes(r))));
s = step(INITIAL, {type: 'filter', name: 'repo', value: 'assente'});
assert.equal(visible(model, s).rows.length, 0);
assert.equal(visible(model, s).blocks.length, 0);
s = step(INITIAL, {type: 'filter', name: 'criticality', value: 'non valutata'});
assert.equal(visible(model, s).rows.length, total, 'tutte le righe sono non valutate');
s = step(s, {type: 'filter', name: 'criticality', value: 'bloccante'});
assert.equal(visible(model, s).rows.length, 0);
assert.equal(step(INITIAL, {type: 'filter', name: 'sconosciuto', value: 'x'}).sconosciuto, undefined);

// Isolamento di un livello: solo i blocchi del livello, selezione di un altro livello scartata.
const config = model.blocks.find(b => b.plane === 'configurazioni');
s = step(INITIAL, {type: 'select', kind: 'block', id: klass.id});
s = step(s, {type: 'filter', name: 'layer', value: 'configurazioni'});
assert.equal(s.selected, null);
assert(visible(model, s).blocks.every(id => model.blocks.find(b => b.id === id).plane === 'configurazioni'));
assert.deepEqual(visible(model, s).rows, config.rows);
s = step(s, {type: 'select', kind: 'block', id: config.id});
assert.equal(s.selected.id, config.id);
s = step(s, {type: 'filter', name: 'layer', value: 'moduli'});
assert.equal(s.selected, null, 'il blocco della configurazione non è nel livello isolato');
s = step(s, {type: 'select', kind: 'block', id: klass.id});
assert.equal(s.selected, null, 'selezionare un blocco nascosto non produce una selezione');

// Riallineamento dei livelli: nessun vuoto, la legenda sale di quanto si è tolto.
assert.deepEqual(layout(model.layers, INITIAL), {offsets: {moduli: 0, componenti: 0, configurazioni: 0}, legend: 0});
const comp = model.layers.find(l => l.plane === 'componenti');
let placed = layout(model.layers, {layer: 'componenti'});
assert.deepEqual(placed.offsets, {componenti: -comp.top});
assert.equal(placed.legend, -(model.layers.reduce((n, l) => n + l.height, 0) - comp.height));
assert.deepEqual(layout([], INITIAL), {offsets: {}, legend: 0});

// Zoom: passi discreti entro i limiti; reset riporta tutto alla sintesi.
s = INITIAL;
for (let i = 0; i < 10; i++) s = step(s, {type: 'zoom', delta: 1});
assert.equal(s.zoom, ZOOMS.length - 1);
for (let i = 0; i < 10; i++) s = step(s, {type: 'zoom', delta: -1});
assert.equal(s.zoom, 0);
s = step(s, {type: 'zoom', delta: 2});
s = step(s, {type: 'filter', name: 'repo', value: 'hub'});
s = step(s, {type: 'view', value: 'plan'});
s = step(s, {type: 'filter', name: 'layer', value: 'componenti'});
s = step(s, {type: 'select', kind: 'block', id: klass.id});
assert(s.zoom === 2 && s.repo === 'hub' && s.view === 'plan' && s.layer === 'componenti');
s = step(s, {type: 'reset'});
assert.deepEqual(s, INITIAL);
assert.equal(step(step(INITIAL, {type: 'select', kind: 'row', id: observed}), {type: 'clear'}).selected, null);
assert.equal(INITIAL.selected, null, 'lo stato iniziale non viene mutato');
console.log('ok');
''', encoding='utf-8')
        done = run(['node', str(check), str(script)], input=json.dumps(scene_model), text=True,
                   capture_output=True, timeout=30)
        assert done.returncode == 0 and done.stdout.strip() == 'ok', done.stdout + done.stderr
    print('AC-2: logica dello script (selezione, filtri, livelli, zoom, reset) eseguita con node su scena reale')
PY
