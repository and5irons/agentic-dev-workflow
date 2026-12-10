#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cmp "$ROOT/tools/board-view.py" "$ROOT/scaffold/common/tools/board-view.py"
python3 - "$ROOT" <<'PY'
import http.client
import json
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile
from urllib.parse import urlencode, urlsplit

root = Path(sys.argv[1])
env = dict(os.environ, GIT_TERMINAL_PROMPT='0')


def run(*args, cwd=None):
    result = subprocess.run(args, cwd=cwd, env=env, text=True, capture_output=True, timeout=30)
    assert result.returncode == 0, (args, result.stdout, result.stderr)
    return result.stdout.strip()


def git(repo, *args):
    return run('git', *args, cwd=repo)


def commit(repo, message):
    git(repo, '-c', 'user.name=Test', '-c', 'user.email=test@example.invalid', '-c', 'commit.gpgsign=false',
        '-c', 'core.hooksPath=/dev/null', 'commit', '-qm', message, '--allow-empty')
    return git(repo, 'rev-parse', 'HEAD')


with tempfile.TemporaryDirectory() as directory:
    tmp = Path(directory)
    upstream, remote = tmp / 'upstream', tmp / 'origin.git'
    run('git', 'init', '-q', upstream)
    run('git', 'init', '-q', '--bare', remote)
    git(upstream, 'symbolic-ref', 'HEAD', 'refs/heads/develop')
    run('bash', root / 'install.sh', '--ci', 'none', upstream)
    git(upstream, 'add', '--all')
    base = commit(upstream, 'Scaffold')
    git(upstream, 'remote', 'add', 'origin', remote)
    git(upstream, 'push', '-q', 'origin', 'develop')
    repos = [tmp / name for name in ('selected', 'untouched', 'ahead', 'divergent', 'offline', 'local', 'missing')]
    for repo in repos:
        run('git', 'clone', '-q', '-b', 'develop', remote, repo)
    # La prima GET deve vedere due commit dietro senza muovere il branch locale.
    first = commit(upstream, 'Remote 1')
    (upstream / 'remote.txt').write_text('Dal remoto\n')
    git(upstream, 'add', 'remote.txt')
    latest = commit(upstream, 'Remote 2')
    git(upstream, 'push', '-q', 'origin', 'develop')
    git(repos[2], 'pull', '-q', '--ff-only', 'origin', 'develop')
    ahead = commit(repos[2], 'Local ahead')
    divergent = commit(repos[3], 'Local divergent')
    git(repos[4], 'remote', 'set-url', 'origin', tmp / 'unreachable.git')
    config = repos[5] / '.taskflow'
    config.write_text(config.read_text().replace('PUSH=1', 'PUSH=0'))
    git(repos[5], 'add', '.taskflow')
    local = commit(repos[5], 'Local mode')
    git(repos[6], 'switch', '-qc', 'other')
    git(repos[6], 'branch', '-D', 'develop')
    # La board esistente può leggere il ramo remoto anche senza refs/heads/develop.

    server = subprocess.Popen([sys.executable, str(root / 'tools/board-view.py'), '--port', '0', '--every', '3600',
                               *map(str, repos)], stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True, env=env)
    try:
        address = urlsplit(server.stdout.readline().strip())
        assert address.hostname == '127.0.0.1' and address.port, address
        origin = 'http://' + address.netloc

        def request(method='GET', path='/', fields=None, source=origin):
            connection = http.client.HTTPConnection(address.hostname, address.port, timeout=30)
            headers = {}
            if source is not None:
                headers['Origin'] = source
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

        def status():
            code, _, body = request(path='/status.json')
            assert code == 200, (code, body)
            return json.loads(body)

        def post(repo, csrf, source=origin):
            return request('POST', '/align-develop', {'repo': repo, 'token': csrf}, source)

        code, headers, page = request()
        assert code == 200 and "form-action 'self'" in headers['Content-Security-Policy']
        assert 'develop: 2 commit indietro' in page and 'Allinea develop' in page
        assert 'develop: 1 commit avanti' in page and 'develop divergente' in page
        token = re.search(r'name="token" value="([\w-]+)"', page).group(1)
        initial = status()
        assert [initial[i]['develop'].get('behind') for i in range(4)] == [2, 2, 0, 2]
        for i in (4, 5, 6):
            assert 'non verificabile' in initial[i]['develop']['label'], initial[i]
        assert token not in json.dumps(initial)
        assert git(repos[0], 'rev-parse', 'origin/develop') == latest
        assert git(repos[0], 'rev-parse', 'HEAD') == base and not (repos[0] / 'remote.txt').exists()
        assert request(path='/align-develop')[0] == 404
        assert request('POST')[0] == 405
        assert post(0, 'wrong')[0] == 403 and post(0, token, 'https://example.invalid')[0] == 403
        assert post(0, token, None)[0] == 403 and post(88, token)[0] == 404
        assert post('../selected', token)[0] == 400
        assert git(repos[0], 'rev-parse', 'HEAD') == base

        # Condizioni cambiate dopo la GET: la POST non deve fidarsi del bottone.
        (repos[0] / 'dirty.txt').write_text('Non sovrascrivere')
        assert post(0, token)[0] == 303
        assert 'modifiche locali' in status()[0]['sync_result']
        assert (repos[0] / 'dirty.txt').read_text() == 'Non sovrascrivere'
        assert git(repos[0], 'rev-parse', 'HEAD') == base
        (repos[0] / 'dirty.txt').unlink()
        git(repos[0], 'switch', '-qc', 'scratch')
        assert post(0, token)[0] == 303
        current = status()[0]
        assert current['develop']['behind'] == 2 and 'non è su develop' in current['sync_result']
        assert git(repos[0], 'symbolic-ref', '--short', 'HEAD') == 'scratch'
        git(repos[0], 'switch', '-q', 'develop')
        for i, expected in [(2, ahead), (3, divergent), (4, base), (5, local), (6, base)]:
            assert post(i, token)[0] == 303
            assert status()[i]['sync_result'].startswith('Pull non eseguito:'), status()[i]
            assert git(repos[i], 'rev-parse', 'HEAD') == expected
        code, headers, _ = post(0, token)
        assert code == 303 and headers['Location'] == '/'
        result = status()
        assert result[0]['develop']['label'] == 'develop allineato', result[0]
        assert result[0]['sync_result'] == 'Pull completato: develop allineato.'
        assert 'Pull completato: develop allineato.' in request()[2]
        assert git(repos[0], 'rev-parse', 'HEAD') == latest
        assert (repos[0] / 'remote.txt').read_text() == 'Dal remoto\n'
        assert git(repos[1], 'rev-parse', 'HEAD') == base and result[1]['develop']['behind'] == 2
        assert git(upstream, 'rev-parse', 'HEAD^') == first
        assert run('git', '--git-dir', remote, 'rev-parse', 'develop') == latest
    finally:
        server.terminate()
        server.communicate(timeout=10)

print('OK: indicatore, POST protetta, fast-forward e separazione dei repository')
PY
