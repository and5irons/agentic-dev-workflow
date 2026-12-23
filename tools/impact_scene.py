"""Scena isometrica Concept C: SVG locale a piani dal modello dell'Explorer.

render_scene(model, project_name=...) restituisce un <svg> da inserire nella pagina, senza script,
WebGL, font o risorse esterne. Ogni elemento è una riga del confronto: il blocco
porta in data-rows gli id della tabella (confronto-N) e collega a quella riga,
quindi la tabella T-048-09 resta il fallback. Piani: moduli (raggruppamento da
percorso, non dipendenza), componenti e, se presenti, configurazioni. Oltre
MAX_BLOCKS elementi un piano raggruppa per modulo, per repository e infine in un
blocco «altri gruppi», sempre con i conteggi. Non si inventano classi né tessere.
Modifica, avanzamento e criticità hanno ognuno un segno non cromatico e un testo.
Ogni testo del modello esce solo tramite page._e.
"""
from __future__ import annotations

import re
from collections import Counter
from typing import NamedTuple

if __package__:
    from . import impact_page as page, impact_sources as src
    from .impact_snapshot import Snapshot
else:
    import impact_page as page
    import impact_sources as src
    from impact_snapshot import Snapshot

MAX_BLOCKS = 6
_NAME_CHARS = 46
_COLUMNS = 3
_WIDTH = 1200
_CENTER_X, _HALF_W, _HALF_H, _SLAB = 250, 220, 110, 14
_CELL_X, _CELL_Y, _BOX_A, _BOX_H = 64, 32, 28, 28
_LABEL_X, _LINE, _STEP = 520, 15, 72
_BAND_MIN, _HEAD = 280, 40

_GLYPHS = {'added': '+', 'modified': '~', 'deleted': '\u2212', 'renamed': '\u2194',
           'planned': '\u25cb', 'not_comparable': '?', 'unknown': '\u00b7'}
_CHANGE_CODES = {'A': 'added', 'M': 'modified', 'D': 'deleted', 'R': 'renamed'}
_CHANGE_WORDS = {'planned': 'previsto', 'not_comparable': 'non confrontabile', 'unknown': 'n/d'}
_PLAN_WORDS = page._ROW_STATUS
_STAGE_FILL = {'delivered': 1, 'approved': 2, 'integrated': 3}
SVG_NAMESPACE = ' xmlns="http://www.w3.org/2000/svg"'  # attributo dell'<svg> radice; l'export lo toglie dall'HTML
_PLANES = (('moduli', 'Moduli (raggruppamento da percorso)'), ('componenti', 'Componenti'),
           ('configurazioni', 'Configurazioni'))

_STYLE = '''
.ie-scene{width:100%;height:auto;font:12px system-ui,sans-serif;fill:#e8eefc}
.ie-scene a{cursor:pointer}
.ie-heading{font-size:14px;font-weight:700}
.ie-plane{fill:#14224a;stroke:#3a4a78}.ie-slab{fill:#0f1a3a;stroke:#3a4a78}
.ie-face{fill:#1b2d63;stroke:#9cc2ff;stroke-width:1.5}.ie-top{fill:#26407f}
.ie-fill{fill:#9cc2ff;stroke:none}
.ie-added .ie-top,.ie-added .ie-face{stroke-width:3}
.ie-deleted .ie-top,.ie-deleted .ie-face{stroke-dasharray:6 3}
.ie-planned .ie-top,.ie-planned .ie-face{fill:none;stroke-dasharray:2 3}
.ie-not_comparable .ie-top,.ie-not_comparable .ie-face{fill:none;stroke-dasharray:8 3 2 3}
.ie-sign{font-size:15px;font-weight:700;text-anchor:middle}
.ie-badge{fill:#0b1530;stroke:#ffd166;stroke-width:2}.ie-badge-sign{fill:#ffd166;font-weight:700;text-anchor:middle}
.ie-leader{stroke:#6f82b8;stroke-width:1}
.ie-contain{stroke:#6f82b8;stroke-width:1.5;stroke-dasharray:1 4;stroke-linecap:round}
.ie-tech{stroke:#e8eefc;stroke-width:2}.ie-arrow{fill:#e8eefc}
.ie-name{font-weight:700}
.ie-caution{fill:#ffd166}
.ie-scene a:focus-visible .ie-top,.ie-scene a:focus-visible .ie-face{stroke:#ffd166;stroke-width:4}
.ie-scene a:focus-visible .ie-name{text-decoration:underline}
'''


class _Item(NamedTuple):
    number: int  # n-esima riga della tabella di confronto
    fact: src.Fact
    change: str
    stage: str
    status: str
    criticality: str


