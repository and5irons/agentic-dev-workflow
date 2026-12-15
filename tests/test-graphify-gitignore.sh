#!/usr/bin/env bash
# SPEC-038 RF-2 / T-038-04: verifica gestione idempotente di graphify-out/ in .gitignore
# durante install.sh --upgrade/--update e POST /action/graphify in board-view.py.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TMP="$(mktemp -d)"
cleanup() {
  chmod -R u+w "$TMP" 2>/dev/null || true
  rm -rf "$TMP"
}
trap cleanup EXIT

cmp -s "$ROOT/tools/board-view.py" "$ROOT/scaffold/common/tools/board-view.py"
bash -n "$ROOT/install.sh"
PYTHONPYCACHEPREFIX="$TMP/pycache" python3 -m py_compile "$ROOT/tools/board-view.py"
if grep -qiE '<script[^>]*>[^<]' "$ROOT/tools/board-view.py"; then
  echo 'board-view.py contiene script inline' >&2
  exit 1
fi

mk_repo() {
  local dir="$1"
  git init -q "$dir"
  git -C "$dir" symbolic-ref HEAD refs/heads/develop
  git -C "$dir" config user.name Test
  git -C "$dir" config user.email test@example.invalid
  git -C "$dir" config commit.gpgsign false
  git -C "$dir" commit -qm init --allow-empty
}

# --- 1. install.sh --upgrade aggiunge graphify-out/ in modo idempotente (anche senza newline finale)
repo_up="$TMP/upgrade-repo"
mk_repo "$repo_up"
bash "$ROOT/install.sh" --local --agentic --ci none "$repo_up" >/dev/null
# Simula un repo preesistente con .gitignore privo di graphify-out/ e senza newline finale.
printf '*.log' > "$repo_up/.gitignore"
! git -C "$repo_up" check-ignore -q graphify-out/

out1="$(bash "$ROOT/install.sh" --upgrade "$repo_up" 2>&1)"
grep -Fq 'graphify-out/' <<<"$out1"
git -C "$repo_up" check-ignore -q graphify-out/
test "$(grep -cxF 'graphify-out/' "$repo_up/.gitignore")" = 1
test "$(grep -cxF '*.log' "$repo_up/.gitignore")" = 1

# Seconda esecuzione con --upgrade e --update: nessuna duplicazione.
bash "$ROOT/install.sh" --upgrade "$repo_up" >/dev/null 2>&1
bash "$ROOT/install.sh" --update "$repo_up" >/dev/null 2>&1
test "$(grep -cxF 'graphify-out/' "$repo_up/.gitignore")" = 1

# Verifica che graphify-out/ creato dopo l'upgrade non risulti untracked.
mkdir -p "$repo_up/graphify-out"
printf '{"nodes":[],"links":[]}\n' > "$repo_up/graphify-out/graph.json"
git -C "$repo_up" check-ignore -q graphify-out
! git -C "$repo_up" status --porcelain | grep -Fq 'graphify-out'

# --- 2. Se già ignorato via .git/info/exclude, install.sh --upgrade non crea .gitignore
repo_excl="$TMP/exclude-repo"
mk_repo "$repo_excl"
bash "$ROOT/install.sh" --local --agentic --ci none "$repo_excl" >/dev/null
rm -f "$repo_excl/.gitignore"
printf 'graphify-out/\n' >> "$repo_excl/.git/info/exclude"
git -C "$repo_excl" check-ignore -q graphify-out/
bash "$ROOT/install.sh" --upgrade "$repo_excl" >/dev/null 2>&1
test ! -e "$repo_excl/.gitignore"

