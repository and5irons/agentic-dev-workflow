"""Export HTML autonomo e interno dell'Explorer: un solo documento, senza rete né azioni sul progetto.

render_export(model, project_name=..., filters=...) restituisce la pagina interattiva di impact_controls
(tabelle, scena SVG, filtri, pannello) con un avviso di riservatezza in testa: progetto, spec, ramo, periodo,
revisione, filtri all'apertura e fonti. Gli stili e lo script sono incorporati e il documento non contiene
URL, namespace, moduli, form, risorse o connessioni: riaperto offline funziona come l'originale. Senza JavaScript
restano le tabelle complete.

Minimizzazione: il modello non contiene sorgenti né valori di configurazione grezzi; qui si omettono inoltre i
testi che sembrano credenziali, percorsi assoluti o indirizzi di rete (anche se citati da una spec o da un
messaggio di errore). L'omissione agisce sul documento finale e lascia intatti markup, JSON e script. Solo lettura:
nessun file viene scritto; il download o la stampa restano azioni esplicite dell'utente.

Immagine e stampa (T-048-13): con JavaScript compaiono «Scarica PNG» e «Stampa o salva PDF». Il PNG è disegnato nel
browser su un canvas dalla scena SVG visibile (livelli, filtri e vista correnti, legenda inclusa) e dai testi già presenti
nel documento minimizzato: titolo, progetto, spec, ramo, periodi, filtri, fonti, avviso e limiti. Senza canvas il pulsante
è disattivato con un messaggio e la tabella resta disponibile. Il PDF è il foglio di stampa del browser («Salva come PDF»):
tema chiaro, nessun controllo, tabelle con intestazione ripetuta e senza tagli. Senza JavaScript restano scena e tabelle,
stampabili con lo stesso foglio. Nessun file è creato dal server e nessuna risorsa è esterna al documento.
"""
from __future__ import annotations

import json
import re
from typing import Optional

if __package__:
    from . import impact_controls as controls, impact_page as page, impact_scene as scene
    from .impact_snapshot import Snapshot
else:
    import impact_controls as controls
    import impact_page as page
    import impact_scene as scene
    from impact_snapshot import Snapshot

# Un valore finisce a spazio, virgolette, markup o separatore; nel JSON incorporato la barra rovesciata apre un
# escape (\" \u003c), quindi non fa parte del valore e un'eventuale barra finale viene restituita intatta.
# Fanno eccezione '&amp;' (HTML) e '\u0026' (JSON), che separano i parametri di un URL ma non chiudono il valore.
_VALUE = r'(?:[^\s"\'<>&,;\\]|&amp;|\\u0026)'
_ESCAPED = r'|(?<=\\u003c)|(?<=\\u003e)|(?<=\\u0026)|(?<=\\[nrt])'  # anche subito dopo un escape nel JSON
_START = rf'(?:(?<![A-Za-z0-9]){_ESCAPED})'  # a differenza di \b scatta anche dopo '_' (GITHUB_TOKEN=...)
# Virgolette come compaiono nel documento: letterali (JSON incorporato), escapate nel JSON (\") o entità HTML
# (html.escape le rende &quot; e &#x27;): la stessa regola copre testo HTML, JSON e script in un solo passaggio.
_QUOTE = r'(?:&quot;|&#x27;|&#0?39;|&#34;|\\?["\'])'
_QUOTED_VALUE = r'(?:[^\s<>&"\'\\]|\s(?=[^"\']*["\'&\\])|&amp;|\\u0026)+'  # tra virgolette ammette gli spazi
_LEFT = rf'(?:(?<![A-Za-z0-9_.~:/-]){_ESCAPED})'
_OMISSIONS = (
    ('[percorso omesso]', re.compile(
        rf'{_LEFT}/(?:Users|home|root|var|tmp|private|opt|etc|mnt|srv|usr|Volumes)\b{_VALUE}*'
        r'|(?<![A-Za-z0-9])[A-Za-z]:[\\/][^\s"\'<>&,;]*')),
    # (?<!\\): lo schema non inizia dentro un escape JSON (\u003e, \n), dove la lettera seguente la barra non è parte dell'URL
    ('[indirizzo omesso]', re.compile(rf'(?<!\\){_START}[A-Za-z][A-Za-z0-9+.-]*://{_VALUE}*')),
    ('[credenziale omessa]', re.compile(
        rf'{_START}'
        r'(?:gh[pousr]_[A-Za-z0-9]{20,}|github_pat_\w{20,}|glpat-[\w-]{16,}|sk-[\w-]{16,}|AKIA[0-9A-Z]{16}'
        r'|xox[abprs]-[A-Za-z0-9-]{10,}|eyJ[\w-]{8,}\.[\w-]{8,}\.[\w-]{8,})'
        rf'|{_START}Bearer\s+[\w.~+/=-]{{8,}}|-----BEGIN [A-Z ]*PRIVATE KEY-----'
        rf'|{_START}(?:token|secret_?(?:access_)?key|secret|password|passwd|api[_-]?key|authorization|credential)s?\b'
        rf'{_QUOTE}?\s*[:=]\s*'
        rf'(?:{_QUOTE}{_QUOTED_VALUE}|(?:(?:Bearer|Basic|Token)\s+)?{_VALUE}+)',
        re.I)),
)
_NOTICE = ("Documento per uso interno: non pubblicarlo né inoltrarlo fuori dall'organizzazione. È una copia statica "
           "di un'analisi in sola lettura: non contiene credenziali, percorsi assoluti, codice sorgente né valori "
           "di configurazione e non permette azioni sul progetto. Un piano o una configurazione non dimostrano "
           "che la funzione sia attiva.")


