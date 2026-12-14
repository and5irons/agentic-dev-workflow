#!/usr/bin/env bash
# Suite isolata per SPEC-042 (T-042-01):
# SPEC_ENGINE=sdd|walden|legacy, template SDD (requirements.md EARS + design.md) e task.sh new-spec.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd -P)"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/test-sdd-spec-phases.XXXXXXXX")"
trap 'rm -rf "$TMP"' EXIT

export GIT_TERMINAL_PROMPT=0
export TASKFLOW_ME="dev/worker@mac"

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

init_repo_base() {
  local dir="$1"
  mkdir -p "$dir"
  git init -q "$dir"
  git -C "$dir" symbolic-ref HEAD refs/heads/develop
  git -C "$dir" config user.name Test
  git -C "$dir" config user.email test@example.invalid
  git -C "$dir" config commit.gpgsign false
  mkdir -p "$dir/tools" "$dir/specs" "$dir/tasks"
  cp "$ROOT/tools/task.sh" "$dir/tools/task.sh"
  chmod +x "$dir/tools/task.sh"
  cp "$ROOT/specs/_TEMPLATE.md" "$dir/specs/_TEMPLATE.md"
  cp "$ROOT/specs/_TEMPLATE_REQUIREMENTS.md" "$dir/specs/_TEMPLATE_REQUIREMENTS.md"
  cp "$ROOT/specs/_TEMPLATE_DESIGN.md" "$dir/specs/_TEMPLATE_DESIGN.md"
  cp "$ROOT/tasks/_TEMPLATE.md" "$dir/tasks/_TEMPLATE.md"
  touch "$dir/tasks/.gitkeep"
}

echo "=== 1. Parità root <-> scaffold/common e sintassi bash 3.2 ==="
assert_eq "tools/task.sh sintassi valida" "$(as_exit bash -n "$ROOT/tools/task.sh")" 0
assert_eq "tools/task.sh identico a scaffold/common" "$(as_exit diff -q "$ROOT/tools/task.sh" "$ROOT/scaffold/common/tools/task.sh")" 0
assert_eq "specs/_TEMPLATE.md identico a scaffold/common" "$(as_exit diff -q "$ROOT/specs/_TEMPLATE.md" "$ROOT/scaffold/common/specs/_TEMPLATE.md")" 0
assert_eq "specs/_TEMPLATE_REQUIREMENTS.md identico a scaffold/common" "$(as_exit diff -q "$ROOT/specs/_TEMPLATE_REQUIREMENTS.md" "$ROOT/scaffold/common/specs/_TEMPLATE_REQUIREMENTS.md")" 0
assert_eq "specs/_TEMPLATE_DESIGN.md identico a scaffold/common" "$(as_exit diff -q "$ROOT/specs/_TEMPLATE_DESIGN.md" "$ROOT/scaffold/common/specs/_TEMPLATE_DESIGN.md")" 0

echo "=== 2. AC-1: SPEC_ENGINE default, fallback legacy e validazione check ==="
scaffold_cfg="$(cat "$ROOT/scaffold/common/.taskflow")"
assert_contains "scaffold/common/.taskflow imposta SPEC_ENGINE=sdd" "$scaffold_cfg" "SPEC_ENGINE=sdd"

repo_cfg="$TMP/repo-cfg"
init_repo_base "$repo_cfg"
cat > "$repo_cfg/.taskflow" <<'EOF'
BASE_BRANCH=develop
REMOTE=origin
BRANCH_PREFIX=task/
PUSH=0
BRANCHES=0
AGENTIC=0
EOF
git -C "$repo_cfg" add -A && git -C "$repo_cfg" commit -qm init

help_out="$(cd "$repo_cfg" && bash tools/task.sh help)"
assert_contains "senza SPEC_ENGINE in .taskflow assume legacy" "$help_out" "SPEC_ENGINE=legacy"
assert_eq "senza SPEC_ENGINE: task.sh check passa" "$(cd "$repo_cfg" && as_exit bash tools/task.sh check)" 0
(cd "$repo_cfg" && bash tools/task.sh new-spec "Spec Retrocompatibile" >/dev/null)
assert_file "fallback legacy: manifest creato" "$repo_cfg/specs/SPEC-000-spec-retrocompatibile.md"
assert_not_exists "fallback legacy: nessuna cartella specs/SPEC-000" "$repo_cfg/specs/SPEC-000"
assert_not_contains "fallback legacy: nessun spec_engine: sdd nel manifest" "$(cat "$repo_cfg/specs/SPEC-000-spec-retrocompatibile.md")" "spec_engine:"

