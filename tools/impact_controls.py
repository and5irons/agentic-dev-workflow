"""Interazioni native dell'Explorer: selezione, isolamento dei livelli, filtri, zoom e pannello.

render_explorer(model, project_name=...) compone la pagina T-048-09 con la scena T-048-10
(render_scene) e aggiunge, senza dipendenze o rete, i controlli e un pannello di dettaglio
sincronizzato con la tabella. Senza JavaScript restano scena e tabella: controlli e pannello
sono nascosti finché lo script non parte. Sola lettura: lo script non scrive né ricarica la
pagina e non apre connessioni; ogni dato del modello arriva dal DOM server-side o da un JSON
incorporato (escape per il contesto script) e finisce nel DOM solo come testo o come
copia dei nodi già generati dal server.

Stato: vista (tutte le righe, solo previste dal freeze, solo osservate), filtri repo/stato/
criticità, livello isolato, zoom e selezione (blocco della scena o riga della tabella). Ogni
azione passa da reduce(), che scarta una selezione non più visibile: cambiare vista, filtro o
livello non lascia mai una selezione invalida. La logica pura (reduce, visible, focusOf,
layout) è separata dal DOM ed è esportata per i test quando lo script gira fuori dal browser.
I filtri iniziali (export) sono validati sui valori del modello e applicati all'avvio dallo script; senza
JavaScript la tabella mostra tutte le righe.
"""
from __future__ import annotations

import json
from typing import Callable, Optional

if __package__:
    from . import impact_page as page, impact_scene as scene
    from .impact_snapshot import Snapshot
else:
    import impact_page as page
    import impact_scene as scene
    from impact_snapshot import Snapshot

_STAGE_WORDS = {**page._STAGES, 'none': 'nessuno'}
_CHANGE_WORDS = {code: page._VALUES.get(code) or scene._CHANGE_WORDS[code] for code in scene._GLYPHS}
_VIEWS = (('all', 'Confronto'), ('plan', page._PERIODS['freeze']))

STYLE = '''
[hidden]{display:none!important}
.ie-off{display:none!important}
.ie-toolbar{display:flex;flex-wrap:wrap;gap:.5rem 1.25rem;align-items:end;margin:.5rem 0}
.ie-toolbar>div,.ie-field{display:flex;flex-wrap:wrap;gap:.25rem .5rem;align-items:center}
.ie-field,.ie-toolbar select{max-width:100%}
.ie-toolbar button,.ie-toolbar select,.ie-panel button{font:inherit;color:#e8eefc;background:#14224a;border:1px solid #6f82b8;
border-radius:.25rem;padding:.3rem .7rem}
.ie-toolbar button[aria-pressed=true]{background:#26407f;border-color:#ffd166;font-weight:700}
.ie-toolbar button[aria-pressed=true]::before{content:"\\2713\\00a0"}
.ie-toolbar button:disabled{opacity:.5}
.ie-toolbar button:focus-visible,.ie-toolbar select:focus-visible,.ie-panel button:focus-visible,
.ie-viewport:focus-visible,.ie-panel h3:focus-visible{outline:3px solid #ffd166;outline-offset:2px}
.ie-active .ie-layout{display:grid;grid-template-columns:minmax(0,2fr) minmax(16rem,1fr);gap:1rem;align-items:start}
.ie-viewport{overflow:auto;max-height:80vh;border:1px solid #3a4a78}
.ie-panel{border:1px solid #3a4a78;padding:.25rem 1rem .75rem;max-height:80vh;overflow:auto}
.ie-panel dt{font-weight:700;margin-top:.5rem}.ie-panel dd{margin:0}
.ie-panel ul{padding-left:1.25rem}
.ie-scene.ie-has-focus .ie-block{opacity:.45}
.ie-scene.ie-has-focus .ie-block.ie-selected,.ie-scene.ie-has-focus .ie-block.ie-related{opacity:1}
.ie-block.ie-selected .ie-top,.ie-block.ie-selected .ie-face{stroke:#ffd166;stroke-width:4}
.ie-block.ie-related .ie-top,.ie-block.ie-related .ie-face{stroke-width:3}
.ie-block.ie-selected .ie-name,.ie-block.ie-related .ie-name{text-decoration:underline}
.ie-scene line.ie-related-line{stroke:#ffd166;stroke-width:3}
tr.ie-selected-row>*{background:#22366e;outline:2px solid #ffd166}
@media (max-width:60rem){.ie-active .ie-layout{grid-template-columns:minmax(0,1fr)}}
'''

