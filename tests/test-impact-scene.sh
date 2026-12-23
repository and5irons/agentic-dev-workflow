#!/usr/bin/env bash
# T-048-10: scena isometrica Concept C da Git sintetico. Controlli statici sull'SVG
# (XML ben formato, piani, segni, legenda, ancore alla tabella); nessuna rete, nessun
# browser: il confronto visivo a runtime resta a T-048-17.
set -euo pipefail
cd "$(dirname "$0")/.."
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null GIT_ALLOW_PROTOCOL=''
python3 -B - <<'PY'
import re
import xml.etree.ElementTree as ET
from dataclasses import replace
from collections import Counter
from html import escape
from pathlib import Path
from subprocess import check_output
from tempfile import TemporaryDirectory
from time import monotonic
from unittest.mock import patch

from tools import impact_scene as scene
from tools.impact_links import Link, Links, Node
from tools.impact_page import _comparison_rows, render_page
from tools.impact_scene import render_scene
from tools.impact_snapshot import build_snapshot
from tools.impact_sources import Fact, Identity
from tools.impact_summary import Criticality, Summary

SID, A, B = 'SPEC-001', 'T-001-01', 'T-001-02'
HOSTILE = '<img src=x onerror=alert(1)>'
PATH, CONFIG, PLANNED = 'app/<u>&amp;.py', 'app/demo.json', 'app/plan_only.py'
XMLNS = ' xmlns="http://www.w3.org/2000/svg"'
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


def fixture(folder, name):
    global root
    root = Path(folder).resolve() / name
    root.mkdir()
    git('init', '-q', '-b', 'develop')
    write('.taskflow', 'BASE_BRANCH=develop\nAGENTIC=0\n')
    manifest('draft')
    commit()


def snapshot(*tasks):
    board = dict(source=dict(ref='develop', base_ref='develop', commit=git('rev-parse', 'HEAD')),
                 specs=[dict(id=SID, title='Demo')], tasks=[dict(id=t, spec=SID) for t in tasks])
    return build_snapshot(root, board, SID, deadline=monotonic() + 12)


def delivered(files, contents, tid=A):
    """Spec congelata con file dichiarati, poi consegna dei contenuti e spec ready."""
    manifest('frozen')
    task(tid, files)
    base = commit()
    for path, content in contents.items():
        write(path, content)
    tip = commit()
    task(tid, files, 'done', delivered_commit=tip, approved_commit=tip, delivery_base=base)
    manifest('ready')
    commit()


class Scene:
    """Lettura XML della scena: blocchi con attributi, righe di testo e titolo."""

    def __init__(self, svg):
        self.svg, self.root = svg, ET.fromstring(svg.replace(XMLNS, '', 1))
        self.blocks = []
        for a in self.root.iter('a'):
            self.blocks.append(dict(a.attrib, lines=[t.text for t in a.iter('text') if t.get('class') != 'ie-badge-sign'
                                                     and t.get('class') != 'ie-sign'],
                                    title=a.find('title').text, node=a))
        self.by_id = {b['id']: b for b in self.blocks}
        self.texts = [t.text for t in self.root.iter('text')]

    def plane(self, name):
        return [b for b in self.blocks if b['data-plane'] == name]

    def lines(self, tag, cls):
        return [e for e in self.root.iter(tag) if e.get('class') == cls]


def sign(block):
    return [t.text for t in block['node'].iter('text') if t.get('class') == 'ie-sign'][0]


def badge(block):
    return [t.text for t in block['node'].iter('text') if t.get('class') == 'ie-badge-sign'][0]


def block_of(parsed, plane, path, symbol=''):
    name = f'hub:{path}' + (f'#{symbol}' if symbol else '')
    found = [b for b in parsed.plane(plane) if b['title'].startswith(name + ' |')]
    assert len(found) == 1, (name, [b['title'] for b in parsed.plane(plane)])
    return found[0]