for eng in sdd walden legacy; do
  printf 'BASE_BRANCH=develop\nPUSH=0\nBRANCHES=0\nAGENTIC=0\nSPEC_ENGINE=%s\n' "$eng" > "$repo_cfg/.taskflow"
  assert_eq "SPEC_ENGINE=$eng accettato da check" "$(cd "$repo_cfg" && as_exit bash tools/task.sh check)" 0
done

printf 'BASE_BRANCH=develop\nPUSH=0\nBRANCHES=0\nAGENTIC=0\nSPEC_ENGINE=invalido\n' > "$repo_cfg/.taskflow"
assert_eq "SPEC_ENGINE=invalido rifiutato da check" "$(cd "$repo_cfg" && as_exit bash tools/task.sh check)" 1
bad_out="$(cd "$repo_cfg" && bash tools/task.sh check 2>&1 || true)"
assert_contains "check segnala errore su SPEC_ENGINE" "$bad_out" "SPEC_ENGINE"
assert_eq "SPEC_ENGINE=invalido rifiutato anche da new-spec" "$(cd "$repo_cfg" && as_exit bash tools/task.sh new-spec 'No')" 1

echo "=== 3. AC-2: Contenuto canonico template SDD ==="
tpl_req="$(cat "$ROOT/specs/_TEMPLATE_REQUIREMENTS.md")"
assert_contains "_TEMPLATE_REQUIREMENTS: ID R1" "$tpl_req" "R1"
assert_contains "_TEMPLATE_REQUIREMENTS: ID R1.AC1" "$tpl_req" "R1.AC1"
assert_contains "_TEMPLATE_REQUIREMENTS: EARS Ubiquitous (The system SHALL)" "$tpl_req" "The system SHALL"
assert_contains "_TEMPLATE_REQUIREMENTS: EARS Event-driven (WHEN)" "$tpl_req" "WHEN"
assert_contains "_TEMPLATE_REQUIREMENTS: EARS State-driven (WHILE)" "$tpl_req" "WHILE"
assert_contains "_TEMPLATE_REQUIREMENTS: EARS Optional (WHERE)" "$tpl_req" "WHERE"
assert_contains "_TEMPLATE_REQUIREMENTS: EARS Unwanted (IF ... THEN)" "$tpl_req" "IF "
assert_contains "_TEMPLATE_REQUIREMENTS: Acceptance check:" "$tpl_req" "Acceptance check:"
assert_contains "_TEMPLATE_REQUIREMENTS: NFR1" "$tpl_req" "NFR1"
assert_contains "_TEMPLATE_REQUIREMENTS: C1" "$tpl_req" "C1"
assert_contains "_TEMPLATE_REQUIREMENTS: sezione Fuori scopo" "$tpl_req" "## Fuori scopo"

tpl_des="$(cat "$ROOT/specs/_TEMPLATE_DESIGN.md")"
assert_contains "_TEMPLATE_DESIGN: sezione Architettura" "$tpl_des" "## Architettura"
assert_contains "_TEMPLATE_DESIGN: sezione Alternative considerate" "$tpl_des" "## Alternative considerate"
assert_contains "_TEMPLATE_DESIGN: sezione Rischi e tradeoff" "$tpl_des" "## Rischi e tradeoff"
assert_contains "_TEMPLATE_DESIGN: sezione Piano di verifica" "$tpl_des" "## Piano di verifica"
assert_contains "_TEMPLATE_DESIGN: sezione Copertura requisiti" "$tpl_des" "## Copertura requisiti"

echo "=== 4. AC-3: new-spec SDD in modalità locale (PUSH=0) e --legacy ==="
repo_local="$TMP/repo-sdd-local"
init_repo_base "$repo_local"
cp "$ROOT/scaffold/common/.taskflow" "$repo_local/.taskflow"
sed -i.bak 's/^PUSH=1/PUSH=0/; s/^BRANCHES=1/BRANCHES=0/' "$repo_local/.taskflow" && rm -f "$repo_local/.taskflow.bak"
git -C "$repo_local" add -A && git -C "$repo_local" commit -qm init

(cd "$repo_local" && bash tools/task.sh new-spec "Motore SDD Nativo" >/dev/null)
mf0="$repo_local/specs/SPEC-000-motore-sdd-nativo.md"
req0="$repo_local/specs/SPEC-000/requirements.md"
des0="$repo_local/specs/SPEC-000/design.md"
assert_file "PUSH=0 SDD: manifest creato" "$mf0"
assert_file "PUSH=0 SDD: requirements.md creato" "$req0"
assert_file "PUSH=0 SDD: design.md creato" "$des0"
assert_eq "PUSH=0 SDD: cartella tasks/SPEC-000 creata" "$([ -d "$repo_local/tasks/SPEC-000" ] && echo 1 || echo 0)" 1