class _Block(NamedTuple):
    title: str  # solo per i gruppi
    items: tuple
    grouped: bool


def _change(row):
    if not row.observed:  # dato assente se il confronto è valido, sconosciuto altrimenti
        return 'planned' if row.status == 'not_observed' else 'not_comparable'
    code = _CHANGE_CODES.get(row.observed.value, row.observed.value)
    return code if code in _GLYPHS else 'unknown'


def _items(model):
    return [_Item(n, fact, _change(row), row.stage or 'none', row.status, crit.label)
            for n, (row, fact, crit) in enumerate(page._comparison_rows(model), 1)]


def _name(identity):
    return identity.path + ('#' + identity.symbol if identity.symbol else '') or identity.repo


def _module(item):
    identity = item.fact.identity
    return identity.repo + ('/' + identity.module if identity.module else '')


def _repo(item):
    return item.fact.identity.repo


def _blocks(items, keys):
    """Un blocco per elemento, o per gruppo se superano MAX_BLOCKS; mai conteggi persi."""
    for key in keys:
        groups = {}
        for item in items:
            groups.setdefault(key(item) if key else item.number, []).append(item)
        if len(groups) <= MAX_BLOCKS:
            return [_Block(title, tuple(group), key is not None) for title, group in groups.items()]
    blocks = [_Block(title, tuple(group), True) for title, group in groups.items()]
    rest = tuple(item for block in blocks[MAX_BLOCKS - 1:] for item in block.items)
    return blocks[:MAX_BLOCKS - 1] + [_Block('altri gruppi', rest, True)]


def _elements(count):
    return f'{count} elemento' if count == 1 else f'{count} elementi'


def _counts(values, words):
    counts = Counter(values)
    return ', '.join(f'{counts[code]} {words(code)}' for code in sorted(counts))


def _words(block):
    """Quattro righe di testo: identità, modifica, avanzamento e piano, criticità."""
    items = block.items
    change = lambda code: page._VALUES.get(code) or _CHANGE_WORDS[code]
    stage = lambda code: page._STAGES.get(code, 'nessuno')
    plan = lambda code: _PLAN_WORDS[code]
    if block.grouped:
        return (f'{block.title} \u2014 {_elements(len(items))}',
                'Modifiche: ' + _counts((i.change for i in items), change),
                'Avanzamento: ' + _counts((i.stage for i in items), stage)
                + ' \u00b7 Piano: ' + _counts((i.status for i in items), plan),
                'Criticit\u00e0: ' + _counts((i.criticality for i in items), str))
    item, = items
    return (f'{item.fact.identity.repo}:{_name(item.fact.identity)}',
            f'Modifica: {change(item.change)}',
            f'Avanzamento: {stage(item.stage)} \u00b7 Piano: {plan(item.status)}',
            f'Criticit\u00e0: {item.criticality}')


def _tokens(items, field):
    return ' '.join(sorted({re.sub('[^a-z0-9]+', '-', getattr(i, field).lower()).strip('-') or 'n-d'
                            for i in items}))


def _truncate(text):
    return text if len(text) <= _NAME_CHARS else '\u2026' + text[-(_NAME_CHARS - 1):]


def _points(*points):
    return ' '.join(f'{x:g},{y:g}' for x, y in points)


def _plane(plane, title, count, top, height):
    """Gruppo del piano: data-top e data-height consentono a impact_controls di riallineare i livelli visibili."""
    cx, cy, w, h, d = _CENTER_X, top + _HEAD + _HALF_H, _HALF_W, _HALF_H, _SLAB
    return (f'<g class="ie-layer" data-plane="{plane}" data-label="{page._e(title)}" data-top="{top}" '
            f'data-height="{height}">'
            f'<text class="ie-heading" x="16" y="{cy - h - 12}">{page._e(title)} \u2014 {_elements(count)}</text>'
            f'<polygon class="ie-slab" points="{_points((cx - w, cy), (cx, cy + h), (cx, cy + h + d), (cx - w, cy + d))}"/>'
            f'<polygon class="ie-slab" points="{_points((cx, cy + h), (cx + w, cy), (cx + w, cy + d), (cx, cy + h + d))}"/>'
            f'<polygon class="ie-plane" points="{_points((cx, cy - h), (cx + w, cy), (cx, cy + h), (cx - w, cy))}"/></g>')