# Logica pura in cima, poi il DOM. Fuori dal browser (assenza di document) esporta solo la logica.
SCRIPT = r'''
(function () {
  'use strict';
  var ZOOMS = [100, 125, 150, 200, 300];
  var VIEWS = ['all', 'plan', 'observed'];
  var FILTERS = ['repo', 'status', 'criticality', 'layer'];
  var INITIAL = {view: 'all', repo: '', status: '', criticality: '', layer: '', zoom: 0, selected: null};

  function passes(row, state) {
    if (state.view === 'plan' && !row.planned) return false;
    if (state.view === 'observed' && !row.observed) return false;
    return (!state.repo || row.repo === state.repo) && (!state.status || row.status === state.status) &&
      (!state.criticality || row.criticality === state.criticality);
  }

  function visible(model, state) {
    var layerBlocks = model.blocks.filter(function (b) { return !state.layer || b.plane === state.layer; });
    var inLayer = new Set();
    layerBlocks.forEach(function (b) { b.rows.forEach(function (id) { inLayer.add(id); }); });
    var rows = model.rows.filter(function (r) { return inLayer.has(r.id) && passes(r, state); })
      .map(function (r) { return r.id; });
    var shown = new Set(rows);
    var blocks = layerBlocks.filter(function (b) { return b.rows.some(function (id) { return shown.has(id); }); })
      .map(function (b) { return b.id; });
    return {rows: rows, blocks: blocks};
  }

  function reduce(state, action, model) {
    var next = Object.assign({}, state);
    if (action.type === 'reset') next = Object.assign({}, INITIAL);
    else if (action.type === 'view' && VIEWS.indexOf(action.value) >= 0) next.view = action.value;
    else if (action.type === 'filter' && FILTERS.indexOf(action.name) >= 0) next[action.name] = String(action.value);
    else if (action.type === 'zoom') next.zoom = Math.max(0, Math.min(ZOOMS.length - 1, state.zoom + action.delta));
    else if (action.type === 'select' && (action.kind === 'block' || action.kind === 'row'))
      next.selected = {kind: action.kind, id: String(action.id)};
    else if (action.type === 'clear') next.selected = null;
    if (next.selected) {
      var shown = visible(model, next);
      if ((next.selected.kind === 'block' ? shown.blocks : shown.rows).indexOf(next.selected.id) < 0) next.selected = null;
    }
    return next;
  }

  // Stato di apertura: i filtri iniziali passano da reduce(), che ignora nomi e valori di vista sconosciuti.
  function initialState(filters, model) {
    return Object.keys(filters).reduce(function (state, name) {
      var action = name === 'view' ? {type: 'view', value: filters.view} : {type: 'filter', name: name, value: filters[name]};
      return reduce(state, action, model);
    }, Object.assign({}, INITIAL));
  }

  // Azione di selezione per un link di riga della tabella (href '#confronto-N'). Non dipende dall'hash
  // corrente: riattivare lo stesso link dopo Esc o dopo aver chiuso il pannello seleziona di nuovo la riga.
  function rowLinkAction(rowIds, href) {
    var id = String(href || '').replace(/^[^#]*#/, '');
    return rowIds.has(id) ? {type: 'select', kind: 'row', id: id} : null;
  }

  // Prove collegate ai task, senza duplicati; solo chiavi proprie (un task non può chiamarsi 'constructor').
  function proofsOf(proofsByTask, tasks) {
    var out = [], seen = new Set();
    tasks.forEach(function (task) {
      if (!Object.prototype.hasOwnProperty.call(proofsByTask, task)) return;
      proofsByTask[task].forEach(function (p) {
        if (!seen.has(p.id)) { seen.add(p.id); out.push(p); }
      });
    });
    return out;
  }

  // Righe, blocchi e connettori da evidenziare per la selezione corrente (indici in model.lines).
  function focusOf(model, state) {
    var out = {selected: [], related: [], lines: [], rows: []};
    var sel = state.selected;
    if (!sel) return out;
    var shown = visible(model, state), rows = new Set(shown.rows), blocks = new Set(shown.blocks);
    var own = sel.kind === 'row' ? [sel.id] : model.blocks.filter(function (b) { return b.id === sel.id; })[0].rows
      .filter(function (id) { return rows.has(id); });
    var group = new Set(model.blocks.filter(function (b) {
      return blocks.has(b.id) && b.rows.some(function (id) { return own.indexOf(id) >= 0; });
    }).map(function (b) { return b.id; }));
    var related = new Set(group);
    model.lines.forEach(function (line, index) {
      if (blocks.has(line.from) && blocks.has(line.to) && (group.has(line.from) || group.has(line.to))) {
        out.lines.push(index);
        related.add(line.from);
        related.add(line.to);
      }
    });
    if (sel.kind === 'block') { out.selected = [sel.id]; related.delete(sel.id); }
    out.related = Array.from(related);
    out.rows = own;
    return out;
  }

  // Livelli visibili impilati senza vuoti: spostamento verticale per livello e per legenda. Con planes
  // (identificatori dei piani con elementi mostrati) un piano senza elementi non occupa spazio.
  function layout(layers, state, planes) {
    var offsets = {}, cursor = layers.length ? layers[0].top : 0;
    layers.forEach(function (layer) {
      if ((state.layer && layer.plane !== state.layer) || (planes && planes.indexOf(layer.plane) < 0)) return;
      offsets[layer.plane] = cursor - layer.top;
      cursor += layer.height;
    });
    var last = layers[layers.length - 1];
    return {offsets: offsets, legend: last ? cursor - (last.top + last.height) : 0};
  }

  function elements(count) { return count + (count === 1 ? ' elemento' : ' elementi'); }

  // «n parola» per ogni codice, in ordine di codice, come le etichette della scena generate dal server;
  // senza words il codice è già la parola.
  function counted(rows, field, words) {
    var counts = {};
    rows.forEach(function (row) { counts[row[field]] = (counts[row[field]] || 0) + 1; });
    return Object.keys(counts).sort().map(function (code) { return counts[code] + ' ' + (words ? words[code] : code); }).join(', ');
  }

  // Le quattro righe di un blocco di gruppo ricalcolate sugli elementi mostrati; title è la prima riga originale.
  function groupLines(title, rows, words) {
    return [title.replace(/ \u2014 \d+ elementi?$/, '') + ' \u2014 ' + elements(rows.length),
      'Modifiche: ' + counted(rows, 'change', words.change),
      'Avanzamento: ' + counted(rows, 'stage', words.stage) + ' \u00b7 Piano: ' + counted(rows, 'status', words.status),
      'Criticit\u00e0: ' + counted(rows, 'criticality')];
  }

  function start() {
    var data = JSON.parse(document.getElementById('ie-data').textContent);
    var root = document.getElementById('esplora');
    var svg = root.querySelector('svg.ie-scene');
    var toolbar = document.getElementById('ie-toolbar');
    var panel = document.getElementById('ie-panel');
    var heading = document.getElementById('ie-panel-h');
    var body = document.getElementById('ie-panel-body');
    var status = document.getElementById('ie-status');
    var zoomLevel = document.getElementById('ie-zoom-level');
    var legend = svg.querySelector('g.ie-legend');
    var box = svg.getAttribute('viewBox').split(' ').map(Number);
    var rowIds = new Set(data.rows.map(function (r) { return r.id; }));
    var rowById = {};
    data.rows.forEach(function (r) { rowById[r.id] = r; });
    var layers = Array.from(svg.querySelectorAll('g.ie-layer')).map(function (g) {
      return {plane: g.dataset.plane, label: g.dataset.label, top: Number(g.dataset.top),
              height: Number(g.dataset.height), node: g, heading: g.querySelector('text.ie-heading')};
    });
    var blocks = Array.from(svg.querySelectorAll('a.ie-block')).map(function (a) {
      var texts = Array.from(a.children).filter(function (n) { return n.localName === 'text' && !n.classList.contains('ie-badge-sign'); });
      return {id: a.id, plane: a.dataset.plane, label: a.dataset.label, rows: a.dataset.rows.split(' '), node: a,
              texts: texts, title: a.querySelector('title'), original: texts.map(function (n) { return n.textContent; })};
    });
    var lines = Array.from(svg.querySelectorAll('line[data-from]')).map(function (l) {
      return {from: l.dataset.from, to: l.dataset.to, plane: l.dataset.plane || '', node: l};
    });
    var model = {rows: data.rows, blocks: blocks, lines: lines};
    var blockById = {};
    blocks.forEach(function (b) { blockById[b.id] = b; });
    var layerLabel = {};
    layers.forEach(function (l) { layerLabel[l.plane] = l.label; });
    var state = initialState(data.filters, model);

    function el(tag, text, attrs) {
      var node = document.createElement(tag);
      if (text) node.textContent = text;
      Object.keys(attrs || {}).forEach(function (key) { node.setAttribute(key, attrs[key]); });
      return node;
    }

    function button(text, attrs) { return el('button', text, Object.assign({type: 'button'}, attrs)); }

    function words(row) {
      return data.words.status[row.status] + ', avanzamento ' + data.words.stage[row.stage] +
        ', criticità ' + row.criticality;
    }

    function rowDetails(row) {
      var tr = document.getElementById(row.id);
      var heads = tr.closest('table').tHead.rows[0].cells;
      var list = el('dl');
      Array.from(tr.cells).forEach(function (cell, i) {
        list.appendChild(el('dt', heads[i].textContent));
        var dd = el('dd');
        if (i === 0) dd.textContent = cell.textContent;
        else cell.childNodes.forEach(function (n) { dd.appendChild(n.cloneNode(true)); });
        list.appendChild(dd);
      });
      body.appendChild(list);
      var proofs = proofsOf(data.proofs, row.tasks);
      body.appendChild(el('h4', 'Prove dei task collegati'));
      if (!proofs.length) body.appendChild(el('p', 'Nessuna prova registrata per i task di questo elemento.'));
      else {
        var ul = el('ul');
        proofs.forEach(function (p) {
          var li = el('li');
          li.appendChild(el('a', p.label, {href: '#' + p.id}));
          ul.appendChild(li);
        });
        body.appendChild(ul);
      }
    }

    function blockList(title, ids) {
      if (!ids.length) return;
      body.appendChild(el('h4', title));
      var ul = el('ul');
      ids.forEach(function (id) {
        var li = el('li');
        li.appendChild(button(blockById[id].label, {'data-block': id}));
        li.appendChild(document.createTextNode(' (' + layerLabel[blockById[id].plane] + ')'));
        ul.appendChild(li);
      });
      body.appendChild(ul);
    }

    function selectedLabel() {
      var sel = state.selected;
      return !sel ? 'nessuna' : sel.kind === 'row' ? rowById[sel.id].label : blockById[sel.id].label;
    }

    function renderPanel(focus) {
      var sel = state.selected;
      body.textContent = '';
      if (!sel) {
        heading.textContent = 'Sintesi';
        body.appendChild(el('p', 'Seleziona un blocco della scena o una riga della tabella per leggerne il dettaglio.'));
        Array.from(document.getElementById('sintesi').children).slice(1)
          .forEach(function (n) { body.appendChild(n.cloneNode(true)); });
        return;
      }
      var rows = focus.rows.map(function (id) { return rowById[id]; });
      heading.textContent = selectedLabel();
      body.appendChild(el('p', 'Livello: ' + (sel.kind === 'row' ? 'riga della tabella di confronto'
        : layerLabel[blockById[sel.id].plane]) + '.'));
      if (sel.kind === 'block' && rows.length < blockById[sel.id].rows.length)
        body.appendChild(el('p', rows.length + ' di ' + blockById[sel.id].rows.length +
          ' elementi corrispondono a vista e filtri.'));
      if (rows.length === 1) rowDetails(rows[0]);
      else {
        body.appendChild(el('h4', 'Elementi'));
        var ul = el('ul');
        rows.forEach(function (row) {
          var li = el('li');
          li.appendChild(button(row.label, {'data-row': row.id}));
          li.appendChild(document.createTextNode(' \u2014 ' + words(row)));
          ul.appendChild(li);
        });
        body.appendChild(ul);
      }
      blockList(sel.kind === 'row' ? 'Compare nei livelli' : 'Collegati', focus.related);
      body.appendChild(button('Chiudi il dettaglio', {'data-clear': ''}));
    }

    function render() {
      var shown = visible(model, state), focus = focusOf(model, state);
      var shownRows = new Set(shown.rows), shownBlocks = new Set(shown.blocks);
      var focusRows = new Set(focus.rows), selected = new Set(focus.selected), related = new Set(focus.related);
      data.rows.forEach(function (row) {
        var tr = document.getElementById(row.id), link = tr.querySelector('th a');
        tr.classList.toggle('ie-off', !shownRows.has(row.id));
        tr.classList.toggle('ie-selected-row', focusRows.has(row.id));
        if (focusRows.has(row.id)) link.setAttribute('aria-current', 'true'); else link.removeAttribute('aria-current');
      });
      var inPlane = {};
      blocks.forEach(function (b) {
        var rows = shownBlocks.has(b.id) ? b.rows.filter(function (id) { return shownRows.has(id); }) : [];
        inPlane[b.plane] = (inPlane[b.plane] || 0) + rows.length;
        // Conteggi in scena (e quindi in PNG e stampa) uguali agli elementi mostrati; un blocco intero resta com'è.
        var lines = rows.length && rows.length < b.rows.length
          ? groupLines(b.original[0], rows.map(function (id) { return rowById[id]; }), data.words) : b.original;
        b.texts.forEach(function (node, i) { node.textContent = lines[i]; });
        b.title.textContent = lines.join(' | ');
        b.node.classList.toggle('ie-off', !shownBlocks.has(b.id));
        b.node.classList.toggle('ie-selected', selected.has(b.id));
        b.node.classList.toggle('ie-related', related.has(b.id));
        if (selected.has(b.id)) b.node.setAttribute('aria-current', 'true'); else b.node.removeAttribute('aria-current');
      });
      var drawn = new Set(focus.lines);
      lines.forEach(function (l, i) {
        l.node.classList.toggle('ie-off', !(shownBlocks.has(l.from) && shownBlocks.has(l.to)));
        l.node.classList.toggle('ie-related-line', drawn.has(i));
      });
      svg.classList.toggle('ie-has-focus', !!state.selected);
      var occupied = layers.filter(function (l) { return inPlane[l.plane]; }).map(function (l) { return l.plane; });
      var place = layout(layers, state, occupied);
      function move(node, dy) {
        if (dy) node.setAttribute('transform', 'translate(0 ' + dy + ')'); else node.removeAttribute('transform');
      }
      layers.forEach(function (l) {
        l.node.classList.toggle('ie-off', occupied.indexOf(l.plane) < 0);
        l.heading.textContent = l.label + ' \u2014 ' + elements(inPlane[l.plane] || 0);
        move(l.node, place.offsets[l.plane] || 0);
      });
      blocks.forEach(function (b) { move(b.node, place.offsets[b.plane] || 0); });
      lines.forEach(function (l) { move(l.node, l.plane ? place.offsets[l.plane] || 0 : 0); });
      if (legend) move(legend, place.legend);
      svg.setAttribute('viewBox', [box[0], box[1], box[2], box[3] + place.legend].join(' '));
      svg.style.width = ZOOMS[state.zoom] + '%';
      zoomLevel.textContent = ZOOMS[state.zoom] + '%';
      toolbar.querySelectorAll('[data-view]').forEach(function (b) {
        b.setAttribute('aria-pressed', String(b.dataset.view === state.view));
      });
      toolbar.querySelectorAll('select[data-filter]').forEach(function (s) { s.value = state[s.dataset.filter]; });
      var zoomIn = document.getElementById('ie-zoom-in'), zoomOut = document.getElementById('ie-zoom-out');
      var atMax = state.zoom === ZOOMS.length - 1, atMin = state.zoom === 0;
      zoomIn.disabled = zoomOut.disabled = false;
      // Un pulsante disabilitato perde il focus: al limite si passa al pulsante opposto.
      if (atMax && document.activeElement === zoomIn) zoomOut.focus();
      if (atMin && document.activeElement === zoomOut) zoomIn.focus();
      zoomIn.disabled = atMax;
      zoomOut.disabled = atMin;
      var view = toolbar.querySelector('[data-view="' + state.view + '"]').textContent;
      status.textContent = 'Vista: ' + view + ' \u00b7 ' + shownRows.size + ' di ' + data.rows.length +
        ' elementi mostrati' + (shownRows.size || !data.rows.length ? '' : ' (nessuno corrisponde: azzera i filtri)') + ' \u00b7 Selezione: ' +
        selectedLabel();
      renderPanel(focus);
    }

    function dispatch(action, refocus) {
      state = reduce(state, action, model);
      render();
      if (refocus) heading.focus();
    }

    layers.forEach(function (l) {
      document.getElementById('ie-layer').appendChild(el('option', l.label, {value: l.plane}));
    });
    document.getElementById('ie-layer').parentNode.hidden = !layers.length;
    toolbar.addEventListener('click', function (e) {
      var b = e.target.closest('button');
      if (!b) return;
      if (b.dataset.view) dispatch({type: 'view', value: b.dataset.view});
      else if (b.dataset.zoom) dispatch({type: 'zoom', delta: Number(b.dataset.zoom)});
      else if (b.id === 'ie-reset') dispatch({type: 'reset'});
    });
    toolbar.addEventListener('change', function (e) {
      if (e.target.dataset.filter) dispatch({type: 'filter', name: e.target.dataset.filter, value: e.target.value});
    });
    svg.addEventListener('click', function (e) {
      var a = e.target.closest('a.ie-block');
      if (!a) return;
      e.preventDefault();
      dispatch({type: 'select', kind: 'block', id: a.id});
    });
    panel.addEventListener('click', function (e) {
      var b = e.target.closest('button');
      if (!b) return;
      if (b.dataset.block) dispatch({type: 'select', kind: 'block', id: b.dataset.block}, true);
      else if (b.dataset.row) dispatch({type: 'select', kind: 'row', id: b.dataset.row}, true);
      else if (b.hasAttribute('data-clear')) dispatch({type: 'clear'}, true);
    });
    document.addEventListener('keydown', function (e) {
      if (e.key === 'Escape' && state.selected) dispatch({type: 'clear'}, panel.contains(document.activeElement));
    });
    // Il clic (o Invio) su un link riga seleziona sempre, anche se l'hash è già quello e non scatta hashchange.
    // Nessun preventDefault: l'ancora e il comportamento senza JavaScript restano invariati.
    document.addEventListener('click', function (e) {
      var a = e.target.closest('tr th a');
      var action = a && rowLinkAction(rowIds, a.getAttribute('href'));
      if (action) dispatch(action);
    });
    function fromHash() {
      var action = rowLinkAction(rowIds, location.hash);
      if (action) dispatch(action);
    }
    window.addEventListener('hashchange', fromHash);
    root.classList.add('ie-active');
    toolbar.hidden = status.hidden = panel.hidden = false;
    render();
    fromHash();
  }

  var core = {reduce: reduce, visible: visible, focusOf: focusOf, layout: layout, rowLinkAction: rowLinkAction,
              initialState: initialState, proofsOf: proofsOf, INITIAL: INITIAL, ZOOMS: ZOOMS};
  if (typeof document === 'undefined') {
    if (typeof module !== 'undefined' && module.exports) module.exports = core;
  } else if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', start);
  else start();
})();
'''


