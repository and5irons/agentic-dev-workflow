#!/usr/bin/env bash
# SPEC-035 / T-035-04: board-view.py su un hub con due repo fratelli e flussi branch distinti.
# Verifica rami base/merge per repo e task, dettaglio pre-freeze, backport_pending in Decisioni tue,
# rifiuto dei POST senza --allow-freeze, CSRF/Origin/Referer e POST /action/backport reale.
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

# Repo fratelli con rami permanenti distinti: android release/develop, ios develop-4.0.n/develop.
android="$TMP/android"; ios="$TMP/ios"; hub="$TMP/hub"
mkrepo "$android"
git -C "$android" switch -qc release
printf 'android-release\n' > "$android/base-android.txt"
git -C "$android" add -- base-android.txt
git -C "$android" commit -qm 'android release base'
git -C "$android" switch -q develop
mkrepo "$ios"
git -C "$ios" switch -qc develop-4.0.n
printf 'ios-release-4.0.n\n' > "$ios/base-ios.txt"
git -C "$ios" add -- base-ios.txt
git -C "$ios" commit -qm 'ios 4.0.n base'
git -C "$ios" switch -q develop

mkrepo "$hub"
cd "$hub"
bash "$ROOT/install.sh" --local --agentic --ci none --spec-engine legacy . >/dev/null
cat >> .taskflow <<'CFG'

REPOS="android=../android ios=../ios"
BASE_BRANCH_android=develop
BRANCH_DEV_android=develop
BRANCH_RELEASE_android=release
BRANCH_STORE_android=master
HOTFIX_MERGE_INTO_android="release, develop"
BASE_BRANCH_ios=develop
BRANCH_DEV_ios=develop
BRANCH_RELEASE_ios=develop-4.0.n
BRANCH_STORE_ios=master
HOTFIX_MERGE_INTO_ios="develop-4.0.n, develop"
CFG
git add -- .
git commit -qm 'hub multi-repo'

add_fm_line() {
  awk -v line="$2" '/^---$/{if (++n==2) print line} {print}' "$1" > "$TMP/fm.md"
  mv "$TMP/fm.md" "$1"
}

# SPEC-000 hotfix su android e ios (consegnata, con backport pendenti); SPEC-001 hotfix in bozza con override.
bash tools/task.sh new-spec 'Hotfix condiviso' --type hotfix >/dev/null
bash tools/task.sh new-task SPEC-000 'Fix Android' >/dev/null
bash tools/task.sh new-task SPEC-000 'Fix iOS' >/dev/null
add_fm_line tasks/SPEC-000/T-000-01-*.md 'repo: android'
add_fm_line tasks/SPEC-000/T-000-02-*.md 'repo: ios'
bash tools/task.sh new-spec 'Hotfix in bozza' --type hotfix >/dev/null
bash tools/task.sh new-task SPEC-001 'Bozza Android' >/dev/null
bash tools/task.sh new-task SPEC-001 'Bozza iOS <b>' >/dev/null
add_fm_line tasks/SPEC-001/T-001-01-*.md 'repo: android'
add_fm_line tasks/SPEC-001/T-001-02-*.md 'repo: ios'
add_fm_line tasks/SPEC-001/T-001-02-*.md 'base_branch: develop'
add_fm_line tasks/SPEC-001/T-001-02-*.md 'merge_into: develop'
git add -- specs tasks
git commit -qm 'spec e task multi-repo'
bash tools/task.sh check >/dev/null
bash tools/task.sh freeze SPEC-000 >/dev/null

