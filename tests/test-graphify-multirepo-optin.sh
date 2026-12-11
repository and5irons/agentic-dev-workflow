#!/usr/bin/env bash
# SPEC-040 RF-1 / RF-3 (T-040-01): verifica opt-in grafi AST sottorepo in init-wizard.sh e install.sh --upgrade,
# flag --with-subrepo-graphs, gestione .gitignore/.graphifyignore e skip sicuro di URL remoti non clonati.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

WIZARD="$ROOT/tools/init-wizard.sh"
SCAFFOLD_WIZARD="$ROOT/scaffold/common/tools/init-wizard.sh"
TEMPLATE_IGNORE="$ROOT/scaffold/common/.graphifyignore"

fail() {
  echo "ERRORE: $*" >&2
  exit 1
}

# --- 1. Verifiche strutturali (AC-3, AC-4)
[[ -f "$TEMPLATE_IGNORE" ]] || fail "Manca $TEMPLATE_IGNORE"
for pattern in 'graphify-out/' 'build/' '\.gradle/' 'node_modules/' 'dist/' '\.worktrees/' 'DerivedData/' '\.build/' '\*\.min\.js' '\*\.lock'; do
  grep -Eq -- "^${pattern}$" "$TEMPLATE_IGNORE" || fail "Pattern mancante in .graphifyignore: $pattern"
done
cmp -s "$WIZARD" "$SCAFFOLD_WIZARD" || fail "tools/init-wizard.sh e scaffold/common/tools/init-wizard.sh differiscono"
bash -n "$ROOT/install.sh" "$WIZARD"