def _script_json(data) -> str:
    """JSON per un <script type=application/json>: nessun carattere che possa chiudere o aprire markup."""
    text = json.dumps(data, ensure_ascii=True, separators=(',', ':'))
    return text.replace('<', '\\u003c').replace('>', '\\u003e').replace('&', '\\u0026')


def _data(model):
    """Una voce per riga del confronto, con gli stessi id della tabella (confronto-N)."""
    rows = []
    for number, (row, fact, criticality) in enumerate(page._comparison_rows(model), 1):
        identity = fact.identity
        rows.append({'id': f'confronto-{number}', 'label': f'{identity.repo}:{scene._name(identity)}',
                     'repo': identity.repo, 'status': row.status, 'stage': row.stage or 'none',
                     'criticality': criticality.label, 'change': scene._change(row), 'planned': row.planned is not None,
                     'observed': row.observed is not None, 'tasks': list(fact.tasks)})
    proofs = {}
    for number, check in enumerate(page._evidence_checks(model), 1):
        value = 'n/d' if check.value is None else page._VALUES.get(check.value, check.value)
        label = (f'{page._KINDS.get(check.kind, check.kind)} {", ".join(check.tasks)}'
                 + (f' giro {check.round}' if check.round else '') + f': {value}')
        for task in check.tasks:
            proofs.setdefault(task, []).append({'id': f'prove-{number}', 'label': label})
    return {'rows': rows, 'proofs': proofs,
            'words': {'status': page._ROW_STATUS, 'stage': _STAGE_WORDS, 'change': _CHANGE_WORDS}}


