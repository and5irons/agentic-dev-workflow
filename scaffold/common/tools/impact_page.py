"""Pagina HTML dell'Explorer: tabelle semantiche dal modello, senza JavaScript.

render_page(model, project_name=...) restituisce un documento completo. Ogni
valore conserva unità, qualità, fonte e revisione del Fact; un dato None è n/d
con il suo motivo. Ogni testo del modello è dato non attendibile: esce solo
tramite _e (escape e caratteri di controllo neutralizzati), mai come markup.
Le righe hanno id stabili e un ancoraggio focalizzabile, così la scena può
selezionarle senza essere necessaria per leggerle.
"""
from __future__ import annotations

import re
from html import escape

if __package__:
    from .impact_snapshot import Snapshot
else:
    from impact_snapshot import Snapshot

_CONTROL = re.compile('[\x00-\x08\x0b-\x1f\x7f-\x9f\u202a-\u202e\u2066-\u2069]')

_PERIODS = {'freeze': 'Freeze', 'current': 'Stato attuale', 'done': 'Consuntivo'}
_QUALITY = {'planned': 'previsto', 'observed': 'osservato', 'partial': 'parziale', 'unavailable': 'n/d'}
_STAGES = {'delivered': 'consegnato', 'approved': 'approvato', 'integrated': 'integrato'}
_ROW_STATUS = {'matched': 'riscontrato', 'added': 'fuori piano', 'not_observed': 'non ancora riscontrato',
               'not_comparable': 'non confrontabile'}
_KINDS = {'configuration': 'configurazione', 'class': 'classe', 'declared_path': 'file dichiarato dal task',
          'depends_on': 'dipendenza tra task', 'technical': 'relazione tecnica',
          'review': 'referto', 'criterion': 'criterio', 'task': 'task', 'pr': 'richiesta di integrazione',
          'coverage': 'copertura AC', 'quality': 'rilievo di qualità', 'manual_test': 'conferma umana',
          'block_check': 'verifica di blocco', 'block_validity': 'validità della verifica di blocco',
          'backport': 'backport'}
_VALUES = {'A': 'aggiunto', 'M': 'modificato', 'D': 'eliminato', 'R': 'rinominato',
           'added': 'aggiunto', 'modified': 'modificato', 'deleted': 'eliminato', 'renamed': 'rinominato',
           'unchanged': 'invariato', 'covered': 'coperto', 'passed': 'superato',
           'failed': 'fallito', 'pending': 'in attesa', 'missing': 'mancante', 'stale': 'obsoleto',
           'not_applicable': 'non applicabile', 'done': 'chiuso'}
_EXPLORE = ('esplora', 'Esplora')
_SECTIONS = (('sintesi', 'Sintesi'), ('periodi', 'Periodi'), ('confronto', 'Gerarchia e confronto'),
             ('totali', 'Totali'), ('relazioni', 'Relazioni'), ('prove', 'Esiti e prove'), ('limiti', 'Limiti'))

_STYLE = '''
:root{color-scheme:dark}
body{margin:0;background:#0b1530;color:#e8eefc;font:1rem/1.5 system-ui,sans-serif}
a{color:#9cc2ff}
a:focus-visible,.scroll:focus-visible{outline:3px solid #ffd166;outline-offset:2px}
.skip{position:absolute;left:-999px}.skip:focus{left:.5rem;top:.5rem;background:#0b1530;padding:.5rem}
header,main,footer,.notice{max-width:80rem;margin:0 auto;padding:.5rem 1rem}
.notice{border:2px solid #ffd166;margin-top:1rem}
.notice dt{font-weight:700}.notice dd{margin:0 0 .25rem}
ol.crumbs{display:flex;flex-wrap:wrap;gap:.25rem 1rem;list-style:none;padding:0;margin:.5rem 0}
nav ul{display:flex;flex-wrap:wrap;gap:.5rem 1rem;list-style:none;padding:0}
section{margin:2rem 0}
.scroll{overflow-x:auto;border:1px solid #3a4a78}
table{border-collapse:collapse;min-width:60rem;width:100%}
caption{text-align:left;padding:.5rem;font-size:.9rem}
th,td{border-top:1px solid #3a4a78;padding:.4rem .6rem;text-align:left;vertical-align:top}
thead th{background:#14224a}
code,dd,p,li{overflow-wrap:anywhere}
small{display:block;color:#b8c4e6}
tr:target>*{background:#22366e;outline:2px solid #ffd166}
'''


def _e(value) -> str:
    return escape(_CONTROL.sub('\ufffd', str(value)))


def _label(identity) -> str:
    return _e(identity.repo + (':' + identity.path if identity.path else '')
              + ('#' + identity.symbol if identity.symbol else ''))


def _source(fact) -> str:
    return f' <small>Fonte: <code>{_e(fact.source)}</code> @ <code>{_e(fact.revision)}</code></small>'


