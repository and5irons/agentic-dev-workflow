#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
for f in board-view.py avvia.sh; do cmp "$ROOT/tools/$f" "$ROOT/scaffold/common/tools/$f"; done
bash -n "$ROOT/tools/avvia.sh"
python3 - "$ROOT" <<'PY'
import http.client
import importlib.util
import json
import os
import re
import socket
import subprocess
import sys
import tempfile
import time
import types
from pathlib import Path
from urllib.parse import urlencode, urlsplit

root = Path(sys.argv[1])
env = dict(os.environ, SSH_CONNECTION='fixture', GIT_TERMINAL_PROMPT='0', TASKFLOW_ME='test/person@local')
source = (root / 'tools/board-view.py').read_text()
compile(source, 'board-view.py', 'exec')  # py_compile senza lasciare __pycache__ nel repository
assert not re.search(r'<script[^>]*>[^<]', source, re.I)

# _send: il browser che chiude il socket non produce traceback.
sys.dont_write_bytecode = True
spec = importlib.util.spec_from_file_location('board_view', root / 'tools/board-view.py')
board_view = importlib.util.module_from_spec(spec)
spec.loader.exec_module(board_view)

Handler = board_view.make_handler(None, 20)
for failure in (BrokenPipeError, ConnectionResetError):
    def closed(_data, failure=failure):
        raise failure()
    handler = Handler.__new__(Handler)
    handler.request_version, handler.requestline, handler.command = 'HTTP/1.1', 'GET / HTTP/1.1', 'GET'
    handler.wfile = types.SimpleNamespace(write=closed)
    handler._send(200, 'text/plain; charset=utf-8', 'ok')
    assert handler.close_connection

