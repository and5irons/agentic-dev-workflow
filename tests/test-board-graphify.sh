#!/usr/bin/env bash
# SPEC-037 / T-037-02: board-view.py mostra la card Knowledge Graph (Graphify) di graphify-out/graph.json.
# Verifica card senza grafo (graphify assente o nel PATH), 405 senza --allow-freeze, CSRF/Origin, POST /action/graphify
# asincrono (303 subito, stato In generazione…/In aggiornamento…, errore leggibile), conteggi nodi/archi, data,
# avviso di obsolescenza, tolleranza a graph.json corrotto, HTML senza <script>, identità radice↔scaffold.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

diff -u "$ROOT/tools/board-view.py" "$ROOT/scaffold/common/tools/board-view.py"
PYTHONPYCACHEPREFIX="$TMP/pycache" python3 -m py_compile "$ROOT/tools/board-view.py"
if grep -qiE '<script[^>]*>[^<]' "$ROOT/tools/board-view.py"; then echo 'board-view.py contiene script inline' >&2; exit 1; fi

export TASKFLOW_ME=test/worker@local GIT_TERMINAL_PROMPT=0
repo="$TMP/project"
git init -q "$repo"
git -C "$repo" symbolic-ref HEAD refs/heads/develop
git -C "$repo" config user.name Test
git -C "$repo" config user.email test@example.invalid
git -C "$repo" config commit.gpgsign false
git -C "$repo" commit -qm init --allow-empty
cd "$repo"
bash "$ROOT/install.sh" --local --agentic --ci none . >/dev/null
bash tools/task.sh new-spec 'Spec grafo' >/dev/null
bash tools/task.sh new-task SPEC-000 'Task grafo' >/dev/null
git add -- .
git commit -qm fixture

# graphify finto: crea o aggiorna graphify-out; aspetta il cancello "gate" e può fallire se esiste "fail".
mkdir -p "$TMP/bin"
cat > "$TMP/bin/graphify" <<MOCK
#!/usr/bin/env bash
for _ in \$(seq 1 300); do [ -e "$TMP/gate" ] && break; sleep 0.1; done
[ ! -e "$TMP/fail" ] || { echo 'graphify finto: errore <b>simulato</b>' >&2; exit 3; }
mkdir -p graphify-out
if [ "\${1:-}" = update ] && [ -f graphify-out/graph.json ]; then
  printf '{"nodes":[{"id":1},{"id":2},{"id":3},{"id":4}],"links":[{},{},{}]}' > graphify-out/graph.json
else
  printf '{"nodes":[{"id":1},{"id":2},{"id":3}],"links":[{},{}]}' > graphify-out/graph.json
  echo '<html></html>' > graphify-out/graph.html
fi
MOCK
chmod +x "$TMP/bin/graphify"
# PATH senza un eventuale graphify reale della macchina.
CLEAN_PATH="$(python3 - <<'PY'
import os
print(os.pathsep.join(d for d in os.environ['PATH'].split(os.pathsep) if not os.access(os.path.join(d, 'graphify'), os.X_OK)))
PY
)"

mkdir -p "$TMP/staging"
TMPDIR="$TMP/staging" PYTHONDONTWRITEBYTECODE=1 python3 - "$ROOT" "$repo" "$TMP" "$CLEAN_PATH" <<'PY'
import http.client
import json
import os
import re
import subprocess
import sys
import time
from urllib.parse import urlencode, urlsplit

root, repo, tmp, clean_path = sys.argv[1:5]
mock_path = tmp + '/bin' + os.pathsep + clean_path
URL = 'https://github.com/Graphify-Labs/graphify'
out_dir = repo + '/graphify-out'


def serve(path, *mode):
    env = dict(os.environ, PATH=path)
    process = subprocess.Popen([sys.executable, root + '/tools/board-view.py', '--port', '0', '--every', '1', '--no-auto-graphify', *mode, repo],
                               stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True, env=env)
    url = urlsplit(process.stdout.readline().strip())
    assert url.scheme == 'http' and url.hostname == '127.0.0.1', url
    origin = 'http://' + url.netloc

    def request(target='/', method='GET', form=None, source=origin):
        connection = http.client.HTTPConnection(url.hostname, url.port, timeout=60)
        headers = {'Content-Type': 'application/x-www-form-urlencoded'}
        if source is not None:
            headers['Origin'] = source
        try:
            connection.request(method, target, urlencode(form) if form is not None else None, headers)
            response = connection.getresponse()
            return response.status, dict(response.getheaders()), response.read().decode()
        finally:
            connection.close()

    return process, origin, request


