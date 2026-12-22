#!/usr/bin/env bash
# T-048-15: isolamento e sola lettura dell'Impact Explorer su fixture Git sintetiche (mono-repo e hub con fratelli).
# AC-1: lettura sospesa, nessun calcolo su refresh o comandi ordinari, timeout ed eccesso di richieste isolati.
# AC-2: input non validi, symlink esterni, grafi enormi e cloni incompleti; errori controllati, nessuna rete,
#       nessuna scrittura (file, indice, ref) e workflow Taskflow identico con e senza i moduli dell'Explorer.
# Server HTTP reale su 127.0.0.1; nessun browser, nessuna rete esterna, nessun uso della suite completa.
set -euo pipefail
cd "$(dirname "$0")/.."
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null GIT_ALLOW_PROTOCOL='' GIT_TERMINAL_PROMPT=0
export PYTHONDONTWRITEBYTECODE=1
python3 -B - <<'PY'
import hashlib
import http.client
import importlib.util
import json
import builtins
import io
import os
import re
import shutil
import socket
import subprocess
import sys
import threading
import time
from http.server import ThreadingHTTPServer
from pathlib import Path
from subprocess import check_output
from tempfile import TemporaryDirectory

TOOLS = Path('tools').resolve()
cached_before = sorted(TOOLS.glob('__pycache__/*'))  # altre suite possono averne lasciati
SID = 'SPEC-001'
LEAK = 'LEAK-MARKER-9f3c1d'
HOSTILE_TITLE = 'Demo <img src=x onerror=alert(1)> $(touch PWNED) `touch PWNED`'
HOSTILE_PATHS = ['app/$(touch_PWNED).py', 'app/<b>bold</b>.py']
READ_ONLY_GIT = {'cat-file', 'diff-tree', 'log', 'ls-tree', 'merge-base', 'rev-list', 'rev-parse', 'show-ref', 'worktree'}
UNREADABLE = 'grafo locale assente, illeggibile o non valido'
LOOPBACK = {'127.0.0.1', 'localhost', '::1'}


def git(root, *args):
    return check_output(['git', '-c', 'user.name=test', '-c', 'user.email=test@example.org',
                         '-c', 'core.hooksPath=/dev/null', '-c', 'gc.auto=0', '-c', 'maintenance.auto=false', *args],
                         cwd=root, text=True).strip()


def write(root, path, value):
    file = root / path
    file.parent.mkdir(parents=True, exist_ok=True)
    file.write_text(value, encoding='utf-8')


def commit(root):
    git(root, 'add', '-A')
    git(root, 'commit', '-qm', 'fixture')
    return git(root, 'rev-parse', 'HEAD')


def manifest(root, status, title='Demo'):
    date = '' if status == 'draft' else '2026-12-21T15:16Z'
    write(root, f'specs/{SID}.md', f'---\nid: {SID}\ntitle: {title}\nstatus: {status}\nfrozen_at: {date}\n'
          f'---\n## Obiettivo\nRisultato di {title}.\n')


def task(root, tid, files, status='todo', **fields):
    extra = ''.join(f'{key}: {value}\n' for key, value in fields.items())
    write(root, f'tasks/{SID}/{tid}.md', f'---\nid: {tid}\nspec: {SID}\nstatus: {status}\ntitle: Lavoro {tid}\n{extra}'
          '---\n## File toccati\n' + ''.join(f'- `{file}`\n' for file in files))


def graph_text(revision, files=('app/main.py', 'app/cfg.json'), links=1, **extra):
    """Grafo locale in formato Graphify: nodi per file e relazioni `imports` fra i primi due."""
    nodes = [dict(id=f'n{i}', source_file=name) for i, name in enumerate(files)]
    rows = [dict(source='n0', target='n1', relation='imports', confidence='EXTRACTED')] * links
    return json.dumps(dict(built_at_commit=revision, directed=True, nodes=nodes, links=rows, **extra))


def fingerprint(root):
    """File, collegamenti e directory con metadati e contenuto, .git (indice, ref, oggetti) incluso."""
    state = {}
    for current, dirs, files in os.walk(root, followlinks=False):
        for name in dirs + files:
            path = Path(current) / name
            info = path.lstat()
            if path.is_symlink():
                state[str(path)] = ('link', os.readlink(path))
            elif path.is_file():
                state[str(path)] = ('file', info.st_size, info.st_mtime_ns, info.st_mode,
                                    hashlib.sha256(path.read_bytes()).hexdigest())
            else:
                state[str(path)] = ('dir', info.st_mtime_ns)
    return state