# --- 3. .gitignore non scrivibile con install.sh --upgrade: avviso chiaro, non bloccante
if [ "$(id -u)" != 0 ]; then
  repo_ro="$TMP/ro-upgrade-repo"
  mk_repo "$repo_ro"
  bash "$ROOT/install.sh" --local --agentic --ci none "$repo_ro" >/dev/null
  printf '*.tmp\n' > "$repo_ro/.gitignore"
  chmod 444 "$repo_ro/.gitignore"
  out_ro="$(bash "$ROOT/install.sh" --upgrade "$repo_ro" 2>&1)"
  grep -Fq 'graphify-out/' <<<"$out_ro"
  grep -Fq '.gitignore' <<<"$out_ro"
  chmod 644 "$repo_ro/.gitignore"
fi

# --- 4. board-view.py POST /action/graphify: aggiunge graphify-out/ e mantiene git status pulito da graphify-out/
export TASKFLOW_ME=test/worker@local GIT_TERMINAL_PROMPT=0
repo_board="$TMP/board-repo"
mk_repo "$repo_board"
(
  cd "$repo_board"
  bash "$ROOT/install.sh" --local --agentic --ci none . >/dev/null
  # Rimuove .gitignore per simulare un progetto in cui graphify-out/ non è ancora ignorato.
  rm -f .gitignore
  bash tools/task.sh new-spec 'Spec gitignore' >/dev/null
  bash tools/task.sh new-task SPEC-000 'Task gitignore' >/dev/null
  git add -- .
  git commit -qm fixture
)
! git -C "$repo_board" check-ignore -q graphify-out/

repo_board_ro="$TMP/board-ro-repo"
mk_repo "$repo_board_ro"
(
  cd "$repo_board_ro"
  bash "$ROOT/install.sh" --local --agentic --ci none . >/dev/null
  printf '*.tmp\n' > .gitignore
  bash tools/task.sh new-spec 'Spec ro' >/dev/null
  bash tools/task.sh new-task SPEC-000 'Task ro' >/dev/null
  git add -- .
  git commit -qm fixture
)

mkdir -p "$TMP/bin"
cat > "$TMP/bin/graphify" <<'MOCK'
#!/usr/bin/env bash
mkdir -p graphify-out
printf '{"nodes":[{"id":1},{"id":2}],"links":[{}]}\n' > graphify-out/graph.json
MOCK
chmod +x "$TMP/bin/graphify"

CLEAN_PATH="$(python3 - <<'PY'
import os
print(os.pathsep.join(d for d in os.environ['PATH'].split(os.pathsep) if not os.access(os.path.join(d, 'graphify'), os.X_OK)))
PY
)"

PYTHONDONTWRITEBYTECODE=1 python3 - "$ROOT" "$repo_board" "$repo_board_ro" "$TMP" "$CLEAN_PATH" <<'PY'
import http.client
import json
import os
import re
import subprocess
import sys
import time
from urllib.parse import urlencode, urlsplit

root, repo_board, repo_board_ro, tmp, clean_path = sys.argv[1:6]
mock_path = tmp + '/bin' + os.pathsep + clean_path


def serve(repo):
    env = dict(os.environ, PATH=mock_path)
    process = subprocess.Popen(
        [sys.executable, root + '/tools/board-view.py', '--port', '0', '--every', '1', '--no-auto-graphify', '--allow-freeze', repo],
        stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True, env=env
    )
    url = urlsplit(process.stdout.readline().strip())
    assert url.scheme == 'http' and url.hostname == '127.0.0.1', url
    origin = 'http://' + url.netloc

    def request(target='/', method='GET', form=None):
        connection = http.client.HTTPConnection(url.hostname, url.port, timeout=60)
        headers = {'Content-Type': 'application/x-www-form-urlencoded', 'Origin': origin}
        try:
            connection.request(method, target, urlencode(form) if form is not None else None, headers)
            response = connection.getresponse()
            return response.status, dict(response.getheaders()), response.read().decode()
        finally:
            connection.close()

    return process, request


def stop(process):
    process.terminate()
    _, errors = process.communicate(timeout=10)
    assert 'Traceback' not in errors, errors


def card(page):
    match = re.search(r'<h2>Knowledge Graph \(Graphify\)</h2>(.*?)</section>', page, re.S)
    assert match, 'card Knowledge Graph assente'
    return match.group(1)