def stop(process):
    process.terminate()
    _, errors = process.communicate(timeout=10)
    assert 'Traceback' not in errors, errors


def card(page):
    match = re.search(r'<h2>Knowledge Graph \(Graphify\)</h2>(.*?)</section>', page, re.S)
    assert match, 'card Knowledge Graph assente'
    return match.group(1)


def wait(request, check, timeout=60):
    deadline = time.monotonic() + timeout
    while time.monotonic() < deadline:
        page = request()[2]
        if check(page):
            return page
        time.sleep(0.3)
    raise AssertionError('stato atteso non raggiunto')


# 1. graphify-out assente, graphify non nel PATH: card con suggerimento, nessun pulsante, anche con --allow-freeze.
for mode in ((), ('--allow-freeze',)):
    process, origin, request = serve(clean_path, *mode)
    try:
        code, headers, page = request()
        assert code == 200 and '<script' not in page.replace('<script src="/board.js" defer></script>', '').lower()
        body = card(page)
        assert 'Nessun grafo presente' in body and URL in body and 'graphify non è nel PATH' in body
        assert 'Crea grafo (graphify)' not in body and '/action/graphify' not in body
        data = json.loads(request('/status.json')[2])[0]['graphify']
        assert data['installed'] is False and data['exists'] is False
    finally:
        stop(process)

# 2. graphify nel PATH ma senza --allow-freeze (o con --readonly): nessun pulsante, POST rifiutato con 405.
for mode in ((), ('--readonly',)):
    process, origin, request = serve(mock_path, *mode)
    try:
        page = request()[2]
        body = card(page)
        assert 'Nessun grafo presente' in body and 'Crea grafo (graphify)' not in body and '/action/graphify' not in page
        assert request('/action/graphify', 'POST', {'csrf': 'x', 'repo': '0', 'mode': 'create'})[0] == 405
        assert not os.path.exists(out_dir)
    finally:
        stop(process)

