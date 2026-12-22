#!/usr/bin/env bash
# T-048-09: modello da Git sintetico e controlli statici sull'HTML. Nessuna rete,
# nessun JavaScript, nessun browser: la prova interattiva resta a T-048-17.
set -euo pipefail
cd "$(dirname "$0")/.."
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null GIT_ALLOW_PROTOCOL=''
python3 -B - <<'PY'
import re
from html.parser import HTMLParser
from pathlib import Path
from subprocess import check_output
from tempfile import TemporaryDirectory
from time import monotonic
from unittest.mock import patch

from tools.impact_page import render_page
from tools.impact_snapshot import build_snapshot
from tools.impact_summary import Criticality, Summary

SID, A, B, C = 'SPEC-001', 'T-001-01', 'T-001-02', 'T-001-03'
HOSTILE = '<img src=x onerror=alert(1)>'
PATH, CONFIG = 'app/<u>&amp;.py', 'app/demo.json'
TITLE, PROJECT = '<b>Titolo</b> "q" \'s\'', '<script>alert(1)</script>\x00\u202e'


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
                 specs=[dict(id=SID, title=TITLE)], tasks=[dict(id=t, spec=SID) for t in tasks])
    return build_snapshot(root, board, SID, deadline=monotonic() + 12)


class Page(HTMLParser):
    """Albero minimo: tag, attributi, testo e celle delle tabelle."""

    def __init__(self, html):
        super().__init__(convert_charrefs=True)
        self.tags, self.attrs, self.text = set(), [], []
        self.tables, self.regions, self.styles = [], [], []
        self._row = self._cell = None
        self.feed(html)
        self.close()

    def handle_starttag(self, tag, attrs):
        self.tags.add(tag)
        attrs = dict(attrs)
        self.attrs.append((tag, attrs))
        if tag == 'table':
            self.tables.append([])
        elif tag == 'tr':
            self._row = []
            self.tables[-1].append((attrs.get('id'), self._row))
        elif tag in ('th', 'td'):
            self._cell = [tag, attrs.get('scope'), []]
            self._row.append(self._cell)

    def handle_endtag(self, tag):
        if tag in ('th', 'td'):
            self._cell = None

    def handle_data(self, data):
        self.text.append(data)
        if self._cell:
            self._cell[2].append(data)

    def rows(self, index, data=True):
        """Righe di dati (con id), oppure l'intestazione se data è falso."""
        return [(rid, [(t, s, ' '.join(''.join(c).split())) for t, s, c in cells])
                for rid, cells in self.tables[index] if bool(rid) == data]


def flat(rows):
    return [' | '.join(text for _, _, text in cells) for _, cells in rows]