with TemporaryDirectory() as folder:
    fixture(folder, 'mono')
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
    model = snapshot(A, B)
    rows = list(_comparison_rows(model))
    svg = render_scene(model, project_name=PROJECT)
    assert svg == render_scene(model, project_name=PROJECT)
    parsed = Scene(svg)
    assert svg.startswith('<svg class="ie-scene"' + XMLNS) and 'viewBox' in parsed.root.attrib

    # AC-1: piani distanziati, uno sopra l'altro, ognuno con il proprio titolo e conteggio.
    planes = parsed.lines('polygon', 'ie-plane')
    assert len(planes) == 3
    centers = [sum(float(p.split(',')[1]) for p in e.get('points').split()) / 4 for e in planes]
    assert all(b - a > 2 * scene._HALF_H for a, b in zip(centers, centers[1:])), centers
    headings = [t.text for t in parsed.root.iter('text') if t.get('class') == 'ie-heading'][:3]
    assert headings[0].startswith('Moduli') and headings[1] == 'Componenti \u2014 5 elementi'
    assert headings[2] == 'Configurazioni \u2014 1 elemento'

    # Ogni riga del confronto è un blocco di componenti/configurazioni e appartiene a un modulo.
    ids = [b['id'] for b in parsed.blocks]
    assert len(ids) == len(set(ids))
    for plane, members in (('moduli', rows), ('componenti', [r for r in rows if r[1].kind != 'configuration']),
                           ('configurazioni', [r for r in rows if r[1].kind == 'configuration'])):
        numbers = [n for b in parsed.plane(plane) for n in b['data-rows'].split()]
        expected = [f'confronto-{n}' for n, r in enumerate(rows, 1) if r in members]
        assert sorted(numbers) == sorted(expected), plane
        assert sum(int(b['data-count']) for b in parsed.plane(plane)) == len(members)
    assert parsed.plane('moduli')[0]['title'].startswith('hub/app \u2014 6 elementi')

    # Le ancore puntano alle righe della tabella T-048-09, che resta il fallback.
    html = render_page(model, project_name='p')
    for block in parsed.blocks:
        assert block['href'] == '#' + block['data-rows'].split()[0]
        for row_id in block['data-rows'].split():
            assert f'<tr id="{row_id}">' in html
    for n, (row, fact, _) in enumerate(rows, 1):
        if fact.kind != 'configuration':
            block, = [b for b in parsed.plane('componenti') if b['data-rows'] == f'confronto-{n}']
            tr = re.search(f'<tr id="confronto-{n}">.*?</tr>', html).group(0)
            assert escape(fact.identity.path) in tr and fact.identity.path in block['title']

    # Modifica, avanzamento e criticità: segno e testo distinti, senza dipendere dal colore.
    added = block_of(parsed, 'componenti', PATH)
    assert sign(added) == '+' and 'Modifica: aggiunto' in added['lines']
    assert 'Avanzamento: integrato \u00b7 Piano: riscontrato' in added['lines']
    assert added['node'].find("g[@class='ie-added']") is not None
    assert len(added['node'].findall(".//polygon[@class='ie-fill']")) == 2
    planned = block_of(parsed, 'componenti', PLANNED)
    assert sign(planned) == '\u25cb' and planned['node'].find("g[@class='ie-planned']") is not None
    assert 'Modifica: previsto' in planned['lines']
    assert 'Avanzamento: nessuno \u00b7 Piano: non ancora riscontrato' in planned['lines']
    assert not planned['node'].findall(".//polygon[@class='ie-fill']")
    assert planned['data-change'] == 'planned' and planned['data-status'] == 'not-observed'
    # Riga di solo piano non confrontabile: dato sconosciuto, mai «previsto, non ancora riscontrato».
    unknown_plan = replace(model, comparison=replace(model.comparison, rows=tuple(
        replace(r, status='not_comparable', reason='fonte mancante') if not r.observed else r
        for r in model.comparison.rows)))
    incomparable = block_of(Scene(render_scene(unknown_plan, project_name='p')), 'componenti', PLANNED)
    assert sign(incomparable) == '?' and incomparable['data-change'] == 'not-comparable'
    assert incomparable['node'].find("g[@class='ie-not_comparable']") is not None
    assert incomparable['node'].find("g[@class='ie-planned']") is None
    assert 'Modifica: non confrontabile' in incomparable['lines']
    assert 'Avanzamento: nessuno \u00b7 Piano: non confrontabile' in incomparable['lines']
    assert not any('previsto' in line for line in incomparable['lines'])
    assert len({sign(planned), sign(incomparable), sign(added)}) == 3
    # Riga osservata ma non prevista dal piano: «fuori piano», non la parola della modifica.
    off_plan = replace(model, comparison=replace(model.comparison, rows=tuple(
        replace(r, status='added') if r.observed and r.observed.kind == 'file' else r
        for r in model.comparison.rows)))
    off = block_of(Scene(render_scene(off_plan, project_name='p')), 'componenti', PATH)
    assert 'Modifica: aggiunto' in off['lines'] and off['lines'][2].endswith('Piano: fuori piano')
    assert 'Piano: non confrontabile' in block_of(parsed, 'componenti', PATH, 'Demo')['lines'][2]
    assert all(badge(b) == '?' and b['data-criticality'] == 'non-valutata' for b in parsed.blocks)
    assert all(b['lines'][-1] == 'Criticit\u00e0: non valutata' for b in parsed.plane('componenti'))
    assert parsed.plane('moduli')[0]['lines'][-1] == 'Criticit\u00e0: 6 non valutata'
    counts = Counter(r.status for r in model.comparison.rows)
    group_plan = parsed.plane('moduli')[0]['lines'][2].split(' \u00b7 Piano: ')[1]
    assert group_plan == ', '.join(f'{counts[k]} {w}' for k, w in sorted(
        {'matched': 'riscontrato', 'not_observed': 'non ancora riscontrato',
         'not_comparable': 'non confrontabile'}.items()) if counts[k]), group_plan
    proof = model.summary.change.proof
    blocking = Criticality(proof.identity, 'bloccante', HOSTILE, proof)
    with patch.object(Summary, 'criticality', return_value=blocking):
        flagged = Scene(render_scene(model, project_name='p'))
    assert all(badge(b) == '!' and 'Criticit\u00e0: ' in b['lines'][-1] and 'bloccante' in b['lines'][-1]
               and sign(b) == sign(parsed.by_id[b['id']]) for b in flagged.blocks)
    assert {b['data-criticality'] for b in flagged.blocks} == {'bloccante'}

    # Avanzamento: il riempimento cresce con lo stadio e il testo lo nomina.
    fills = {}
    for stage, word in (('delivered', 'consegnato'), ('approved', 'approvato'), ('integrated', 'integrato')):
        staged = replace(model, comparison=replace(model.comparison, rows=tuple(
            replace(r, stage=stage) if r.observed else r for r in model.comparison.rows)))
        block = block_of(Scene(render_scene(staged, project_name='p')), 'componenti', PATH)
        assert f'Avanzamento: {word} \u00b7 Piano: riscontrato' in block['lines'] and block['data-stage'] == stage
        fills[stage] = block['node'].find(".//polygon[@class='ie-fill']").get('points')
    assert len(set(fills.values())) == 3

    # Modifica per tipo: segni distinti per aggiunta, modifica, eliminazione e rinomina.
    for value, mark in (('modified', '~'), ('deleted', '\u2212'), ('renamed', '\u2194'), ('A', '+')):
        changed = replace(model, comparison=replace(model.comparison, rows=tuple(
            replace(r, observed=replace(r.observed, value=value)) if r.observed and r.observed.kind == 'file' else r
            for r in model.comparison.rows)))
        block = block_of(Scene(render_scene(changed, project_name='p')), 'componenti', PATH)
        assert sign(block) == mark, (value, sign(block))
    assert len({sign(block_of(parsed, 'componenti', p)) for p in (PATH, PLANNED)}) == 2

    # Legenda testuale e provenienza in basso.
    legend = ' '.join(parsed.root.find("g[@class='ie-legend']").itertext())
    for word in ('aggiunto', 'modificato', 'eliminato', 'rinominato', 'previsto', 'consegnato', 'approvato',
                 'integrato', 'bloccante', 'non valutata', 'non confrontabile', 'fuori piano', 'Provenienza', 'relazione tecnica', 'appartenenza',
                 model.comparison.revision, SID, 'Attenzione', 'Limiti'):
        assert word in legend, word
    assert float(parsed.root.find("g[@class='ie-legend']/text[2]").get('y')) > max(centers)
    # Ogni riga entra nel viewBox fisso (1200 px a 12px, circa 6 px per carattere): nessuna voce tagliata.
    long = [t for t in (''.join(e.itertext()) for e in parsed.root.findall("g[@class='ie-legend']/text")) if len(t) > 170]
    assert not long, long

    # Connettori diretti: appartenenza al modulo; relazioni tecniche solo tra blocchi presenti.
    contain = parsed.lines('line', 'ie-contain')
    assert len(contain) == len(parsed.plane('componenti')) + len(parsed.plane('configurazioni'))
    for line in contain:
        assert parsed.by_id[line.get('data-from')]['data-plane'] != 'moduli'
        assert parsed.by_id[line.get('data-to')]['data-plane'] == 'moduli'
    assert not parsed.lines('line', 'ie-tech')
    period = model.current
    identity = next(f for _, f, _ in rows if f.identity.path == PATH and f.kind == 'file').identity
    config = next(f for _, f, _ in rows if f.kind == 'configuration').identity
    other = identity._replace(repo='absent')

    def linked(direction, target=config):
        fact = Fact(identity, 'current', 'technical', 'imports', 'relation', 'observed', 'graphify-out/graph.json', 'r' * 40)
        edges = Links((), (Link(Node(identity), Node(target), fact, direction),
                           Link(Node(identity), Node(other), fact, 'directed')), ())
        return Scene(render_scene(replace(model, current=replace(period, links=edges)), project_name='p'))

    tech, = linked('directed').lines('line', 'ie-tech')
    assert tech.get('marker-end') == 'url(#ie-arrow)' and 'directed' in tech.find('title').text
    assert PATH in tech.find('title').text and CONFIG in tech.find('title').text
    assert parsed.by_id[tech.get('data-from')] and parsed.by_id[tech.get('data-to')]
    undirected, = linked('reconstructed_from_source_file').lines('line', 'ie-tech')
    assert undirected.get('marker-end') is None
    module_edge, = linked('directed', Identity(*identity[:3], 'app')).lines('line', 'ie-tech')
    assert parsed.by_id[module_edge.get('data-to')]['data-plane'] == 'moduli'
    print('AC-1: piani distanziati, blocchi, segni, riempimento, badge, legenda e connettori dal modello')

    # Testo non attendibile e nessuna risorsa esterna: solo SVG locale.
    assert PATH in block_of(parsed, 'componenti', PATH)['title'] and '\x00' not in svg and '\u202e' not in svg
    assert PROJECT.replace('\x00', '\ufffd').replace('\u202e', '\ufffd') in ' '.join(parsed.texts)
    assert not re.search(r'<script|https?://(?!www\.w3\.org/2000/svg")|javascript:|@import|@font-face|<image|<foreignObject|<iframe|<use', svg, re.I)
    assert all(not name.startswith('on') and name not in ('src', 'style') for e in parsed.root.iter() for name in e.attrib)
    assert all(e.get('href', '#').startswith('#') for e in parsed.root.iter('a'))
    assert set(re.findall(r'url\(([^)]*)\)', svg)) <= {'#ie-arrow'}
    assert 'non mostrare' not in svg and 'segreto' not in svg
    print('AC-2: nessuno script, WebGL, font o risorsa esterna; testo del modello solo come testo')

    # Insieme vuoto: messaggio e legenda, nessun piano inventato.
    empty = replace(model, comparison=replace(model.comparison, rows=(), totals=()))
    nothing = Scene(render_scene(empty, project_name='p'))
    assert not nothing.blocks and not nothing.lines('polygon', 'ie-plane')
    assert any('Nessun elemento' in t for t in nothing.texts)


