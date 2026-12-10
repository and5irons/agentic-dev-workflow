#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
for f in board-view.py avvia.sh; do cmp "$ROOT/tools/$f" "$ROOT/scaffold/common/tools/$f"; done
bash -n "$ROOT/tools/avvia.sh"
python3 - "$ROOT" <<'PY'
import http.client
import json
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path
from urllib.parse import urlencode, urlsplit

root = Path(sys.argv[1])
env = dict(os.environ, SSH_CONNECTION='fixture', GIT_TERMINAL_PROMPT='0', TASKFLOW_ME='test/person@local')

with tempfile.TemporaryDirectory() as tmp:
    repo = Path(tmp) / 'project'

    def run(*args, cwd=repo):
        return subprocess.check_output(args, cwd=cwd, env=env, text=True, timeout=30)

    run('git', 'init', '-q', repo, cwd=tmp)
    run('git', 'symbolic-ref', 'HEAD', 'refs/heads/develop')
    run('git', 'config', 'user.name', 'Fixture')
    run('git', 'config', 'user.email', 'test@example.invalid')
    run('git', 'config', 'commit.gpgsign', 'false')
    run('bash', root / 'install.sh', '--local', '--agentic', '--ci', 'none', repo)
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

        try:
            _, _, page = request()
            assert '<details class="freeze-spec">' in page
            assert 'Evidenza &lt;script&gt;non eseguire&lt;/script&gt;' in page and '<script>' not in page
            assert 'livello: base · stima: 20m · dipendenze: T-000-01' in page
            assert request('/action/freeze')[0] == 404
            if mode != ('--allow-freeze',):
                assert '/action/freeze' not in page
                assert request('/action/freeze', 'POST', {})[0] == 405
                if mode:
                    assert request('/align-develop', 'POST', {})[0] == 405
                return
            csrf = re.search(r'name="csrf" value="([^"]+)"', page)[1]
            form = dict(csrf=csrf, repo='0', spec_id='SPEC-000', commit=base)
            post = lambda values, source=origin: request('/action/freeze', 'POST', values, source)
            assert post({k: v for k, v in form.items() if k != 'csrf'})[0] == 403
            assert post(dict(form, csrf='errato'))[0] == 403
            assert post(form, 'https://example.invalid')[0] == 403
            assert post(form, None)[0] == 403
            assert post(dict(form, spec_id='../SPEC-000'))[0] == 400
            assert post(dict(form, repo='8'))[0] == 404
            assert post(dict(form, commit='0'*40))[0] == 409
            dirty = repo / 'appunti.txt'
            dirty.touch()
            assert post(form)[0] == 409
            dirty.unlink()
            assert run('git', 'rev-parse', 'HEAD').strip() == base
            code, headers, body = post(form)
            assert code == 303 and headers['Location'] == '/', (code, body)
            assert 'status: frozen' in doc.read_text()
            data = json.loads(request('/status.json')[2])[0]['data']
            assert 'T-000-01' in data['sections']['lavorabili']
            assert not any(d.get('spec') == 'SPEC-000' and d['kind'] == 'freeze' for d in data['decisions'])
            assert post(form)[0] == 409
        finally:
            launcher('--stop')

    exercise(())
    exercise(('--readonly',))
    exercise(('--allow-freeze',))
print('OK: dettaglio escapato, opt-in, CSRF, checkout e freeze reale')
PY