# --- 2. PATH isolato con binario mock graphify
BIN="$TMP/bin"
NOGRAPH="$TMP/nograph"
mkdir -p "$BIN" "$NOGRAPH"
for tool in bash git python3 sed grep awk cat cp mkdir touch chmod rm mv dirname basename head tail tr cut sort uniq env uname date id hostname mktemp cmp ln ls find xargs readlink wc paste tee sleep expr test printf true false rmdir stat od tput perl flock timeout python; do
  found="$(command -v "$tool" 2>/dev/null || true)"
  case "$found" in /*) ln -sf "$found" "$NOGRAPH/$tool" ;; esac
done
cat > "$BIN/graphify" <<'MOCK'
#!/usr/bin/env bash
printf '%s %s\n' "$(pwd -P)" "${*:-}" >> "${GRAPHIFY_LOG:?}"
mkdir -p graphify-out
printf '{"nodes":[{"id":"n1"}],"links":[]}\n' > graphify-out/graph.json
MOCK
chmod +x "$BIN/graphify"

export GRAPHIFY_LOG="$TMP/graphify.log"
BASE_PATH="$NOGRAPH"
WITH_MOCK="$BIN:$NOGRAPH"
! PATH="$BASE_PATH" command -v graphify >/dev/null 2>&1

mk_repo() {
  local dir="$1"
  git init -q "$dir"
  git -C "$dir" symbolic-ref HEAD refs/heads/develop
  git -C "$dir" config user.name Test
  git -C "$dir" config user.email test@example.invalid
  git -C "$dir" config commit.gpgsign false
  git -C "$dir" commit -qm init --allow-empty
}

reset_log() {
  rm -f "$GRAPHIFY_LOG"
  : > "$GRAPHIFY_LOG"
}

# --- 3. install.sh --upgrade (modalità non interattiva)
# Struttura: hub + 1 repo fratello locale (app) + 1 URL remoto fittizio (backend)
U_BASE="$TMP/upgrade-case"
mkdir -p "$U_BASE"
U_HUB="$U_BASE/hub"
U_APP="$U_BASE/app"
mk_repo "$U_HUB"
mk_repo "$U_APP"
printf '*.log' > "$U_APP/.gitignore" # senza newline finale per verificare aggiunta pulita

# Installa l'hub e configura REPOS in .taskflow
PATH="$BASE_PATH" bash "$ROOT/install.sh" --local --agentic --ci none "$U_HUB" >/dev/null
printf "\nREPOS='app=../app backend=https://example.invalid/backend.git'\n" >> "$U_HUB/.taskflow"

# 3a. Non interattivo senza --with-subrepo-graphs (anche con --with-graphify per l'hub):
#     genera SOLO il grafo dell'hub e MAI quelli dei sottorepo.
reset_log
PATH="$WITH_MOCK" bash "$ROOT/install.sh" --upgrade --with-graphify "$U_HUB" < /dev/null > "$TMP/out" 2>&1
[[ -f "$U_HUB/graphify-out/graph.json" ]] || fail "Grafo hub non creato con --with-graphify"
[[ ! -e "$U_APP/graphify-out" ]] || fail "Grafo sottorepo creato senza --with-subrepo-graphs!"
[[ ! -e "$U_APP/.graphifyignore" ]] || fail ".graphifyignore creato nel sottorepo senza opt-in"
grep -Fq -- '--with-subrepo-graphs' "$TMP/out" || fail "Output non segnala opt-in --with-subrepo-graphs"
U_APP_REAL="$(cd "$U_APP" && pwd -P)"
! grep -Fq "$U_APP_REAL" "$GRAPHIFY_LOG" || fail "graphify invocato nel sottorepo senza opt-in"

# 3b. Non interattivo con --with-subrepo-graphs:
#     genera graphify-out/ nel sottorepo locale, copia .graphifyignore, aggiorna .gitignore
#     e salta l'URL remoto con avviso chiaro senza errore né clone.
reset_log
PATH="$WITH_MOCK" bash "$ROOT/install.sh" --upgrade --with-subrepo-graphs "$U_HUB" < /dev/null > "$TMP/out" 2>&1
[[ -f "$U_APP/graphify-out/graph.json" ]] || fail "Grafo sottorepo non generato con --with-subrepo-graphs"
[[ -f "$U_APP/.graphifyignore" ]] || fail ".graphifyignore non copiato nel sottorepo"
grep -Fq "$U_APP_REAL update ." "$GRAPHIFY_LOG" || fail "graphify update . non eseguito in $U_APP_REAL"
git -C "$U_APP" check-ignore -q graphify-out/ || fail "graphify-out/ non ignorato nel sottorepo"
[[ "$(grep -cxF 'graphify-out/' "$U_APP/.gitignore")" = 1 ]] || fail "graphify-out/ mancante o duplicato in .gitignore del sottorepo"
[[ "$(grep -cxF '*.log' "$U_APP/.gitignore")" = 1 ]] || fail "contenuto preesistente di .gitignore alterato"
! git -C "$U_APP" status --porcelain | grep -Fq 'graphify-out' || fail "graphify-out sporca git status del sottorepo"
grep -Fq 'backend' "$TMP/out" || fail "Manca avviso per sottorepo remoto backend"
grep -Eiq 'remoto|non clonato|saltato' "$TMP/out" || fail "Avviso poco chiaro per URL remoto: $(cat "$TMP/out")"
[[ ! -e "${U_HUB}.worktrees/.repos/backend" ]] || fail "URL remoto clonato indebitamente"

# 3c. Idempotenza su seconda esecuzione: nessuna duplicazione in .gitignore, .graphifyignore personalizzato preservato
printf '# custom\n' >> "$U_APP/.graphifyignore"
PATH="$WITH_MOCK" bash "$ROOT/install.sh" --upgrade --with-subrepo-graphs "$U_HUB" < /dev/null > "$TMP/out" 2>&1
[[ "$(grep -cxF 'graphify-out/' "$U_APP/.gitignore")" = 1 ]] || fail "graphify-out/ duplicato in .gitignore al secondo run"
grep -qxF '# custom' "$U_APP/.graphifyignore" || fail ".graphifyignore esistente sovrascritto"

# 3d. install.sh --upgrade interattivo (via pty): default N non genera, risposta 'y' genera
TTY_BASE="$TMP/tty-case"
mkdir -p "$TTY_BASE"
TTY_HUB="$TTY_BASE/hub"
TTY_APP="$TTY_BASE/app"
mk_repo "$TTY_HUB"
mk_repo "$TTY_APP"
PATH="$BASE_PATH" bash "$ROOT/install.sh" --local --agentic --ci none "$TTY_HUB" >/dev/null
printf "\nREPOS='app=../app backend=https://example.invalid/backend.git'\n" >> "$TTY_HUB/.taskflow"

run_upgrade_pty() {
  local reply="$1"
  python3 - "$ROOT/install.sh" "$TTY_HUB" "$WITH_MOCK" "$GRAPHIFY_LOG" "$reply" <<'PY'
import os, pty, select, subprocess, sys, time

install_sh, hub, path_env, log_path, reply = sys.argv[1:6]
master, slave = pty.openpty()
env = dict(os.environ, PATH=path_env, GRAPHIFY_LOG=log_path)
env.pop('TASKFLOW_NONINTERACTIVE', None)
proc = subprocess.Popen(
    ['bash', install_sh, '--upgrade', hub],
    stdin=slave, stdout=slave, stderr=slave, env=env, close_fds=True
)
os.close(slave)
buf = b''
sent = False
deadline = time.monotonic() + 30
while time.monotonic() < deadline:
    r, _, _ = select.select([master], [], [], 0.2)
    if r:
        try:
            chunk = os.read(master, 4096)
        except OSError:
            break
        if not chunk:
            break
        buf += chunk
        if not sent and b'[y/N]:' in buf:
            os.write(master, (reply + '\n').encode())
            sent = True
    if proc.poll() is not None and not r:
        break
os.close(master)
rc = proc.wait(timeout=10)
text = buf.decode('utf-8', 'replace')
sys.stdout.write(text)
assert rc == 0, f'exit={rc}\n{text}'
assert sent, f'prompt [y/N] non comparso:\n{text}'
PY
}

reset_log
out_tty_no="$(run_upgrade_pty '')"
grep -Fq 'grafi AST locali' <<<"$out_tty_no" || fail "Prompt interattivo install.sh --upgrade non distingue i grafi AST locali"
[[ ! -e "$TTY_APP/graphify-out" ]] || fail "Default [N] in install.sh --upgrade ha generato il grafo sottorepo!"

reset_log
out_tty_yes="$(run_upgrade_pty 'y')"
[[ -f "$TTY_APP/graphify-out/graph.json" ]] || fail "Risposta 'y' in install.sh --upgrade non ha generato il grafo sottorepo"
git -C "$TTY_APP" check-ignore -q graphify-out/ || fail "graphify-out/ non ignorato dopo opt-in interattivo"
grep -Fq 'backend' <<<"$out_tty_yes" || fail "Manca avviso backend dopo opt-in interattivo"

# --- 4. init-wizard.sh (non interattivo con --answers)
W_BASE="$TMP/wizard-case"
mkdir -p "$W_BASE/no-optin" "$W_BASE/with-optin"
W1_HUB="$W_BASE/no-optin/hub"; W1_APP="$W_BASE/no-optin/app"
W2_HUB="$W_BASE/with-optin/hub"; W2_APP="$W_BASE/with-optin/app"
mk_repo "$W1_HUB"; mk_repo "$W1_APP"
mk_repo "$W2_HUB"; mk_repo "$W2_APP"

cat > "$TMP/hub.env" <<'ANSWERS'
STRUCTURE=hub-multi-repo
REPOS=app=../app backend=https://example.invalid/backend.git
CI=none
PUSH=0
TEAM=generic
PERSON=ada@mac
CONFIRMED_BY=Ada
CONFIRM=yes
ANSWERS

# 4a. Non interattivo senza --with-subrepo-graphs: nessun grafo nei sottorepo (né nell'hub)
reset_log
PATH="$WITH_MOCK" bash "$WIZARD" "$W1_HUB" --answers "$TMP/hub.env" > "$TMP/out" 2>&1
[[ ! -e "$W1_HUB/graphify-out" ]] || fail "Wizard senza flag ha creato grafo hub"
[[ ! -e "$W1_APP/graphify-out" ]] || fail "Wizard senza --with-subrepo-graphs ha creato grafo sottorepo"
[[ ! -s "$GRAPHIFY_LOG" ]] || fail "graphify invocato senza flag nel wizard"

# 4b. Non interattivo con --with-subrepo-graphs (senza --with-graphify):
#     hub SENZA grafo, sottorepo locale CON grafo + .gitignore + .graphifyignore, URL remoto saltato
reset_log
PATH="$WITH_MOCK" bash "$WIZARD" "$W2_HUB" --answers "$TMP/hub.env" --with-subrepo-graphs > "$TMP/out" 2>&1
[[ ! -e "$W2_HUB/graphify-out" ]] || fail "Wizard con solo --with-subrepo-graphs ha creato anche il grafo hub"
[[ -f "$W2_APP/graphify-out/graph.json" ]] || fail "Wizard con --with-subrepo-graphs non ha creato il grafo sottorepo"
[[ -f "$W2_APP/.graphifyignore" ]] || fail "Wizard con --with-subrepo-graphs non ha copiato .graphifyignore"
git -C "$W2_APP" check-ignore -q graphify-out/ || fail "graphify-out/ non ignorato nel sottorepo dal wizard"
grep -Fq 'backend' "$TMP/out" || fail "Wizard non ha avvisato sullo skip di backend"
[[ ! -e "${W2_HUB}.worktrees/.repos/backend" ]] || fail "Wizard ha clonato URL remoto"

# --- 5. init-wizard.sh interattivo multi-repo (distinzione hub vs sottorepo)
WI_BASE="$TMP/wizard-interactive"
mkdir -p "$WI_BASE/deny" "$WI_BASE/accept"
WI1_HUB="$WI_BASE/deny/hub"; WI1_APP="$WI_BASE/deny/app"
WI2_HUB="$WI_BASE/accept/hub"; WI2_APP="$WI_BASE/accept/app"
mk_repo "$WI1_HUB"; mk_repo "$WI1_APP"
mk_repo "$WI2_HUB"; mk_repo "$WI2_APP"

make_wizard_input() {
  local hub_ans="$1" sub_ans="$2"
  python3 - "$hub_ans" "$sub_ans" <<'PY'
import sys
hub_ans, sub_ans = sys.argv[1:3]
# Sequenza risposte interattive per hub-multi-repo con 2 repo (app, backend):
# 1. STRUCTURE
# 2. BASE_BRANCH, 3. STATE_BRANCH, 4. PUSH, 5. BRANCH_TEMPLATE, 6. IGNORE_BRANCHES
# 7-10. BRANCH_DEV/RELEASE/STORE/HOTFIX hub
# 11-12. PUSH_META, PUSH_CODE, 13. MAX_WORKERS
# 14. REPOS
# 15-20. app: BASE_BRANCH, FINISH_MODE, BRANCH_DEV/RELEASE/STORE/HOTFIX
# 21-26. backend: BASE_BRANCH, FINISH_MODE, BRANCH_DEV/RELEASE/STORE/HOTFIX
# 27. CI, 28. TEAM
# 29. PERSON, 30-35. CLIENT/MODEL (BASE, FORTE, REVIEWER)
# 36-38. PERSON_specialista, PERSON_sviluppatore, PERSON_revisore
# 39. CONFIRMED_BY, 40. CONFIRM
# 41. hub graphify, 42. subrepo AST graphs
lines = [
    'hub-multi-repo',
    '', '', '0', '', '',
    '', '', '', '',
    '', '', '',
    'app=../app backend=https://example.invalid/backend.git',
    '', '', '', '', '', '',
    '', '', '', '', '', '',
    'none', 'generic',
    'ada@mac', '', '', '', '', '', '',
    '', '', '',
    'Ada',
    'yes',
    hub_ans,
    sub_ans,
]
print('\n'.join(lines))
PY
}

# 5a. Interattivo: 'no' hub + '' (default N) sottorepo -> nessun grafo generato, entrambi i prompt distinti
reset_log
make_wizard_input 'no' '' > "$TMP/in-deny"
PATH="$WITH_MOCK" bash "$WIZARD" "$WI1_HUB" < "$TMP/in-deny" > "$TMP/out" 2> "$TMP/prompts" || { cat "$TMP/out" "$TMP/prompts"; exit 1; }
grep -Fq "Knowledge Graph dell'hub" "$TMP/prompts" || fail "Prompt interattivo non specifica grafo dell'hub"
grep -Fq 'grafi AST locali' "$TMP/prompts" || fail "Prompt interattivo non chiede opt-in per grafi AST sottorepo"
[[ ! -e "$WI1_HUB/graphify-out" && ! -e "$WI1_APP/graphify-out" ]] || fail "Grafi generati nonostante risposta negativa"

# 5b. Interattivo: 'no' hub + 'y' sottorepo -> solo grafo sottorepo locale generato, URL remoto saltato
reset_log
make_wizard_input 'no' 'y' > "$TMP/in-accept"
PATH="$WITH_MOCK" bash "$WIZARD" "$WI2_HUB" < "$TMP/in-accept" > "$TMP/out" 2> "$TMP/prompts" || { cat "$TMP/out" "$TMP/prompts"; exit 1; }
[[ ! -e "$WI2_HUB/graphify-out" ]] || fail "Grafo hub generato nonostante 'no'"
[[ -f "$WI2_APP/graphify-out/graph.json" ]] || fail "Grafo sottorepo non generato dopo 'y' interattivo"
git -C "$WI2_APP" check-ignore -q graphify-out/ || fail "graphify-out/ non ignorato dopo 'y' interattivo"
grep -Fq 'backend' "$TMP/prompts" || grep -Fq 'backend' "$TMP/out" || fail "Avviso backend mancante in interattivo"

echo "test-graphify-multirepo-optin: ok"