_STYLE = '''
.ie-export{display:flex;flex-wrap:wrap;gap:.5rem 1rem;align-items:center;max-width:80rem;margin:.5rem auto;padding:.25rem 1rem}
.ie-export button{font:inherit;color:#e8eefc;background:#14224a;border:1px solid #6f82b8;border-radius:.25rem;padding:.3rem .7rem}
.ie-export button:focus-visible{outline:3px solid #ffd166;outline-offset:2px}
.ie-export button:disabled{opacity:.5}
.ie-print-only{display:none}
@media print{
@page{size:A4 landscape;margin:12mm}
:root{color-scheme:light}
body{background:#fff;color:#000;font-size:10pt}
a{color:#000;text-decoration:none}
.skip,nav[aria-label=Sezioni],#ie-toolbar,#ie-status,#ie-panel,.ie-export{display:none!important}
.ie-print-only:not(:empty){display:block;max-width:80rem;margin:.5rem auto;padding:.25rem 1rem;border:1px solid #000}
.notice{border:2px solid #000;break-inside:avoid}
section{margin:1rem 0}
h2,h3,caption{break-after:avoid}
.ie-active .ie-layout{display:block}
.ie-viewport{overflow:visible;max-height:none;border:0}
.ie-scene{width:100%!important;max-height:165mm;break-inside:avoid;background:#0b1530;
print-color-adjust:exact;-webkit-print-color-adjust:exact}
.scroll{overflow:visible;border:0}
table{min-width:0;font-size:8pt}
th,td{border:1px solid #888;color:#000;overflow-wrap:anywhere}
thead{display:table-header-group}
thead th,tr:target>*,tr.ie-selected-row>*{background:#eee;outline:0}
tr{break-inside:avoid}
small{color:#333}
}
'''