def dense(folder, name, modules, files):
    """Spec con più moduli e file, due classi per file Python e una configurazione per modulo."""
    fixture(folder, name)
    paths = [f'm{m}/f{f}.py' for m in range(modules) for f in range(files)]
    paths.append('m0/' + 'x' * 40 + '/profondo_ma_chiaro.py')
    configs = [f'm{m}/c.json' for m in range(modules)]
    delivered(paths + configs, {**{p: 'class One: pass\nclass Two: pass\n' for p in paths},
                                **{c: '{"k":1}' for c in configs}})
    return snapshot(A), paths, configs


with TemporaryDirectory() as folder:
    for modules, files in ((3, 2), (8, 2)):
        model, paths, configs = dense(folder, f'dense{modules}', modules, files)
        parsed = Scene(render_scene(model, project_name='p'))
        rows = list(_comparison_rows(model))
        classes = [n for n, (_, f, _) in enumerate(rows, 1) if f.kind == 'class']
        assert len(classes) == 2 * len(paths)  # le classi del modello, non una per file
        kinds = {'componenti': [n for n, (_, f, _) in enumerate(rows, 1) if f.kind != 'configuration'],
                 'configurazioni': [n for n, (_, f, _) in enumerate(rows, 1) if f.kind == 'configuration'],
                 'moduli': list(range(1, len(rows) + 1))}
        for plane, numbers in kinds.items():
            blocks = parsed.plane(plane)
            assert 0 < len(blocks) <= scene.MAX_BLOCKS, (plane, len(blocks))
            assert sorted(int(i.split('-')[1]) for b in blocks for i in b['data-rows'].split()) == numbers
            assert sum(int(b['data-count']) for b in blocks) == len(numbers)
        components = parsed.plane('componenti')
        assert all(b['lines'][0].split(' \u2014 ')[1].endswith('elementi') for b in components)
        for block in components:
            assert f'{block["data-count"]} aggiunto' in block['lines'][1] or 'previsto' in block['lines'][1]
        grouped_classes = sum(1 for b in components for i in b['data-rows'].split() if int(i.split('-')[1]) in classes)
        assert grouped_classes == len(classes)
        print(f'AC-2: {len(rows)} righe in {modules} moduli raggruppate in {len(components)} blocchi, conteggi e classi invariati')
    # Nome lungo: etichetta troncata a sinistra, percorso completo nel titolo.
    long_name = block_of(Scene(render_scene(dense(folder, 'long', 1, 0)[0], project_name='p')), 'componenti',
                         'm0/' + 'x' * 40 + '/profondo_ma_chiaro.py')
    assert long_name['lines'][0].startswith('\u2026') and long_name['lines'][0].endswith('profondo_ma_chiaro.py')
    assert 'm0/' + 'x' * 40 + '/profondo_ma_chiaro.py' in long_name['title']

