#!/usr/bin/env bash
# Suite isolata per SPEC-042 (T-042-04):
# Adapter opzionale Walden: sonda walden.sh, new-spec/freeze/check Walden,
# sync-walden-tasks / new-task --walden-task idempotenti ed evidenze in finish.
# Usa uno stub `walden` nel PATH (eseguibile anche in CI senza binario reale).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd -P)"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/test-walden-adapter.XXXXXXXX")"
trap 'rm -rf "$TMP"' EXIT

export GIT_TERMINAL_PROMPT=0
export TASKFLOW_ME="andrea@mac"

# HOME isolata per evitare che un eventuale $HOME/.local/bin/walden reale interferisca coi test.
ISOLATED_HOME="$TMP/home"
mkdir -p "$ISOLATED_HOME"
export HOME="$ISOLATED_HOME"

# PATH base privo di qualsiasi binario `walden` reale dell'host.
BASE_PATH_NO_WALDEN="$(python3 - "$PATH" <<'PY'
import os, sys
parts = []
for d in sys.argv[1].split(os.pathsep):
    if not d:
        continue
    if os.path.isfile(os.path.join(d, "walden")) and os.access(os.path.join(d, "walden"), os.X_OK):
        continue
    parts.append(d)
print(os.pathsep.join(parts))
PY
)"
export PATH="$BASE_PATH_NO_WALDEN"

RESULTS="$TMP/results.log"
: > "$RESULTS"
ok()   { echo "OK"   >> "$RESULTS"; echo "  ok   $*"; }
fail() { echo "FAIL" >> "$RESULTS"; echo "  FAIL $*"; }
assert_eq() {
  if [ "$2" = "$3" ]; then ok "$1"; else fail "$1 (atteso='$3', ottenuto='$2')"; fi
}
assert_contains() {
  if printf '%s' "$2" | grep -qF -- "$3"; then ok "$1"; else fail "$1 (manca '$3')"; fi
}
assert_not_contains() {
  if ! printf '%s' "$2" | grep -qF -- "$3"; then ok "$1"; else fail "$1 (trovato inatteso '$3')"; fi
}
assert_file() {
  if [ -f "$2" ]; then ok "$1"; else fail "$1 (file assente: $2)"; fi
}
assert_not_exists() {
  if [ ! -e "$2" ]; then ok "$1"; else fail "$1 (non dovrebbe esistere: $2)"; fi
}
as_exit() { if "$@" >/dev/null 2>&1; then echo 0; else echo 1; fi; }

# Genera uno stub `walden` configurabile via variabili d'ambiente WSTUB_*.
write_walden_stub() {
  local dest="$1"
  mkdir -p "$(dirname "$dest")"
  cat > "$dest" <<'STUB'
#!/usr/bin/env bash
set -euo pipefail
if [ -n "${WSTUB_LOG:-}" ]; then
  printf '%s\n' "$*" >> "$WSTUB_LOG"
fi
cmd="${1:-}"; shift || true
case "$cmd" in
  version)
    if [ "${WSTUB_VER_FAIL:-0}" = 1 ]; then
      echo '{"ok":false,"result":{"summary":"version error"}}'
      exit 1
    fi
    if [ "${WSTUB_VER_RAW:-}" != "" ]; then
      printf '%s\n' "$WSTUB_VER_RAW"
      exit 0
    fi
    ver="${WSTUB_VERSION:-v0.16.1}"
    printf '{"schema_version":"v0beta1","command":"version","ok":true,"result":{"summary":"walden %s (schema v0beta1, documents v1alpha1)","exit_code":0}}\n' "$ver"
    ;;
  feature)
    sub="${1:-}"; feat="${2:-}"
    if [ "$sub" != init ] || [ -z "$feat" ]; then
      echo "usage: walden feature init <slug>" >&2; exit 2
    fi
    if [ "${WSTUB_INIT_FAIL:-0}" = 1 ]; then
      echo '{"ok":false,"result":{"summary":"walden is not initialized: run walden repo init first","exit_code":1}}'
      exit 1
    fi
    mkdir -p ".walden/specs/$feat"
    printf '# %s requirements\n' "$feat" > ".walden/specs/$feat/requirements.md"
    printf '# %s design\n' "$feat" > ".walden/specs/$feat/design.md"
    cat > ".walden/specs/$feat/tasks.md" <<EOF
---
walden_schema_version: v1alpha1
status: draft
---
# Implementation Plan