# Logica pura in cima, poi il DOM. Fuori dal browser (assenza di document) esporta solo la logica.
_SCRIPT = r'''
(function () {
  'use strict';
  var PAD = 24, GAP = 16, MAX_SCALE = 2, MAX_PIXELS = 16000000, MAX_LIMITS = 10;
  var FONT = 'system-ui, sans-serif';
  var STYLES = {title: {font: 'bold 22px ' + FONT, color: '#e8eefc', line: 30},
                head: {font: 'bold 16px ' + FONT, color: '#9cc2ff', line: 26},
                body: {font: '14px ' + FONT, color: '#e8eefc', line: 20},
                note: {font: '14px ' + FONT, color: '#ffd166', line: 20}};
  var UNAVAILABLE = 'Esportazione PNG non disponibile: il browser non permette di disegnare su un canvas o la scena ' +
    'non è presente. La tabella resta disponibile e si può usare «Stampa o salva PDF».';
  var FAILED = 'Immagine non generata: il browser ha rifiutato il disegno. Usa «Stampa o salva PDF»; la tabella resta disponibile.';

  // Righe di testo che stanno in width secondo measure(testo); una parola più larga viene spezzata.
  function wrapText(text, width, measure) {
    var lines = [], line = '';
    String(text).split(/\s+/).filter(Boolean).forEach(function (word) {
      var candidate = line ? line + ' ' + word : word;
      if (measure(candidate) <= width) { line = candidate; return; }
      if (line) lines.push(line);
      while (word.length > 1 && measure(word) > width) {
        var cut = word.length - 1;
        while (cut > 1 && measure(word.slice(0, cut)) > width) cut -= 1;
        lines.push(word.slice(0, cut));
        word = word.slice(cut);
      }
      line = word;
    });
    if (line) lines.push(line);
    return lines.length ? lines : [''];
  }

  // parts: [{style, text}] -> righe con baseline y e altezza totale.
  function layoutText(parts, width, measure) {
    var rows = [], y = 0;
    parts.forEach(function (part) {
      wrapText(part.text, width, function (text) { return measure(text, part.style); }).forEach(function (text) {
        y += STYLES[part.style].line;
        rows.push({style: part.style, text: text, y: y - 6});
      });
    });
    return {rows: rows, height: y};
  }

  // Fattore di scala: nitido (2x) ma entro i limiti di area dei canvas dei browser.
  function fitScale(width, height) {
    return Math.min(MAX_SCALE, Math.sqrt(MAX_PIXELS / (width * height)));
  }

  function fileName(spec) {
    var safe = String(spec).replace(/[^A-Za-z0-9._-]+/g, '-').replace(/^-+|-+$/g, '');
    return 'impact-explorer-' + (safe || 'vista') + '.png';
  }

  function viewDescription(status, filters) {
    return status + ' \u00b7 Filtri: ' + (filters.length ? filters.join('; ') : 'nessuno');
  }

  function limitLines(items, max) {
    if (!items.length) return ['Nessun limite dichiarato dal modello.'];
    var lines = items.slice(0, max).map(function (item) { return '\u2022 ' + item; });
    if (items.length > max) lines.push('\u2026 e altri ' + (items.length - max) + ' limiti: vedere la sezione Limiti.');
    return lines;
  }

  function makeCanvas(doc) {
    var canvas = doc.createElement('canvas');
    var ctx = canvas && canvas.getContext ? canvas.getContext('2d') : null;
    return ctx && canvas.toBlob ? {canvas: canvas, ctx: ctx} : null;
  }

  function start() {
    var svg = document.querySelector('svg.ie-scene');
    var status = document.getElementById('ie-status');
    var box = document.getElementById('ie-export');
    var pngButton = document.getElementById('ie-png');
    var message = document.getElementById('ie-export-msg');
    var messageText = document.getElementById('ie-export-text');
    var printView = document.getElementById('ie-print-view');
    var surface = makeCanvas(document);

    function say(text) { messageText.textContent = text; message.hidden = false; }

    function noticeRows() {
      return Array.from(document.querySelectorAll('#uso-interno dt')).map(function (dt) {
        return [dt.textContent, dt.nextElementSibling.textContent];
      });
    }

    // Vista corrente: stato dei controlli e filtri attivi, come testo già presente nel documento.
    function currentView() {
      var filters = Array.from(document.querySelectorAll('#ie-toolbar select[data-filter]')).filter(function (s) {
        return s.value;
      }).map(function (s) {
        return document.querySelector('label[for="' + s.id + '"]').textContent + ': ' + s.options[s.selectedIndex].textContent;
      });
      return viewDescription(status.textContent, filters);
    }

    function headerParts(rows) {
      var parts = [{style: 'title', text: document.querySelector('h1').textContent}];
      rows.filter(function (row) { return !/^Filtri/.test(row[0]); }).forEach(function (row) {
        parts.push({style: 'body', text: row[0] + ': ' + row[1]});
      });
      parts.push({style: 'body', text: 'Vista esportata: ' + currentView()});
      parts.push({style: 'note', text: document.querySelector('#uso-interno h2').textContent + ': ' +
        document.querySelector('#uso-interno p').textContent});
      return parts;
    }

    function footerParts() {
      var items = Array.from(document.querySelectorAll('#limiti li')).map(function (li) { return li.textContent; });
      return [{style: 'head', text: 'Limiti'}].concat(limitLines(items, MAX_LIMITS).map(function (text) {
        return {style: 'body', text: text};
      }));
    }

    function download(blob, name) {
      var link = document.createElement('a');
      var address = URL.createObjectURL(blob);
      link.href = address;
      link.download = name;
      document.body.appendChild(link);
      link.click();
      link.remove();
      setTimeout(function () { URL.revokeObjectURL(address); }, 1000);
      say('Immagine ' + name + ' scaricata.');
    }

    function exportPng() {
      var rows = noticeRows(), ctx = surface.ctx;
      var view = svg.getAttribute('viewBox').split(' ').map(Number), w = view[2], h = view[3];
      var clone = svg.cloneNode(true);
      clone.querySelectorAll('.ie-off').forEach(function (node) { node.remove(); });
      clone.setAttribute('width', w);
      clone.setAttribute('height', h);
      clone.setAttribute('style', 'width:' + w + 'px;height:' + h + 'px');  // la regola 100% della scena non vale fuori dalla pagina
      function measure(text, style) { ctx.font = STYLES[style].font; return ctx.measureText(text).width; }
      var head = layoutText(headerParts(rows), w, measure), foot = layoutText(footerParts(), w, measure);
      var width = w + 2 * PAD, height = 2 * PAD + head.height + h + foot.height + 2 * GAP;
      var scale = fitScale(width, height), sceneTop = PAD + head.height + GAP;
      surface.canvas.width = Math.floor(width * scale);
      surface.canvas.height = Math.floor(height * scale);
      ctx.scale(scale, scale);
      ctx.fillStyle = '#0b1530';
      ctx.fillRect(0, 0, width, height);
      function paint(layout, top) {
        layout.rows.forEach(function (row) {
          ctx.font = STYLES[row.style].font;
          ctx.fillStyle = STYLES[row.style].color;
          ctx.fillText(row.text, PAD, top + row.y);
        });
      }
      paint(head, PAD);
      paint(foot, sceneTop + h + GAP);
      var spec = rows.filter(function (row) { return row[0] === 'Specifica'; })[0];
      var image = new Image();
      image.onload = function () {
        ctx.drawImage(image, PAD, sceneTop, w, h);
        surface.canvas.toBlob(function (blob) {
          if (blob) download(blob, fileName(spec ? spec[1] : '')); else say(FAILED);
        }, 'image/png');
      };
      image.onerror = function () { say(FAILED); };
      image.src = 'data:image/svg+xml;charset=utf-8,' + encodeURIComponent(new XMLSerializer().serializeToString(clone));
    }

    if (surface && svg) pngButton.addEventListener('click', exportPng);
    else { pngButton.disabled = true; say(UNAVAILABLE); }
    document.getElementById('ie-print').addEventListener('click', function () { window.print(); });
    window.addEventListener('beforeprint', function () { printView.textContent = 'Vista stampata: ' + currentView(); });
    window.addEventListener('afterprint', function () { printView.textContent = ''; });
    box.hidden = false;
  }

  var core = {wrapText: wrapText, layoutText: layoutText, fitScale: fitScale, fileName: fileName,
              viewDescription: viewDescription, limitLines: limitLines, makeCanvas: makeCanvas};
  if (typeof document === 'undefined') {
    if (typeof module !== 'undefined' && module.exports) module.exports = core;
  } else if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', start);
  else start();
})();
'''
_ACTIONS = (
    '<div id="ie-export" class="ie-export" role="group" aria-label="Esporta la vista" hidden>'
    '<button type="button" id="ie-png">Scarica PNG</button>'
    '<button type="button" id="ie-print">Stampa o salva PDF</button>'
    '<span>Il PDF si salva dalla finestra di stampa del browser.</span></div>'
    '<p id="ie-export-msg" class="ie-export" role="status" hidden><span id="ie-export-text"></span> '
    '<a href="#confronto">Vai alla tabella di confronto</a></p>'
    '<p id="ie-print-view" class="ie-print-only"></p>')