# 3. --allow-freeze con graphify: pulsante Crea grafo, rifiuti, azione asincrona reale.
process, origin, request = serve(mock_path, '--allow-freeze')
try:
    page = request()[2]
    body = card(page)
    assert 'Nessun grafo presente' in body and 'Crea grafo (graphify)' in body and 'Aggiorna grafo' not in body
    assert '<form method="POST" action="/action/graphify">' in body and 'name="mode" value="create"' in body
    csrf = re.search(r'name="csrf" value="([^"]+)"', body)[1]
    form = dict(csrf=csrf, repo='0', mode='create')

    def post(values, source=origin, target='/action/graphify'):
        started = time.monotonic()
        result = request(target, 'POST', values, source)
        return result + (time.monotonic() - started,)

    assert post({k: v for k, v in form.items() if k != 'csrf'})[0] == 403
    assert post(dict(form, csrf='errato'))[0] == 403
    assert post(form, 'https://example.invalid')[0] == 403
    assert post(form, None)[0] == 403
    assert post(dict(form, mode='delete'))[0] == 400
    assert post(dict(form, repo='x'))[0] == 400
    assert post(dict(form, extra='1'))[0] == 400
    assert post(dict(form, repo='9'))[0] == 404
    assert not os.path.exists(out_dir) and 'graphify' not in json.loads(request('/status.json')[2])[0]['graphify_action']

    # Creazione: 303 subito mentre il graphify finto è fermo al cancello.
    code, headers, _, elapsed = post(form)
    assert code == 303 and headers['Location'] == '/' and elapsed < 5, (code, elapsed)
    page = request()[2]
    body = card(page)
    assert 'In generazione…' in body and 'Crea grafo (graphify)' not in body and '<form' not in body
    assert json.loads(request('/status.json')[2])[0]['graphify_action']['state'] == 'running'
    code, _, _, elapsed = post(form)  # doppio invio: nessun secondo processo
    assert code == 303 and elapsed < 5
    open(tmp + '/gate', 'w').close()
    body = card(wait(request, lambda p: 'In generazione…' not in p and 'Aggiorna grafo' in p))
    assert os.path.isfile(out_dir + '/graph.json') and os.path.isfile(out_dir + '/graph.html')
    assert '3 nodi' in body and '2 archi' in body and 'Nessun grafo presente' not in body
    assert re.search(r'aggiornato <time datetime="20\d\d-\d\d-\d\dT\d\d:\d\d:\d\dZ">', body)
    assert 'graphify-out/graph.html' in body and 'Da aggiornare' not in body
    assert 'name="mode" value="update"' in body and 'Crea grafo (graphify)' not in body

    # Task completato più recente del grafo: avviso di obsolescenza.
    task = next(__import__('pathlib').Path(repo, 'tasks/SPEC-000').glob('T-000-01-*.md'))
    task.write_text(task.read_text().replace('status: todo', 'status: done') +
                    '\n## Log\n- 2099-01-01T00:00Z — test/worker@local — done\n')
    done = subprocess.run(['git', '-C', repo, 'commit', '-qa', '--no-verify', '-m', 'task fatto'], capture_output=True, text=True)
    assert done.returncode == 0, done.stdout + done.stderr
    body = card(wait(request, lambda p: 'Da aggiornare: graphify update .' in p))
    assert 'Aggiorna grafo' in body

    # Aggiornamento: stato In aggiornamento…, poi conteggi nuovi.
    os.unlink(tmp + '/gate')
    csrf = re.search(r'name="csrf" value="([^"]+)"', body)[1]
    update = dict(csrf=csrf, repo='0', mode='update')
    code, headers, _, elapsed = post(update)
    assert code == 303 and headers['Location'] == '/' and elapsed < 5
    body = card(request()[2])
    assert 'In aggiornamento…' in body and 'Aggiorna grafo' not in body
    open(tmp + '/gate', 'w').close()
    body = card(wait(request, lambda p: 'In aggiornamento…' not in p and '4 nodi' in p))
    assert '3 archi' in body

    # Errore leggibile (escapato) e pulsante di nuovo disponibile.
    open(tmp + '/fail', 'w').close()
    assert post(update)[0] == 303
    body = card(wait(request, lambda p: 'Grafo non completato' in p))
    assert 'graphify finto: errore &lt;b&gt;simulato&lt;/b&gt;' in body and '<b>simulato' not in body
    assert 'Aggiorna grafo' in body and 'In aggiornamento…' not in body
    os.unlink(tmp + '/fail')

    # graph.json corrotto o in altri formati: la pagina resta 200, senza <script>.
    graph = out_dir + '/graph.json'
    for text, expected in (('{"nodes": [{"id": 1}, ', 'Conteggi non leggibili'), ('[1, 2', 'Conteggi non leggibili'),
                           ('[1, 2]', 'Conteggi non leggibili'), ('', 'Conteggi non leggibili'),
                           ('{"nodes": 5, "links": "x"}', 'Conteggi non leggibili'),
                           ('{"nodes":[{"id":"<i>"},{"id":2,"community":0},{"community":1}],"edges":[{}]}',
                            '3 nodi')):
        with open(graph, 'w', encoding='utf-8') as target:
            target.write(text)
        page = wait(request, lambda p, expected=expected: expected in p)
        assert '<script' not in page.replace('<script src="/board.js" defer></script>', '').lower() and '<i>' not in page
        body = card(page)
        assert 'Aggiorna grafo' in body
    assert '1 archi' in body and '2 comunità' in body
    with open(graph, 'wb') as target:
        target.write(b'\xff\xfe\x00garbage')
    wait(request, lambda p: 'Conteggi non leggibili' in p)
    assert request()[0] == 200
finally:
    stop(process)
print('OK: card Knowledge Graph, create/update asincroni, CSRF, 405, obsolescenza, tolleranza a graph.json corrotto')
PY