mf0_body="$(cat "$mf0")"
assert_contains "manifest: spec_engine: sdd" "$mf0_body" "spec_engine: sdd"
assert_contains "manifest: phase_requirements: draft" "$mf0_body" "phase_requirements: draft"
assert_contains "manifest: phase_design: draft" "$mf0_body" "phase_design: draft"
assert_contains "manifest: phase_tasks: draft" "$mf0_body" "phase_tasks: draft"

req0_body="$(cat "$req0")"
assert_contains "requirements.md: ID SPEC-000 sostituito" "$req0_body" "# SPEC-000 — Motore SDD Nativo"
assert_not_contains "requirements.md: nessun segnaposto {{ID}} residuo" "$req0_body" "{{ID}}"
assert_not_contains "requirements.md: nessun segnaposto {{TITLE}} residuo" "$req0_body" "{{TITLE}}"

des0_body="$(cat "$des0")"
assert_contains "design.md: ID SPEC-000 sostituito" "$des0_body" "# SPEC-000 — Motore SDD Nativo"
assert_not_contains "design.md: nessun segnaposto {{ID}} residuo" "$des0_body" "{{ID}}"
assert_eq "PUSH=0 SDD: check passa" "$(cd "$repo_local" && as_exit bash tools/task.sh check)" 0

(cd "$repo_local" && bash tools/task.sh new-spec "Spec Singola" --legacy >/dev/null)
mf1="$repo_local/specs/SPEC-001-spec-singola.md"
assert_file "PUSH=0 --legacy: manifest creato" "$mf1"
assert_not_exists "PUSH=0 --legacy: nessuna cartella specs/SPEC-001" "$repo_local/specs/SPEC-001"
assert_not_contains "PUSH=0 --legacy: nessun spec_engine: sdd" "$(cat "$mf1")" "spec_engine:"
assert_not_contains "PUSH=0 --legacy: nessun phase_requirements" "$(cat "$mf1")" "phase_requirements:"

# Fallback inline quando i file _TEMPLATE_REQUIREMENTS.md / _TEMPLATE_DESIGN.md mancano nel repo
rm -f "$repo_local/specs/_TEMPLATE_REQUIREMENTS.md" "$repo_local/specs/_TEMPLATE_DESIGN.md"
(cd "$repo_local" && bash tools/task.sh new-spec "Senza Template Su Disco" >/dev/null)
assert_file "fallback senza template: manifest SPEC-002 creato" "$repo_local/specs/SPEC-002-senza-template-su-disco.md"
assert_file "fallback senza template: requirements.md creato" "$repo_local/specs/SPEC-002/requirements.md"
assert_file "fallback senza template: design.md creato" "$repo_local/specs/SPEC-002/design.md"
assert_contains "fallback senza template: requirements.md contiene R1.AC1" "$(cat "$repo_local/specs/SPEC-002/requirements.md")" "R1.AC1"
assert_contains "fallback senza template: design.md contiene Copertura requisiti" "$(cat "$repo_local/specs/SPEC-002/design.md")" "## Copertura requisiti"

echo "=== 5. AC-3: new-spec SDD in transazione atomica (PUSH_META=1), board e check --staged ==="
BARE="$TMP/remote.git"
git init -q --bare -b develop "$BARE"
clone_remote() {
  git clone -q "$BARE" "$1" 2>/dev/null
  git -C "$1" config user.name Test
  git -C "$1" config user.email test@example.invalid
  git -C "$1" config commit.gpgsign false
}
clone_remote "$TMP/seed"
(
  cd "$TMP/seed"
  mkdir -p tools specs tasks
  cp "$ROOT/tools/task.sh" tools/task.sh
  chmod +x tools/task.sh
  cp "$ROOT/scaffold/common/.taskflow" .taskflow
  cp "$ROOT/specs/_TEMPLATE.md" specs/_TEMPLATE.md
  cp "$ROOT/specs/_TEMPLATE_REQUIREMENTS.md" specs/_TEMPLATE_REQUIREMENTS.md
  cp "$ROOT/specs/_TEMPLATE_DESIGN.md" specs/_TEMPLATE_DESIGN.md
  cp "$ROOT/tasks/_TEMPLATE.md" tasks/_TEMPLATE.md
  touch tasks/.gitkeep
  git add -A && git commit -qm "chore: init sdd"
  git push -q -u origin develop
)
clone_remote "$TMP/a"
clone_remote "$TMP/b"