def git_view(root):
    """Ref, HEAD e indice letti con comandi che non riscrivono nulla."""
    return (git(root, 'for-each-ref'), git(root, 'rev-parse', 'HEAD'), git(root, 'ls-files', '-s'))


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
        self.module, self.folders, self.entries = module, folders, entries
        self.reads, self.hold, self.waiting = [], None, threading.Semaphore(0)

        def read(folder):
            self.reads.append(folder)
            if self.hold is not None:
                self.waiting.release()
                self.hold.wait(20)
            return entries[folders.index(folder)]

        module.read_board = read
        self.cache = module.Cache(folders, every, auto_graphify=False)
        self.httpd = ThreadingHTTPServer(('127.0.0.1', 0), module.make_handler(self.cache, every, readonly=True))
        self.httpd.daemon_threads = True
        threading.Thread(target=self.httpd.serve_forever, args=(0.05,), daemon=True).start()
        self.port = self.httpd.server_address[1]

    def get(self, path, timeout=20, method='GET'):
        conn = http.client.HTTPConnection('127.0.0.1', self.port, timeout=timeout)
        try:
            conn.request(method, path, headers={'Host': f'127.0.0.1:{self.port}'})
            response = conn.getresponse()
            return response.status, response.read().decode('utf-8', 'replace')
        finally:
            conn.close()

    def close(self):
        self.httpd.shutdown()
        self.httpd.server_close()


def board(root, ref, status, tasks, repos=()):
    return dict(source=dict(ref=ref, base_ref='develop', kind='local', commit=git(root, 'rev-parse', 'HEAD')),
                specs=[dict(id=SID, title='Demo', status=status, lane='develop', tasks_total=len(tasks),
                            tasks_done=len(tasks))],
                tasks=[dict(id=t, spec=SID, title=f'Lavoro {t}', section='fatti', status='done') for t in tasks],
                sections={}, decisions=[], repos=[dict(name=n, base_branch='develop') for n in repos],
                fetched_at='2026-12-21T16:00Z')


# --- Sorveglianza: rete, comandi eseguiti e file aperti durante le richieste di analisi. -------------------------
watch = dict(active=False, network=[], commands=[], opened=[], seen=0)
real_popen, real_connect, real_getaddrinfo = subprocess.Popen, socket.socket.connect, socket.getaddrinfo
real_open = builtins.open


class WatchedPopen(real_popen):
    def __init__(self, cmd, *args, **kwargs):
        if watch['active']:
            watch['commands'].append(list(cmd) if not isinstance(cmd, str) else [cmd])
            watch['seen'] += 1
        super().__init__(cmd, *args, **kwargs)


def watched_connect(self, address):
    host = address[0] if isinstance(address, tuple) else address
    if watch['active'] and host not in LOOPBACK and self.family != socket.AF_UNIX:
        watch['network'].append(address)
        raise OSError('rete vietata dal test')
    return real_connect(self, address)


def watched_getaddrinfo(host, *args, **kwargs):
    if watch['active'] and host not in LOOPBACK:
        watch['network'].append(host)
        raise OSError('rete vietata dal test')
    return real_getaddrinfo(host, *args, **kwargs)


def watched_open(path, *args, **kwargs):
    if watch['active'] and isinstance(path, (str, os.PathLike)):
        watch['opened'].append(os.fspath(path))
    return real_open(path, *args, **kwargs)


def git_verb(cmd):
    """Sottocomando Git dopo le opzioni globali `--no-pager --git-dir=.git -c k=v ...`."""
    assert cmd[:2] == ['git', '--no-pager'], cmd
    i = 2
    while cmd[i].startswith('--git-dir') or cmd[i] == '-c':
        i += 2 if cmd[i] == '-c' else 1
    return cmd[i], cmd[i + 1:]


def verify_watch(allowed_roots):
    for command in watch['commands']:
        verb, rest = git_verb(command)
        assert verb in READ_ONLY_GIT, command
        assert verb != 'worktree' or rest[:1] == ['list'], command
        assert not any(w in rest for w in ('--exec', '--upload-pack', '-C', '--work-tree')), command
    assert not watch['network'], watch['network']
    for path in watch['opened']:
        real = os.path.realpath(path)
        assert any(real == r or real.startswith(r + os.sep) for r in allowed_roots) or real == os.devnull, path
    watch.update(commands=[], opened=[])


subprocess.Popen = WatchedPopen
socket.socket.connect = watched_connect
socket.getaddrinfo = watched_getaddrinfo
builtins.open = io.open = watched_open

