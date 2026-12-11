#!/usr/bin/env bash
# Test isolato (SPEC-038 T-038-01): sync_base/sync_code con FETCH_HEAD multipli e STATE_BRANCH vuoto,
# cmd_adopt su repo fratello (REPOS) e lock PID stantio con pulizia all'uscita.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

PASS=0
ok_t() { PASS=$((PASS + 1)); echo "  ✓ $1"; }
fail_t() { echo "  ✗ $1" >&2; exit 1; }

g() {
  local d="$1"; shift
  git -C "$d" -c user.name=Test -c user.email=test@example.invalid -c commit.gpgsign=false "$@"
}

echo "1. Allineamento scaffold e sintassi"
cmp -s "$ROOT/tools/task.sh" "$ROOT/scaffold/common/tools/task.sh" || fail_t "tools/task.sh e scaffold/common/tools/task.sh differiscono"
bash -n "$ROOT/tools/task.sh" || fail_t "Errore di sintassi in tools/task.sh"
ok_t "tools/task.sh e scaffold/common/tools/task.sh sono identici e validi"

echo "2. sync_base() e sync_code() con STATE_BRANCH='' e FETCH_HEAD multipli"
SYNC_REMOTE="$TMP/sync-remote.git"
SYNC_C1="$TMP/sync-c1"
SYNC_C2="$TMP/sync-c2"
git init -q --bare "$SYNC_REMOTE"
git -C "$SYNC_REMOTE" symbolic-ref HEAD refs/heads/develop
git clone -q "$SYNC_REMOTE" "$SYNC_C1" 2>/dev/null
g "$SYNC_C1" switch -q -c develop
echo "v1" > "$SYNC_C1/file.txt"
g "$SYNC_C1" add file.txt
g "$SYNC_C1" commit -qm "init"
g "$SYNC_C1" push -q -u origin develop 2>/dev/null
g "$SYNC_C1" branch feature/extra
g "$SYNC_C1" push -q origin feature/extra 2>/dev/null

git clone -q "$SYNC_REMOTE" "$SYNC_C2" 2>/dev/null
g "$SYNC_C2" switch -q develop
echo "v2-remote" > "$SYNC_C2/remote.txt"
g "$SYNC_C2" add remote.txt
g "$SYNC_C2" commit -qm "remote develop commit"
g "$SYNC_C2" push -q origin develop 2>/dev/null
g "$SYNC_C2" switch -q feature/extra
echo "extra" > "$SYNC_C2/extra.txt"
g "$SYNC_C2" add extra.txt
g "$SYNC_C2" commit -qm "remote extra commit"
g "$SYNC_C2" push -q origin feature/extra 2>/dev/null

# Popola FETCH_HEAD con più ref nel clone C1 e aggiunge una modifica locale non committata (autostash).
g "$SYNC_C1" fetch -q origin develop feature/extra
[ "$(wc -l < "$SYNC_C1/.git/FETCH_HEAD")" -ge 2 ] || fail_t "FETCH_HEAD dovrebbe avere almeno 2 righe"
echo "dirty-local" > "$SYNC_C1/file.txt"

sync_out="$(
  cd "$SYNC_C1"
  bash -c '
    set -euo pipefail
    die() { echo "✗ $*" >&2; exit 1; }
    eval "$(sed -n "/^sync_base()/,/^# Mutex/p" "$1" | sed "\$d")"
    REMOTE=origin
    BASE_BRANCH=develop
    STATE_BRANCH=""
    PUSH_META=1
    sync_base
  ' _ "$ROOT/tools/task.sh" 2>&1
)" || fail_t "sync_base fallito con STATE_BRANCH='' e FETCH_HEAD multipli: $sync_out"

! printf '%s\n' "$sync_out" | grep -Fq "Cannot rebase onto multiple branches" || fail_t "sync_base ha prodotto Cannot rebase onto multiple branches"
[ -f "$SYNC_C1/remote.txt" ] || fail_t "sync_base non ha portato il commit remoto su develop"
[ "$(cat "$SYNC_C1/file.txt")" = "dirty-local" ] || fail_t "sync_base --autostash ha perso la modifica locale"
g "$SYNC_C1" checkout -- file.txt
ok_t "sync_base() con STATE_BRANCH='' e FETCH_HEAD multipli riesce con autostash"

# Verifica sync_code() nello stesso scenario di FETCH_HEAD multipli.
g "$SYNC_C2" switch -q develop
echo "v3-remote" > "$SYNC_C2/remote3.txt"
g "$SYNC_C2" add remote3.txt
g "$SYNC_C2" commit -qm "remote develop commit 3"
g "$SYNC_C2" push -q origin develop 2>/dev/null
g "$SYNC_C1" fetch -q origin develop feature/extra
[ "$(wc -l < "$SYNC_C1/.git/FETCH_HEAD")" -ge 2 ] || fail_t "FETCH_HEAD dovrebbe avere almeno 2 righe per sync_code"

