#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cmp "$ROOT/tools/board-view.py" "$ROOT/scaffold/common/tools/board-view.py"
PYTHONDONTWRITEBYTECODE=1 python3 - "$ROOT/tools/board-view.py" <<'PY'
import html
import importlib.util
import re
import sys
import threading
from urllib.parse import parse_qs, urlsplit
from urllib.request import urlopen

spec = importlib.util.spec_from_file_location('board_view', sys.argv[1])
board = importlib.util.module_from_spec(spec)
spec.loader.exec_module(board)


def task(id_, section, owner='', repo=None):
    return dict(id=id_, title='Task ' + id_, spec='SPEC-001', section=section,
                owner=owner, repo=repo, status='done' if section == 'fatti' else 'todo')


ada = 'ada/pi@mac'
bea = 'bea/codex@pc'
cesare = 'cesare/claude@mac'
finished = [task('T-001-01', 'fatti', ada, 'app'), task('T-001-02', 'fatti', bea, 'app'),
            task('T-001-03', 'fatti', cesare, 'app'), task('T-001-04', 'fatti', bea, 'api')]
ongoing = [task('T-002-01', 'in_corso', cesare, 'app'), task('T-002-02', 'lavorabili', repo='app'),
           task('T-002-03', 'in_integrazione', repo='app'), task('T-002-04', 'parcheggiati')]
sections = {}
for t in finished + ongoing:
    sections.setdefault(t['section'], []).append(t['id'])
entries = [{'folder': '/tmp/fixture', 'data': dict(tasks=finished + ongoing, sections=sections,
            repos=[{'name': 'app'}, {'name': 'api'}], specs=[{'id': 'SPEC-001', 'title': 'Spec di prova'}])}]


def render(url='?'):
    return board.render_page(entries, 20, parse_qs(urlsplit(url).query))


def done(page):
    return re.search(r'<h2>[^<]*<span[^>]+></span>Fatti .*?</summary>(.*?)</details>', page, re.S).group(1)


def done_ids(page):
    return re.findall(r'<span class="mono">(T-001-\d+)</span>', done(page))


def link(fragment, label):
    for href, inner in re.findall(r'<a\b[^>]*href="([^"]+)"[^>]*>(.*?)</a>', fragment, re.S):
        if html.unescape(re.sub(r'<[^>]+>', '', inner)) == label:
            return html.unescape(href)
    raise AssertionError('Link mancante: ' + label)


page = render()
main_sections = ['In corso', 'Lavorabili adesso', 'In revisione', 'In integrazione (PR)',
                 'Da correggere', 'Bloccati', 'Fatti']
for title in main_sections + ['Decisioni tue', 'Repo fratelli', 'Chi lavora', 'Spec']:
    header = re.search(r'<section class="card(?: warn)?"><details class="board-details" open><summary><h2>('
                       r'(?:(?!</summary>).)*?' + re.escape(title) + r'.*?)</h2></summary>', page, re.S)
    assert header and title in header[1], title
    if title in main_sections:
        assert 'class="muted small">· ' in header[1], title
assert re.search(r'<details open class="card"[^>]*><summary><strong>Grafo dipendenze', page)
assert re.search(r'<details class="card"[^>]*><summary>Sviluppi futuri', page)
empty = board.render_page([{'folder': '/tmp/empty', 'data': {}}], 20)
assert not any(f'>{name}</h2>' in empty for name in ('Repo fratelli', 'Fatti', 'In integrazione (PR)'))

start = '?repo=app&done_sort=alpha'
all_page = render(start)
all_done = done(all_page)
assert done_ids(all_page) == ['T-001-01', 'T-001-02', 'T-001-03']
assert 'aria-current="true">Tutti<' in all_done
ada_url = link(all_done, ada)
assert done_ids(render(ada_url)) == ['T-001-01']
two_url = link(done(render(ada_url)), bea)
assert parse_qs(urlsplit(two_url).query) == {'repo': ['app'], 'done_sort': ['alpha'], 'done_author': [ada, bea]}
two_page = render(two_url)
two = done(two_page)
assert done_ids(two_page) == ['T-001-01', 'T-001-02']
assert 'aria-current="true">Tutti<' not in two
for name in (ada, bea):
    assert f'aria-current="true">{name}<' in two
    assert f'aria-label="Deseleziona {name}"' in two
assert link(two, 'Tutti') == start
assert done_ids(render(link(two, 'Tutti'))) == done_ids(all_page)
bea_url = link(two, ada)
assert done_ids(render(bea_url)) == ['T-001-02']
assert link(done(render(bea_url)), bea) == start
sort_url = link(two, 'Per autore')
assert parse_qs(urlsplit(sort_url).query) == {'repo': ['app'], 'done_sort': ['author'], 'done_author': [ada, bea]}
repo_url = link(two_page[:two_page.index('<div class="kpis">')], 'api')
assert parse_qs(urlsplit(repo_url).query) == {'repo': ['api'], 'done_sort': ['alpha'], 'done_author': [ada, bea]}
api_page = render(repo_url)
assert done_ids(api_page) == ['T-001-04']
assert f'aria-label="Deseleziona {ada}"' in done(api_page)
assert 'Nessun task per gli autori selezionati.' in done(render('?repo=api&done_author=ada%2Fpi%40mac'))
assert board.selected_authors({'done_author': [bea, 'sconosciuto', bea]}, {ada, bea}) == (bea,)
assert all_page[all_page.index('<div class="kpis">'):all_page.index('Fatti')] == two_page[two_page.index('<div class="kpis">'):two_page.index('Fatti')]


class Cache:
    def get(self):
        return entries


server = board.ThreadingHTTPServer((board.HOST, 0), board.make_handler(Cache(), 20))
threading.Thread(target=server.serve_forever, daemon=True).start()
try:
    url = f'http://{board.HOST}:{server.server_address[1]}/{two_url}'
    for _ in range(2):
        with urlopen(url, timeout=5) as response:
            body = response.read().decode()
        assert 'http-equiv="refresh"' not in body
        assert '<script src="/board.js" defer></script>' in body
        assert '<script' not in body.replace('<script src="/board.js" defer></script>', '')
        assert done_ids(body) == ['T-001-01', 'T-001-02']
finally:
    server.shutdown()
    server.server_close()

print('OK: sezioni richiudibili e filtro multi-autore, inclusi link e refresh')
PY
