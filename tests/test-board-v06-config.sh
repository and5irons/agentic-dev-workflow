#!/usr/bin/env bash
# SPEC-037 / T-037-01: board-view.py configura i rami per repo (.taskflow) e i flussi dei task di una spec draft.
# Verifica opt-in (--allow-freeze), 405 senza opt-in o con --readonly, CSRF/Origin/Referer, validazione dei
# nomi di ramo, rollback se task.sh check fallisce, commit dei soli file toccati e rami visibili nella postazione.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

diff -u "$ROOT/tools/board-view.py" "$ROOT/scaffold/common/tools/board-view.py"
PYTHONPYCACHEPREFIX="$TMP/pycache" python3 -m py_compile "$ROOT/tools/board-view.py"
if grep -qiE '<script[^>]*>[^<]' "$ROOT/tools/board-view.py"; then echo 'board-view.py contiene script inline' >&2; exit 1; fi

export TASKFLOW_ME=test/worker@local GIT_TERMINAL_PROMPT=0

mkrepo() {
  git init -q "$1"
  git -C "$1" symbolic-ref HEAD refs/heads/develop
  git -C "$1" config user.name Test
  git -C "$1" config user.email test@example.invalid
  git -C "$1" config commit.gpgsign false
  git -C "$1" commit -qm init --allow-empty
}

hub="$TMP/hub"
mkrepo "$TMP/android"
mkrepo "$TMP/ios"
mkrepo "$hub"
cd "$hub"
bash "$ROOT/install.sh" --local --agentic --ci none --spec-engine legacy . >/dev/null
cat >> .taskflow <<'CFG'

REPOS="android=../android ios=../ios"
BRANCH_DEV_android=develop
BRANCH_RELEASE_android=release
BRANCH_STORE_android=master
HOTFIX_MERGE_INTO_android="release, develop"
BRANCH_RELEASE_ios=develop-4.0.n
CFG
git add -- .
git commit -qm 'hub multi-repo'

add_fm_line() {
  awk -v line="$2" '/^---$/{if (++n==2) print line} {print}' "$1" > "$TMP/fm.md"
  mv "$TMP/fm.md" "$1"
}

# SPEC-000 hotfix in bozza: due task android e uno ios. SPEC-001 congelata (non modificabile dalla postazione).
bash tools/task.sh new-spec 'Hotfix in bozza' --type hotfix >/dev/null
bash tools/task.sh new-task SPEC-000 'Fix Android' >/dev/null
bash tools/task.sh new-task SPEC-000 'Fix Android bis' >/dev/null
bash tools/task.sh new-task SPEC-000 'Fix iOS' >/dev/null
add_fm_line tasks/SPEC-000/T-000-01-*.md 'repo: android'
add_fm_line tasks/SPEC-000/T-000-02-*.md 'repo: android'
add_fm_line tasks/SPEC-000/T-000-03-*.md 'repo: ios'
bash tools/task.sh new-spec 'Gia congelata' >/dev/null
bash tools/task.sh new-task SPEC-001 'Task iOS' >/dev/null
add_fm_line tasks/SPEC-001/T-001-01-*.md 'repo: ios'
git add -- specs tasks
git commit -qm 'spec e task multi-repo'
bash tools/task.sh check >/dev/null
bash tools/task.sh freeze SPEC-001 >/dev/null
[[ -z "$(git status --porcelain)" ]]

mkdir -p "$TMP/staging"
TMPDIR="$TMP/staging" PYTHONDONTWRITEBYTECODE=1 python3 - "$ROOT" "$hub" <<'PY'
import glob
import http.client
import json
import re
import subprocess
import sys
from urllib.parse import urlencode, urlsplit

root, hub = sys.argv[1:3]


def git(*args):
    return subprocess.run(['git', '-C', hub, *args], capture_output=True, text=True, check=True).stdout


def read(pattern):
    with open(glob.glob(hub + '/' + pattern)[0], encoding='utf-8') as source:
        return source.read()


def box(page, title):
    match = re.search(r'<h2>{}</h2>(.*?)</section>'.format(title), page, re.S)
    assert match, title
    return match.group(1)


