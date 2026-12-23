#!/usr/bin/env bash
# T-048-14: pulsante «Impact Explorer 3D» e GET /impact di board-view.py su fixture Git sintetiche (due progetti con
# lo stesso ID, draft e done). Server HTTP reale su 127.0.0.1, nessuna rete esterna, nessun browser: i controlli UI
# sono statici (link, CSP, markup); l'uso reale in browser resta al collaudo T-048-17.
set -euo pipefail
cd "$(dirname "$0")/.."
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null GIT_ALLOW_PROTOCOL='' GIT_TERMINAL_PROMPT=0
python3 -B - <<'PY'
import base64
import hashlib
import http.client
import importlib.util
import os
import re
import shutil
import sys
import threading
from http.server import ThreadingHTTPServer
from pathlib import Path
from subprocess import check_output
from tempfile import TemporaryDirectory

TOOLS = Path('tools').resolve()
SID = 'SPEC-001'
HOSTILE = 'Beta <script>alert(1)</script>'
SCRIPT_TAG = re.compile(r'<(script)>(.*?)</\1>', re.S)


def git(root, *args):
    return check_output(['git', '-c', 'user.name=test', '-c', 'user.email=test@example.org',
                         '-c', 'core.hooksPath=/dev/null', *args], cwd=root, text=True).strip()


def write(root, path, value):
    file = root / path
    file.parent.mkdir(parents=True, exist_ok=True)
    file.write_text(value, encoding='utf-8')


def commit(root):
    git(root, 'add', '--', *(p.name for p in root.iterdir() if p.name != '.git'))
    git(root, 'commit', '-qm', 'fixture')
    return git(root, 'rev-parse', 'HEAD')


def manifest(root, status, title, extra=''):
    date = '' if status == 'draft' else '2026-12-21T15:16Z'
    write(root, f'specs/{SID}.md', f'---\nid: {SID}\ntitle: {title}\nstatus: {status}\nfrozen_at: {date}\n{extra}'
          f'---\n## Obiettivo\nRisultato di {title}.\n')


def task(root, tid, files, status='todo', **fields):
    extra = ''.join(f'{key}: {value}\n' for key, value in fields.items())
    write(root, f'tasks/{SID}/{tid}.md', f'---\nid: {tid}\nspec: {SID}\nstatus: {status}\ntitle: Lavoro {tid}\n{extra}'
          '---\n## File toccati\n' + ''.join(f'- `{file}`\n' for file in files))


def board(root, ref, title, status, tasks):
    return dict(source=dict(ref=ref, base_ref=ref, kind='local', commit=git(root, 'rev-parse', 'HEAD')),
                specs=[dict(id=SID, title=title, status=status, lane='develop', tasks_total=len(tasks),
                            tasks_done=len(tasks))],
                tasks=[dict(id=t, spec=SID, title=f'Lavoro {t}', section='fatti', status='done') for t in tasks],
                sections={}, decisions=[], repos=[], fetched_at='2026-12-21T16:00Z')


def tree_state(root):
    """Contenuto e metadati di ogni file, .git incluso: nulla deve cambiare dopo la lettura."""
    state = {}
    for path in sorted(root.rglob('*')):
        if path.is_file():
            info = path.stat()
            state[str(path.relative_to(root))] = (info.st_size, info.st_mtime_ns,
                                                  hashlib.sha256(path.read_bytes()).hexdigest())
    return state


def load(directory, name):
    spec = importlib.util.spec_from_file_location(name, directory / 'board-view.py')
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def drop_impact_modules():
    for name in [n for n in sys.modules if n.startswith('impact_')]:
        del sys.modules[name]


class Server:
    def __init__(self, module, folders, entries, every=3600):
        self.module = module
        self.reads = []
        self.entries = entries
        module.read_board = lambda folder: self.reads.append(folder) or entries[folders.index(folder)]
        self.cache = module.Cache(folders, every, auto_graphify=False)
        self.httpd = ThreadingHTTPServer(('127.0.0.1', 0), module.make_handler(self.cache, every, readonly=True))
        self.httpd.daemon_threads = True
        self.thread = threading.Thread(target=self.httpd.serve_forever, daemon=True)
        self.thread.start()
        self.port = self.httpd.server_address[1]

    def get(self, path, host=None, timeout=20):
        conn = http.client.HTTPConnection('127.0.0.1', self.port, timeout=timeout)
        try:
            conn.request('GET', path, headers={'Host': host or f'127.0.0.1:{self.port}'})
            response = conn.getresponse()
            return response.status, response, response.read().decode('utf-8')
        finally:
            conn.close()

    def close(self):
        self.httpd.shutdown()
        self.httpd.server_close()