with TemporaryDirectory() as folder:
    fixture(folder, 'mono')
    manifest('frozen')
    task(A, [PATH, CONFIG])
    task(B, [PATH], depends_on=A)
    base = commit()
    write(PATH, 'class Demo: pass\nclass Second: pass\n')
    write(CONFIG, '{"segreto":"non mostrare"}')
    tip = commit()
    task(A, [PATH, CONFIG], 'done', delivered_commit=tip, delivery_base=base)
    task(B, [PATH], 'sconosciuto', depends_on=A)
    task(C, ['post.py'])
    manifest('ready')
    commit()
    model = snapshot(A, B, C)
    html = render_page(model, project_name=PROJECT)
    assert html == render_page(model, project_name=PROJECT)
    page = Page(html)
    names = ('periodi', 'confronto', 'totali', 'relazioni', 'prove')
    sections = {a['id']: a for t, a in page.attrs if t == 'section'}
    assert set(sections) == {'sintesi', *names, 'limiti'}

    # Testo non attendibile: nessun tag o attributo dal modello, solo testo.
    assert page.tags <= {'html', 'head', 'meta', 'title', 'style', 'body', 'a', 'header', 'nav', 'ol', 'li', 'ul',
                         'h1', 'h2', 'h3', 'main', 'section', 'p', 'div', 'table', 'caption', 'thead', 'tbody',
                         'tr', 'th', 'td', 'code', 'small'}
    assert not any(name.startswith('on') or name in ('src', 'style') for t, a in page.attrs
                   for name in a if t != 'style')
    assert all(a.get('href', '#').startswith('#') for t, a in page.attrs if t == 'a')
    assert not re.search(r'<script|https?://|javascript:|\x00|\u202e', html)
    body = ' '.join(''.join(page.text).split())
    for hostile in (HOSTILE, TITLE, '<script>alert(1)</script>', PATH):
        assert hostile in body, hostile
    assert 'non mostrare' not in body and 'segreto' not in body
    print('AC-2: tag, attributi, script e controlli del modello restano testo; valori di configurazione assenti')

    # AC-1: ogni dato del modello è anche in tabella, con unità, qualità, fonte e revisione.
    QUALITY = dict(planned='previsto', observed='osservato', partial='parziale', unavailable='n/d')
    STATUS = dict(matched='riscontrato', added='fuori piano', not_observed='non ancora riscontrato',
                  not_comparable='non confrontabile')

    CODES = dict(A='aggiunto', M='modificato', D='eliminato', R='rinominato', added='aggiunto',
                 modified='modificato', deleted='eliminato', renamed='rinominato', unchanged='invariato')

    def shows(cell, fact):
        value = 'n/d' if fact.value is None else str(fact.value)
        value = CODES.get(value, value)
        assert cell.startswith(f'{value} {fact.unit} ({QUALITY[fact.quality]})'), (cell, fact)
        assert f'Fonte: {fact.source} @ {fact.revision}' in cell, (cell, fact)
        assert not fact.reason or f'Motivo: {fact.reason}' in cell, (cell, fact)

    periods = flat(page.rows(0))
    assert len(periods) == 3 and model.freeze.at in periods[0] and model.freeze.version.commit in periods[0]
    assert model.current.version.commit in periods[1]
    assert 'n/d' in periods[2] and model.issues['done'] in periods[2]

    rows = page.rows(1)
    assert len(rows) == len(model.comparison.rows) and all(rid for rid, _ in rows)
    by_identity = {}
    for _, cells in rows:
        texts = [text for _, _, text in cells]
        by_identity[tuple(texts[:3]) + (texts[3], texts[4], texts[5])] = texts
    assert [rid for rid, _ in rows] == [f'confronto-{n}' for n in range(1, len(rows) + 1)]
    assert len(by_identity) == len(rows)
    for row in model.comparison.rows:
        fact = row.observed or row.planned
        i = fact.identity
        key = (i.repo, i.module or '—', i.path or '—', i.symbol or '—',
               {'configuration': 'configurazione', 'class': 'classe'}.get(fact.kind, fact.kind),
               {'delivered': 'consegnato', 'approved': 'approvato', 'integrated': 'integrato'}.get(row.stage, '—'))
        texts = by_identity[key]
        if row.planned:
            shows(texts[6], row.planned)
        else:
            assert texts[6] == 'n/d'
        if row.observed:
            shows(texts[7], row.observed)
        else:
            assert texts[7] == 'n/d'
        assert texts[8].startswith(STATUS[row.status]) and row.reason in texts[8]
        assert 'non valutata' in texts[9] and not texts[9].startswith('bloccante')
        assert texts[10] == (', '.join(fact.tasks) or '—')
    # Gerarchia: il simbolo è una riga distinta del proprio file, nello stesso modulo e repository.
    assert any(t[:5] == ['hub', 'app', PATH, 'Second', 'classe'] for t in by_identity.values())
    assert any(t[:5] == ['hub', 'app', PATH, '—', 'file'] for t in by_identity.values())
    assert any(t[:5] == ['hub', 'app', CONFIG, '—', 'configurazione'] for t in by_identity.values())

    totals = page.rows(2)
    assert len(totals) == len(model.comparison.totals)
    for (_, cells), total in zip(totals, model.comparison.totals):
        texts = [text for _, _, text in cells]
        assert texts[0] == total.observed.identity.repo
        if total.planned:
            shows(texts[3], total.planned)
        shows(texts[4], total.observed)
        assert texts[5] == ('n/d' if total.delta is None else f'{total.delta:+d} {total.observed.unit}')
        assert texts[6] == (total.reason or '—')
    classes, = [t for t in model.comparison.totals if t.observed.kind == 'class']
    assert classes.delta is None and classes.planned.value is None and classes.reason
    assert classes.observed.quality == 'partial' and f'{classes.observed.value} class (parziale)' in flat(totals)[0]

    links = flat(page.rows(3))
    edges = [e for p in (model.freeze, model.current) for e in p.links.edges]
    limits = [f for p in (model.freeze, model.current) for f in p.links.limits]
    assert len(links) == len(edges) + len(limits)
    assert any(f'dipendenza tra task | declared | {B} | {A} |' in line for line in links)
    assert any('relazione tecnica | — | — | — |' in line and limits[0].reason in line for line in links)

    evidence = flat(page.rows(4))
    facts = [f for p in (model.freeze, model.current) for f in p.evidence.facts]
    assert len(evidence) == len(facts) > 0
    assert any(f'{A} ' in line and 'chiuso status (osservato)' in line and tip in line for line in evidence)
    assert any(f'{C} ' in line and 'in attesa status (osservato)' in line for line in evidence)
    assert any('n/d status (n/d)' in line and 'Motivo:' in line for line in evidence)

    # Criticità, motivo e fonte restano visibili e sono testo anche se vengono dal modello.
    proof = model.summary.change.proof
    blocking = Criticality(proof.identity, 'bloccante', HOSTILE, proof)
    with patch.object(Summary, 'criticality', return_value=blocking):
        flagged = Page(render_page(model, project_name='p'))
    assert all(cells[9][2].startswith('bloccante ' + HOSTILE) and proof.source in cells[9][2]
               for _, cells in flagged.rows(1)) and 'img' not in flagged.tags
    assert model.summary.change.text in body and all(s.text in body for s in model.summary.missing)
    assert model.summary.caution in body and all(limit in body for limit in model.comparison.limits)
    print('AC-1: periodi, gerarchia, relazioni, criticità, esiti e prove con unità e qualità del modello')

    # AC-2: righe e titoli raggiungibili da tastiera; scorrimento senza perdere colonne.
    anchors = {a['href'][1:] for t, a in page.attrs if t == 'a' and a['href'].startswith('#')}
    ids = {a['id'] for t, a in page.attrs if 'id' in a}
    assert anchors <= ids and set(sections) <= anchors and 'contenuto' in anchors
    for index, name in enumerate(names):
        assert all(rid and f'#{rid}' in html for rid, _ in page.rows(index))
        for _, cells in page.rows(index):
            assert cells[0][:2] == ('th', 'row') and all(t == 'td' for t, _, _ in cells[1:])
    scrolls = [a for t, a in page.attrs if a.get('class') == 'scroll']
    assert len(scrolls) == len(names)
    assert all(a['tabindex'] == '0' and a['role'] == 'region' and a['aria-labelledby'] in ids for a in scrolls)
    assert [a for t, a in page.attrs if t == 'meta' and a.get('name') == 'viewport'][0]['content'] == \
        'width=device-width, initial-scale=1'
    for index in range(len(names)):
        (_, header), = page.rows(index, data=False)
        assert all(c[:2] == ('th', 'col') for c in header) and len(header) == len(page.rows(index)[0][1])
    assert html.count('<h1>') == 1
    style = html[html.index('<style>'):html.index('</style>')]
    for rule in ('overflow-x:auto', ':focus-visible', 'tr:target', '.skip:focus', 'overflow-wrap:anywhere'):
        assert rule in style, rule
    print('AC-2: ancore su ogni riga, regioni scorrevoli focalizzabili, viewport e stili di focus (controlli statici)')

    # Periodo assente, prove vuote e criticità non inventata.
    fixture(folder, 'unknown')
    base = git('rev-parse', 'HEAD')
    write(PATH, 'class Demo: pass\n')
    tip = commit()
    task(A, [PATH], 'done', delivery_base=base, delivered_commit=tip)
    manifest('done')
    commit()
    unknown = snapshot(A)
    assert unknown.freeze is None
    page = Page(render_page(unknown, project_name='p'))
    assert 'n/d' in flat(page.rows(0))[0] and unknown.issues['freeze'] in flat(page.rows(0))[0]
    totals = page.rows(2)
    assert len(totals) == len(unknown.comparison.totals) > 0
    for (_, cells), total in zip(totals, unknown.comparison.totals):
        assert total.planned is None and total.delta is None
        assert cells[3][2] == cells[5][2] == 'n/d' and total.reason in cells[6][2]
    assert all('non confrontabile' in cells[8][2] for _, cells in page.rows(1))
    print('AC-1: freeze non disponibile resta n/d con motivo, nessuno zero o scarto inventato')
PY