deliver_and_finish() {
  local id="$1" wt="$2" file="$3" sha
  bash tools/task.sh claim "$id" >/dev/null
  bash tools/task.sh worktree "$id" "$wt" >/dev/null
  printf 'fix %s\n' "$id" > "$wt/$file"
  git -C "$wt" add -- "$file"
  git -C "$wt" commit -qm "$id: modifica"
  sha="$(git -C "$wt" rev-parse HEAD)"
  (cd "$wt" && bash "$hub/tools/task.sh" submit "$id" >/dev/null)
  bash tools/task.sh deliver "$id" "$sha" "$TASKFLOW_ME" 'Prova multi-repo' >/dev/null
  python3 - "$id" "$sha" > "$TMP/review.json" <<'PY'
import json, sys
json.dump(dict(task=sys.argv[1], round=1, sha=sys.argv[2], reviewer='test/reviewer@local', verdict='approve',
               criteria=[dict(id='AC-' + str(n), outcome='passato', evidence='Prova') for n in (1, 2)]), sys.stdout)
PY
  TASKFLOW_ME=test/reviewer@local bash tools/task.sh review "$id" --report "$TMP/review.json" >/dev/null
  bash tools/task.sh finish "$id" --verify test -f "$file" >/dev/null
}
deliver_and_finish T-000-01 "$TMP/wt-android" android-fix.txt
deliver_and_finish T-000-02 "$TMP/wt-ios" ios-fix.txt
grep -Fxq 'backport_pending: develop' tasks/SPEC-000/T-000-01-*.md
grep -Fxq 'backport_pending: develop' tasks/SPEC-000/T-000-02-*.md
[[ -z "$(git status --porcelain)" ]]

mkdir -p "$TMP/staging"
TMPDIR="$TMP/staging" PYTHONDONTWRITEBYTECODE=1 python3 - "$ROOT" "$hub" "$android" "$ios" <<'PY'
import http.client
import json
import re
import subprocess
import sys
import time
from urllib.parse import urlencode, urlsplit

root, hub, android, ios = sys.argv[1:5]


def git(repo, *args, check=True):
    return subprocess.run(['git', '-C', repo, *args], capture_output=True, text=True, check=check)


def box(page, title):
    match = re.search(r'<h2>{}</h2>(.*?)</section>'.format(title), page, re.S)
    assert match, title
    return match.group(1)


def spec_row(page, spec):
    spec_box = box(page, 'Spec')
    return spec_box[spec_box.index(spec):].split('<div class="bar"')[0]