with tempfile.TemporaryDirectory() as tmp:
    repo = Path(tmp) / 'project'
    gate = Path(tmp) / 'gate'

    def run(*args, cwd=repo):
        return subprocess.check_output(args, cwd=cwd, env=env, text=True, timeout=30)

    run('git', 'init', '-q', repo, cwd=tmp)
    run('git', 'symbolic-ref', 'HEAD', 'refs/heads/develop')
    run('git', 'config', 'user.name', 'Fixture')
    run('git', 'config', 'user.email', 'test@example.invalid')
    run('git', 'config', 'commit.gpgsign', 'false')
    run('bash', root / 'install.sh', '--local', '--agentic', '--ci', 'none', '--spec-engine', 'legacy', repo)
    run('bash', 'tools/task.sh', 'new-spec', 'Da rivedere')
    run('bash', 'tools/task.sh', 'new-task', 'SPEC-000', 'Primo task')
    run('bash', 'tools/task.sh', 'new-task', 'SPEC-000', 'Secondo task', '--depends', 'T-000-01')
    doc = next((repo / 'specs').glob('SPEC-000-*.md'))
    with doc.open('a') as f:
        f.write('\nEvidenza <script>non eseguire</script>\n')
    task = next((repo / 'tasks/SPEC-000').glob('T-000-02-*.md'))
    task.write_text(task.read_text().replace('level: forte', 'level: base\nestimate: 20m'))
    run('git', 'add', '--all')
    run('git', 'commit', '-qm', 'Fixture')
    base = run('git', 'rev-parse', 'HEAD').strip()

    # Hook fuori dal checkout: il commit del freeze aspetta il cancello, così lo stato running è osservabile.
    hooks = Path(tmp) / 'gate-hooks'
    hooks.mkdir()
    (hooks / 'pre-commit').write_text(
        '#!/usr/bin/env bash\n'
        'for _ in $(seq 1 600); do [ -e {} ] && break; sleep 0.1; done\n'
        'exec "$(git rev-parse --show-toplevel)/tools/hooks/pre-commit" "$@"\n'.format(gate))
    (hooks / 'pre-commit').chmod(0o755)
    run('git', 'config', 'core.hooksPath', hooks)

    def launcher(*args):
        return run('bash', 'tools/avvia.sh', '--port', '0', *args)

    def exercise(mode):
        address = urlsplit(re.search(r'http://127\.0\.0\.1:[0-9]+/', launcher(*mode)).group())
        origin = 'http://' + address.netloc

        def request(path='/', method='GET', form=None, source=origin):
            c = http.client.HTTPConnection(address.hostname, address.port, timeout=20)
            headers = {'Content-Type': 'application/x-www-form-urlencoded'}
            if source is not None:
                headers['Origin'] = source
            try:
                c.request(method, path, urlencode(form) if form is not None else None, headers)
                r = c.getresponse()
                return r.status, dict(r.getheaders()), r.read().decode()
            finally:
                c.close()

        def status():
            return json.loads(request('/status.json')[2])[0]

        def wait_action(state, timeout=90):
            deadline = time.monotonic() + timeout
            while time.monotonic() < deadline:
                action = status().get('freeze_actions', {}).get('SPEC-000', {})
                if action.get('state') == state:
                    return action
                time.sleep(0.2)
            raise AssertionError('freeze non arrivato a ' + state + ': ' + repr(action))

        try:
            _, headers, page = request()
            assert "form-action 'self'" in headers['Content-Security-Policy']
            # Dialog ampio CSS :target, senza script e con contenuto escapato.
            assert '<details class="freeze-spec">' not in page and '<script' not in page.replace('<script src="/board.js" defer></script>', '')
            assert '.spec-dialog:target{' in page
            assert 'position:fixed;inset:0;background:rgba(0,0,0,.72);z-index:100' in page
            assert 'max-width:900px;max-height:85vh;overflow:auto' in page
            assert 'white-space:pre-wrap;word-break:break-word' in page
            assert '<a class="pill" href="#spec-dialog-0-SPEC-000">Leggi spec</a>' in page
            dialog = page[page.index('<div class="spec-dialog" id="spec-dialog-0-SPEC-000"'):]
            assert 'role="dialog"' in dialog[:200] and '<a class="pill" href="#">Chiudi</a>' in dialog
            assert 'Evidenza &lt;script&gt;non eseguire&lt;/script&gt;' in dialog
            assert 'Secondo task · livello: base · stima: 20m · dipendenze: T-000-01' in dialog
            assert request('/action/freeze')[0] == 404
            # Un browser che chiude subito il socket non abbatte la postazione.
            with socket.create_connection((address.hostname, address.port)) as s:
                s.sendall(b'GET / HTTP/1.1\r\nHost: ' + address.netloc.encode() + b'\r\n\r\n')
            assert request()[0] == 200
            if mode != ('--allow-freeze',):
                assert '/action/freeze' not in page and 'Congela SPEC-000' not in page
                assert request('/action/freeze', 'POST', {})[0] == 405
                if mode:
                    assert request('/align-develop', 'POST', {})[0] == 405
                return
            assert '<form method="POST" action="/action/freeze">' in dialog
            assert '<button type="submit">Congela SPEC-000</button>' in dialog
            csrf = re.search(r'name="csrf" value="([^"]+)"', page)[1]
            form = dict(csrf=csrf, repo='0', spec_id='SPEC-000', commit=base)

            def post(values, source=origin):
                started = time.monotonic()
                result = request('/action/freeze', 'POST', values, source)
                return result + (time.monotonic() - started,)

            assert post({k: v for k, v in form.items() if k != 'csrf'})[0] == 403
            assert post(dict(form, csrf='errato'))[0] == 403
            assert post(form, 'https://example.invalid')[0] == 403
            assert post(form, None)[0] == 403
            assert post(dict(form, spec_id='../SPEC-000'))[0] == 400
            assert post(dict(form, repo='8'))[0] == 404
            assert status()['freeze_actions'] == {}

            # Errore asincrono: 303 subito, poi messaggio leggibile in Decisioni tue e freeze ancora possibile.
            code, headers, _, _ = post(dict(form, commit='0' * 40))
            assert code == 303 and headers['Location'] == '/'
            assert 'cambiati' in wait_action('error')['message']
            dirty = repo / 'appunti.txt'
            dirty.touch()
            assert post(form)[0] == 303
            assert 'checkout pulito' in wait_action('error')['message']
            dirty.unlink()
            page = request()[2]
            assert 'class="freeze-error small" role="alert"' in page and 'Serve un checkout pulito' in page
            assert 'Congela SPEC-000' in page and 'In congelamento' not in page
            assert run('git', 'rev-parse', 'HEAD').strip() == base

            # Freeze reale: risposta immediata mentre task.sh freeze è fermo al cancello.
            code, headers, _, elapsed = post(form)
            assert code == 303 and headers['Location'] == '/' and elapsed < 5, (code, elapsed)
            action = status()['freeze_actions']['SPEC-000']
            assert action['state'] == 'running', action
            started = time.monotonic()
            page = request()[2]
            assert time.monotonic() - started < 5
            assert '<span class="pill freezing" role="status">In congelamento…</span>' in page
            assert 'Congela SPEC-000' not in page and 'class="freeze-error' not in page
            # Doppio invio: nessun secondo processo, ancora 303 immediato.
            code, _, _, elapsed = post(form)
            assert code == 303 and elapsed < 5
            assert status()['freeze_actions']['SPEC-000']['state'] == 'running'
            assert 'status: frozen' not in doc.read_text()
            gate.touch()
            wait_action('done')
            assert 'status: frozen' in doc.read_text()
            freezes = run('git', 'log', '--format=%s', base + '..HEAD').splitlines()
            assert freezes.count('spec(SPEC-000): freeze') == 1, freezes
            data = status()['data']
            assert 'T-000-01' in data['sections']['lavorabili']
            assert not any(d.get('spec') == 'SPEC-000' and d['kind'] == 'freeze' for d in data['decisions'])
            page = request()[2]
            assert 'spec-dialog-0-SPEC-000' not in page and 'In congelamento' not in page
            # Un nuovo invio sullo snapshot vecchio fallisce in background, senza toccare il repository.
            head = run('git', 'rev-parse', 'HEAD').strip()
            assert post(form)[0] == 303
            assert 'cambiati' in wait_action('error')['message']
            assert run('git', 'rev-parse', 'HEAD').strip() == head
        finally:
            launcher('--stop')

    def assert_quiet_log():
        common = Path(run('git', 'rev-parse', '--git-common-dir').strip())
        log = ((common if common.is_absolute() else repo / common) / 'taskflow-board/0/board.log').read_text()
        assert 'Traceback' not in log, log

    for mode in ((), ('--readonly',), ('--allow-freeze',)):
        exercise(mode)
        assert_quiet_log()
print('OK: dialog :target, opt-in, CSRF, freeze asincrono con stato In congelamento ed errori leggibili')
PY