def _select(ident, label, name, options):
    items = ''.join(f'<option value="{page._e(value)}">{page._e(text)}</option>' for value, text in options)
    return (f'<span class="ie-field"><label for="{ident}">{label}</label>'
            f'<select id="{ident}" data-filter="{name}"><option value="">Tutti</option>{items}</select></span>')


def _views(model):
    period = page._PERIODS['done' if model.comparison.period == 'done' else 'current']
    return _VIEWS + (('observed', period),)


def _toolbar(model, rows):
    buttons = ''.join(f'<button type="button" data-view="{view}" aria-pressed="{str(view == "all").lower()}">'
                      f'{label}</button>' for view, label in _views(model))
    statuses = sorted({(page._ROW_STATUS[r['status']], r['status']) for r in rows})
    return ('<div id="ie-toolbar" class="ie-toolbar" role="group" aria-label="Vista, filtri, livelli e zoom" hidden>'
            f'<div role="group" aria-label="Periodo">{buttons}</div>'
            + _select('ie-repo', 'Repository', 'repo', [(r, r) for r in sorted({r['repo'] for r in rows})])
            + _select('ie-status-filter', 'Stato', 'status', [(code, text) for text, code in statuses])
            + _select('ie-criticality', 'Criticità', 'criticality',
                      [(c, c) for c in sorted({r['criticality'] for r in rows})])
            + _select('ie-layer', 'Livello', 'layer', [])
            + '<div role="group" aria-label="Zoom"><button type="button" id="ie-zoom-out" data-zoom="-1">Riduci</button>'
            '<output id="ie-zoom-level">100%</output>'
            '<button type="button" id="ie-zoom-in" data-zoom="1">Ingrandisci</button></div>'
            '<button type="button" id="ie-reset">Torna alla sintesi</button></div>')