with TemporaryDirectory() as folder:
    base = Path(folder).resolve()
    outside = base / 'outside'
    outside.mkdir()
    (outside / 'secret.txt').write_text(LEAK, encoding='utf-8')

    # --- Fixture mono-repo: spec chiusa, due task consegnati, file non tracciati e ignorati, markup ostile. -------
    mono = base / 'mono'
    mono.mkdir()
    git(mono, 'init', '-q', '-b', 'develop')
    write(mono, '.taskflow', 'BASE_BRANCH=develop\nAGENTIC=0\n')
    write(mono, '.gitignore', 'build/\n')
    manifest(mono, 'draft')
    commit(mono)
    manifest(mono, 'frozen', HOSTILE_TITLE)
    task(mono, 'T-001-01', ['app/main.py', 'app/cfg.json'])
    task(mono, 'T-001-02', HOSTILE_PATHS + ['app/ext/leak.txt'])
    start = commit(mono)
    write(mono, 'app/main.py', 'class Main: pass\n')
    write(mono, 'app/cfg.json', '{"k": 1}\n')
    write(mono, 'app/$(touch_PWNED).py', 'class Pwned: pass\n')
    (mono / 'app/ext').symlink_to(outside, target_is_directory=True)  # collegamento tracciato verso l'esterno
    tip = commit(mono)
    for tid in ('T-001-01', 'T-001-02'):
        task(mono, tid, ['app/main.py', 'app/cfg.json'] if tid == 'T-001-01' else HOSTILE_PATHS + ['app/ext/leak.txt'],
             'done', delivered_commit=tip, approved_commit=tip, delivery_base=start)
    manifest(mono, 'done', HOSTILE_TITLE)
    head = commit(mono)
    write(mono, 'notes.txt', 'non tracciato\n')
    write(mono, 'build/out.bin', 'ignorato\n')
    write(mono, 'graphify-out/graph.json', graph_text(head))
    mono_tasks = ['T-001-01', 'T-001-02']

    def copy_of(name):
        target = base / name
        shutil.copytree(mono, target, symlinks=True)
        return target

    # Clone incompleto (oggetto della consegna rimosso) e documento di task oltre il limite di lettura.
    pruned = copy_of('pruned')
    for path in (pruned / '.git/objects').glob(f'{tip[:2]}/{tip[2:]}'):
        path.unlink()
    big = copy_of('big')
    write(big, f'tasks/{SID}/T-001-01.md', 'x' * (600 * 1024))
    commit(big)

    # Spec Walden: design versionato, requisiti e task solo come documenti locali (mai CLI, mai fuori radice).
    walden = copy_of('walden')
    manifest_path = walden / f'specs/{SID}.md'
    manifest_path.write_text(manifest_path.read_text(encoding='utf-8').replace(
        'frozen_at:', 'walden_feature: Demo.v1\nexternal_spec: .walden/specs/Demo.v1/\nfrozen_at:', 1), encoding='utf-8')
    write(walden, '.walden/specs/Demo.v1/design.md', 'design Walden\n')
    commit(walden)

    # --- Fixture hub: fratello completo, fratello senza oggetti, fratello con storia troncata, collegamento, remoto.
    mobile = base / 'mobile'
    mobile.mkdir()
    git(mobile, 'init', '-q', '-b', 'develop')
    write(mobile, 'app/Main.kt', 'class Main\n')
    mobile_base = commit(mobile)
    write(mobile, 'app/Main.kt', 'class Main\nclass Second\n')
    mobile_tip = commit(mobile)
    write(mobile, 'graphify-out/graph.json', graph_text(mobile_tip, ('app/mobile.py', 'app/Main.kt')))
    ios = base / 'ios'  # clone incompleto: storia diversa, la revisione consegnata non esiste
    ios.mkdir()
    git(ios, 'init', '-q', '-b', 'develop')
    write(ios, 'README.md', 'vuoto\n')
    commit(ios)
    shallow = base / 'shallow'
    shutil.copytree(mobile, shallow, symlinks=True)
    (shallow / '.git/shallow').write_text(mobile_tip + '\n', encoding='utf-8')
    (base / 'linked').symlink_to(mobile, target_is_directory=True)  # fratello dichiarato come collegamento
    hub = base / 'hub'
    hub.mkdir()
    git(hub, 'init', '-q', '-b', 'develop')
    write(hub, '.taskflow', 'BASE_BRANCH=develop\nREPOS="mobile=../mobile ios=../ios shallow=../shallow linked=../linked '
          'web=../web remote=git@example.org:org/remote.git"\n')
    manifest(hub, 'draft')
    commit(hub)
    manifest(hub, 'frozen')
    hub_repos = ['mobile', 'ios', 'shallow', 'linked', 'web', 'remote']
    for n, repo in enumerate(['hub'] + hub_repos, 1):
        task(hub, f'T-001-0{n}', [f'app/{repo}.py'], repo=repo)
    hub_start = commit(hub)
    write(hub, 'app/hub.py', 'class Hub: pass\n')
    hub_tip = commit(hub)
    for n, repo in enumerate(['hub'] + hub_repos, 1):
        task(hub, f'T-001-0{n}', [f'app/{repo}.py'], 'done', repo=repo,
             delivery_base=hub_start if repo == 'hub' else mobile_base,
             delivered_commit=hub_tip if repo == 'hub' else mobile_tip,
             approved_commit=hub_tip if repo == 'hub' else mobile_tip)
    manifest(hub, 'done')
    commit(hub)
    hub_tasks = [f'T-001-0{n}' for n in range(1, 8)]

    folders = [str(mono), str(hub), str(pruned), str(big), str(walden)]
    boards = [board(mono, 'develop', 'done', mono_tasks), board(hub, 'develop', 'done', hub_tasks, hub_repos),
              board(pruned, 'develop', 'done', mono_tasks), board(big, 'develop', 'done', mono_tasks),
              board(walden, 'develop', 'done', mono_tasks)]
    entries = [dict(folder=f, data=b) for f, b in zip(folders, boards)]
    MONO, HUB, PRUNED, BIG, WALDEN = range(5)
    owned = [mono, hub, pruned, big, walden, mobile, ios, shallow, outside]
    allowed = [os.path.realpath(p) for p in (mono, hub, pruned, big, walden, mobile, ios, shallow, outside, TOOLS)]
    # Le radici da cui l'Explorer può leggere (fratelli, hub, mono): `outside` è raggiungibile solo via collegamento.
    allowed.remove(os.path.realpath(outside))

    def impact(index, spec=SID, tab='specs'):
        return f'/impact?project={index}&spec={spec}&tab={tab}'

    def snapshot_all():
        return {str(r): fingerprint(r) for r in owned}

    def repository_state():
        """Solo .git (oggetti, indice, ref): resta confrontabile anche dopo le modifiche volute alle fixture."""
        return {str(r): (fingerprint(r / '.git'), git_view(r)) for r in owned if (r / '.git').exists()}

    # Copia isolata della dashboard: nessun bytecode scritto nella factory.
    work = base / 'work'
    work.mkdir()
    for file in (TOOLS / 'board-view.py', *TOOLS.glob('impact_*.py')):
        shutil.copy(file, work / file.name)
    drop_impact_modules()
    module = load(work, 'board_view_isolation')
    srv = Server(module, folders, entries)
    srv.get('/')  # prima lettura della board
    reads_at_start = len(srv.reads)
    before_all = repository_state()

    def probe(path, label, statuses, needle=None, absent=(), compare=True, opens=None):
        """Una richiesta di analisi: errore controllato, nessuna scrittura, nessuna rete, nessun segreto esterno."""
        state = snapshot_all() if compare else None
        watch['active'] = True
        started = time.monotonic()
        try:
            status, body = srv.get(path)
        finally:
            watch['active'] = False
        elapsed = time.monotonic() - started
        assert opens is None or any(o.endswith(opens) for o in watch['opened']), (label, 'documento non letto')
        verify_watch(allowed)
        assert status in statuses, (label, status, body[:300])
        assert elapsed < 12, (label, elapsed)
        for text in (LEAK, 'Traceback', str(base), 'PWNED</'):
            assert text not in body, (label, text)
        for text in absent:
            assert text not in body, (label, text)
        if needle:
            assert needle in body, (label, needle)
        assert not compare or snapshot_all() == state, f'{label}: un progetto è cambiato'
        assert srv.get('/')[0] == 200 and srv.get('/state-hash')[0] == 200, f'{label}: dashboard non utilizzabile'
        return status, body

    # ===== AC-2 · baseline su mono e hub: analisi completa, solo letture Git consentite, nessuna rete. ============
    status, page = probe(impact(MONO), 'mono', (200,), 'imports relation', absent=('<img src=x', '<b>bold</b>'))  # grafo valido letto
    status, page = probe(impact(HUB), 'hub', (200,), 'Impact Explorer')
    assert not any((base / n).exists() for n in ('PWNED', 'mono/PWNED', 'work/PWNED')), 'comando interpretato'
    assert not list(base.rglob('PWNED')), 'comando interpretato'

    # Input non validi: nessuna analisi, nessun comando Git eseguito.
    bad = ['/impact', '/impact?project=0', f'/impact?spec={SID}', f'/impact?project=x&spec={SID}',
           f'/impact?project=0&spec={SID}x', f'/impact?project=0&spec=../{SID}', f'/impact?project=0&spec={SID}%00',
           f'/impact?project=0&spec={SID}%0d%0aX-Evil:1', f'/impact?project=0&spec={SID}&path=/etc/passwd',
           f'/impact?project=0&spec={SID}&tab=//evil.example', f'/impact?project=0&project=1&spec={SID}',
           f'/impact?project=%E2%82%AC&spec={SID}', f'/impact?project=0&spec={SID}&tab=' + 'a' * 5000,
           f'/impact?project=-1&spec={SID}', f'/impact?project=99999999999&spec={SID}',
           f'/impact?project=0&spec=SPEC-{"9" * 40}', f'/impact?project=9&spec={SID}',
           '/impact?project=0&spec=SPEC-777', f'/impact/..%2f?project=0&spec={SID}']
    state, seen = snapshot_all(), watch['seen']
    for path in bad + [f'/impact?project=0&spec={SID}&x=' + 'a' * 70000]:
        probe(path, path[:60], (400, 404, 414), compare=False)
    assert watch['seen'] == seen, 'input non valido: eseguito un comando'
    assert snapshot_all() == state, 'input non validi: un progetto è cambiato'
    for method in ('POST', 'PUT', 'DELETE'):
        assert srv.get(impact(MONO), method=method)[0] not in (200, 204, 302), method

    # Symlink esterno: grafo, cartella del grafo, configurazione dell'hub e fratello dichiarato come collegamento.
    graph = mono / 'graphify-out/graph.json'
    original_graph = graph.read_text(encoding='utf-8')
    (outside / 'graph.json').write_text(graph_text(head, ('app/main.py', f'app/{LEAK}.py')))
    graph.unlink()
    graph.symlink_to(outside / 'graph.json')
    probe(impact(MONO), 'grafo-symlink', (200,), UNREADABLE, absent=('imports relation',))
    graph.unlink()
    shutil.rmtree(mono / 'graphify-out')
    (mono / 'graphify-out').symlink_to(outside, target_is_directory=True)
    probe(impact(MONO), 'cartella-grafo-symlink', (200,), UNREADABLE, absent=('imports relation',))
    (mono / 'graphify-out').unlink()
    write(mono, 'graphify-out/graph.json', original_graph)
    taskflow = (hub / '.taskflow').read_text(encoding='utf-8')
    (hub / '.taskflow').unlink()
    (outside / 'taskflow').write_text(taskflow + f'# {LEAK}\n')
    (hub / '.taskflow').symlink_to(outside / 'taskflow')
    status, body = probe(impact(HUB), 'taskflow-symlink', (503,), 'fonti locali')
    (hub / '.taskflow').unlink()
    (hub / '.taskflow').write_text(taskflow, encoding='utf-8')
    status, body = probe(impact(HUB), 'fratello-collegamento', (200,))
    assert 'T-001-05 — Integrazione non verificabile: checkout locale non disponibile' in body, 'collegamento seguito'

    # Walden: documenti locali regolari letti, collegamento a file o a cartella esterna mai seguito, CLI mai avviata.
    local = walden / '.walden/specs/Demo.v1'
    write(walden, '.walden/specs/Demo.v1/tasks.md', 'solo locale\n')
    probe(impact(WALDEN), 'walden-locale', (200,), opens='.walden/specs/Demo.v1/tasks.md')
    (local / 'tasks.md').unlink()
    (local / 'requirements.md').symlink_to(outside / 'secret.txt')
    probe(impact(WALDEN), 'walden-file-symlink', (200,))
    (local / 'requirements.md').unlink()
    shutil.rmtree(local)
    (outside / 'Demo.v1').mkdir()
    write(outside / 'Demo.v1', 'tasks.md', LEAK)
    local.symlink_to(outside / 'Demo.v1', target_is_directory=True)
    probe(impact(WALDEN), 'walden-cartella-symlink', (200,))
    local.unlink()
    write(walden, '.walden/specs/Demo.v1/design.md', 'design Walden\n')

    # Grafi enormi o malformati: limite dichiarato, vista parziale entro il tempo massimo.
    huge_graphs = {
        'oltre-budget': ('{"built_at_commit":"%s","pad":"%s"}' % (head, 'x' * (9 * 1024 * 1024)),
                         'tipo o dimensione del grafo non consentiti'),
        'troppi-archi': (graph_text(head, links=25000), 'struttura del grafo non valida o eccessiva'),
        'annidamento': ('[' * 200000, UNREADABLE),
        'campi-duplicati': ('{"built_at_commit":"%s","built_at_commit":"%s","directed":true}' % (head, head),
                            'campi duplicati nel grafo'),
        'non-finito': (graph_text(head, weight=float('nan')), 'numero JSON non valido'),
    }
    for name, (text, reason) in huge_graphs.items():
        graph.write_text(text, encoding='utf-8')
        probe(impact(MONO), f'grafo-{name}', (200,), reason, absent=('imports relation',))
    graph.write_text(original_graph, encoding='utf-8')

    # Snapshot eccessivo: troppi task, troppe righe, documento Git oltre il limite; errore controllato.
    saved = json.dumps(entries[MONO]['data'])
    entries[MONO]['data']['tasks'] = [dict(id=f'T-001-{n:02d}', spec=SID) for n in range(300)]
    probe(impact(MONO), 'troppi-task', (503,), 'fonti locali')
    entries[MONO]['data']['tasks'] = [dict(id='T-001-01', spec=SID)] * 25000
    probe(impact(MONO), 'troppe-righe', (503,), 'fonti locali')
    entries[MONO]['data'] = json.loads(saved)
    probe(impact(BIG), 'documento-enorme', (503,), 'fonti locali')

    # Cloni incompleti: oggetto rimosso (mono), revisione di stato mancante, fratelli senza oggetti o troncati.
    probe(impact(PRUNED), 'clone-privo-di-oggetti', (200,),
          'T-001-01 — Integrazione non verificabile: oggetto Git non disponibile o tempo esaurito')
    entries[HUB]['data']['source']['commit'] = '0' * 40
    probe(impact(HUB), 'stato-non-leggibile', (503,), 'fonti locali', absent=('0' * 40,))
    entries[HUB]['data']['source']['commit'] = git(hub, 'rev-parse', 'HEAD')
    status, body = probe(impact(HUB), 'hub-fratelli-incompleti', (200,))
    unusable = lambda tid, why: f'{tid} — Integrazione non verificabile: {why}' in body
    assert unusable('T-001-03', 'oggetto Git non disponibile')  # fratello senza gli oggetti consegnati
    assert unusable('T-001-04', 'intervallo di integrazione non dimostrato')  # storia troncata
    for tid in ('T-001-05', 'T-001-06', 'T-001-07'):  # collegamento, checkout assente, remoto mai clonato
        assert unusable(tid, 'checkout locale non disponibile'), tid
    assert not unusable('T-001-02', 'checkout locale') and not unusable('T-001-02', 'oggetto Git')  # fratello sano

    assert repository_state() == before_all, 'oggetti, indice o ref cambiati dopo le richieste'
    assert len(srv.reads) == reads_at_start, 'letture della board innescate dall\'Explorer'
    assert not list(work.glob('__pycache__')) and sorted(TOOLS.glob('__pycache__/*')) == cached_before
    print('AC-2: input non validi, symlink esterni, grafi enormi e cloni incompleti isolati in mono e hub')

    # ===== AC-1 · lettura sospesa: home, state-hash e Explorer rispondono prima dello sblocco. ===================
    srv.close()
    drop_impact_modules()
    slow = Server(load(work, 'board_view_slow'), folders, entries, every=0.2)
    assert slow.get('/')[0] == 200
    start_hash = slow.get('/state-hash')[1]
    time.sleep(0.3)  # TTL scaduto: il prossimo accesso avvia un solo refresh in background
    slow.hold = threading.Event()
    before_reads = len(slow.reads)
    assert slow.get('/')[0] == 200
    assert slow.waiting.acquire(timeout=10), 'refresh non avviato'
    t0 = time.monotonic()
    for _ in range(2):
        assert slow.get('/')[0] == 200
        assert slow.get('/state-hash')[1] == start_hash
        assert slow.get('/status.json')[0] == 200
        assert slow.get('/board.js')[0] == 200
    assert slow.get(impact(MONO))[0] == 200  # dallo snapshot già in memoria, senza attendere la lettura
    assert slow.get(impact(HUB))[0] == 200
    assert time.monotonic() - t0 < 10, 'risposte accodate dietro la lettura sospesa'
    assert len(slow.reads) == before_reads + 1, 'un solo refresh per volta, mai avviato dall\'Explorer'
    slow.hold.set()
    for _ in range(100):
        if len(slow.reads) == before_reads + len(folders) and not slow.cache._refreshing:
            break
        time.sleep(0.05)
    assert not slow.cache._refreshing and len(slow.reads) == before_reads + len(folders)
    slow.hold = None
    slow.close()

    # Prima lettura sospesa: l'Explorer non si accoda dietro il lock della cache e risponde subito.
    drop_impact_modules()
    cold = Server(load(work, 'board_view_cold'), folders, entries)
    cold.hold = threading.Event()
    first = []
    threading.Thread(target=lambda: first.append(cold.get('/')[0]), daemon=True).start()
    assert cold.waiting.acquire(timeout=10)
    t0 = time.monotonic()
    status, body = cold.get(impact(MONO), timeout=5)
    assert status == 503 and 'non è ancora disponibile' in body and 'href="/"' in body
    assert cold.get('/board.js', timeout=5)[0] == 200 and time.monotonic() - t0 < 5
    cold.hold.set()
    for _ in range(100):
        if first:
            break
        time.sleep(0.05)
    assert first == [200]
    cold.close()

    # Nessun calcolo su refresh o comandi ordinari: con moduli sentinella l'import stesso lascia traccia.
    sentinel = base / 'sentinel'
    sentinel.mkdir()
    shutil.copy(TOOLS / 'board-view.py', sentinel / 'board-view.py')
    marker = base / 'sentinel.marker'
    stub = ('import os\nopen_marker = os.environ["IMPACT_MARKER"]\n'
            'with __import__("builtins").open(open_marker, "a") as handle:\n    handle.write("%s imported\\n")\n')
    (sentinel / 'impact_snapshot.py').write_text(
        stub % 'snapshot' + 'import types\nsrc = types.SimpleNamespace(SourceError=ValueError)\n'
        'def build_snapshot(*args, **kwargs):\n    raise RuntimeError("sentinella")\n', encoding='utf-8')
    (sentinel / 'impact_export.py').write_text(stub % 'export' + 'def render_export(*args, **kwargs):\n    return ""\n',
                                              encoding='utf-8')
    os.environ['IMPACT_MARKER'] = str(marker)
    drop_impact_modules()
    sen = Server(load(sentinel, 'board_view_sentinel'), folders, entries, every=0.1)
    imports = []
    original_loader = sen.module.load_impact_modules
    sen.module.load_impact_modules = lambda: imports.append(1) or original_loader()
    sen.get('/')
    time.sleep(0.2)
    for _ in range(3):  # refresh scaduti e richieste ordinarie, comprese quelle rifiutate
        for path in ('/', '/status.json', '/state-hash', '/board.js', f'/spec-doc?project=0&spec={SID}&doc=requirements',
                     '/graphify/html?project=0', '/missing', '/?tab=specs', '/?tab=done'):
            sen.get(path)
        sen.get('/action/freeze', method='POST')
        time.sleep(0.15)
    assert len(sen.reads) > len(folders), 'nessun refresh avvenuto'
    assert not marker.exists() and not imports and 'impact_snapshot' not in sys.modules
    assert sen.get(impact(MONO))[0] == 500 and marker.exists() and imports  # controllo: la sentinella funziona
    sen.close()
    drop_impact_modules()

    # Con il vero Explorer già caricato, refresh e comandi ordinari non lanciano mai build_snapshot.
    drop_impact_modules()
    real = Server(load(work, 'board_view_real'), folders, entries, every=0.1)
    real.get('/')
    assert real.get(impact(MONO))[0] == 200
    built = []
    snapshot_module = sys.modules['impact_snapshot']
    original_build = snapshot_module.build_snapshot
    snapshot_module.build_snapshot = lambda *a, **k: built.append(a) or original_build(*a, **k)
    reads = len(real.reads)
    for _ in range(3):
        time.sleep(0.15)
        for path in ('/', '/status.json', '/state-hash', '/board.js', f'/spec-doc?project=0&spec={SID}&doc=design'):
            real.get(path)
    assert len(real.reads) > reads and not built, 'calcolo su refresh o comandi ordinari'

    # Timeout ed eccesso di richieste: confinati alle sole pagine dell'Explorer, la dashboard resta utilizzabile.
    src_module = sys.modules['impact_sources']
    real_git = src_module._git
    src_module._git = lambda *a, **k: time.sleep(0.3) or real_git(*a, **k)
    real.module.IMPACT_TIMEOUT = 0.5
    done = []
    threading.Thread(target=lambda: done.append(real.get(impact(HUB))), daemon=True).start()
    t0 = time.monotonic()
    assert real.get('/')[0] == 200 and real.get('/state-hash')[0] == 200 and time.monotonic() - t0 < 3
    for _ in range(100):
        if done:
            break
        time.sleep(0.05)
    assert done and done[0][0] == 504 and 'tempo massimo' in done[0][1] and 'href="/"' in done[0][1]
    assert time.monotonic() - t0 < 8
    src_module._git = real_git
    real.module.IMPACT_TIMEOUT = 8
    gate, entered = threading.Event(), threading.Semaphore(0)

    def blocked(*args, **kwargs):
        entered.release()
        gate.wait(15)
        return original_build(*args, **kwargs)

    snapshot_module.build_snapshot = blocked
    results = []
    workers = [threading.Thread(target=lambda: results.append(real.get(impact(MONO))[0]))
               for _ in range(real.module.IMPACT_SLOTS)]
    for thread in workers:
        thread.start()
    for _ in workers:
        assert entered.acquire(timeout=10)
    t0 = time.monotonic()
    for _ in range(5):  # richieste in eccesso: respinte subito, mai accodate né calcolate
        status, body = real.get(impact(MONO), timeout=5)
        assert status == 503 and 'Altre analisi sono in corso' in body
    assert real.get('/')[0] == 200 and real.get('/state-hash')[0] == 200 and time.monotonic() - t0 < 5
    gate.set()
    for thread in workers:
        thread.join(20)
    assert results == [200] * real.module.IMPACT_SLOTS
    snapshot_module.build_snapshot = original_build
    assert real.get(impact(HUB))[0] == 200  # slot liberati
    real.close()
    drop_impact_modules()
    assert repository_state() == before_all, 'oggetti, indice o ref cambiati dopo AC-1'
    print('AC-1: lettura sospesa, nessun calcolo su refresh e comandi ordinari, timeout ed eccesso isolati')

    # ===== Factory identica con e senza i moduli dell'Explorer: dashboard e comandi Taskflow. =====================
    bare = base / 'bare'
    bare.mkdir()
    shutil.copy(TOOLS / 'board-view.py', bare / 'board-view.py')
    drop_impact_modules()
    srv_with = Server(load(work, 'board_view_with'), folders, entries)
    drop_impact_modules()
    srv_without = Server(load(bare, 'board_view_without'), folders, entries)
    for path in ('/', '/?tab=specs', '/?tab=done'):
        srv_with.get(path), srv_without.get(path)
    link = re.compile(r'<a class="pill" href="/impact\?[^"]*" target="_blank" rel="noopener noreferrer" '
                      r'title="[^"]*">Impact Explorer 3D</a>')
    empty_row = re.compile(r'<div class="views small" style="margin:6px 0 0"></div>')
    for path in ('/', '/?tab=specs', '/?tab=done'):
        home_with, home_without = srv_with.get(path)[1], srv_without.get(path)[1]
        assert link.search(home_with) and not link.search(home_without), path
        assert empty_row.sub('', link.sub('', home_with)) == home_without, f'home {path} cambia oltre ai link'
    assert srv_with.get('/state-hash')[1] == srv_without.get('/state-hash')[1]
    assert srv_with.get('/status.json')[1] == srv_without.get('/status.json')[1]
    assert srv_without.get(impact(MONO))[0] == 503  # Explorer assente: errore controllato, nessuna eccezione
    srv_with.close()
    srv_without.close()

    # Nessun modulo del workflow cita l'Explorer: l'unico punto di contatto è board-view.py.
    for file in sorted(p for p in (TOOLS.parent / 'tools').rglob('*') if p.is_file()):
        if file.name.startswith('impact_') or file.name == 'board-view.py' or file.suffix == '.pyc':
            continue
        assert 'impact_' not in file.read_text(encoding='utf-8', errors='ignore'), f'{file} dipende dall\'Explorer'
    for hook in (TOOLS.parent / 'tools' / 'hooks').glob('*'):
        assert 'impact_' not in hook.read_text(encoding='utf-8', errors='ignore'), hook

    def workflow(name, with_explorer):
        root = base / name
        (root / 'tools').mkdir(parents=True)
        for file in TOOLS.iterdir():
            if file.is_file() and file.suffix in ('.sh', '.py', '.json') and (
                    with_explorer or not file.name.startswith('impact_')):
                shutil.copy(file, root / 'tools' / file.name)
        if with_explorer:  # moduli sentinella: qualunque import lascia un marcatore
            for module_name in ('impact_snapshot', 'impact_export'):
                (root / 'tools' / f'{module_name}.py').write_text(stub % module_name, encoding='utf-8')
        git(root, 'init', '-q', '-b', 'develop')
        write(root, '.taskflow', 'BASE_BRANCH=develop\nPUSH=0\nBRANCHES=0\nAGENTIC=0\nSPEC_ENGINE=legacy\n')
        manifest(root, 'frozen')
        task(root, 'T-001-01', ['a.py'])
        commit(root)
        return root

    marker.unlink()
    flow_with, flow_without = workflow('flow-with', True), workflow('flow-without', False)
    env = dict(os.environ, TASKFLOW_ME='tester@example.org', PYTHONDONTWRITEBYTECODE='1', GIT_ALLOW_PROTOCOL='',
               IMPACT_MARKER=str(marker))

    def run_task(root, *args):
        proc = real_popen(['bash', 'tools/task.sh', *args], cwd=root, env=env, text=True, stdin=subprocess.DEVNULL,
                          stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
        out, _ = proc.communicate(timeout=60)
        return proc.returncode, out.replace(str(root), '<root>')

    # Un'analisi lenta in corso non blocca i comandi: la gate trattiene un /impact mentre il workflow gira.
    drop_impact_modules()
    final = Server(load(work, 'board_view_final'), folders, entries)
    final.get('/')
    gate, entered = threading.Event(), threading.Semaphore(0)
    final.get(impact(MONO))
    snapshot_module = sys.modules['impact_snapshot']
    original_build = snapshot_module.build_snapshot

    def blocked_final(*args, **kwargs):
        entered.release()
        gate.wait(30)
        return original_build(*args, **kwargs)

    snapshot_module.build_snapshot = blocked_final
    holder = threading.Thread(target=lambda: final.get(impact(MONO), timeout=40), daemon=True)
    holder.start()
    assert entered.acquire(timeout=10)
    commands = [('list',), ('available',), ('check',), ('validate-spec', SID), ('mine',)]
    for command in commands:
        t0 = time.monotonic()
        with_result, without_result = run_task(flow_with, *command), run_task(flow_without, *command)
        assert with_result == without_result, (command, with_result, without_result)
        assert time.monotonic() - t0 < 30, command
    gate.set()
    holder.join(30)
    final.close()
    drop_impact_modules()
    assert not marker.exists(), 'un comando task ha importato i moduli dell\'Explorer'
    assert git(flow_with, 'status', '--porcelain') == git(flow_without, 'status', '--porcelain') == ''
    assert not list((flow_with / 'tools').glob('__pycache__')) and sorted(TOOLS.glob('__pycache__/*')) == cached_before
    print('Workflow Taskflow e dashboard identici con e senza Explorer; analisi lenta non li blocca')

print('test-impact-isolation: ok')
PY