# Consuntivo (spec done): periodo della legenda, connettori dal periodo chiuso, avviso solo se parziale.
with TemporaryDirectory() as folder:
    fixture(folder, 'closed')
    delivered([CONFIG], {CONFIG: '{"k":1}'})
    manifest('done')
    commit()
    closed = snapshot(A)
    assert closed.comparison.period == 'done' and closed.closing is not None
    parsed = Scene(render_scene(closed, project_name='p'))
    legend = ' '.join(parsed.root.find("g[@class='ie-legend']").itertext())
    assert 'consuntivo' in legend and 'stato attuale' not in legend
    assert not closed.comparison.partial and 'Attenzione' not in legend
    assert {b['data-status'] for b in parsed.blocks} <= {'matched', 'added', 'not-comparable', 'not-observed'}
    assert all(b['data-status'] == 'matched' for b in parsed.plane('configurazioni')), parsed.plane('configurazioni')
    print('AC-1: legenda del consuntivo e nessun avviso se i dati non sono parziali')

# Dieci repository: il piano non supera MAX_BLOCKS e un blocco finale conserva il resto.
fact = lambda repo: Fact(Identity('p', SID, repo, 'm', 'm/f.py'), 'current', 'file', 'A', 'file', 'observed', 's', 'r')
items = [scene._Item(n, fact(f'r{n}'), 'added', 'integrated', 'matched', 'non valutata') for n in range(1, 11)]
blocks = scene._blocks(items, (None, scene._module, scene._repo))
assert len(blocks) == scene.MAX_BLOCKS and blocks[-1].title == 'altri gruppi' and len(blocks[-1].items) == 5
assert sorted(i.number for b in blocks for i in b.items) == list(range(1, 11))
assert scene._blocks(items[:3], (None,)) == [scene._Block(n, (i,), False) for n, i in zip(range(1, 4), items)]
assert scene._blocks([], (None, scene._module)) == []
print('AC-2: oltre il limite il resto resta in un blocco «altri gruppi» con tutti i conteggi')
PY
