#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
for name in board-view.py avvia.sh; do cmp "$ROOT/tools/$name" "$ROOT/scaffold/common/tools/$name"; done
bash -n "$ROOT/tools/avvia.sh"
python3 - "$ROOT" <<'PY'
from concurrent.futures import ThreadPoolExecutor
import http.client
import json
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile
import threading
from urllib.parse import urlencode, urlsplit

root = Path(sys.argv[1])
env = dict(os.environ, SSH_CONNECTION='fixture', GIT_TERMINAL_PROMPT='0')


def run(*args, cwd=None):
    result = subprocess.run(args, cwd=cwd, env=env, text=True, capture_output=True, timeout=35)
    assert result.returncode == 0, (args, result.stdout, result.stderr)
    return result.stdout.strip()


def git(repo, *args):
    return run('git', *args, cwd=repo)


def commit(repo, message):
    git(repo, '-c', 'user.name=Fixture', '-c', 'user.email=fixture@example.invalid', '-c', 'commit.gpgsign=false',
        '-c', 'core.hooksPath=/dev/null', 'commit', '-qm', message, '--allow-empty')
    return git(repo, 'rev-parse', 'HEAD')


with tempfile.TemporaryDirectory() as directory:
    tmp = Path(directory)
    source, publisher, bare = (tmp / folder for folder in ('source', 'publisher', 'origin.git'))
    projects = [tmp / 'Progetto uno', tmp / 'Progetto due']
    run('git', 'init', '-q', source)
    run('git', 'init', '-q', '--bare', bare)
    git(source, 'symbolic-ref', 'HEAD', 'refs/heads/develop')
    run('bash', root / 'install.sh', '--ci', 'none', source)
    git(source, 'add', '--all')
    base = commit(source, 'Installazione')
    git(source, 'remote', 'add', 'origin', bare)
    git(source, 'push', '-qu', 'origin', 'develop')
    for clone in [publisher, *projects]:
        run('git', 'clone', '-qb', 'develop', bare, clone)
    publish_file = publisher / 'tools/board-view.py'
    original = publish_file.read_text(encoding='utf-8')

    def publish(version, contents):
        publish_file.write_text(contents, encoding='utf-8')
        git(publisher, 'add', '--', 'tools/board-view.py')
        sha = commit(publisher, version)
        git(publisher, 'push', '-q', 'origin', 'develop')
        return sha

    def avvia(*args):
        return run('bash', 'tools/avvia.sh', '--port', '0', *args, cwd=source)

    launcher = avvia('--allow-freeze', *projects)
    url = re.search(r'http://127\.0\.0\.1:\d+/', launcher).group()
    address = urlsplit(url)
    origin = 'http://' + address.netloc
    pid_path = source / '.git/taskflow-board/0/pid'
    supervisor_pid = pid_path.read_text().strip()

    def request(method='GET', path='/', fields=None, csrf_origin=origin):
        connection = http.client.HTTPConnection(address.hostname, address.port, timeout=35)
        headers = {} if csrf_origin is None else {'Origin': csrf_origin}
        body = None
        if fields is not None:
            body = urlencode(fields)
            headers['Content-Type'] = 'application/x-www-form-urlencoded'
        try:
            connection.request(method, path, body, headers)
            response = connection.getresponse()
            return response.status, dict(response.getheaders()), response.read().decode()
        finally:
            connection.close()

    def restart(token, csrf_origin=origin, **extra):
        return request('POST', '/restart-dashboard', {'token': token, **extra}, csrf_origin)

    def page():
        status, _, body = request()
        assert status == 200, (status, body)
        return body

    def running(body):
        return re.search(r'data-loaded-commit="([0-9a-f]+)"', body).group(1)

    def token_of(body):
        return re.search(r'action="/restart-dashboard">\s*<input[^>]+value="([^\"]+)"', body).group(1)

    def healthy():
        assert url in avvia('--stato')
        assert pid_path.read_text().strip() == supervisor_pid
        status, _, body = request(path='/status.json')
        assert status == 200, (status, body)
        assert [Path(p['folder']).name for p in json.loads(body)] == [p.name for p in projects]
        assert all(git(p, 'rev-parse', 'HEAD') == base for p in projects)

    try:
        body = page()
        assert running(body) == base and 'Aggiorna e riavvia dashboard' in body
        token = token_of(body)
        healthy()
        assert 'http-equiv="refresh"' not in body
        assert '<script src="/board.js" defer></script>' in body and 'data-poll-ms="15000"' in body
        v1 = publish('Versione aggiornata', original.replace('Stato dei progetti', 'Stato aggiornato V1'))
        assert running(page()) == base and git(source, 'rev-parse', 'HEAD') == base
        assert request(path='/restart-dashboard')[0] == 404
        assert restart('token-errato')[0] == 403
        assert restart(token, 'http://example.invalid')[0] == 403
        assert restart(token, None)[0] == 403
        assert restart(token, repo='arbitrario')[0] == 400
        assert git(source, 'rev-parse', 'HEAD') == base

        marker = source / 'sporco.txt'
        marker.write_text('Non sovrascrivere')
        code, _, message = restart(token)
        assert code == 409 and 'modifiche locali' in message and marker.read_text() == 'Non sovrascrivere'
        marker.unlink()
        git(source, 'switch', '-qc', 'altro')
        code, _, message = restart(token)
        assert code == 409 and 'non è su develop' in message
        assert git(source, 'symbolic-ref', '--short', 'HEAD') == 'altro'
        git(source, 'switch', '-q', 'develop')
        local_sha = commit(source, 'Commit locale divergente')
        code, _, message = restart(token)
        assert code == 409 and 'avanti o divergente' in message
        assert git(source, 'rev-parse', 'HEAD') == local_sha
        git(source, 'reset', '--hard', base)  # Solo nel clone di prova.
        git(source, 'remote', 'set-url', 'origin', str(tmp / 'inesistente.git'))
        code, _, message = restart(token)
        assert code == 409 and 'non raggiungibile' in message
        git(source, 'remote', 'set-url', 'origin', bare)
        assert git(source, 'rev-parse', 'HEAD') == base and running(page()) == base
        healthy()

        barrier = threading.Barrier(2)
        def simultaneous():
            barrier.wait()
            return restart(token)[0]
        with ThreadPoolExecutor(max_workers=2) as pool:
            codes = sorted(f.result() for f in [pool.submit(simultaneous), pool.submit(simultaneous)])
        assert codes in ([303, 409], [303, 403]), codes
        body = page()
        assert running(body) == v1 and 'Stato aggiornato V1' in body
        assert 'Dashboard aggiornata e riavviata.' in body and token_of(body) != token
        assert git(source, 'rev-parse', 'HEAD') == v1
        healthy()

        v2_contents = original.replace('Stato dei progetti', 'Stato aggiornato V2')
        v2 = publish('Versione già scaricata', v2_contents)
        git(source, 'pull', '-q', '--ff-only', 'origin', 'develop')
        assert running(page()) == v1 and git(source, 'rev-parse', 'HEAD') == v2
        code, headers, _ = restart(token_of(page()))
        assert code == 303 and headers['Location'] == '/'
        assert running(page()) == v2 and 'Stato aggiornato V2' in page()
        healthy()

        broken = publish('Errore di avvio', original + '\nsyntax error !\n')
        code, _, message = restart(token_of(page()))
        assert code == 409 and 'precedente resta attiva' in message
        assert running(page()) == v2 and git(source, 'rev-parse', 'HEAD') == broken
        healthy()
        recovery = publish('Nuova versione corretta', v2_contents)
        assert restart(token_of(page()))[0] == 303 and running(page()) == recovery
        healthy()
    finally:
        avvia('--stop')
    assert 'Postazione ferma' in avvia('--stato')
    try:
        request()
    except OSError:
        pass
    else:
        raise AssertionError('La postazione risponde ancora dopo lo stop')

print('OK: aggiornamento della dashboard, rollback del processo, protezioni e gestione avvia.sh')
PY