def serve(*mode):
    process = subprocess.Popen([sys.executable, root + '/tools/board-view.py', '--port', '0', *mode, hub],
                               stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
    url = urlsplit(process.stdout.readline().strip())
    assert url.scheme == 'http' and url.hostname == '127.0.0.1', url
    return process, url


def client(url):
    origin = 'http://' + url.netloc

    def request(path='/', method='GET', form=None, source=origin, referer=None):
        connection = http.client.HTTPConnection(url.hostname, url.port, timeout=60)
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

    return origin, request


def status(request):
    return json.loads(request('/status.json')[2])[0]


# Rendering e dati in sola lettura (default e --readonly): rami per repo e task, backport pendenti, nessun POST.
for mode in ((), ('--readonly',)):
    process, url = serve(*mode)
    try:
        origin, request = client(url)
        code, headers, page = request()
        assert code == 200 and '<script' not in page.replace('<script src="/board.js" defer></script>', '').lower()
        assert "default-src 'none'" in headers['Content-Security-Policy']
        decisions = box(page, 'Decisioni tue')
        assert 'Backport e conferme su Hub' in decisions
        for task, repo, flow in (('T-000-01', 'android', 'release → release, develop'),
                                 ('T-000-02', 'ios', 'develop-4.0.n → develop-4.0.n, develop')):
            row = decisions[decisions.index('· task ' + task):].split('class="row')[0]
            assert 'Riallineare SPEC-000 su develop (task.sh backport SPEC-000) · task ' + task in decisions
            assert '<span class="pill mono">repo {}</span>'.format(repo) in row, row
            assert '<span class="pill mono" title="Rami base → merge">{}</span>'.format(flow) in row, row
            assert '<span class="pill backport mono">backport mancante develop</span>' in row, row
        assert '/action/backport' not in page and 'Esegui backport' not in page
        # Macro-spec raggruppata per repo: rami risolti, task con owner e backport mancanti.
        row = spec_row(page, 'SPEC-000')
        assert ('<span class="pill mono">repo android</span> <span class="mono" title="Rami base → merge">'
                'release → release, develop</span> <span class="muted mono">· T-000-01 test/worker@local</span> '
                '<span class="pill backport mono">backport mancante develop</span>') in row, row
        assert ('<span class="pill mono">repo ios</span> <span class="mono" title="Rami base → merge">'
                'develop-4.0.n → develop-4.0.n, develop</span>') in row, row
        # Righe dei task: repo, owner, rami e backport mancante.
        done = page[page.index('Fatti '):]
        line = done[done.index('T-000-01'):].split('<div class="row">')[0]
        for text in ('repo android', 'test/worker@local', 'release → release, develop', 'backport mancante develop'):
            assert text in line, (text, line)
        repos = box(page, 'Repo fratelli')
        assert 'dev develop · release release · store master · hotfix → release, develop' in repos, repos
        assert 'dev develop · release develop-4.0.n · store master · hotfix → develop-4.0.n, develop' in repos, repos
        # Dettaglio pre-freeze (dialog :target di Leggi spec): rami risolti per repo, override per-task, escape.
        assert '<a class="pill" href="#spec-dialog-0-SPEC-001">Leggi spec</a>' in page
        dialog = page[page.index('<div class="spec-dialog" id="spec-dialog-0-SPEC-001"'):]
        assert '<h3>Rami per repo</h3>' in dialog
        assert ('<li><span class="pill mono">repo android</span> <span class="mono">release → release, develop</span>'
                ' · task T-001-01</li>') in dialog, dialog
        assert ('<li><span class="pill mono">repo ios</span> <span class="mono">develop → develop</span>'
                ' · task T-001-02</li>') in dialog, dialog
        assert 'Bozza iOS &lt;b&gt; · livello: forte · stima: non indicata · dipendenze: nessuna · repo ios' in dialog
        assert 'Bozza Android · livello: forte · stima: non indicata · dipendenze: nessuna · repo android · rami release → release, develop' in dialog
        # /status.json espone i campi risolti.
        data = status(request)
        assert data['backport_actions'] == {} and data['freeze_actions'] == {}
        tasks = {t['id']: t for t in data['data']['tasks']}
        assert (tasks['T-000-01']['repo'], tasks['T-000-01']['owner'], tasks['T-000-01']['base_branch'],
                tasks['T-000-01']['merge_into'], tasks['T-000-01']['backport_pending']) == (
                    'android', 'test/worker@local', 'release', ['release', 'develop'], ['develop']), tasks['T-000-01']
        assert (tasks['T-000-02']['base_branch'], tasks['T-000-02']['merge_into']) == (
            'develop-4.0.n', ['develop-4.0.n', 'develop'])
        assert (tasks['T-001-02']['base_branch'], tasks['T-001-02']['merge_into']) == ('develop', ['develop'])
        repo_data = {r['name']: r for r in data['data']['repos']}
        assert (repo_data['ios']['branch_release'], repo_data['ios']['hotfix_merge_into']) == (
            'develop-4.0.n', ['develop-4.0.n', 'develop']), repo_data['ios']
        spec = next(s for s in data['data']['specs'] if s['id'] == 'SPEC-000')
        assert [(g['repo'], g['tasks'], g['backport_pending']) for g in spec['repo_branches']] == [
            ('android', ['T-000-01'], ['develop']), ('ios', ['T-000-02'], ['develop'])], spec['repo_branches']
        # Sola lettura: nessun POST di backport accettato.
        form = dict(csrf='x', repo='0', task_id='T-000-01')
        assert request('/action/backport', 'POST', form)[0] == 405
        assert request('/action/backport')[0] == 404
        assert git(android, 'cat-file', '-e', 'develop:android-fix.txt', check=False).returncode != 0
    finally:
        process.terminate()
        process.wait(timeout=10)

# --allow-freeze: pulsante con token CSRF, controlli di origine e validazione stretta, poi backport reale.
process, url = serve('--allow-freeze')
try:
    origin, request = client(url)

    def wait_action(task, state, timeout=120):
        deadline, action = time.monotonic() + timeout, {}
        while time.monotonic() < deadline:
            action = status(request).get('backport_actions', {}).get(task, {})
            if action.get('state') == state:
                return action
            time.sleep(0.2)
        raise AssertionError('backport di {} non arrivato a {}: {!r}'.format(task, state, action))

    page = request()[2]
    assert '<script' not in page.replace('<script src="/board.js" defer></script>', '').lower()
    decisions = box(page, 'Decisioni tue')
    assert decisions.count('<form method="POST" action="/action/backport">') == 2
    assert '<input type="hidden" name="task_id" value="T-000-01"><button type="submit">Esegui backport T-000-01</button>' in decisions
    csrf = re.search(r'name="csrf" value="([^"]+)"', decisions)[1]
    form = dict(csrf=csrf, repo='0', task_id='T-000-01')
    develop = git(android, 'rev-parse', 'develop').stdout

    def post(values, source=origin, referer=None):
        return request('/action/backport', 'POST', values, source, referer)

    assert post({k: v for k, v in form.items() if k != 'csrf'})[0] == 403
    assert post(dict(form, csrf='errato'))[0] == 403
    assert post(dict(form, csrf=csrf[:-1]))[0] == 403
    assert post(form, 'https://example.invalid')[0] == 403
    assert post(form, None)[0] == 403
    assert post(form, referer='https://example.invalid/')[0] == 403
    for bad in ('T-000-01;id', '../T-000-01', 'T-000-01 --into master', 'SPEC-000', 'T-000-01\n', 't-000-01', ''):
        assert post(dict(form, task_id=bad))[0] == 400, bad
    assert post(dict(form, repo='x'))[0] == 400
    assert post(dict(form, extra='1'))[0] == 400
    assert post(dict(form, repo='8'))[0] == 404
    assert status(request)['backport_actions'] == {}
    assert git(android, 'rev-parse', 'develop').stdout == develop

    # Backport reale di T-000-01: 303 immediato, task.sh backport --all, cache invalidata e stato aggiornato.
    started = time.monotonic()
    code, headers, _ = post(form, referer=origin + '/')
    assert code == 303 and headers['Location'] == '/' and time.monotonic() - started < 5
    wait_action('T-000-01', 'done')
    assert git(android, 'show', 'develop:android-fix.txt').stdout == 'fix T-000-01\n'
    data = status(request)['data']
    tasks = {t['id']: t for t in data['tasks']}
    assert tasks['T-000-01']['backport_pending'] == [] and tasks['T-000-02']['backport_pending'] == ['develop']
    assert [d['task'] for d in data['decisions'] if d['kind'] == 'backport'] == ['T-000-02']
    assert next(s for s in data['specs'] if s['id'] == 'SPEC-000')['status'] == 'frozen'
    page = request()[2]
    assert 'Esegui backport T-000-01' not in page and 'Esegui backport T-000-02' in page
    # Un invio su uno stato superato fallisce in background senza toccare nulla.
    assert post(form)[0] == 303
    assert 'non è più pendente' in wait_action('T-000-01', 'error')['message']

    # Conflitto su ios develop: errore leggibile nella riga del backport, task e rami invariati.
    clean = git(ios, 'rev-parse', 'develop').stdout.strip()
    git(ios, 'switch', '-q', 'develop')
    with open(ios + '/ios-fix.txt', 'w') as conflict:
        conflict.write('versione in conflitto\n')
    git(ios, 'add', '--', 'ios-fix.txt')
    git(ios, 'commit', '-qm', 'conflitto su develop')
    form_ios = dict(form, task_id='T-000-02')
    assert post(form_ios)[0] == 303
    assert 'conflitto di backport su develop' in wait_action('T-000-02', 'error')['message']
    page = request()[2]
    decisions = box(page, 'Decisioni tue')
    assert '<strong>Backport non completato.</strong> Backport non riuscito:' in decisions
    assert 'Esegui backport T-000-02' in decisions
    git(ios, 'reset', '-q', '--hard', clean)

    # Ultimo backport: la macro-spec si chiude sull'hub e Decisioni tue non ha più backport.
    assert post(form_ios, referer=origin + '/')[0] == 303
    wait_action('T-000-02', 'done')
    assert git(ios, 'show', 'develop:ios-fix.txt').stdout == 'fix T-000-02\n'
    data = status(request)['data']
    assert not any(d['kind'] == 'backport' for d in data['decisions'])
    assert next(s for s in data['specs'] if s['id'] == 'SPEC-000')['status'] == 'done'
    page = request()[2]
    assert 'Backport e conferme su Hub' not in page and '<script' not in page.replace('<script src="/board.js" defer></script>', '').lower()
    assert git(hub, 'status', '--porcelain').stdout == ''
finally:
    process.terminate()
    _, errors = process.communicate(timeout=10)
    assert 'Traceback' not in errors, errors
print('OK: board-view multi-repo con rami per repo, backport_pending in Decisioni tue e POST /action/backport CSRF-safe')
PY