sync_code_out="$(
  cd "$SYNC_C1"
  bash -c '
    set -euo pipefail
    die() { echo "✗ $*" >&2; exit 1; }
    eval "$(sed -n "/^sync_base()/,/^# Mutex/p" "$1" | sed "\$d")"
    REMOTE=origin
    BASE_BRANCH=develop
    PUSH_CODE=1
    sync_code
  ' _ "$ROOT/tools/task.sh" 2>&1
)" || fail_t "sync_code fallito con FETCH_HEAD multipli: $sync_code_out"

[ -f "$SYNC_C1/remote3.txt" ] || fail_t "sync_code non ha portato il commit remoto su develop"
ok_t "sync_code() con FETCH_HEAD multipli riesce senza errori"

echo "3. cmd_adopt su task con repo: fratello in modalità hub REPOS"
HUB_REMOTE="$TMP/hub.git"
SIB_REMOTE="$TMP/fratello.git"
HUB="$TMP/hub"
SIB="$TMP/fratello"

git init -q --bare "$HUB_REMOTE"
git -C "$HUB_REMOTE" symbolic-ref HEAD refs/heads/develop
git clone -q "$HUB_REMOTE" "$HUB" 2>/dev/null
g "$HUB" switch -q -c develop
echo "# hub" > "$HUB/README.md"
g "$HUB" add README.md
g "$HUB" commit -qm "hub init"
g "$HUB" push -q -u origin develop 2>/dev/null

git init -q --bare "$SIB_REMOTE"
git -C "$SIB_REMOTE" symbolic-ref HEAD refs/heads/develop
git clone -q "$SIB_REMOTE" "$SIB" 2>/dev/null
g "$SIB" switch -q -c develop
echo "# fratello" > "$SIB/README.md"
g "$SIB" add README.md
g "$SIB" commit -qm "fratello init"
g "$SIB" push -q -u origin develop 2>/dev/null

bash "$ROOT/install.sh" --ci none "$HUB" >/dev/null
cat > "$HUB/.taskflow" <<'EOF'
BASE_BRANCH=develop
REMOTE=origin
BRANCH_PREFIX=task/
PUSH=1
BRANCHES=1
AGENTIC=1
MAX_WORKERS=4
REPOS="fratello=../fratello"
BASE_BRANCH_fratello=develop
EOF
g "$HUB" add -A
g "$HUB" commit -qm "install taskflow hub" --no-verify
g "$HUB" push -q origin develop 2>/dev/null

# Crea spec, due task con repo: fratello e congela
(
  cd "$HUB"
  export TASKFLOW_ME="tester@mac"
  bash tools/task.sh new-spec "Spec multi-repo adopt" >/dev/null
  # Con REPOS attivo, new-task crea lo stub senza repo:; aggiungiamo repo: fratello prima di committare.
  git config --unset core.hooksPath || true
  bash tools/task.sh new-task SPEC-000 "Task fratello remoto" >/dev/null
  bash tools/task.sh new-task SPEC-000 "Task fratello locale" >/dev/null
  for tf in tasks/SPEC-000/T-000-01-*.md tasks/SPEC-000/T-000-02-*.md; do
    awk '/^spec:/ { print; print "repo: fratello"; next } { print }' "$tf" > "$tf.tmp" && mv "$tf.tmp" "$tf"
  done
  g "$HUB" add tasks
  g "$HUB" commit -qm "assegna repo fratello ai task"
  g "$HUB" push -q origin develop 2>/dev/null
  git config core.hooksPath tools/hooks
  bash tools/task.sh check >/dev/null
  bash tools/task.sh freeze SPEC-000 >/dev/null
)

# Crea ramo solo sull'hub (NON sul fratello) e ramo solo sul fratello (NON sull'hub)
g "$HUB" push -q origin develop:refs/heads/hotfix/solo-hub 2>/dev/null
g "$SIB" switch -q -c hotfix/solo-fratello
echo "fix" > "$SIB/fix.txt"
g "$SIB" add fix.txt
g "$SIB" commit -qm "fix fratello"
g "$SIB" push -q -u origin hotfix/solo-fratello 2>/dev/null
g "$SIB" switch -q develop

# Verifica negativa: ramo inesistente sul fratello (anche se presente sull'hub!)
if (cd "$HUB" && TASKFLOW_ME="tester@mac" bash tools/task.sh adopt hotfix/solo-hub T-000-01) >"$TMP/adopt-neg.out" 2>&1; then
  fail_t "cmd_adopt doveva rifiutare un ramo presente solo sull'hub ma assente in fratello"
fi
grep -Fq "fratello" "$TMP/adopt-neg.out" || fail_t "errore adopt negativo non cita il repo fratello: $(cat "$TMP/adopt-neg.out")"
ok_t "cmd_adopt rifiuta un ramo presente solo sull'hub per un task di repo: fratello"