def _omit(html: str) -> str:
    for replacement, pattern in _OMISSIONS:
        html = pattern.sub(lambda m: replacement + re.search(r'\\*$', m.group()).group(), html)
    return html


def _sources(model: Snapshot) -> str:
    facts = [fact for _, fact, _ in page._comparison_rows(model)]
    return ', '.join(sorted({fact.source for fact in facts})) or 'nessuna'


def _notice(model: Snapshot, project_name: str, filters: list) -> str:
    spec = model.current.version.spec
    compared = page._compared_period(model)
    freeze = (f'{page._e(model.freeze.at)} (revisione di stato {page._e(model.freeze.version.commit)})'
              if model.freeze else f'n/d: {page._e(model.issues.get("freeze") or "non disponibile")}')
    rows = (('Progetto', page._e(project_name)), ('Specifica', page._e(spec['id'])), ('Ramo', page._e(model.ref)),
            ('Piano (Freeze)', freeze),
            ('Confronto con', f'{page._PERIODS[model.comparison.period]} al {page._e(compared.at)} '
                              f'(revisione di stato {page._e(model.comparison.revision)})'),
            ('Filtri all\'apertura', page._e('; '.join(filters) or 'nessuno: tutte le righe del confronto')),
            ('Fonti', page._e(_sources(model))))
    items = ''.join(f'<dt>{name}</dt><dd>{value}</dd>' for name, value in rows)
    return ('<aside id="uso-interno" class="notice" role="note" aria-labelledby="uso-interno-h">'
            f'<h2 id="uso-interno-h">Uso interno · riservato</h2><p>{page._e(_NOTICE)}</p><dl>{items}</dl>'
            '<p>I filtri si applicano con JavaScript; senza, le tabelle riportano tutte le righe.</p></aside>')