def _initial_filters(model, rows, filters):
    """Filtri iniziali validati sui valori del modello (layer: i piani della scena) e descrizione di quelli attivi (ValueError se non validi)."""
    views = dict(_views(model))
    allowed = {'view': views, 'repo': {r['repo']: r['repo'] for r in rows},
               'status': {r['status']: page._ROW_STATUS[r['status']] for r in rows},
               'criticality': {r['criticality']: r['criticality'] for r in rows}, 'layer': scene.present_planes(model)}
    names = {'view': 'Periodo', 'repo': 'Repository', 'status': 'Stato', 'criticality': 'Criticità', 'layer': 'Livello'}
    clean, labels = {}, []
    for name, value in (filters or {}).items():
        if name not in allowed or value not in ('', *allowed[name]):
            raise ValueError(f'filtro non valido: {name}={value!r}')
        if value:
            clean[name] = value
            labels.append(f'{names[name]}: {allowed[name][value]}')
    return clean, labels


def render_explorer(model: Snapshot, *, project_name: str, filters: Optional[dict] = None,
                    notice: Optional[Callable[[list], str]] = None, head: str = '') -> str:
    """Pagina completa: tabelle T-048-09, scena T-048-10 e controlli, tutto locale.

    filters: filtri iniziali (view, repo, status, criticality, layer) applicati all'apertura dallo script.
    notice: riceve le descrizioni dei filtri attivi e restituisce l'HTML dell'avviso da anteporre al contenuto.
    head: HTML già composto (stili/script) aggiunto dopo quelli dei controlli."""
    data = _data(model)
    data['filters'], labels = _initial_filters(model, data['rows'], filters)
    explorer = ('<section id="esplora" aria-labelledby="esplora-h"><h2 id="esplora-h">Esplora l\'impatto</h2>'
                + _toolbar(model, data['rows'])
                + '<p id="ie-status" role="status" hidden></p><div class="ie-layout">'
                '<div id="ie-viewport" class="ie-viewport" role="region" aria-label="Scena isometrica" tabindex="0">'
                + scene.render_scene(model, project_name=project_name)
                + '</div><aside id="ie-panel" class="ie-panel" aria-labelledby="ie-panel-h" hidden>'
                '<h3 id="ie-panel-h" tabindex="-1">Sintesi</h3><div id="ie-panel-body"></div></aside></div>'
                f'<script type="application/json" id="ie-data">{_script_json(data)}</script></section>')
    return page.render_page(model, project_name=project_name, explorer=explorer, notice=notice(labels) if notice else '',
                            head=f'<style>{STYLE}</style><script>{SCRIPT}</script>{head}')