def _fact(fact) -> str:
    """Valore, unità e qualità come nel modello; n/d con motivo se il valore manca."""
    value = 'n/d' if fact.value is None else _VALUES.get(fact.value, fact.value)
    reason = f' <small>Motivo: {_e(fact.reason)}</small>' if fact.reason else ''
    return f'{_e(value)} {_e(fact.unit)} ({_QUALITY[fact.quality]}){reason}{_source(fact)}'


def _optional(fact) -> str:
    return _fact(fact) if fact else 'n/d'


def _tasks(tasks) -> str:
    return _e(', '.join(tasks)) or '—'


def _table(ident, caption, headers, rows, empty, intro=''):
    """La prima cella di ogni riga è l'intestazione e l'ancora selezionabile da tastiera."""
    heading = f'<h2 id="{ident}-h">{_e(caption)}</h2>{intro}'
    if not rows:
        return f'<section id="{ident}" aria-labelledby="{ident}-h">{heading}<p>{_e(empty)}</p></section>'
    head = ''.join(f'<th scope="col">{_e(h)}</th>' for h in headers)
    body = ''.join(
        f'<tr id="{ident}-{n}"><th scope="row"><a href="#{ident}-{n}">{cells[0]}</a></th>'
        + ''.join(f'<td>{cell}</td>' for cell in cells[1:]) + '</tr>'
        for n, cells in enumerate(rows, 1))
    return (f'<section id="{ident}" aria-labelledby="{ident}-h">{heading}'
            f'<div class="scroll" role="region" aria-labelledby="{ident}-h" tabindex="0">'
            f'<table><caption>Valori con unità e qualità del dato; n/d indica un dato non disponibile.'
            f'</caption><thead><tr>{head}</tr></thead><tbody>{body}</tbody></table></div></section>')


def _statements(items, empty):
    if not items:
        return f'<p>{_e(empty)}</p>'
    return '<ul>' + ''.join(f'<li>{_e(s.text)}{_source(s.proof)}</li>' for s in items) + '</ul>'


def _summary(model):
    summary = model.summary
    return ('<section id="sintesi" aria-labelledby="sintesi-h"><h2 id="sintesi-h">Sintesi</h2>'
            f'<p>{_e(summary.change.text)}</p>{_source(summary.change.proof)}'
            f'<h3>Pronto</h3>{_statements(summary.ready, "Nessuna voce pronta registrata.")}'
            f'<h3>Manca</h3>{_statements(summary.missing, "Nessuna attività o verifica residua registrata.")}'
            f'<h3>Avvertenza</h3><p>{_e(summary.caution)}</p></section>')


def _periods(model):
    rows = []
    for key, period in (('freeze', model.freeze), ('current', model.current), ('done', model.closing)):
        if period:
            rows.append([_PERIODS[key], _e(period.at), f'<code>{_e(period.version.commit)}</code>',
                         _e(period.version.spec.get('status') or 'n/d'), '—'])
        else:
            rows.append([_PERIODS[key], 'n/d', 'n/d', 'n/d', _e(model.issues.get(key) or 'non disponibile')])
    return _table('periodi', 'Periodi', ('Periodo', 'Istante', 'Revisione di stato', 'Stato della spec', 'Motivo'),
                  rows, 'Nessun periodo.')


def _compared_period(model):
    return model.closing if model.comparison.period == 'done' else model.current


def _comparison_rows(model):
    """Righe del confronto nell'ordine della tabella (id confronto-N), con fatto e criticità."""
    period = _compared_period(model)
    for row in sorted(model.comparison.rows, key=lambda r: tuple((r.observed or r.planned).identity[2:])
                      + ((r.observed or r.planned).kind, r.stage)):
        fact = row.observed or row.planned
        yield row, fact, period.summary.criticality(fact.identity, fact.tasks)


def _comparison(model):
    comparison = model.comparison
    rows = []
    for row, fact, criticality in _comparison_rows(model):
        identity = fact.identity
        proof = _source(criticality.proof) if criticality.proof else ''
        rows.append([_e(identity.repo), _e(identity.module) or '—', _e(identity.path) or '—',
                     _e(identity.symbol) or '—', _e(_KINDS.get(fact.kind, fact.kind)),
                     _e(_STAGES.get(row.stage, '—')), _optional(row.planned), _optional(row.observed),
                     _e(_ROW_STATUS[row.status]) + (f' <small>{_e(row.reason)}</small>' if row.reason else ''),
                     f'{_e(criticality.label)} <small>{_e(criticality.reason)}</small>{proof}',
                     _tasks(fact.tasks)])
    kind = 'consuntivo' if comparison.period == 'done' else 'stato attuale'
    note = (f'Confronto del piano con il {kind} alla revisione di stato {comparison.revision}: '
            + ('parziale, vedere Limiti.' if comparison.partial else 'nessun limite dichiarato.'))
    intro = f'<p>{_e(note)}</p><h3>Residui</h3>' + _statements(comparison.residuals, 'Nessuna attività residua.')
    return _table('confronto', 'Gerarchia e confronto',
                  ('Repository', 'Modulo', 'Percorso', 'Simbolo', 'Tipo', 'Stadio', 'Piano', 'Osservato',
                   'Esito', 'Criticità', 'Task'), rows, 'Nessuna riga confrontata.', intro)