def wait_status(request, check, timeout=60):
    deadline = time.monotonic() + timeout
    while time.monotonic() < deadline:
        data = json.loads(request('/status.json')[2])[0]
        if check(data):
            return data
        time.sleep(0.2)
    raise AssertionError('stato atteso non raggiunto')


# Caso A: POST /action/graphify aggiunge graphify-out/ a .gitignore e non lo lascia untracked
process, request = serve(repo_board)
try:
    page = request()[2]
    body = card(page)
    csrf = re.search(r'name="csrf" value="([^"]+)"', body)[1]

    code, headers, _ = request('/action/graphify', 'POST', {'csrf': csrf, 'repo': '0', 'mode': 'create'})
    assert code == 303 and headers['Location'] == '/', (code, headers)
    status = wait_status(request, lambda d: d.get('graphify_action', {}).get('state') == 'done')
    assert not status['graphify_action'].get('warning'), status['graphify_action']
    assert os.path.isfile(os.path.join(repo_board, 'graphify-out', 'graph.json'))

    # graphify-out è ignorato da git e non compare in git status --porcelain
    check = subprocess.run(['git', '-C', repo_board, 'check-ignore', '-q', 'graphify-out'])
    assert check.returncode == 0, 'graphify-out non ignorato da git'
    porcelain = subprocess.run(
        ['git', '-C', repo_board, 'status', '--porcelain'],
        capture_output=True, text=True, check=True
    ).stdout
    assert 'graphify-out' not in porcelain, porcelain

    gitignore_path = os.path.join(repo_board, '.gitignore')
    with open(gitignore_path, encoding='utf-8') as f:
        lines = [line.strip() for line in f.read().splitlines()]
    assert lines.count('graphify-out/') == 1, lines

    # Committa .gitignore e rilancia update: git status --porcelain deve restare completamente vuoto
    subprocess.run(['git', '-C', repo_board, 'add', '.gitignore'], check=True)
    subprocess.run(['git', '-C', repo_board, 'commit', '-qm', 'ignore graphify-out'], check=True)

    page = request()[2]
    body = card(page)
    csrf = re.search(r'name="csrf" value="([^"]+)"', body)[1]
    code, _, _ = request('/action/graphify', 'POST', {'csrf': csrf, 'repo': '0', 'mode': 'update'})
    assert code == 303
    wait_status(request, lambda d: d.get('graphify_action', {}).get('state') == 'done')

    with open(gitignore_path, encoding='utf-8') as f:
        lines = [line.strip() for line in f.read().splitlines()]
    assert lines.count('graphify-out/') == 1, lines
    porcelain = subprocess.run(
        ['git', '-C', repo_board, 'status', '--porcelain'],
        capture_output=True, text=True, check=True
    ).stdout
    assert porcelain == '', porcelain
finally:
    stop(process)

# Caso B: .gitignore non scrivibile -> POST /action/graphify completa e registra/mostra un avviso chiaro
if hasattr(os, 'geteuid') and os.geteuid() != 0:
    ro_gitignore = os.path.join(repo_board_ro, '.gitignore')
    os.chmod(ro_gitignore, 0o444)
    process, request = serve(repo_board_ro)
    try:
        page = request()[2]
        body = card(page)
        csrf = re.search(r'name="csrf" value="([^"]+)"', body)[1]
        code, _, _ = request('/action/graphify', 'POST', {'csrf': csrf, 'repo': '0', 'mode': 'create'})
        assert code == 303
        status = wait_status(request, lambda d: d.get('graphify_action', {}).get('state') == 'done')
        warning = status['graphify_action'].get('warning', '')
        assert '.gitignore' in warning and 'graphify-out/' in warning, status['graphify_action']
        body = card(request()[2])
        assert 'Avviso .gitignore' in body and 'graphify-out/' in body, body
    finally:
        stop(process)
        os.chmod(ro_gitignore, 0o644)

print('OK: test-graphify-gitignore completato')
PY
