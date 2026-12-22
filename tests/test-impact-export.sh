#!/usr/bin/env bash
# T-048-12: HTML autonomo interno su Git sintetico. Controlli statici sul documento (avviso, periodo, filtri,
# provenienza, nessun testo riservato, nessuna rete né azione sul progetto, testo ostile inerte) e, se node è
# disponibile, esecuzione dei filtri iniziali dello script. Nessun browser: la riapertura offline e l'uso reale
# restano al collaudo T-048-17.
# node non è un requisito del task: se manca, la prova dei filtri iniziali NON gira e il test lo dichiara su
# stderr ("PROVA SALTATA") ma esce 0. Con IMPACT_REQUIRE_NODE=1 la mancanza è un errore.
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

from tools import impact_controls as controls
from tools.impact_export import _SCRIPT as export_script, render_export
from tools.impact_page import _comparison_rows
from tools.impact_snapshot import build_snapshot

SID, A, B = 'SPEC-001', 'T-001-01', 'T-001-02'
CLOSER = '</script><script>alert(1)</script>'
TOKEN, SECRET = 'ghp_' + 'a1B2c3D4e5' * 4, 'hunter2hunter2'
LEAKS = ('/Users/mario/progetto', 'C:\\Users\\mario\\progetto', 'https://evil.example/x', 'ssh://git@evil.example/r',
         TOKEN, SECRET, 'Bearer abcdefghijkl')
# Forme comuni nei testi liberi: variabili d'ambiente con prefisso, intestazione Authorization, query con segreto.
ENV_LEAKS = ('GITHUB_TOKEN=envtoken12345', 'DB_PASSWORD=envpass12345', 'OPENAI_API_KEY=envkey12345',
             'Authorization: Bearer headertoken12345', 'Authorization: Basic aGVhZGVyOmJhc2lj',
             'https://evil.example/q?k=1&sig=querysecret12345', 'https://evil.example/q?token=querytoken12345&sig=z')
GOAL = (f'Risultato {CLOSER} nei file {LEAKS[0]} e {LEAKS[1]} presso {LEAKS[2]} e {LEAKS[3]} con {TOKEN}, '
        f'password={SECRET} e {LEAKS[6]} atteso. Altri: {"; ".join(ENV_LEAKS)}.')
PATH, CONFIG, PLANNED, CLOSING = 'app/<u>&amp;.py', 'app/demo.json', 'app/plan_only.py', 'app/x</script><b>.py'
PROJECT = '/Users/mario/proj <script>alert(1)</script>\x00\u202e'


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
          f'---\n## Obiettivo\n{GOAL}\n')