- [ ] 1. Feature $feat
  - [ ] 1.1 Step iniziale
    - Requirements: \`R1.AC1\`
    - Design: Architettura
    - Verification:
      - command: ["echo", "OK"]
        expect_output: "OK"
        covers: ["R1.AC1"]
EOF
    printf '{"ok":true,"command":"feature-init","result":{"summary":"feature scaffold initialized for %s","exit_code":0}}\n' "$feat"
    ;;
  status)
    feat="${1:-}"
    req_st="${WSTUB_REQ_STATUS:-approved}"; req_fr="${WSTUB_REQ_FRESH:-true}"
    des_st="${WSTUB_DES_STATUS:-approved}"; des_fr="${WSTUB_DES_FRESH:-true}"
    tsk_st="${WSTUB_TSK_STATUS:-approved}"; tsk_fr="${WSTUB_TSK_FRESH:-true}"
    printf '{"ok":true,"command":"status","result":{"summary":"workflow status for %s","documents":[{"name":"requirements.md","status":"%s","fresh":%s},{"name":"design.md","status":"%s","fresh":%s},{"name":"tasks.md","status":"%s","fresh":%s}],"exit_code":0}}\n' \
      "$feat" "$req_st" "$req_fr" "$des_st" "$des_fr" "$tsk_st" "$tsk_fr"
    ;;
  validate)
    feat="${1:-}"
    if [ "${WSTUB_VALIDATE_FAIL:-0}" = 1 ]; then
      printf '{"ok":false,"command":"validate","result":{"summary":"INVALID: .walden/specs/%s","errors":["EARS non valida in R1.AC1"],"exit_code":1}}\n' "$feat"
      exit 1
    fi
    printf '{"ok":true,"command":"validate","result":{"summary":"VALID: .walden/specs/%s","exit_code":0}}\n' "$feat"
    ;;
  task)
    sub="${1:-}"; feat="${2:-}"; tid="${3:-}"
    if [ "$sub" != complete ]; then echo "unknown task subcommand" >&2; exit 2; fi
    if [ "${WSTUB_COMPLETE_ALREADY:-0}" = 1 ]; then
      printf '{"ok":false,"command":"task-complete","result":{"summary":"task \\"%s\\" is already completed","exit_code":1}}\n' "$tid"
      exit 1
    fi
    if [ "${WSTUB_COMPLETE_FAIL:-0}" = 1 ]; then
      printf '{"ok":false,"command":"task-complete","result":{"summary":"proof command failed for task %s","exit_code":1}}\n' "$tid"
      exit 1
    fi
    printf '{"ok":true,"command":"task-complete","result":{"summary":"task %s completed for %s","exit_code":0}}\n' "$tid" "$feat"
    ;;
  verify)
    feat="${1:-}"; shift || true
    tid=""
    while [ "$#" -gt 0 ]; do
      case "$1" in --task) tid="${2:-}"; shift 2 ;; *) shift ;; esac
    done
    if [ "${WSTUB_VERIFY_FAIL:-0}" = 1 ]; then
      printf '{"ok":false,"command":"verify","result":{"summary":"verification failed for task %s of %s","exit_code":1}}\n' "$tid" "$feat"
      exit 1
    fi
    printf '{"ok":true,"command":"verify","result":{"summary":"verification passed for task %s of %s","exit_code":0}}\n' "$tid" "$feat"
    ;;
  trace)
    feat="${1:-}"
    if [ "${WSTUB_NO_TRACE:-0}" = 1 ]; then
      echo 'unknown command "trace" for "walden"' >&2
      exit 1
    fi
    printf '{"ok":true,"command":"trace","result":{"summary":"trace for %s: 3 statement(s), 0 hole(s)","trace":{"feature":"%s","statements":[{"id":"R1.AC1"},{"id":"R1.AC2"},{"id":"R2.AC1"}],"holes":[]},"exit_code":0}}\n' "$feat" "$feat"
    ;;
  release)
    sub="${1:-}"; feat="${2:-}"
    if [ "$sub" != check ]; then echo "unknown release subcommand" >&2; exit 2; fi
    if [ "${WSTUB_RELEASE_BLOCKED:-0}" = 1 ]; then
      printf '{"ok":false,"command":"release-check","result":{"summary":"NOT RELEASABLE — 1 blocker(s) [feature: %s]","blockers":["%s: evidence stale for 1.1"],"release":{"releasable":false},"exit_code":1}}\n' "$feat" "$feat"
      exit 1
    fi
    printf '{"ok":true,"command":"release-check","result":{"summary":"RELEASABLE [feature: %s]","blockers":[],"release":{"releasable":true},"exit_code":0}}\n' "$feat"
    ;;
  *)
    echo "unknown command \"$cmd\"" >&2
    exit 1
    ;;
esac
STUB
  chmod +x "$dest"
}

init_repo_base() {
  local dir="$1"
  mkdir -p "$dir"
  git init -q "$dir"
  git -C "$dir" symbolic-ref HEAD refs/heads/develop
  git -C "$dir" config user.name Test
  git -C "$dir" config user.email test@example.invalid
  git -C "$dir" config commit.gpgsign false
  mkdir -p "$dir/tools/probes" "$dir/specs" "$dir/tasks"
  cp "$ROOT/tools/task.sh" "$dir/tools/task.sh"
  chmod +x "$dir/tools/task.sh"
  cp "$ROOT/tools/probes/_lib.sh" "$dir/tools/probes/_lib.sh"
  cp "$ROOT/tools/probes/run.sh" "$dir/tools/probes/run.sh"
  cp "$ROOT/tools/probes/walden.sh" "$dir/tools/probes/walden.sh"
  chmod +x "$dir/tools/probes/run.sh" "$dir/tools/probes/walden.sh"
  cp "$ROOT/specs/_TEMPLATE.md" "$dir/specs/_TEMPLATE.md"
  cp "$ROOT/tasks/_TEMPLATE.md" "$dir/tasks/_TEMPLATE.md"
  touch "$dir/tasks/.gitkeep"
}

echo "=== 1. Parità root <-> scaffold/common, permessi e sintassi bash 3.2 ==="
assert_eq "tools/task.sh sintassi valida" "$(as_exit bash -n "$ROOT/tools/task.sh")" 0
assert_eq "tools/probes/walden.sh sintassi valida" "$(as_exit bash -n "$ROOT/tools/probes/walden.sh")" 0
assert_eq "tools/task.sh identico a scaffold/common" "$(as_exit diff -q "$ROOT/tools/task.sh" "$ROOT/scaffold/common/tools/task.sh")" 0
assert_eq "tools/probes/walden.sh identico a scaffold/common" "$(as_exit diff -q "$ROOT/tools/probes/walden.sh" "$ROOT/scaffold/common/tools/probes/walden.sh")" 0
assert_eq "tools/probes/walden.sh eseguibile" "$([ -x "$ROOT/tools/probes/walden.sh" ] && echo 1 || echo 0)" 1
assert_eq "scaffold/common/tools/probes/walden.sh eseguibile" "$([ -x "$ROOT/scaffold/common/tools/probes/walden.sh" ] && echo 1 || echo 0)" 1
probe_src="$(cat "$ROOT/tools/probes/walden.sh")"
assert_not_contains "sonda walden.sh non usa curl" "$probe_src" "curl "
assert_not_contains "sonda walden.sh non usa wget" "$probe_src" "wget "
assert_not_contains "sonda walden.sh non invoca walden update" "$probe_src" "update"

echo "=== 2. AC-1: Sonda walden.sh (PATH, \$HOME/.local/bin, semver >= v0.10.4) e CAPABILITIES ==="
STUB_BIN="$TMP/stub-bin"
write_walden_stub "$STUB_BIN/walden"

rc_miss=0
out_miss="$(bash "$ROOT/tools/probes/run.sh" walden)" || rc_miss=$?
assert_eq "sonda walden assente: exit 1" "$rc_miss" 1
assert_contains "sonda walden assente: output manca" "$out_miss" "manca: walden"

rc_old=0
out_old="$(PATH="$STUB_BIN:$BASE_PATH_NO_WALDEN" WSTUB_VERSION="v0.10.3" bash "$ROOT/tools/probes/run.sh" walden)" || rc_old=$?
assert_eq "sonda walden v0.10.3 (< v0.10.4): exit 1" "$rc_old" 1
assert_contains "sonda walden v0.10.3: segnala < v0.10.4" "$out_old" "< v0.10.4"

rc_min=0
out_min="$(PATH="$STUB_BIN:$BASE_PATH_NO_WALDEN" WSTUB_VERSION="v0.10.4" bash "$ROOT/tools/probes/run.sh" walden)" || rc_min=$?
assert_eq "sonda walden v0.10.4 (soglia esatta): exit 0" "$rc_min" 0
assert_contains "sonda walden v0.10.4: output ok" "$out_min" "ok: walden v0.10.4"

rc_new=0
out_new="$(PATH="$STUB_BIN:$BASE_PATH_NO_WALDEN" WSTUB_VERSION="v0.16.1" bash "$ROOT/tools/probes/run.sh" walden)" || rc_new=$?
assert_eq "sonda walden v0.16.1: exit 0" "$rc_new" 0
assert_contains "sonda walden v0.16.1: output ok" "$out_new" "ok: walden v0.16.1"

rc_bad=0
out_bad="$(PATH="$STUB_BIN:$BASE_PATH_NO_WALDEN" WSTUB_VER_FAIL=1 bash "$ROOT/tools/probes/run.sh" walden)" || rc_bad=$?
assert_eq "sonda walden version --json fallito: exit 1" "$rc_bad" 1
assert_contains "sonda walden version fallito: output manca" "$out_bad" "manca: walden"

# Rilevazione da $HOME/.local/bin/walden (quando assente dal PATH)
HOME_FALLBACK="$TMP/home-local-bin"
write_walden_stub "$HOME_FALLBACK/.local/bin/walden"
rc_home=0
out_home="$(HOME="$HOME_FALLBACK" PATH="$BASE_PATH_NO_WALDEN" WSTUB_VERSION="v0.12.0" bash "$ROOT/tools/probes/run.sh" walden)" || rc_home=$?
assert_eq "sonda walden in \$HOME/.local/bin/walden: exit 0" "$rc_home" 0
assert_contains "sonda walden in \$HOME/.local/bin/walden: path rilevato" "$out_home" ".local/bin/walden"

# CAPABILITIES in task.sh include walden (requires: walden accettato da check)
repo_cap="$TMP/repo-cap"
init_repo_base "$repo_cap"
cat > "$repo_cap/.taskflow" <<'EOF'
BASE_BRANCH=develop
PUSH=0
BRANCHES=0
AGENTIC=0
SPEC_ENGINE=legacy
EOF
git -C "$repo_cap" add -A && git -C "$repo_cap" commit -qm init
(cd "$repo_cap" && bash tools/task.sh new-spec "Cap Test" >/dev/null)
(cd "$repo_cap" && bash tools/task.sh new-task SPEC-000 "Task con walden" >/dev/null)
tf_cap="$(find "$repo_cap/tasks/SPEC-000" -name 'T-000-01-*.md' | head -1)"
sed -i.bak 's/^requires:.*/requires: walden/' "$tf_cap" && rm -f "$tf_cap.bak"
assert_eq "CAPABILITIES: requires: walden accettato da check" "$(cd "$repo_cap" && as_exit bash tools/task.sh check)" 0

echo "=== 3. AC-2: new-spec, freeze e check con adapter Walden ==="
repo_w="$TMP/repo-walden"
init_repo_base "$repo_w"
cat > "$repo_w/.taskflow" <<'EOF'
BASE_BRANCH=develop
REMOTE=origin
BRANCH_PREFIX=task/
PUSH=0
BRANCHES=0
AGENTIC=0
SPEC_ENGINE=walden
EOF
git -C "$repo_w" add -A && git -C "$repo_w" commit -qm init

# check su repo SPEC_ENGINE=walden senza .walden/ e senza spec Walden: warning non bloccante (exit 0)
chk_warn_no_cli="$(cd "$repo_w" && bash tools/task.sh check 2>&1)"
assert_eq "check SPEC_ENGINE=walden senza .walden/ e senza CLI: exit 0 (warning non bloccante)" "$?" 0
assert_contains "check senza .walden/ e senza CLI: emette warning" "$chk_warn_no_cli" "SPEC_ENGINE=walden"

# Ma se la CLI walden è presente con versione < 0.10.4, check fallisce sempre!
assert_eq "check SPEC_ENGINE=walden con CLI < v0.10.4: exit 1" "$(cd "$repo_w" && PATH="$STUB_BIN:$BASE_PATH_NO_WALDEN" WSTUB_VERSION=v0.10.3 as_exit bash tools/task.sh check)" 1

# Se esiste .walden/, check fallisce senza CLI walden, passa con CLI >= v0.10.4
mkdir -p "$repo_w/.walden/specs"
assert_eq "check SPEC_ENGINE=walden con .walden/ e senza CLI: exit 1" "$(cd "$repo_w" && as_exit bash tools/task.sh check)" 1
assert_eq "check SPEC_ENGINE=walden con .walden/ e CLI >= v0.10.4: exit 0" "$(cd "$repo_w" && PATH="$STUB_BIN:$BASE_PATH_NO_WALDEN" as_exit bash tools/task.sh check)" 0

# new-spec con SPEC_ENGINE=walden invoca walden feature init
LOG_NEW="$TMP/walden-new-spec.log"
: > "$LOG_NEW"
(cd "$repo_w" && PATH="$STUB_BIN:$BASE_PATH_NO_WALDEN" WSTUB_LOG="$LOG_NEW" bash tools/task.sh new-spec "Pagamenti API" >/dev/null)
mf_w0="$repo_w/specs/SPEC-000-pagamenti-api.md"
assert_file "new-spec Walden: manifest creato" "$mf_w0"
assert_not_exists "new-spec Walden: nessuna cartella specs/SPEC-000" "$repo_w/specs/SPEC-000"
assert_eq "new-spec Walden: .walden/specs/pagamenti-api creata via CLI" "$([ -d "$repo_w/.walden/specs/pagamenti-api" ] && echo 1 || echo 0)" 1
assert_contains "new-spec Walden: invocato 'walden feature init pagamenti-api'" "$(cat "$LOG_NEW")" "feature init pagamenti-api"
mf_w0_body="$(cat "$mf_w0")"
assert_contains "manifest Walden: spec_engine: walden" "$mf_w0_body" "spec_engine: walden"
assert_contains "manifest Walden: walden_feature: pagamenti-api" "$mf_w0_body" "walden_feature: pagamenti-api"
assert_contains "manifest Walden: external_spec: .walden/specs/pagamenti-api" "$mf_w0_body" "external_spec: .walden/specs/pagamenti-api"

# new-spec --walden-feature <slug> su feature già esistente (anche con SPEC_ENGINE=sdd) collega senza feature init
printf 'BASE_BRANCH=develop\nPUSH=0\nBRANCHES=0\nAGENTIC=0\nSPEC_ENGINE=sdd\n' > "$repo_w/.taskflow"
mkdir -p "$repo_w/.walden/specs/auth-existing"
printf '# auth tasks\n' > "$repo_w/.walden/specs/auth-existing/tasks.md"
LOG_LINK="$TMP/walden-link.log"
: > "$LOG_LINK"
(cd "$repo_w" && PATH="$STUB_BIN:$BASE_PATH_NO_WALDEN" WSTUB_LOG="$LOG_LINK" bash tools/task.sh new-spec "Autenticazione Esistente" --walden-feature auth-existing >/dev/null)
mf_w1="$repo_w/specs/SPEC-001-autenticazione-esistente.md"
assert_file "new-spec --walden-feature esistente: manifest creato" "$mf_w1"
assert_not_contains "new-spec --walden-feature esistente: NON invoca feature init" "$(cat "$LOG_LINK")" "feature init"
mf_w1_body="$(cat "$mf_w1")"
assert_contains "manifest collegato: spec_engine: walden" "$mf_w1_body" "spec_engine: walden"
assert_contains "manifest collegato: walden_feature: auth-existing" "$mf_w1_body" "walden_feature: auth-existing"
assert_contains "manifest collegato: external_spec: .walden/specs/auth-existing" "$mf_w1_body" "external_spec: .walden/specs/auth-existing"

# Combinazione invalida --legacy + --walden-feature e slug con path traversal rifiutati
assert_eq "new-spec --legacy + --walden-feature rifiutato" "$(cd "$repo_w" && as_exit bash tools/task.sh new-spec 'No' --legacy --walden-feature ok)" 1
assert_eq "new-spec --walden-feature ../bad rifiutato" "$(cd "$repo_w" && as_exit bash tools/task.sh new-spec 'No' --walden-feature '../bad')" 1

# Spec legacy coesistente nello stesso repo non si rompe con check
(cd "$repo_w" && bash tools/task.sh new-spec "Spec Legacy Coesistente" --legacy >/dev/null)
assert_eq "check con spec Walden attive + spec legacy passa con CLI valida" "$(cd "$repo_w" && PATH="$STUB_BIN:$BASE_PATH_NO_WALDEN" as_exit bash tools/task.sh check)" 0
# Se manca .walden/specs/<feature>/ di una spec attiva, check fallisce
mv "$repo_w/.walden/specs/auth-existing" "$repo_w/.walden/specs/auth-existing.bak"
assert_eq "check fallisce se manca .walden/specs/<feature>/ di spec attiva" "$(cd "$repo_w" && PATH="$STUB_BIN:$BASE_PATH_NO_WALDEN" as_exit bash tools/task.sh check)" 1
mv "$repo_w/.walden/specs/auth-existing.bak" "$repo_w/.walden/specs/auth-existing"
assert_eq "check torna verde dopo ripristino feature dir" "$(cd "$repo_w" && PATH="$STUB_BIN:$BASE_PATH_NO_WALDEN" as_exit bash tools/task.sh check)" 0

# Gate di freeze Walden su SPEC-000
(cd "$repo_w" && bash tools/task.sh new-task SPEC-000 "Task base" >/dev/null)
git -C "$repo_w" add -A && git -C "$repo_w" commit -qm "add spec and task"

# 1) Fase non approvata -> freeze bloccato
rc_f1=0
out_f1="$(cd "$repo_w" && PATH="$STUB_BIN:$BASE_PATH_NO_WALDEN" WSTUB_DES_STATUS=draft bash tools/task.sh freeze SPEC-000 2>&1)" || rc_f1=$?
assert_eq "freeze Walden bloccato con design draft" "$([ "$rc_f1" -ne 0 ] && echo 1 || echo 0)" 1
assert_contains "freeze Walden segnala fase design non approvata" "$out_f1" "design"

# 2) Fase approvata ma non fresca -> freeze bloccato
rc_f2=0
out_f2="$(cd "$repo_w" && PATH="$STUB_BIN:$BASE_PATH_NO_WALDEN" WSTUB_TSK_FRESH=false bash tools/task.sh freeze SPEC-000 2>&1)" || rc_f2=$?
assert_eq "freeze Walden bloccato con tasks non fresca (fresh=false)" "$([ "$rc_f2" -ne 0 ] && echo 1 || echo 0)" 1
assert_contains "freeze Walden segnala fase tasks non fresca" "$out_f2" "non fresca"

# 3) validate --all --json fallisce -> freeze bloccato
rc_f3=0
out_f3="$(cd "$repo_w" && PATH="$STUB_BIN:$BASE_PATH_NO_WALDEN" WSTUB_VALIDATE_FAIL=1 bash tools/task.sh freeze SPEC-000 2>&1)" || rc_f3=$?
assert_eq "freeze Walden bloccato se walden validate fallisce" "$([ "$rc_f3" -ne 0 ] && echo 1 || echo 0)" 1
assert_contains "freeze Walden riporta errore validate" "$out_f3" "EARS non valida"

# 4) Tutte e 3 le fasi approved + fresh + validate ok -> freeze riesce
LOG_FRZ="$TMP/walden-freeze.log"
: > "$LOG_FRZ"
assert_eq "freeze Walden riesce con 3 fasi approved+fresh e validate ok" "$(cd "$repo_w" && PATH="$STUB_BIN:$BASE_PATH_NO_WALDEN" WSTUB_LOG="$LOG_FRZ" as_exit bash tools/task.sh freeze SPEC-000)" 0
assert_contains "freeze Walden: invocato walden status --json" "$(cat "$LOG_FRZ")" "status pagamenti-api --json"
assert_contains "freeze Walden: invocato walden validate --all --json" "$(cat "$LOG_FRZ")" "validate pagamenti-api --all --json"
assert_contains "freeze Walden: status: frozen nel manifest" "$(cat "$mf_w0")" "status: frozen"

# 5) Bypass --skip-walden-check su SPEC-001 (con motivo vuoto rifiutato, con motivo valido riesce e registra nel manifest/log)
(cd "$repo_w" && bash tools/task.sh new-task SPEC-001 "Task bypass walden" >/dev/null)
git -C "$repo_w" add -A && git -C "$repo_w" commit -qm "add task spec-001"
assert_eq "freeze --skip-walden-check con motivo vuoto rifiutato" "$(cd "$repo_w" && as_exit bash tools/task.sh freeze SPEC-001 --skip-walden-check '   ')" 1
assert_eq "freeze --skip-walden-check con motivo riesce anche senza CLI walden" "$(cd "$repo_w" && as_exit bash tools/task.sh freeze SPEC-001 --skip-walden-check 'urgenza rilascio')" 0
mf_w1_frozen="$(cat "$mf_w1")"
assert_contains "bypass Walden: status: frozen" "$mf_w1_frozen" "status: frozen"
assert_contains "bypass Walden: walden_check_skipped nel frontmatter" "$mf_w1_frozen" "walden_check_skipped: urgenza rilascio"
assert_contains "bypass Walden: skip-walden-check nel log del manifest" "$mf_w1_frozen" "skip-walden-check: urgenza rilascio"

echo "=== 4. AC-3: sync-walden-tasks e new-task --walden-task (parsing, idempotenza, campi protetti) ==="
BARE_SYNC="$TMP/remote-sync.git"
git init -q --bare -b develop "$BARE_SYNC"
git clone -q "$BARE_SYNC" "$TMP/sync-repo" 2>/dev/null
repo_s="$TMP/sync-repo"
git -C "$repo_s" config user.name Test
git -C "$repo_s" config user.email test@example.invalid
git -C "$repo_s" config commit.gpgsign false
mkdir -p "$repo_s/tools/probes" "$repo_s/specs" "$repo_s/tasks" "$repo_s/.walden/specs/checkout"
cp "$ROOT/tools/task.sh" "$repo_s/tools/task.sh"
chmod +x "$repo_s/tools/task.sh"
cp "$ROOT/specs/_TEMPLATE.md" "$repo_s/specs/_TEMPLATE.md"
cp "$ROOT/tasks/_TEMPLATE.md" "$repo_s/tasks/_TEMPLATE.md"
touch "$repo_s/tasks/.gitkeep"
cat > "$repo_s/.taskflow" <<'EOF'
BASE_BRANCH=develop
REMOTE=origin
BRANCH_PREFIX=task/
PUSH=1
BRANCHES=1
AGENTIC=1
SPEC_ENGINE=walden
EOF
cat > "$repo_s/.walden/specs/checkout/tasks.md" <<'EOF'
---
walden_schema_version: v1alpha1
status: approved
---

# Implementation Plan

- [ ] 1. Motore di checkout
  - [ ] 1.1 Validazione carrello e totali
    - Requirements: `R1.AC1`, `NFR1`
    - Design: Architettura §2.1
    - Verification:
      - command: ["bash", "tests/cart-total.sh", "--strict"]
        expect_output: "TOTAL_OK"
        covers: ["R1.AC1"]
      - command: ["python3", "-m", "unittest", "test_perf"]
        expect_output: "OK"
        covers: ["NFR1"]
  - [ ] 1.2 Conferma ordine idempotente
    - Requirements: `R1.AC2`
    - Design: Sezione 3 — Idempotenza
    - Verification:
      - command: "bash tests/order-idem.sh"
        expect_output: "IDEM_PASS"
        covers: ["R1.AC2"]
- [ ] 2. Esportazione ricevuta PDF
  - Requirements: `R2.AC1`
  - Design: Sezione 4 — Export
  - Verification:
    - command: bash tests/pdf-export.sh
      expect_output: PDF_OK
      covers: ["R2.AC1"]
EOF
git -C "$repo_s" add -A && git -C "$repo_s" commit -qm "init sync repo"
git -C "$repo_s" push -q -u origin develop

# new-spec atomico (PUSH=1) collegato alla feature checkout
(cd "$repo_s" && PATH="$STUB_BIN:$BASE_PATH_NO_WALDEN" bash tools/task.sh new-spec "Flusso Checkout" --walden-feature checkout >/dev/null)
assert_file "PUSH=1 new-spec Walden: manifest creato" "$repo_s/specs/SPEC-000-flusso-checkout.md"

# Prima prova new-task --walden-task su singolo leaf 1.2 con --depends
# Rifiuto di padre non-leaf (1) e leaf inesistente (9.9)
assert_eq "new-task --walden-task su padre non-leaf (1) rifiutato" "$(cd "$repo_s" && as_exit bash tools/task.sh new-task SPEC-000 'Padre' --walden-task 1)" 1
assert_eq "new-task --walden-task su leaf inesistente (9.9) rifiutato" "$(cd "$repo_s" && as_exit bash tools/task.sh new-task SPEC-000 'Inesistente' --walden-task 9.9)" 1

(cd "$repo_s" && bash tools/task.sh new-task SPEC-000 "Ordine Idempotente Custom" --walden-task 1.2 >/dev/null)
tf_12="$(find "$repo_s/tasks/SPEC-000" -name 'T-000-01-*.md' | head -1)"
assert_file "new-task --walden-task 1.2: file creato" "$tf_12"
tf_12_body="$(cat "$tf_12")"
assert_contains "new-task --walden-task 1.2: walden_feature" "$tf_12_body" "walden_feature: checkout"
assert_contains "new-task --walden-task 1.2: walden_task: 1.2" "$tf_12_body" "walden_task: 1.2"
assert_contains "new-task --walden-task 1.2: external_id: checkout:1.2" "$tf_12_body" "external_id: checkout:1.2"
assert_contains "new-task --walden-task 1.2: covers: R1.AC2" "$tf_12_body" "covers: R1.AC2"
assert_contains "new-task --walden-task 1.2: sezione Verifica Walden" "$tf_12_body" "## Verifica Walden"
assert_contains "new-task --walden-task 1.2: comando verifica" "$tf_12_body" "bash tests/order-idem.sh"
assert_contains "new-task --walden-task 1.2: expect_output" "$tf_12_body" "IDEM_PASS"

# Re-run new-task --walden-task 1.2 è idempotente (nessun duplicato e nessun nuovo commit)
head_before_idem="$(git -C "$repo_s" rev-parse HEAD)"
(cd "$repo_s" && bash tools/task.sh new-task SPEC-000 "Altro Titolo" --walden-task 1.2 >/dev/null)
assert_eq "new-task --walden-task 1.2 re-run: ancora 1 solo task" "$(find "$repo_s/tasks/SPEC-000" -name 'T-*.md' | wc -l | tr -d ' ')" 1
assert_eq "new-task --walden-task 1.2 re-run: nessun commit vuoto" "$(git -C "$repo_s" rev-parse HEAD)" "$head_before_idem"

# Ora sync-walden-tasks SPEC-000 importa i restanti 2 leaf (1.1 e 2), NON il padre 1
(cd "$repo_s" && bash tools/task.sh sync-walden-tasks SPEC-000 >/dev/null)
task_cnt="$(find "$repo_s/tasks/SPEC-000" -name 'T-*.md' | wc -l | tr -d ' ')"
assert_eq "sync-walden-tasks: esattamente 3 leaf task (1.1, 1.2, 2; escluso padre 1)" "$task_cnt" 3

tf_11="$(grep -l '^walden_task: 1\.1$' "$repo_s"/tasks/SPEC-000/T-*.md | head -1)"
tf_2="$(grep -l '^walden_task: 2$' "$repo_s"/tasks/SPEC-000/T-*.md | head -1)"
assert_file "sync-walden-tasks: creato task per leaf 1.1" "$tf_11"
assert_file "sync-walden-tasks: creato task per standalone leaf 2" "$tf_2"
tf_11_body="$(cat "$tf_11")"
assert_contains "leaf 1.1: covers R1.AC1, NFR1" "$tf_11_body" "covers: R1.AC1, NFR1"
assert_contains "leaf 1.1: external_id checkout:1.1" "$tf_11_body" "external_id: checkout:1.1"
assert_contains "leaf 1.1: primo comando verifica" "$tf_11_body" "bash tests/cart-total.sh --strict"
assert_contains "leaf 1.1: secondo comando verifica" "$tf_11_body" "python3 -m unittest test_perf"
assert_contains "leaf 1.1: Design riportato in Verifica Walden" "$tf_11_body" "Architettura §2.1"
assert_contains "leaf 1.1: AC-1 presente" "$tf_11_body" "- [ ] AC-1:"
assert_contains "leaf 1.1: AC-2 presente" "$tf_11_body" "- [ ] AC-2:"
assert_contains "leaf 1.1: AC-3 presente" "$tf_11_body" "- [ ] AC-3:"

# Tutti i task generati passano task.sh check (incluso check_criteria_ids con AGENTIC=1!)
assert_eq "sync-walden-tasks: task.sh check (AGENTIC=1) passa" "$(cd "$repo_s" && PATH="$STUB_BIN:$BASE_PATH_NO_WALDEN" as_exit bash tools/task.sh check)" 0

# Re-run immediato di sync-walden-tasks: 100% idempotente (nessun nuovo commit)
head_after_sync="$(git -C "$repo_s" rev-parse HEAD)"
(cd "$repo_s" && bash tools/task.sh sync-walden-tasks SPEC-000 >/dev/null)
assert_eq "sync-walden-tasks re-run: idempotente (nessun commit vuoto)" "$(git -C "$repo_s" rev-parse HEAD)" "$head_after_sync"

# Imposta tutti gli 8 campi protetti su tf_11 + spunta [x] su AC-1, poi modifica tasks.md e ri-sincronizza!
python3 - "$tf_11" <<'PY'
from pathlib import Path
import re, sys
p = Path(sys.argv[1])
txt = p.read_text(encoding="utf-8")
txt = re.sub(r"(?m)^status:.*$", "status: in-progress", txt)
txt = re.sub(r"(?m)^owner:.*$", "owner: andrea/worker-1@mac", txt)
txt = re.sub(r"(?m)^depends_on:.*$", "depends_on: T-000-01", txt)
txt = re.sub(r"(?m)^level:.*$", "level: base", txt)
txt = re.sub(r"(?m)^requires:.*$", "requires: git, walden", txt)
txt = txt.replace(
    "created_at:",
    "repo: app\nskills: walden, python\nestimate: 45m\ncreated_at:",
)
txt = txt.replace("- [ ] AC-1:", "- [x] AC-1:")
p.write_text(txt, encoding="utf-8")
PY
cat >> "$repo_s/.walden/specs/checkout/tasks.md" <<'EOF'
- [ ] 3. Notifica email ordine
  - Requirements: `R3.AC1`
  - Design: Sezione 5 — Email
  - Verification:
    - command: ["bash", "tests/email.sh"]
      expect_output: "SENT"
      covers: ["R3.AC1"]
- [ ] 4. Audit log ordine
  - Requirements: `R4.AC1`
  - Design: Sezione 6 — Audit
  - Verification:
    - command: ["bash", "tests/audit.sh"]
      expect_output: "AUDIT_OK"
      covers: ["R4.AC1"]
EOF
# Aggiunge anche un nuovo AC a leaf 1.1 in tasks.md per forzare l'aggiornamento del file esistente
python3 - "$repo_s/.walden/specs/checkout/tasks.md" <<'PY'
from pathlib import Path
import sys
p = Path(sys.argv[1])
p.write_text(p.read_text(encoding="utf-8").replace("`R1.AC1`, `NFR1`", "`R1.AC1`, `R1.AC9`, `NFR1`"), encoding="utf-8")
PY
git -C "$repo_s" add -A && git -C "$repo_s" commit -qm "personalizza campi protetti e aggiorna tasks.md" && git -C "$repo_s" push -q origin develop

# Testa new-task --depends + --walden-task su nuovo leaf 4
(cd "$repo_s" && bash tools/task.sh new-task SPEC-000 "Audit Ordine" --depends T-000-01 --walden-task 4 >/dev/null)
tf_4="$(grep -l '^walden_task: 4$' "$repo_s"/tasks/SPEC-000/T-*.md | head -1)"
assert_file "new-task --depends --walden-task 4: file creato" "$tf_4"
tf_4_body="$(cat "$tf_4")"
assert_contains "new-task --depends --walden-task 4: depends_on: T-000-01" "$tf_4_body" "depends_on: T-000-01"
assert_contains "new-task --depends --walden-task 4: covers: R4.AC1" "$tf_4_body" "covers: R4.AC1"

(cd "$repo_s" && bash tools/task.sh sync-walden-tasks SPEC-000 >/dev/null)
assert_eq "sync-walden-tasks dopo aggiunta leaf 3 e 4: ora 5 task" "$(find "$repo_s/tasks/SPEC-000" -name 'T-*.md' | wc -l | tr -d ' ')" 5
tf_11_after="$(cat "$tf_11")"
assert_contains "campo protetto preservato: repo: app" "$tf_11_after" "repo: app"
assert_contains "campo protetto preservato: depends_on: T-000-01" "$tf_11_after" "depends_on: T-000-01"
assert_contains "campo protetto preservato: level: base" "$tf_11_after" "level: base"
assert_contains "campo protetto preservato: requires: git, walden" "$tf_11_after" "requires: git, walden"
assert_contains "campo protetto preservato: skills: walden, python" "$tf_11_after" "skills: walden, python"
assert_contains "campo protetto preservato: estimate: 45m" "$tf_11_after" "estimate: 45m"
assert_contains "campo protetto preservato: status: in-progress" "$tf_11_after" "status: in-progress"
assert_contains "campo protetto preservato: owner: andrea/worker-1@mac" "$tf_11_after" "owner: andrea/worker-1@mac"
assert_contains "spunta esistente preservata: - [x] AC-1:" "$tf_11_after" "- [x] AC-1:"
assert_contains "covers aggiornato da Walden: R1.AC9" "$tf_11_after" "R1.AC9"

echo "=== 5. AC-4: finish evidenze Walden (complete / verify / errore / CLI assente) e chiusura ultimo task (trace + release check) ==="
init_finish_repo() {
  local dir="$1"
  init_repo_base "$dir"
  cat > "$dir/.taskflow" <<'EOF'
BASE_BRANCH=develop
REMOTE=origin
BRANCH_PREFIX=task/
PUSH=0
BRANCHES=1
AGENTIC=0
SPEC_ENGINE=walden
EOF
  mkdir -p "$dir/.walden/specs/billing"
  cat > "$dir/.walden/specs/billing/tasks.md" <<'EOF'
---
walden_schema_version: v1alpha1
status: approved
---
# Plan
- [ ] 1. Billing
  - [ ] 1.1 Calcolo fattura
    - Requirements: `R1.AC1`
    - Design: Billing §1
    - Verification:
      - command: ["echo", "OK1"]
        expect_output: "OK1"
        covers: ["R1.AC1"]
  - [x] 1.2 Invio fattura
    - Requirements: `R1.AC2`
    - Design: Billing §2
    - Verification:
      - command: ["echo", "OK2"]
        expect_output: "OK2"
        covers: ["R1.AC2"]
EOF
  git -C "$dir" add -A && git -C "$dir" commit -qm "init billing"
  (cd "$dir" && PATH="$STUB_BIN:$BASE_PATH_NO_WALDEN" bash tools/task.sh new-spec "Fatturazione" --walden-feature billing >/dev/null)
  (cd "$dir" && bash tools/task.sh sync-walden-tasks SPEC-000 >/dev/null)
  git -C "$dir" add -A && git -C "$dir" commit -qm "add spec and tasks"
  (cd "$dir" && PATH="$STUB_BIN:$BASE_PATH_NO_WALDEN" bash tools/task.sh freeze SPEC-000 >/dev/null)
}

# Scenario A: finish T-000-01 (task complete) + finish T-000-02 (verify --task + trace + release check)
repo_fa="$TMP/repo-finish-a"
init_finish_repo "$repo_fa"
LOG_FA="$TMP/walden-finish-a.log"
: > "$LOG_FA"
hash_before_fa="$(python3 -c "import hashlib, pathlib; print(hashlib.sha256(pathlib.Path('$repo_fa/.walden/specs/billing/tasks.md').read_bytes()).hexdigest())")"

# Task 1 (1.1 unchecked -> walden task complete)
(cd "$repo_fa" && bash tools/task.sh claim T-000-01 >/dev/null)
echo "code 1" > "$repo_fa/file1.txt"
fin1_out="$(cd "$repo_fa" && PATH="$STUB_BIN:$BASE_PATH_NO_WALDEN" WSTUB_LOG="$LOG_FA" bash tools/task.sh finish T-000-01)"
assert_eq "finish T-000-01: exit 0" "$?" 0
assert_contains "finish T-000-01: invocato walden task complete billing 1.1 --json" "$(cat "$LOG_FA")" "task complete billing 1.1 --json"
assert_not_contains "finish T-000-01 (non ultimo): NON invoca trace" "$(cat "$LOG_FA")" "trace billing"
assert_not_contains "finish T-000-01 (non ultimo): NON invoca release check" "$(cat "$LOG_FA")" "release check billing"
tf_fa1="$(find "$repo_fa/tasks/SPEC-000" -name 'T-000-01-*.md' | head -1)"
assert_contains "finish T-000-01: evidenza registrata nel log task" "$(cat "$tf_fa1")" "walden-evidence: ok (task complete billing/1.1)"
hash_after_fa1="$(python3 -c "import hashlib, pathlib; print(hashlib.sha256(pathlib.Path('$repo_fa/.walden/specs/billing/tasks.md').read_bytes()).hexdigest())")"
assert_eq "finish T-000-01: .walden/specs/billing/tasks.md NON modificato a mano da task.sh" "$hash_after_fa1" "$hash_before_fa"

# Task 2 (1.2 già [x] -> walden verify --task + ultimo task -> trace + release check)
: > "$LOG_FA"
(cd "$repo_fa" && bash tools/task.sh claim T-000-02 >/dev/null)
echo "code 2" > "$repo_fa/file2.txt"
fin2_out="$(cd "$repo_fa" && PATH="$STUB_BIN:$BASE_PATH_NO_WALDEN" WSTUB_LOG="$LOG_FA" bash tools/task.sh finish T-000-02)"
assert_eq "finish T-000-02 (ultimo task): exit 0" "$?" 0
assert_contains "finish T-000-02: invocato walden verify billing --task 1.2 --json" "$(cat "$LOG_FA")" "verify billing --task 1.2 --json"
assert_contains "finish T-000-02: invocato walden trace billing --json" "$(cat "$LOG_FA")" "trace billing --json"
assert_contains "finish T-000-02: invocato walden release check billing --json" "$(cat "$LOG_FA")" "release check billing --json"
assert_contains "finish T-000-02: stampa riepilogo trace" "$fin2_out" "Walden trace (billing)"
assert_contains "finish T-000-02: stampa riepilogo release check" "$fin2_out" "Walden release check (billing): RELEASABLE"
tf_fa2="$(find "$repo_fa/tasks/SPEC-000" -name 'T-000-02-*.md' | head -1)"
assert_contains "finish T-000-02: evidenza verify nel log task" "$(cat "$tf_fa2")" "walden-evidence: ok (verify --task billing/1.2)"

# Scenario B: task complete risponde 'already completed' -> fallback a verify --task; versione senza comando trace; release check con blocker
repo_fb="$TMP/repo-finish-b"
init_finish_repo "$repo_fb"
# Rende 1.2 unchecked così parte da task complete e testa il fallback su 'already completed'
sed -i.bak 's/- \[x\] 1\.2/- [ ] 1.2/' "$repo_fb/.walden/specs/billing/tasks.md" && rm -f "$repo_fb/.walden/specs/billing/tasks.md.bak"
git -C "$repo_fb" add -A && git -C "$repo_fb" commit -qm "uncheck 1.2"
LOG_FB="$TMP/walden-finish-b.log"
: > "$LOG_FB"

(cd "$repo_fb" && bash tools/task.sh claim T-000-01 >/dev/null)
echo "b1" > "$repo_fb/b1.txt"
# Fallback: task complete fallisce -> evidenza pendente senza bloccare/corrompere!
fin_fail_out="$(cd "$repo_fb" && PATH="$STUB_BIN:$BASE_PATH_NO_WALDEN" WSTUB_COMPLETE_FAIL=1 WSTUB_LOG="$LOG_FB" bash tools/task.sh finish T-000-01)"
assert_eq "finish con walden task complete fallito: exit 0 (non bloccante)" "$?" 0
assert_contains "finish con complete fallito: avvisa evidenza pendente" "$fin_fail_out" "Evidenza Walden pendente"
tf_fb1="$(find "$repo_fb/tasks/SPEC-000" -name 'T-000-01-*.md' | head -1)"
assert_contains "finish con complete fallito: task resta status: done" "$(cat "$tf_fb1")" "status: done"
assert_contains "finish con complete fallito: log registra evidenza pendente" "$(cat "$tf_fb1")" "walden-evidence: pendente"

: > "$LOG_FB"
(cd "$repo_fb" && bash tools/task.sh claim T-000-02 >/dev/null)
echo "b2" > "$repo_fb/b2.txt"
fin_notrace_out="$(cd "$repo_fb" && PATH="$STUB_BIN:$BASE_PATH_NO_WALDEN" WSTUB_COMPLETE_ALREADY=1 WSTUB_NO_TRACE=1 WSTUB_RELEASE_BLOCKED=1 WSTUB_LOG="$LOG_FB" bash tools/task.sh finish T-000-02)"
assert_eq "finish ultimo task con fallback verify + no trace + release blocked: exit 0" "$?" 0
assert_contains "fallback already completed -> invoca verify --task" "$(cat "$LOG_FB")" "verify billing --task 1.2 --json"
assert_contains "gestione versione senza trace: messaggio pulito" "$fin_notrace_out" "comando 'trace' non supportato"
assert_contains "release check con blocker: stampa NOT RELEASABLE e blocker" "$fin_notrace_out" "NOT RELEASABLE"
assert_contains "release check con blocker: elenca blocker" "$fin_notrace_out" "evidence stale for 1.1"

# Scenario C: CLI walden assente al momento di finish -> non blocca né corrompe lo stato
repo_fc="$TMP/repo-finish-c"
init_finish_repo "$repo_fc"
(cd "$repo_fc" && bash tools/task.sh claim T-000-01 >/dev/null)
echo "c1" > "$repo_fc/c1.txt"
fin_nocli_out="$(cd "$repo_fc" && bash tools/task.sh finish T-000-01)"
assert_eq "finish senza CLI walden: exit 0 (non bloccante)" "$?" 0
assert_contains "finish senza CLI walden: segnala evidenza pendente" "$fin_nocli_out" "Evidenza Walden pendente"
tf_fc1="$(find "$repo_fc/tasks/SPEC-000" -name 'T-000-01-*.md' | head -1)"
assert_contains "finish senza CLI walden: task resta status: done" "$(cat "$tf_fc1")" "status: done"
assert_contains "finish senza CLI walden: log registra evidenza pendente" "$(cat "$tf_fc1")" "walden-evidence: pendente"

echo "=== 6. Controllo sul repository reale ==="
assert_eq "task.sh check sul repository reale passa" "$(cd "$ROOT" && as_exit bash tools/task.sh check)" 0

echo
fails="$(grep -c '^FAIL$' "$RESULTS" || true)"
total="$(wc -l < "$RESULTS" | tr -d ' ')"
echo "Totale: $total, falliti: $fails"
[ "$fails" = 0 ]