(cd "$TMP/a" && bash tools/task.sh new-spec "Spec Atomica A" >/dev/null)
commit_files_a="$(git -C "$TMP/a" diff-tree --no-commit-id --name-only -r HEAD | sort)"
assert_contains "PUSH=1 transact: committa manifest SPEC-000" "$commit_files_a" "specs/SPEC-000-spec-atomica-a.md"
assert_contains "PUSH=1 transact: committa requirements.md" "$commit_files_a" "specs/SPEC-000/requirements.md"
assert_contains "PUSH=1 transact: committa design.md" "$commit_files_a" "specs/SPEC-000/design.md"
assert_eq "PUSH=1 transact: working tree pulito dopo new-spec" "$(git -C "$TMP/a" status --porcelain)" ""
assert_eq "PUSH=1 transact: new-task subito dopo funziona" "$(cd "$TMP/a" && as_exit bash tools/task.sh new-task SPEC-000 'Primo task')" 0

# Clone B indietro rispetto al remoto: retry atomico assegna SPEC-001 + specs/SPEC-001/{requirements,design}.md
(cd "$TMP/b" && bash tools/task.sh new-spec "Spec Atomica B" >/dev/null)
assert_file "clone B concorrente: SPEC-000 di A presente" "$TMP/b/specs/SPEC-000-spec-atomica-a.md"
assert_file "clone B concorrente: SPEC-001 manifest" "$TMP/b/specs/SPEC-001-spec-atomica-b.md"
assert_file "clone B concorrente: SPEC-001 requirements.md" "$TMP/b/specs/SPEC-001/requirements.md"
assert_file "clone B concorrente: SPEC-001 design.md" "$TMP/b/specs/SPEC-001/design.md"
assert_eq "clone B concorrente: working tree pulito" "$(git -C "$TMP/b" status --porcelain)" ""
assert_eq "clone B == remoto" "$(git -C "$TMP/b" rev-parse HEAD)" "$(git --git-dir="$BARE" rev-parse develop)"

# Clone B crea una spec --legacy anche con SPEC_ENGINE=sdd e PUSH=1
(cd "$TMP/b" && bash tools/task.sh new-spec "Spec Legacy Remota" --legacy >/dev/null)
commit_files_legacy="$(git -C "$TMP/b" diff-tree --no-commit-id --name-only -r HEAD)"
assert_eq "PUSH=1 --legacy: un solo file nel commit" "$(printf '%s\n' "$commit_files_legacy" | wc -l | tr -d ' ')" 1
assert_eq "PUSH=1 --legacy: file esatto" "$commit_files_legacy" "specs/SPEC-002-spec-legacy-remota.md"
assert_not_exists "PUSH=1 --legacy: nessuna directory specs/SPEC-002" "$TMP/b/specs/SPEC-002"

# board --json non genera spec fantasma per requirements.md / design.md
bjson="$(cd "$TMP/b" && bash tools/task.sh board --json)"
spec_ids="$(BOARD_JSON="$bjson" python3 - <<'PY'
import json, os
d = json.loads(os.environ["BOARD_JSON"])
print(",".join(sorted(s["id"] for s in d["specs"])))
PY
)"
assert_eq "board --json: solo manifest reali (nessuna spec fantasma SDD)" "$spec_ids" "SPEC-000,SPEC-001,SPEC-002"

# check --staged: consente modifiche a requirements.md in bozza, blocca dopo freeze
printf '\n- nota in bozza\n' >> "$TMP/b/specs/SPEC-000/requirements.md"
git -C "$TMP/b" add specs/SPEC-000/requirements.md
assert_eq "check --staged: modifica requirements.md consentita mentre SPEC-000 è draft" "$(cd "$TMP/b" && as_exit bash tools/task.sh check --staged)" 0
git -C "$TMP/b" commit -qm "spec: aggiorna bozza requirements" && git -C "$TMP/b" push -q origin develop

(cd "$TMP/b" && bash tools/task.sh freeze SPEC-000 >/dev/null)
printf '\n- modifica post-freeze\n' >> "$TMP/b/specs/SPEC-000/requirements.md"
git -C "$TMP/b" add specs/SPEC-000/requirements.md
assert_eq "check --staged: modifica requirements.md bloccata dopo freeze" "$(cd "$TMP/b" && as_exit bash tools/task.sh check --staged)" 1
git -C "$TMP/b" restore --source=HEAD --staged --worktree -- specs/SPEC-000/requirements.md
assert_eq "check finale pulito su repo SDD remoto" "$(cd "$TMP/b" && as_exit bash tools/task.sh check)" 0

echo
fails="$(grep -c '^FAIL$' "$RESULTS" || true)"
total="$(wc -l < "$RESULTS" | tr -d ' ')"
echo "Totale: $total, falliti: $fails"
[ "$fails" = 0 ]