def task(tid, files, status='todo', **fields):
    extra = ''.join(f'{key}: {value}\n' for key, value in fields.items())
    write(f'tasks/{SID}/{tid}.md', f'---\nid: {tid}\nspec: {SID}\nstatus: {status}\ntitle: {CLOSER}\n{extra}'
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
    task(A, [PATH, CONFIG, PLANNED, CLOSING])
    task(B, [PATH], depends_on=A)
    base = commit()
    write(PATH, 'class Demo: pass\nclass Second: pass\n')
    write(CLOSING, 'def segreto_di_codice(): pass\n')
    write(CONFIG, '{"segreto":"non mostrare"}')
    tip = commit()
    task(A, [PATH, CONFIG, PLANNED, CLOSING], 'done', delivered_commit=tip, approved_commit=tip, delivery_base=base)
    manifest('ready')
    commit()
    board = dict(source=dict(ref='develop', base_ref='develop', commit=git('rev-parse', 'HEAD')),
                 specs=[dict(id=SID, title='Demo')], tasks=[dict(id=t, spec=SID) for t in (A, B)])
    model = build_snapshot(root, board, SID, deadline=monotonic() + 12)
    root_text = str(root)

FILTERS = {'view': 'plan', 'repo': 'hub', 'criticality': 'non valutata'}
html = render_export(model, project_name=PROJECT, filters=FILTERS)
assert html == render_export(model, project_name=PROJECT, filters=FILTERS)
doc = Document(html)
text = re.sub(r'<[^>]*>', ' ', html)

# AC-1: periodo, filtri, provenienza e avviso interno prima del contenuto.
notice = html[html.index('<aside id="uso-interno"'):html.index('</aside>', html.index('<aside id="uso-interno"'))]
assert html.index('id="uso-interno"') < html.index('<main id="contenuto">') and doc.find('uso-interno')['role'] == 'note'
assert 'Uso interno' in notice and 'riservato' in notice and 'non permette azioni sul progetto' in notice
assert 'Un piano o una configurazione non dimostrano' in notice
period, spec = model.current, model.current.version.spec
assert f'<dt>Confronto con</dt><dd>Stato attuale al {period.at} (revisione di stato {model.comparison.revision})</dd>' in notice
assert f'<dt>Piano (Freeze)</dt><dd>{model.freeze.at} (revisione di stato {model.freeze.version.commit})</dd>' in notice
assert f'<dt>Specifica</dt><dd>{SID}</dd>' in notice and f'<dt>Ramo</dt><dd>{model.ref}</dd>' in notice
assert '<dt>Progetto</dt><dd>[percorso omesso] &lt;script&gt;alert(1)&lt;/script&gt;' in notice
assert '<dt>Filtri all\'apertura</dt><dd>Periodo: Freeze; Repository: hub; Criticità: non valutata</dd>' in notice
sources = sorted({fact.source for _, fact, _ in _comparison_rows(model)})
assert sources and f'<dt>Fonti</dt><dd>{", ".join(sources)}</dd>' in notice
plain = render_export(model, project_name='p')
assert '<dd>nessuno: tutte le righe del confronto</dd>' in plain
assert 'senza, le tabelle riportano tutte le righe' in notice

# Filtri validati sui valori del modello: nessun valore sconosciuto passa in silenzio.
for bad in ({'repo': 'assente'}, {'sconosciuto': 'x'}, {'view': 'tutto'}, {'status': 'matched; x'}, {'layer': 'cantina'}):
    try:
        render_export(model, project_name='p', filters=bad)
    except ValueError as error:
        assert 'filtro non valido' in str(error)
    else:
        raise AssertionError(bad)
from tools.impact_scene import present_planes
assert present_planes(model) == {'moduli': 'Moduli (raggruppamento da percorso)', 'componenti': 'Componenti',
                                 'configurazioni': 'Configurazioni'}
assert set(present_planes(model)) == set(re.findall(r'class="ie-layer" data-plane="([a-z]+)"', html))
real_planes = controls.scene.present_planes
controls.scene.present_planes = lambda _model: {'moduli': 'Moduli'}  # modello senza configurazioni
try:
    render_export(model, project_name='p', filters={'layer': 'configurazioni'})
except ValueError as error:
    assert 'filtro non valido' in str(error)
else:
    raise AssertionError('layer assente nel modello')
assert 'Livello: Moduli' in render_export(model, project_name='p', filters={'layer': 'moduli'})
controls.scene.present_planes = real_planes
assert render_export(model, project_name=PROJECT, filters={'repo': ''}) == render_export(model, project_name=PROJECT)

# Niente di riservato: percorsi assoluti, credenziali, indirizzi, sorgenti e valori di configurazione grezzi.
for leak in (*LEAKS, root_text, 'envtoken12345', 'envpass12345', 'envkey12345', 'headertoken12345', 'aGVhZGVy',
             'querysecret12345', 'querytoken12345', 'quotedpass', 'singlekey12345', 'jsontoken12345', 'envquoted12345', 'single quoted', 'quotedbearer12345', 'sig=z', '&amp;sig', 'segreto_di_codice', 'class Demo', 'class Second', 'non mostrare', '"segreto"'):
    assert leak not in html, leak
for pattern in (r'/(?:Users|home|tmp|var|private)/', r'\b[A-Za-z]:\\', r'ghp_|github_pat_|password=|Bearer |_TOKEN=|_PASSWORD=|_KEY=|Authorization:',
                r'\x00', r'[\u202e]'):
    assert not re.search(pattern, html), pattern
assert text.count('[percorso omesso]') >= 3 and '[indirizzo omesso]' in text and '[credenziale omessa]' in text
goal = [t for t in re.findall(r'<p>(Risultato[^<]*)</p>', html)]
assert goal and 'nei file [percorso omesso] e [percorso omesso] presso [indirizzo omesso] e [indirizzo omesso]' in goal[0]
other = goal[0].split('Altri: ')[1]
assert other == ('GITHUB_[credenziale omessa]; DB_[credenziale omessa]; OPENAI_[credenziale omessa]; '
                 '[credenziale omessa]; [credenziale omessa]; [indirizzo omesso]; [indirizzo omesso]'), other
# L'omissione non tocca markup, JSON escapato né script: solo i testi che sembrano riservati.
from tools.impact_export import _omit
assert _omit('<a href="#x">token e password</a><p>GITHUB_TOKEN=abc</p>') == \
    '<a href="#x">token e password</a><p>GITHUB_[credenziale omessa]</p>'
assert _omit('{"a":"x\\u003cp\\u003eAuthorization: Bearer abcdefghijkl\\u003c/p\\u003e","b":"https://h/p?a=1\\u0026b=2"}') == \
    '{"a":"x\\u003cp\\u003e[credenziale omessa]\\u003c/p\\u003e","b":"[indirizzo omesso]"}'
# Credenziali tra virgolette e senza, nelle forme .env/YAML/JSON: nel testo HTML (html.escape le rende &quot; e
# &#x27;) e nel JSON incorporato (letterali o escapate). Markup, JSON e script restano intatti.
from tools import impact_page as page
OMITTED = '[credenziale omessa]'
FORMS = (('SECRET_KEY=secretenv12345', OMITTED), ('AWS_SECRET_ACCESS_KEY=awssecret12345', 'AWS_' + OMITTED),
         ('DB_PASSWORD="envquoted12345"', 'DB_' + OMITTED + '"'), ('secret: yamlsecret12345', OMITTED),
         ('password = "quotedpass12345"', OMITTED + '"'), ("api_key: 'singlekey12345'", OMITTED + "'"),
         ('"token": "jsontoken12345"', '"' + OMITTED + '"'), ("'passwd': 'single12345'", "'" + OMITTED + "'"),
         ('secret: "con spazi 12345" e oltre', OMITTED + '" e oltre'),
         ("secret: 'con spazi 12345' e oltre", OMITTED + "' e oltre"),
         ('"Authorization": "Bearer quotedbearer12345"', '"' + OMITTED + '"'))
for raw, expected in FORMS:
    assert _omit(f'<p>{page._e(raw)}</p>') == f'<p>{page._e(expected)}</p>', (raw, _omit(page._e(raw)))
    blob = controls._script_json({'t': f'<p>{raw}</p>'})
    omitted = _omit(blob)
    assert json.loads(omitted.replace('\\u003c', '<').replace('\\u003e', '>').replace('\\u0026', '&')) == \
        {'t': f'<p>{expected}</p>'}, (raw, omitted)
assert _omit('<p>password = &quot;&quot; e token: &#39;&#39;</p>') == '<p>password = &quot;&quot; e token: &#39;&#39;</p>'
assert _omit('<p>&#34;secret&#34;: &#34;abcd1234&#34;</p>') == '<p>&#34;[credenziale omessa]&#34;</p>'
assert _omit('{"u":"\\u003ehttps://h/p","n":"a\\npassword: pw12345678"}') == \
    '{"u":"\\u003e[indirizzo omesso]","n":"a\\n[credenziale omessa]"}'
quoted = ' '.join(raw for raw, _ in FORMS)
quoted_html = render_export(model, project_name=quoted, filters=FILTERS)
for secret in ('secretenv12345', 'awssecret12345', 'envquoted12345', 'yamlsecret12345', 'quotedpass12345', 'singlekey12345',
               'jsontoken12345', 'single12345', 'con spazi', 'quotedbearer12345'):
    assert secret not in quoted_html, secret
# Solo lettura: nessun form, azione, download o collegamento fuori dal documento.
names = {tag for tag, _ in doc.tags}
assert not names & {'form', 'input', 'textarea', 'iframe', 'object', 'embed', 'base', 'link', 'img', 'image', 'use',
                    'foreignobject', 'video', 'audio', 'source', 'frame'}, names
for tag, attrs in doc.tags:
    assert not any(k.startswith('on') or k in ('src', 'srcset', 'action', 'formaction', 'download', 'ping', 'target',
                                              'style', 'http-equiv') for k in attrs), (tag, attrs)
    assert tag != 'a' or attrs.get('href', '').startswith('#'), attrs
    assert tag != 'button' or attrs.get('type') == 'button', attrs
assert 'ie-data' in doc.ids and len(doc.ids) == len(set(doc.ids)) and not [r for r in doc.refs if r not in doc.ids]
print('AC-1: avviso interno, periodo, filtri e fonti; nessun percorso assoluto, credenziale, sorgente o azione sul progetto')

# AC-2: il testo ostile resta testo. Il documento ha solo i suoi tre script e nessun riferimento di rete.
assert html.count('</script') == 3 and html.count('<script') == 3
kinds = [attrs.get('type') for attrs, _ in doc.scripts]
assert kinds == [None, None, 'application/json'], kinds  # controlli, esportazione PNG/stampa (T-048-13), dati
code, blob = doc.scripts[0][1], doc.scripts[2][1]
assert code == controls.SCRIPT and doc.scripts[1][1] == export_script and not re.search(r'[<>&]', blob)
data = json.loads(blob)
assert data['filters'] == FILTERS
assert [r['id'] for r in data['rows']] == re.findall(r'<tr id="(confronto-\d+)">', html) and len(data['rows']) == 7, (len(data['rows']), [r['label'] for r in data['rows']])
assert any(r['label'] == 'hub:app/x</script><b>.py' for r in data['rows']) and '\\u003c/script\\u003e' in blob
assert '&lt;/script&gt;&lt;script&gt;alert(1)&lt;/script&gt;' in html and '<b>' not in html
assert not re.search(r'(?i)https?:|://|\bwww\.|(?<!:)//[a-z]|xmlns|@import|(?<![A-Za-z])url\((?!#ie-arrow\))|<meta http-equiv', html)
for script in (code, export_script):
    assert not re.search(r"(?i)\b(?:fetch|XMLHttpRequest|WebSocket|EventSource|sendBeacon|importScripts|import)\s*\(", script)
# Esplorabile localmente: scena, tabella e controlli ci sono; senza JavaScript restano scena e tabella complete.
assert '<svg class="ie-scene" viewBox=' in html and html.count('<tr id="confronto-') == len(data['rows'])
svg = re.search(r'<svg .*?</svg>', html, re.S).group(0)
blocks = ET.fromstring(svg).findall('.//a')
assert blocks and {row for a in blocks for row in a.get('data-rows').split()} == {r['id'] for r in data['rows']}
for ident in ('ie-toolbar', 'ie-status', 'ie-panel'):
    assert 'hidden' in doc.find(ident), ident
assert 'initialState(data.filters, model)' in code and 'esplora' in re.findall(r'href="#([a-z]+)"', html)
print('AC-2: testo ostile inerte, tre soli script, nessun riferimento di rete; scena, tabella e controlli locali')

# Filtri iniziali: la logica pura dello script, eseguita da node sulla scena del documento esportato.
if shutil.which('node') is None:
    print('PROVA SALTATA: node assente, filtri iniziali dello script non eseguiti; solo controlli statici. '
          'Impostare IMPACT_REQUIRE_NODE=1 per far fallire il test senza node.', file=sys.stderr)
    assert os.environ.get('IMPACT_REQUIRE_NODE') != '1', 'node richiesto (IMPACT_REQUIRE_NODE=1) ma assente'
else:
    scene = dict(rows=data['rows'], blocks=[dict(id=a.get('id'), plane=a.get('data-plane'),
                                                  rows=a.get('data-rows').split()) for a in blocks])
    with TemporaryDirectory() as folder:
        script = Path(folder) / 'controls.cjs'
        script.write_text(code, encoding='utf-8')
        check = Path(folder) / 'check.cjs'
        check.write_text(r'''
const assert = require('assert');
const {initialState, visible, INITIAL} = require(process.argv[2]);
const input = JSON.parse(require('fs').readFileSync(0, 'utf8'));
const model = {rows: input.rows, blocks: input.blocks, lines: []};
const state = initialState(input.filters, model);
assert.equal(state.view, 'plan');
assert.equal(state.repo, 'hub');
assert.equal(state.criticality, 'non valutata');
assert.equal(state.selected, null);
const expected = input.rows.filter(r => r.planned && r.repo === 'hub' && r.criticality === 'non valutata').map(r => r.id);
assert(expected.length > 0 && expected.length < input.rows.length, 'il filtro restringe senza svuotare');
assert.deepEqual(visible(model, state).rows, expected);
assert.deepEqual(initialState({}, model), INITIAL);
assert.deepEqual(initialState({view: 'tutto', sconosciuto: 'x'}, model), INITIAL, 'valori e nomi sconosciuti ignorati');
console.log('ok');
''', encoding='utf-8')
        done = run(['node', str(check), str(script)], input=json.dumps(dict(scene, filters=data['filters'])),
                   text=True, capture_output=True, timeout=30)
        assert done.returncode == 0 and done.stdout.strip() == 'ok', done.stdout + done.stderr
    print('AC-2: filtri iniziali (periodo, repository, criticità) applicati dallo script, eseguiti con node')
PY