def render_export(model: Snapshot, *, project_name: str, filters: Optional[dict] = None) -> str:
    """filters: filtri iniziali di impact_controls (view, repo, status, criticality, layer); ValueError se non validi."""
    html = controls.render_explorer(model, project_name=project_name, filters=filters,
                                    notice=lambda active: _notice(model, project_name, active) + _ACTIONS,
                                    head=f'<style>{_STYLE}</style><script>{_SCRIPT}</script>')
    return _omit(html.replace(scene.SVG_NAMESPACE, '', 1))  # l'SVG incorporato in HTML non ne ha bisogno


def with_dashboard_return(html: str, target: str) -> str:
    """Aggiunge il ritorno alla dashboard al documento servito dalla postazione.

    Il collegamento lo crea uno script solo se la pagina arriva da http o https: il sorgente salvato e riaperto da
    file resta autonomo. target è un percorso della postazione; ValueError se il documento non è quello di render_export."""
    head, tag, rest = html.partition('</head>')
    start, body, tail = rest.partition('<body>')
    if not (tag and body and head.startswith('<!doctype html>')):
        raise ValueError('documento inatteso')
    back = json.dumps(target).replace('<', '\\u003c')
    script = ('<script>(function(s){if(!/^https?:$/.test(location.protocol))return;'
              'var n=document.createElement("nav"),a=document.createElement("a");n.className="ie-back";'
              'n.setAttribute("aria-label","Dashboard");a.href=' + back + ';a.textContent="\\u2190 Torna alla dashboard";'
              'n.appendChild(a);s.parentNode.insertBefore(n,s)})(document.currentScript)</script>')
    return (head + '<style>.ie-back{max-width:80rem;margin:0 auto;padding:.5rem 1rem}'
            '@media print{.ie-back{display:none}}</style>' + tag + start + body + script + tail)