def _totals(model):
    rows = [[_e(t.observed.identity.repo), _e(_KINDS.get(t.observed.kind, t.observed.kind)),
             _e(_STAGES[t.stage]), _optional(t.planned), _fact(t.observed),
             'n/d' if t.delta is None else _e(f'{t.delta:+d} {t.observed.unit}'), _e(t.reason) or '—']
            for t in model.comparison.totals]
    return _table('totali', 'Totali', ('Repository', 'Tipo', 'Stadio', 'Piano', 'Osservato', 'Scarto', 'Motivo'),
                  rows, 'Nessun totale.')


def _node(node):
    return _e(node.task) if node.task else _label(node.identity)


def _relations(model):
    rows = []
    for period in (model.freeze, model.current, model.closing):
        if not period:
            continue
        for link in period.links.edges:
            rows.append([_PERIODS[link.fact.period], _e(_KINDS.get(link.fact.kind, link.fact.kind)),
                         _e(link.direction), _node(link.source), _node(link.target), _fact(link.fact),
                         _tasks(link.fact.tasks)])
        for fact in period.links.limits:
            rows.append([_PERIODS[fact.period], _e(_KINDS.get(fact.kind, fact.kind)), '—', '—', '—',
                         _fact(fact), _tasks(fact.tasks)])
    return _table('relazioni', 'Relazioni',
                  ('Periodo', 'Tipo', 'Direzione', 'Origine', 'Destinazione', 'Dato', 'Task'),
                  rows, 'Nessuna relazione dichiarata o documentata.')


def _evidence_checks(model):
    """Evidenze nell'ordine della tabella Esiti e prove (id prove-N)."""
    for period in (model.freeze, model.current, model.closing):
        yield from period.evidence.facts if period else ()


def _evidence(model):
    rows = []
    for check in _evidence_checks(model):
        rows.append([_PERIODS[check.period], _e(_KINDS.get(check.kind, check.kind)), _tasks(check.tasks),
                     _e(', '.join(check.ac)) or '—', _e(check.criterion) or '—',
                     _e(check.round) if check.round else '—', f'<code>{_e(check.sha)}</code>' if check.sha else '—',
                     _e(check.proof) or '—', _e(check.location) or '—', _fact(check)])
    return _table('prove', 'Esiti e prove',
                  ('Periodo', 'Tipo', 'Task', 'AC', 'Criterio', 'Giro', 'SHA', 'Tipo di prova', 'Posizione',
                   'Esito'), rows, 'Nessuna evidenza.')


def _limits(model):
    items = ''.join(f'<li>{_e(limit)}</li>' for limit in model.comparison.limits)
    body = f'<ul>{items}</ul>' if items else '<p>Nessun limite dichiarato dal modello.</p>'
    return f'<section id="limiti" aria-labelledby="limiti-h"><h2 id="limiti-h">Limiti</h2>{body}</section>'


def render_page(model: Snapshot, *, project_name: str, head: str = '', explorer: str = '', notice: str = '') -> str:
    """head, explorer e notice sono HTML già composto: stili/script, sezione «esplora» e avviso prima del contenuto."""
    spec = model.current.version.spec
    title = f"{spec['id']} — {spec.get('title') or 'senza titolo'}"
    nav = ''.join(f'<li><a href="#{key}">{name}</a></li>'
                  for key, name in ((_EXPLORE,) if explorer else ()) + _SECTIONS)
    sections = (explorer, _summary(model), _periods(model), _comparison(model), _totals(model), _relations(model),
                _evidence(model), _limits(model))
    return ('<!doctype html><html lang="it"><head><meta charset="utf-8">'
            '<meta name="viewport" content="width=device-width, initial-scale=1">'
            f'<title>Impact Explorer — {_e(title)}</title><style>{_STYLE}</style>{head}</head><body>'
            '<a class="skip" href="#contenuto">Vai al contenuto</a>'
            '<header><nav aria-label="Percorso"><ol class="crumbs">'
            f'<li>{_e(project_name)}</li><li>{_e(spec["id"])}</li><li>{_e(model.ref)}</li></ol></nav>'
            f'<h1>{_e(title)}</h1><nav aria-label="Sezioni"><ul>{nav}</ul></nav></header>'
            f'{notice}<main id="contenuto">{"".join(sections)}</main></body></html>')