with TemporaryDirectory() as folder:
    base = Path(folder).resolve()
    alfa, beta = base / 'alfa', base / 'beta'
    for root in (alfa, beta):
        root.mkdir()
        git(root, 'init', '-q', '-b', 'develop')
        write(root, '.taskflow', 'BASE_BRANCH=develop\nAGENTIC=0\n')
    # Progetto A: bozza. Progetto B: chiusa (stesso ID, dati diversi).
    manifest(alfa, 'draft', 'Alfa')
    commit(alfa)
    entry_a = dict(folder=str(alfa), data=board(alfa, 'develop', 'Alfa', 'draft', []))
    manifest(beta, 'draft', HOSTILE)
    commit(beta)
    manifest(beta, 'frozen', HOSTILE)
    task(beta, 'T-001-01', ['app/beta.py'])
    start = commit(beta)
    write(beta, 'app/beta.py', 'class Beta: pass\n')
    tip = commit(beta)
    task(beta, 'T-001-01', ['app/beta.py'], 'done', delivered_commit=tip, approved_commit=tip, delivery_base=start)
    manifest(beta, 'done', HOSTILE)
    write(beta, 'specs/SPEC-002.md', '---\nid: SPEC-002\ntitle: Solo in beta\nstatus: draft\nfrozen_at: \n---\n## Obiettivo\nAltro.\n')
    commit(beta)
    data_b = board(beta, 'lane/beta', HOSTILE, 'done', ['T-001-01'])
    data_b['specs'].append(dict(id='SPEC-002', title='Solo in beta', status='draft', lane='develop', tasks_total=0,
                                tasks_done=0))
    entry_b = dict(folder=str(beta), data=data_b)
    folders, entries = [str(alfa), str(beta)], [entry_a, entry_b]

    # Copia isolata della dashboard con i moduli: le prove sul bytecode non toccano la factory.
    work = base / 'work'
    work.mkdir()
    for file in (TOOLS / 'board-view.py', *TOOLS.glob('impact_*.py')):
        shutil.copy(file, work / file.name)
    sys.dont_write_bytecode = False  # il modulo non deve scriverlo da solo
    drop_impact_modules()
    module = load(work, 'board_view_route')
    srv = Server(module, folders, entries)
    before = {str(r): tree_state(r) for r in (alfa, beta)}

    # AC-1: un link per spec, anche nelle liste storiche, con progetto, ID e scheda; nuova scheda sicura.
    assert srv.get('/')[0] == 200
    reads_after_home = len(srv.reads)
    status, _, home = srv.get('/')
    assert status == 200
    links = re.findall(r'<a class="pill" href="(/impact\?[^"]*)" target="_blank" rel="noopener noreferrer"', home)
    assert sorted(links) == [f'/impact?project=0&amp;spec={SID}&amp;tab=specs',
                             f'/impact?project=1&amp;spec={SID}&amp;tab=specs',
                             '/impact?project=1&amp;spec=SPEC-002&amp;tab=specs'], links
    assert home.count('Impact Explorer 3D') == 3 and '<script>' not in home

    # Due progetti con ID identico: ciascuno legge i propri dati, titolo, ramo e ritorno alla tab.
    path_a = f'/impact?project=0&spec={SID}&tab=specs'
    status, resp_a, page_a = srv.get(path_a)
    assert status == 200 and resp_a.getheader('Content-Type').startswith('text/html')
    assert '<title>Impact Explorer — SPEC-001 — Alfa</title>' in page_a and 'Beta' not in page_a
    assert '<li>alfa</li><li>SPEC-001</li><li>develop</li>' in page_a
    status, resp_b, page_b = srv.get(f'/impact?project=1&spec={SID}&tab=done')
    assert status == 200
    assert '<title>Impact Explorer — SPEC-001 — Beta &lt;script&gt;alert(1)&lt;/script&gt;</title>' in page_b
    assert '<li>beta</li><li>SPEC-001</li><li>lane/beta</li>' in page_b and 'Alfa' not in page_b
    assert '<script>alert(1)</script>' not in page_b and 'Consuntivo al ' in page_b
    assert 'Consuntivo al ' not in page_a
    # Ritorno senza perdere la tab: creato da uno script solo con http/https, nessun link alla postazione nel sorgente.
    assert page_a.count('a.href="/?tab=specs"') == 1 and page_b.count('a.href="/?tab=done"') == 1
    assert page_a.count('n.className="ie-back"') == 1 and page_a.index('n.className="ie-back"') < page_a.index('<header>')
    assert '<a href="/' not in page_a and '<a href="/' not in page_b and 'class="ie-back"' not in page_a
    assert srv.get(f'/impact?project=0&spec={SID}')[2].count('a.href="/?tab=specs"') == 1  # tab di default
    assert srv.get('/impact?project=1&spec=SPEC-002')[0] == 200  # spec presente solo nel progetto 1

    # Host, indice, ID, parametri e percorso errati: rifiutati senza analisi.
    refused = {
        'host': (srv.get(path_a, host='evil.example')[0], 403),
        'host-porta': (srv.get(path_a, host='localhost.evil.example:1')[0], 403),
        'indice': (srv.get(f'/impact?project=2&spec={SID}')[0], 404),
        'indice-enorme': (srv.get(f'/impact?project=999999999&spec={SID}')[0], 400),
        'indice-negativo': (srv.get(f'/impact?project=-1&spec={SID}')[0], 400),
        'indice-vuoto': (srv.get(f'/impact?project=&spec={SID}')[0], 400),
        'indice-assente': (srv.get(f'/impact?spec={SID}')[0], 400),
        'spec-assente': (srv.get('/impact?project=0')[0], 400),
        'spec-malformata': (srv.get('/impact?project=0&spec=SPEC-1/../x')[0], 400),
        'spec-traversal': (srv.get('/impact?project=0&spec=../../etc/passwd')[0], 400),
        'spec-minuscola': (srv.get('/impact?project=0&spec=spec-001')[0], 400),
        'spec-sconosciuta': (srv.get('/impact?project=0&spec=SPEC-777')[0], 404),
        'spec-di-un-altro-progetto': (srv.get('/impact?project=0&spec=SPEC-002')[0], 404),
        'progetto-ripetuto': (srv.get(f'/impact?project=0&project=1&spec={SID}')[0], 400),
        'spec-ripetuta': (srv.get(f'/impact?project=1&spec={SID}&spec=SPEC-002')[0], 400),
        'parametro-sconosciuto': (srv.get(f'/impact?project=0&spec={SID}&path=/etc')[0], 400),
        'sha-da-query': (srv.get(f'/impact?project=0&spec={SID}&sha={"a" * 40}')[0], 400),
        'tab-sconosciuta': (srv.get(f'/impact?project=0&spec={SID}&tab=https://evil.example')[0], 400),
        'percorso-slash': (srv.get(f'/impact/?project=0&spec={SID}')[0], 404),
        'percorso-sotto': (srv.get(f'/impact/x?project=0&spec={SID}')[0], 404),
    }
    for name, (got, wanted) in refused.items():
        assert got == wanted, (name, got, wanted)
    for post in ('/impact', f'/impact?project=0&spec={SID}'):
        conn = http.client.HTTPConnection('127.0.0.1', srv.port, timeout=10)
        conn.request('POST', post, body='x=1', headers={'Content-Type': 'application/x-www-form-urlencoded'})
        assert conn.getresponse().status not in (200, 204, 302), post
        conn.close()

    # Sola lettura, senza token né azioni: nessuna mutazione, nessun modulo di scrittura nella pagina.
    for page in (page_a, page_b):
        assert '<form' not in page and 'action=' not in page and not re.search(r'name="token"', page)
        assert not re.search(r'https?://|//[a-z0-9.-]+\.[a-z]{2,}/', re.sub(r'<svg.*?</svg>', '', page, flags=re.S))
        assert '/action/' not in page and 'fetch(' not in page and 'XMLHttpRequest' not in page
    for key, value in resp_a.getheaders():
        assert 'token' not in key.lower() and 'set-cookie' != key.lower()
    csp = resp_a.getheader('Content-Security-Policy')
    bodies = [m[1] for m in SCRIPT_TAG.findall(page_a)]
    assert bodies and len(bodies) == len(re.findall(r'<script[ >]', page_a)) - 1  # tutti inline, più il JSON dati
    for body in bodies:
        digest = base64.b64encode(hashlib.sha256(body.encode()).digest()).decode()
        assert f"'sha256-{digest}'" in csp, 'script senza hash'
    assert "script-src 'unsafe-inline'" not in csp and "'unsafe-eval'" not in csp and "'self'" not in csp
    assert "default-src 'none'" in csp and "connect-src 'none'" in csp and "form-action 'none'" in csp
    assert resp_a.getheader('Cache-Control') == 'no-store' and resp_a.getheader('X-Content-Type-Options') == 'nosniff'
    assert "script-src 'self'" in srv.get('/')[1].getheader('Content-Security-Policy')  # la home non cambia

    # Nessuna analisi su refresh, home o state-hash; nessuna scrittura nei progetti analizzati né bytecode.
    hash_before = srv.get('/state-hash')[2]
    for _ in range(3):
        srv.get('/status.json')
        srv.get(path_a)
    assert srv.get('/state-hash')[2] == hash_before
    assert len(srv.reads) == reads_after_home == 2, srv.reads  # solo la lettura iniziale della board
    after = {str(r): tree_state(r) for r in (alfa, beta)}
    assert after == before, 'il progetto analizzato è cambiato'
    assert not list(work.glob('__pycache__/impact_*')), 'bytecode dell\'Explorer scritto'
    assert not list(work.glob('impact_*.pyc'))
    impact = sys.modules['impact_snapshot']
    real_build = impact.build_snapshot

    # Handler readonly con limiti di tempo e concorrenza; home e state-hash rispondono durante un'analisi lenta.
    gate, entered = threading.Event(), threading.Semaphore(0)

    def slow(*args, **kwargs):
        entered.release()
        gate.wait(10)
        return real_build(*args, **kwargs)

    impact.build_snapshot = slow
    results = []
    workers = [threading.Thread(target=lambda: results.append(srv.get(path_a)[0])) for _ in range(module.IMPACT_SLOTS)]
    for thread in workers:
        thread.start()
    for _ in workers:
        assert entered.acquire(timeout=10)
    import time
    t0 = time.monotonic()
    assert srv.get('/')[0] == 200 and srv.get('/state-hash')[2] == hash_before
    assert srv.get('/status.json')[0] == 200
    assert time.monotonic() - t0 < 5, 'home lenta durante l\'analisi'
    status, _, busy = srv.get(path_a)
    assert status == 503 and 'Altre analisi sono in corso' in busy and 'href="/"' in busy  # niente coda illimitata
    gate.set()
    for thread in workers:
        thread.join(15)
    assert results == [200] * module.IMPACT_SLOTS
    assert srv.get(path_a)[0] == 200  # lo slot torna disponibile
    impact.build_snapshot = real_build

    # Timeout complessivo, errore di lettura e snapshot non utilizzabile: pagina di errore, dashboard viva.
    module.IMPACT_TIMEOUT = 0
    status, _, text = srv.get(path_a)
    assert status == 504 and 'tempo massimo' in text and 'href="/"' in text
    module.IMPACT_TIMEOUT = 8

    def broken(*args, **kwargs):
        raise RuntimeError('/Users/segreto/traceback')

    impact.build_snapshot = broken
    status, _, text = srv.get(path_a)
    assert status == 500 and 'Analisi non riuscita' in text and 'segreto' not in text and 'Traceback' not in text
    impact.build_snapshot = real_build
    entries[0]['data']['source']['commit'] = '0' * 40  # revisione di stato non leggibile
    status, _, text = srv.get(path_a)
    assert status == 503 and 'fonti locali' in text and '0' * 40 not in text
    entries[0]['data']['source']['commit'] = git(alfa, 'rev-parse', 'HEAD')
    srv.cache.value, saved = None, srv.cache.value
    status, _, text = srv.get(path_a)
    assert status == 503 and 'non è ancora disponibile' in text and len(srv.reads) == 2  # nessuna lettura avviata
    srv.cache.value = saved
    assert srv.get(path_a)[0] == 200 and srv.get('/')[0] == 200
    assert tree_state(alfa) == before[str(alfa)] and tree_state(beta) == before[str(beta)]
    srv.close()

    # Modulo assente o rotto: nessun link, /impact degrada con un messaggio, avvio, home e state-hash invariati.
    for label, files in (('assente', {}), ('rotto', {'impact_snapshot.py': 'raise RuntimeError("rotto")\n',
                                                     'impact_export.py': 'x = 1\n'})):
        lone = base / f'lone-{label}'
        lone.mkdir()
        shutil.copy(TOOLS / 'board-view.py', lone / 'board-view.py')
        for name, text in files.items():
            (lone / name).write_text(text, encoding='utf-8')
        drop_impact_modules()
        degraded = Server(load(lone, f'board_view_{label}'), folders, entries)
        status, _, home = degraded.get('/')
        assert status == 200 and 'Stato dei progetti' in home
        assert ('Impact Explorer 3D' in home) == (label == 'rotto'), label  # i file ci sono ma l'import fallisce
        status, _, text = degraded.get(path_a)
        assert status == 503 and 'non è disponibile in questa installazione' in text and 'rotto' not in text, label
        assert 'href="/"' in text and degraded.get('/state-hash')[2] == hash_before
        assert degraded.get('/status.json')[0] == 200
        degraded.close()
        assert not list(lone.glob('__pycache__/impact_*')), label
    drop_impact_modules()
print('test-impact-route: ok')
PY
cmp tools/board-view.py scaffold/common/tools/board-view.py