def _box(x, y, fill):
    a, b, h = _BOX_A, _BOX_A / 2, _BOX_H
    left = ((x - a, y - h), (x, y - h + b), (x, y + b), (x - a, y))
    right = ((x, y - h + b), (x + a, y - h), (x + a, y), (x, y + b))
    top = ((x, y - h - b), (x + a, y - h), (x, y - h + b), (x - a, y - h))
    shapes = f'<polygon class="ie-face" points="{_points(*left)}"/><polygon class="ie-face" points="{_points(*right)}"/>'
    if fill:
        lift = h * fill / 3
        shapes += (f'<polygon class="ie-fill" points="{_points((x - a, y), (x, y + b), (x, y + b - lift), (x - a, y - lift))}"/>'
                   f'<polygon class="ie-fill" points="{_points((x, y + b), (x + a, y), (x + a, y - lift), (x, y + b - lift))}"/>')
    return shapes + f'<polygon class="ie-top" points="{_points(*top)}"/>'


def _block(plane, number, block, cx, cy, label_y):
    """Blocco isometrico con etichetta esterna; restituisce id, punto di aggancio e SVG."""
    u, v = number % _COLUMNS - 1, number // _COLUMNS - 0.5
    x, y = cx + (u - v) * _CELL_X, cy + (u + v) * _CELL_Y
    lines = _words(block)
    items = block.items
    change, sign, fill = 'group', '\u03a3', 0
    if not block.grouped:
        change = items[0].change
        sign, fill = _GLYPHS[change], _STAGE_FILL.get(items[0].stage, 0)
    criticality = {i.criticality for i in items}
    badge = '!' if 'bloccante' in criticality else '?' if criticality == {'non valutata'} else '#'
    ident = f'scena-{plane}-{number + 1}'
    text = ''.join(f'<text class="{"ie-name" if n == 0 else ""}" x="{_LABEL_X}" y="{label_y + n * _LINE}">'
                   f'{page._e(_truncate(line) if n == 0 else line)}</text>' for n, line in enumerate(lines))
    repos = ' '.join(sorted({_repo(i) for i in items}))
    svg = (f'<a id="{ident}" class="ie-block" href="#confronto-{items[0].number}" data-plane="{plane}" '
           f'data-label="{page._e(lines[0])}" data-rows="{" ".join(f"confronto-{i.number}" for i in items)}" '
           f'data-count="{len(items)}" '
           f'data-repo="{page._e(repos)}" data-change="{_tokens(items, "change")}" '
           f'data-stage="{_tokens(items, "stage")}" data-status="{_tokens(items, "status")}" '
           f'data-criticality="{_tokens(items, "criticality")}">'
           f'<title>{page._e(" | ".join(lines))}</title>'
           f'<line class="ie-leader" x1="{x + _BOX_A}" y1="{y - _BOX_H / 2}" x2="{_LABEL_X - 8}" y2="{label_y - 4}"/>'
           f'<g class="ie-{change}">{_box(x, y, fill)}'
           f'<text class="ie-sign" x="{x}" y="{y - _BOX_H + 5}">{sign}</text></g>'
           f'<circle class="ie-badge" cx="{x + _BOX_A}" cy="{y - _BOX_H - _BOX_A / 2 - 4}" r="9"/>'
           f'<text class="ie-badge-sign" x="{x + _BOX_A}" y="{y - _BOX_H - _BOX_A / 2}">{badge}</text>'
           f'{text}</a>')
    return ident, (x, y - _BOX_H, plane), svg


def _legend(model, project_name, y):
    comparison = model.comparison
    period = page._PERIODS['done' if comparison.period == 'done' else 'current']
    lines = ['Legenda',
             'Modifica (segno sul blocco): + aggiunto \u00b7 ~ modificato \u00b7 \u2212 eliminato (bordo tratteggiato) '
             '\u00b7 \u2194 rinominato',
             'Piano (segno sul blocco): \u25cb previsto, non ancora riscontrato (contorno puntinato) '
             '\u00b7 ? non confrontabile, dato sconosciuto (contorno a tratto e punto)',
             'Altri segni: il punto indica una modifica n/d \u00b7 \u03a3 gruppo di elementi, con i conteggi nell\'etichetta',
             'Piano (nel testo): riscontrato \u00b7 fuori piano = presente ma non previsto \u00b7 non ancora riscontrato '
             '\u00b7 non confrontabile = dato sconosciuto',
             'Avanzamento (riempimento del blocco): un terzo consegnato \u00b7 due terzi approvato \u00b7 pieno integrato '
             '\u00b7 vuoto nessuno; i gruppi riportano i conteggi nel testo',
             'Criticit\u00e0 (badge nel cerchio, separato dal segno): ! bloccante \u00b7 ? non valutata \u00b7 # altra valutazione o mista, vedere il testo',
             'Connettori: linea puntinata = appartenenza a un modulo dedotta dal percorso, non una dipendenza '
             '\u00b7 linea piena = relazione tecnica documentata (freccia se orientata)',
             f'Provenienza: {project_name}, {model.current.version.spec["id"]}, ramo {model.ref}, {period.lower()} '
             f'alla revisione di stato {comparison.revision}']
    if comparison.partial:
        lines.append('Attenzione: dati parziali o non confrontabili, vedere la sezione Limiti.')
    body = ''.join(f'<text class="{"ie-caution" if line.startswith("Attenzione") else "ie-heading" if n == 0 else ""}" '
                   f'x="16" y="{y + n * 20}">{page._e(line)}</text>' for n, line in enumerate(lines))
    return f'<g class="ie-legend" data-top="{y}">{body}</g>', y + len(lines) * 20