# Verifica positiva (PUSH_CODE=1): ramo presente su origin del repo fratello, assente sull'hub
(
  cd "$HUB"
  TASKFLOW_ME="tester@mac" bash tools/task.sh adopt hotfix/solo-fratello T-000-01 >/dev/null
) || fail_t "cmd_adopt fallito per ramo presente su origin del repo fratello"
grep -Eq '^branch: hotfix/solo-fratello$' "$HUB"/tasks/SPEC-000/T-000-01-*.md ||
  fail_t "branch: hotfix/solo-fratello non registrato in T-000-01"
grep -Fq "adopt hotfix/solo-fratello" "$HUB"/tasks/SPEC-000/T-000-01-*.md ||
  fail_t "log adopt non registrato in T-000-01"
ok_t "cmd_adopt (PUSH_CODE=1) adotta un ramo del repo fratello via ls-remote nel fratello"

# Verifica positiva (PUSH_CODE=0): ramo solo locale nel repo fratello
g "$SIB" branch hotfix/locale-fratello develop
printf '\nPUSH_CODE=0\n' >> "$HUB/.taskflow"
g "$HUB" add .taskflow
g "$HUB" commit -qm "disabilita push code per test adopt locale" --no-verify
g "$HUB" push -q origin develop 2>/dev/null

(
  cd "$HUB"
  TASKFLOW_ME="tester@mac" bash tools/task.sh adopt hotfix/locale-fratello T-000-02 >/dev/null
) || fail_t "cmd_adopt (PUSH_CODE=0) fallito per ramo locale nel repo fratello"
grep -Eq '^branch: hotfix/locale-fratello$' "$HUB"/tasks/SPEC-000/T-000-02-*.md ||
  fail_t "branch: hotfix/locale-fratello non registrato in T-000-02"
ok_t "cmd_adopt (PUSH_CODE=0) adotta un ramo locale del repo fratello via rev-parse nel fratello"

echo "4. lock() con PID stantio e pulizia all'uscita"
# Crea un PID sicuramente morto
(exit 0) &
DEAD_PID=$!
wait "$DEAD_PID"
if kill -0 "$DEAD_PID" 2>/dev/null; then
  fail_t "impossibile ottenere un PID morto per il test"
fi

LOCK_PATH="$HUB/.git/taskflow.lock"
mkdir -p "$LOCK_PATH"
printf '%s\n' "$DEAD_PID" > "$LOCK_PATH/pid"

# Verifica diretta: lock() rimuove il lock orfano, scrive il proprio PID e lo ripulisce all'uscita.
lock_out="$(
  cd "$HUB"
  bash -c '
    set -euo pipefail
    info() { echo "→ $*"; }
    die() { echo "✗ $*" >&2; exit 1; }
    STATE_VIEW=""
    eval "$(sed -n "/^_exit_cleanup()/,/^}/p" "$1")"
    eval "$(sed -n "/^LOCKDIR=/,/^commit_transition()/p" "$1" | sed "\$d")"
    lock
    [ -f "$LOCKDIR/pid" ] || { echo "Manca $LOCKDIR/pid" >&2; exit 1; }
    got_pid="$(cat "$LOCKDIR/pid")"
    [ "$got_pid" = "$$" ] || { echo "PID inatteso: $got_pid != $$" >&2; exit 1; }
    echo "ACQUIRED_PID=$got_pid"
  ' _ "$ROOT/tools/task.sh" 2>&1
)" || fail_t "lock() fallito con lock orfano: $lock_out"

printf '%s\n' "$lock_out" | grep -Fq "Lock orfano rilevato" || fail_t "manca l'avviso di lock orfano: $lock_out"
printf '%s\n' "$lock_out" | grep -Fq "ACQUIRED_PID=" || fail_t "lock non acquisito: $lock_out"
[ ! -e "$LOCK_PATH" ] || fail_t "il lock ($LOCK_PATH) non è stato rimosso da _exit_cleanup all'uscita"
ok_t "lock() rimuove il lock orfano, registra il proprio PID e lo ripulisce all'uscita"

# Verifica end-to-end con comando reale task.sh in presenza di lock orfano
mkdir -p "$LOCK_PATH"
printf '%s\n' "$DEAD_PID" > "$LOCK_PATH/pid"
e2e_out="$(
  cd "$HUB"
  TASKFLOW_ME="tester@mac" bash tools/task.sh new-spec "Spec dopo lock orfano" 2>&1
)" || fail_t "task.sh new-spec bloccato da lock orfano: $e2e_out"

printf '%s\n' "$e2e_out" | grep -Fq "Lock orfano rilevato" || fail_t "manca avviso lock orfano in comando reale: $e2e_out"
[ ! -e "$LOCK_PATH" ] || fail_t "il lock ($LOCK_PATH) è rimasto appeso dopo task.sh new-spec"
ok_t "task.sh prosegue e rilascia il lock anche dopo un lock orfano"

echo "✓ Tutti i test T-038-01 passati ($PASS controlli)."