def dialog(page, dialog_id):
    start = page.index('<div class="spec-dialog" id="{}"'.format(dialog_id))
    return page[start:page.index('</div></div>', start)]


def serve(*mode):
    process = subprocess.Popen([sys.executable, root + '/tools/board-view.py', '--port', '0', *mode, hub],
                               stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
    url = urlsplit(process.stdout.readline().strip())
    assert url.scheme == 'http' and url.hostname == '127.0.0.1', url
    origin = 'http://' + url.netloc

    def request(path='/', method='GET', form=None, source=origin, referer=None):
        connection = http.client.HTTPConnection(url.hostname, url.port, timeout=120)
        headers = {'Content-Type': 'application/x-www-form-urlencoded'}
        if source is not None:
            headers['Origin'] = source
        if referer is not None:
            headers['Referer'] = referer
        try:
            connection.request(method, path, urlencode(form) if form is not None else None, headers)
            response = connection.getresponse()
            return response.status, dict(response.getheaders()), response.read().decode()
        finally:
            connection.close()

    return process, origin, request


def stop(process):
    process.terminate()
    _, errors = process.communicate(timeout=10)
    assert 'Traceback' not in errors, errors


taskflow = read('.taskflow')
head = git('rev-parse', 'HEAD').strip()

# 1. Senza --allow-freeze (default) e con --readonly: Configura rami e dialog in sola lettura visibili,
#    ma nessun <form> né riferimenti a /action/repo-branches o /action/spec-flow, e POST rifiutati con 405.
for mode in ((), ('--readonly',)):
    process, origin, request = serve(*mode)
    try:
        code, headers, page = request()
        assert code == 200 and '<script' not in page.replace('<script src="/board.js" defer></script>', '').lower()
        assert "default-src 'none'" in headers['Content-Security-Policy']
        repos = box(page, 'Repo fratelli')
        for name in ('android', 'ios'):
            assert '<a class="pill" href="#repo-dialog-0-{}">Configura rami</a>'.format(name) in repos, repos
            ro_dialog = dialog(page, 'repo-dialog-0-{}'.format(name))
            assert 'role="dialog"' in ro_dialog and '<a class="pill" href="#">Chiudi</a>' in ro_dialog
            assert '<form' not in ro_dialog
            assert 'tools/avvia.sh --allow-freeze' in ro_dialog
        ro_android = dialog(page, 'repo-dialog-0-android')
        for value in ('master', 'release', 'develop', 'release, develop'):
            assert value in ro_android, (value, ro_android)
        assert '(default globale)' in dialog(page, 'repo-dialog-0-ios')
        assert '/action/repo-branches' not in page and '/action/spec-flow' not in page
        assert 'Correggi rami per repo' not in page
        if mode == ('--readonly',):
            assert '<form' not in page
        for path in ('/action/repo-branches', '/action/spec-flow'):
            assert request(path, 'POST', dict(csrf='x', repo='0'))[0] == 405, (mode, path)
            assert request(path)[0] == 404
    finally:
        stop(process)
assert read('.taskflow') == taskflow and git('rev-parse', 'HEAD').strip() == head

process, origin, request = serve('--allow-freeze')
try:
    code, _, page = request()
    assert code == 200 and '<script' not in page.replace('<script src="/board.js" defer></script>', '').lower()
    repos = box(page, 'Repo fratelli')
    for name in ('android', 'ios'):
        assert '<a class="pill" href="#repo-dialog-0-{}">Configura rami</a>'.format(name) in repos, repos
    config = dialog(page, 'repo-dialog-0-android')
    assert 'role="dialog"' in config and '<a class="pill" href="#">Chiudi</a>' in config
    assert '<form method="POST" action="/action/repo-branches" class="config-form">' in config
    for field, value in (('branch_store', 'master'), ('branch_release', 'release'), ('branch_dev', 'develop'),
                         ('hotfix_merge_into', 'release, develop')):
        assert 'name="{}" value="{}"'.format(field, value) in config, (field, config)
    assert 'name="branch_store" value=""' in dialog(page, 'repo-dialog-0-ios')
    csrf = re.search(r'name="csrf" value="([^"]+)"', config)[1]
    commit = re.search(r'name="commit" value="([0-9a-f]+)"', config)[1]
    assert commit == head
    base_form = dict(csrf=csrf, repo='0', repo_name='android', commit=commit, branch_store='main',
                     branch_release='release-2', branch_dev='develop', hotfix_merge_into='release-2, develop')

    def post(path, values, source=origin, referer=None):
        return request(path, 'POST', values, source, referer)

    # 2. CSRF, Origin e Referer non locali: 403. Nomi di ramo o moduli non validi: 400. Nulla cambia.
    for path, form in (('/action/repo-branches', base_form),
                       ('/action/spec-flow', dict(csrf=csrf, repo='0', repo_name='android', commit=commit,
                                                   spec_id='SPEC-000', base_branch='develop',
                                                   merge_into='develop'))):
        assert post(path, {k: v for k, v in form.items() if k != 'csrf'})[0] == 403
        assert post(path, dict(form, csrf='errato'))[0] == 403
        assert post(path, dict(form, csrf=csrf[:-1]))[0] == 403
        assert post(path, form, 'https://example.invalid')[0] == 403
        assert post(path, form, None)[0] == 403
        assert post(path, form, referer='https://example.invalid/')[0] == 403
        assert post(path, dict(form, extra='1'))[0] == 400
        assert post(path, dict(form, repo='x'))[0] == 400
        assert post(path, dict(form, commit='HEAD'))[0] == 400
        assert post(path, dict(form, repo_name='android;id'))[0] == 400
        assert post(path, dict(form, repo_name='nessuno'))[0] == 400
        assert post(path, dict(form, repo='8'))[0] == 404
    bad_names = ('main branch', 'x;rm -rf .', '$(id)', 'a`id`', '../master', 'a..b', '-f', 'a\nb', 'rel|x',
                 'r&x', 'main"', "main'", 'feat/', '/feat', 'x.lock', 'ramo\u00e8')
    for bad in bad_names:
        for field in ('branch_store', 'branch_release', 'branch_dev', 'hotfix_merge_into'):
            assert post('/action/repo-branches', dict(base_form, **{field: bad}))[0] == 400, (field, bad)
    assert post('/action/repo-branches', dict(base_form, hotfix_merge_into='develop, develop'))[0] == 400
    assert post('/action/repo-branches', dict(base_form, hotfix_merge_into='develop,,master'))[0] == 400
    flow_form = dict(csrf=csrf, repo='0', repo_name='android', commit=commit, spec_id='SPEC-000',
                     base_branch='release-2', merge_into='develop, release-2')
    for bad in bad_names:
        assert post('/action/spec-flow', dict(flow_form, base_branch=bad))[0] == 400, bad
        assert post('/action/spec-flow', dict(flow_form, merge_into=bad))[0] == 400, bad
    assert post('/action/spec-flow', dict(flow_form, spec_id='../SPEC-000'))[0] == 400
    assert post('/action/spec-flow', dict(flow_form, spec_id='SPEC-001', repo_name='ios'))[0] == 400  # congelata
    assert post('/action/spec-flow', dict(flow_form, spec_id='SPEC-009'))[0] == 400
    assert post('/action/spec-flow', dict(flow_form, repo_name='hub'))[0] == 400  # nessun task dell'hub
    assert read('.taskflow') == taskflow and git('rev-parse', 'HEAD').strip() == head
    assert git('status', '--porcelain') == ''

    # Rollback: rami validi per la regex ma rifiutati da task.sh check (dev = release): .taskflow intatto.
    code, headers, _ = post('/action/repo-branches', dict(base_form, branch_dev='release-2'), referer=origin + '/')
    assert code == 303 and headers['Location'] == '/'
    assert read('.taskflow') == taskflow and git('rev-parse', 'HEAD').strip() == head
    assert git('status', '--porcelain') == ''
    page = request()[2]
    repos = box(page, 'Repo fratelli')
    assert '<strong>Rami non salvati.</strong> Controlli non superati (task.sh check):' in repos, repos
    assert 'devono essere rami distinti' in repos and '.taskflow ripristinati' in repos
    state = json.loads(request('/status.json')[2])[0]
    assert state['repo_branch_results']['android']['state'] == 'error'

    # 3. Salvataggio reale per android: solo le sue chiavi cambiano, task.sh check passa, commit di .taskflow.
    code, headers, _ = post('/action/repo-branches', base_form, referer=origin + '/')
    assert code == 303 and headers['Location'] == '/'
    saved = read('.taskflow')
    for line in ('BRANCH_STORE_android=main', 'BRANCH_RELEASE_android=release-2', 'BRANCH_DEV_android=develop',
                 'HOTFIX_MERGE_INTO_android=release-2,develop'):
        assert saved.splitlines().count(line) == 1, (line, saved)
    assert 'BRANCH_STORE_android=master' not in saved and 'HOTFIX_MERGE_INTO_android="release, develop"' not in saved
    others = [line for line in taskflow.splitlines() if not re.match(r'(BRANCH_(STORE|RELEASE|DEV)|HOTFIX_MERGE_INTO)_android=', line)]
    assert [line for line in saved.splitlines() if not re.match(r'(BRANCH_(STORE|RELEASE|DEV)|HOTFIX_MERGE_INTO)_android=', line)] == others
    assert git('status', '--porcelain') == ''
    assert git('log', '-1', '--format=%s') == 'config(android): rami permanenti dalla postazione [skip ci]\n'
    assert git('show', '--name-only', '--format=', 'HEAD') == '.taskflow\n'
    subprocess.run(['bash', 'tools/task.sh', 'check'], cwd=hub, check=True, capture_output=True)
    page = request()[2]
    repos = box(page, 'Repo fratelli')
    assert 'dev develop · release release-2 · store main · hotfix → release-2, develop' in repos, repos
    assert 'release develop-4.0.n' in repos
    assert 'Rami di android: Salvato e verificato con task.sh check: commit' in repos
    assert 'name="branch_store" value="main"' in dialog(page, 'repo-dialog-0-android')
    data = json.loads(request('/status.json')[2])[0]
    android = next(r for r in data['data']['repos'] if r['name'] == 'android')
    assert (android['branch_store'], android['branch_release'], android['hotfix_merge_into']) == (
        'main', 'release-2', ['release-2', 'develop'])
    # La risoluzione dei task hotfix android segue le nuove chiavi.
    tasks = {t['id']: t for t in data['data']['tasks']}
    assert (tasks['T-000-01']['base_branch'], tasks['T-000-01']['merge_into']) == ('release-2', ['release-2', 'develop'])
    # Campo vuoto: la chiave per-repo sparisce da .taskflow.
    commit = data['data']['source']['commit']
    code, _, _ = post('/action/repo-branches', dict(base_form, commit=commit, branch_store=''))
    assert code == 303 and 'BRANCH_STORE_android' not in read('.taskflow')
    subprocess.run(['bash', 'tools/task.sh', 'check'], cwd=hub, check=True, capture_output=True)
    # Commit di uno snapshot superato: errore leggibile, nulla cambia.
    before = read('.taskflow')
    assert post('/action/repo-branches', dict(base_form, commit=commit))[0] == 303
    assert read('.taskflow') == before
    assert 'Lo stato Git è cambiato' in box(request()[2], 'Repo fratelli')

    # 4. Dialog pre-freeze di SPEC-000: form per repo, poi aggiornamento dei soli task android.
    page = request()[2]
    freeze = dialog(page, 'spec-dialog-0-SPEC-000')
    assert '<h3>Correggi rami per repo</h3>' in freeze
    assert freeze.count('<form method="POST" action="/action/spec-flow" class="config-form flow-form">') == 2
    assert ('<input type="hidden" name="repo_name" value="android"><span class="pill mono">repo android</span>'
            '<label>base_branch<input type="text" name="base_branch" value="release-2" maxlength="200"></label>'
            '<label>merge_into<input type="text" name="merge_into" value="release-2,develop" maxlength="600">'
            '</label><button type="submit">Salva rami android</button></form>') in freeze, freeze
    commit = re.search(r'name="commit" value="([0-9a-f]+)"', freeze)[1]
    ios_task = read('tasks/SPEC-000/T-000-03-*.md')
    flow_form = dict(flow_form, commit=commit, base_branch='develop', merge_into='develop, release-2')
    # Rollback: nome accettato dal form ma rifiutato da git check-ref-format (componente che inizia con '.').
    code, headers, _ = post('/action/spec-flow', dict(flow_form, base_branch='feature/.nascosto'))
    assert code == 303 and headers['Location'] == '/#spec-dialog-0-SPEC-000'
    assert git('rev-parse', 'HEAD').strip() == commit and git('status', '--porcelain') == ''
    assert 'base_branch: feature/.nascosto' not in read('tasks/SPEC-000/T-000-01-*.md')
    freeze = dialog(request()[2], 'spec-dialog-0-SPEC-000')
    assert '<strong>Rami non salvati.</strong> Repo android: Controlli non superati (task.sh check):' in freeze
    code, headers, _ = post('/action/spec-flow', flow_form, referer=origin + '/')
    assert code == 303 and headers['Location'] == '/#spec-dialog-0-SPEC-000'
    for task in ('T-000-01', 'T-000-02'):
        text = read('tasks/SPEC-000/{}-*.md'.format(task))
        assert '\nbase_branch: develop\n' in text and '\nmerge_into: develop,release-2\n' in text, text
    assert read('tasks/SPEC-000/T-000-03-*.md') == ios_task
    assert git('status', '--porcelain') == ''
    assert git('log', '-1', '--format=%s') == 'spec(SPEC-000): flussi rami android dalla postazione [skip ci]\n'
    assert sorted(git('show', '--name-only', '--format=', 'HEAD').split()) == sorted(
        p[len(hub) + 1:] for p in glob.glob(hub + '/tasks/SPEC-000/T-000-0[12]-*.md'))
    subprocess.run(['bash', 'tools/task.sh', 'check'], cwd=hub, check=True, capture_output=True)
    page = request()[2]
    freeze = dialog(page, 'spec-dialog-0-SPEC-000')
    assert ('<li><span class="pill mono">repo android</span> <span class="mono">develop → develop, release-2</span>'
            ' · task T-000-01, T-000-02</li>') in freeze, freeze
    assert ('<li><span class="pill mono">repo ios</span> <span class="mono">develop-4.0.n → develop-4.0.n, develop</span>'
            ' · task T-000-03</li>') in freeze, freeze
    assert 'Rami di android: Salvato e verificato con task.sh check' in freeze
    # merge_into none sui task ios.
    commit = re.search(r'name="commit" value="([0-9a-f]+)"', freeze)[1]
    assert post('/action/spec-flow', dict(flow_form, commit=commit, repo_name='ios', base_branch='',
                                          merge_into='none'))[0] == 303
    text = read('tasks/SPEC-000/T-000-03-*.md')
    assert '\nmerge_into: none\n' in text and 'base_branch' not in text, text
    subprocess.run(['bash', 'tools/task.sh', 'check'], cwd=hub, check=True, capture_output=True)

    # Il freeze asincrono parte dallo snapshot con i rami aggiornati.
    page = request()[2]
    freeze = dialog(page, 'spec-dialog-0-SPEC-000')
    assert '<button type="submit">Congela SPEC-000</button>' in freeze
    commit = re.search(r'<form method="POST" action="/action/freeze">.*?name="commit" value="([0-9a-f]+)"',
                       freeze, re.S)[1]
    assert commit == git('rev-parse', 'HEAD').strip()
    assert post('/action/freeze', dict(csrf=csrf, repo='0', spec_id='SPEC-000', commit=commit))[0] == 303
    for _ in range(600):
        action = json.loads(request('/status.json')[2])[0]['freeze_actions'].get('SPEC-000', {})
        if action.get('state') in ('done', 'error'):
            break
        subprocess.run(['sleep', '0.2'])
    assert action.get('state') == 'done', action
    assert 'status: frozen' in read('specs/SPEC-000-*.md')
    page = request()[2]
    assert 'spec-dialog-0-SPEC-000' not in page and '<script' not in page.replace('<script src="/board.js" defer></script>', '').lower()
    assert git('status', '--porcelain') == ''
finally:
    stop(process)
print('OK: board-view v0.6 configura rami per repo e flussi pre-freeze, CSRF-safe, con rollback e senza script')
PY