def _connectors(model, items, anchors, module_of, placed):
    """Appartenenza al modulo e relazioni tecniche, solo tra blocchi presenti nella scena."""
    drawn, lines = set(), []

    def line(kind, source, target, title, marker=''):
        if source != target and (kind, source, target) not in drawn:
            drawn.add((kind, source, target))
            (x1, y1, plane1), (x2, y2, plane2) = anchors[source], anchors[target]
            same = f' data-plane="{plane1}"' if plane1 == plane2 else ''
            lines.append(f'<line class="ie-{kind}" data-from="{source}" data-to="{target}"{same} x1="{x1}" y1="{y1}" '
                         f'x2="{x2}" y2="{y2}"{marker}><title>{page._e(title)}</title></line>')

    for number, ident in placed.items():
        line('contain', ident, module_of[number], 'Appartenenza al modulo, dedotta dal percorso')
    files, modules = {}, {}
    for item in items:
        identity = item.fact.identity
        if item.number in placed:
            files.setdefault((identity.repo, identity.path), placed[item.number])
        modules.setdefault((identity.repo, identity.module), module_of[item.number])
    for link in page._compared_period(model).links.edges:
        if link.fact.kind != 'technical':
            continue
        ends = [files.get((n.identity.repo, n.identity.path)) if n.identity.path
                else modules.get((n.identity.repo, n.identity.module)) for n in (link.source, link.target)]
        if all(ends):
            arrow = ' marker-end="url(#ie-arrow)"' if link.direction == 'directed' else ''
            line('tech', *ends, f'Relazione tecnica ({link.direction}): {_name(link.source.identity)} \u2192 '
                 f'{_name(link.target.identity)}', arrow)
    return ''.join(lines)


def _plane_blocks(items):
    configurations = [i for i in items if i.fact.kind == 'configuration']
    components = [i for i in items if i.fact.kind != 'configuration']
    return {'moduli': _blocks(items, (_module, _repo)),
            'componenti': _blocks(components, (None, _module, _repo)),
            'configurazioni': _blocks(configurations, (None, _module, _repo))}


def present_planes(model: Snapshot) -> dict:
    """Piani realmente disegnati dalla scena per questo modello: identificatore -> titolo."""
    blocks = _plane_blocks(_items(model))
    return {plane: title for plane, title in _PLANES if blocks[plane]}


def render_scene(model: Snapshot, *, project_name: str) -> str:
    items = _items(model)
    planes = _plane_blocks(items)
    drawing, blocks, anchors, module_of, placed, y = [], [], {}, {}, {}, 0
    for plane, title in _PLANES:
        if not planes[plane]:
            continue
        height = max(_BAND_MIN, _HEAD + len(planes[plane]) * _STEP + 20)
        cy = y + _HEAD + _HALF_H
        drawing.append(_plane(plane, title, sum(len(b.items) for b in planes[plane]), y, height))
        for n, block in enumerate(planes[plane]):
            ident, anchor, svg = _block(plane, n, block, _CENTER_X, cy, y + _HEAD + n * _STEP)
            anchors[ident] = anchor
            blocks.append(svg)
            for item in block.items:
                (module_of if plane == 'moduli' else placed)[item.number] = ident
        y += height
    if not items:
        drawing.append(f'<text x="16" y="{_HEAD}">Nessun elemento da rappresentare: la tabella riporta i limiti.</text>')
        y = _BAND_MIN // 2
    legend, bottom = _legend(model, project_name, y)
    return (f'<svg class="ie-scene"{SVG_NAMESPACE} viewBox="0 0 {_WIDTH} {bottom + 16}" role="group" aria-labelledby="ie-scene-title">'
            '<title id="ie-scene-title">Scena isometrica a piani dell\'impatto</title>'
            f'<style>{_STYLE}</style>'
            '<defs><marker id="ie-arrow" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="8" markerHeight="8" '
            'orient="auto"><path class="ie-arrow" d="M0,0L10,5L0,10z"/></marker></defs>'
            f'{"".join(drawing)}{_connectors(model, items, anchors, module_of, placed)}{"".join(blocks)}{legend}</svg>')
