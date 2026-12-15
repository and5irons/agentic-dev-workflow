#!/usr/bin/env bash
# Suite isolata per SPEC-042 (T-042-01 + T-042-02):
# SPEC_ENGINE=sdd|walden|legacy, template SDD, new-spec, validate-spec, approve-phase e gate SDD in freeze/check.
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

(cd "$TMP/b" && bash tools/task.sh freeze SPEC-000 --skip-sdd-check "test check staged" >/dev/null)
printf '\n- modifica post-freeze\n' >> "$TMP/b/specs/SPEC-000/requirements.md"
git -C "$TMP/b" add specs/SPEC-000/requirements.md
assert_eq "check --staged: modifica requirements.md bloccata dopo freeze" "$(cd "$TMP/b" && as_exit bash tools/task.sh check --staged)" 1
git -C "$TMP/b" restore --source=HEAD --staged --worktree -- specs/SPEC-000/requirements.md
assert_eq "check finale pulito su repo SDD remoto" "$(cd "$TMP/b" && as_exit bash tools/task.sh check)" 0

echo "=== 6. T-042-02 AC-1: validate-spec [--json] (EARS, Acceptance check, duplicati, design, covers) ==="
repo_val="$TMP/repo-sdd-val"
init_repo_base "$repo_val"
cat > "$repo_val/.taskflow" <<'EOF'
BASE_BRANCH=develop
REMOTE=origin
BRANCH_PREFIX=task/
PUSH=0
BRANCHES=0
AGENTIC=0
SPEC_ENGINE=sdd
EOF
git -C "$repo_val" add -A && git -C "$repo_val" commit -qm init

(cd "$repo_val" && bash tools/task.sh new-spec "Validazione SDD" >/dev/null)
# Scrive requirements.md con tutte e 5 le forme EARS e varianti case-insensitive
cat > "$repo_val/specs/SPEC-000/requirements.md" <<'EOF'
# SPEC-000 — Validazione SDD · Requisiti

## Requisiti funzionali

### R1 — Forme EARS
- **R1.AC1**: The system SHALL persist every record atomically.
  - Acceptance check: `bash tests/r1-ac1.sh`
- **R1.AC2**: WHEN a client sends a valid request, the system shall return HTTP 200.
  - Acceptance check: `bash tests/r1-ac2.sh`
- **R1.AC3**: WHILE maintenance mode is active, The System SHALL reject write operations.
  - Acceptance check: `bash tests/r1-ac3.sh`
- **R1.AC4**: WHERE --json is specified, the system SHALL emit valid JSON on stdout.
  - Acceptance check: `bash tests/r1-ac4.sh`
- **R1.AC5**: IF input is malformed, then the system shall exit with a non-zero code.
  - Acceptance check: `bash tests/r1-ac5.sh`
EOF
cat > "$repo_val/specs/SPEC-000/design.md" <<'EOF'
# SPEC-000 — Validazione SDD · Design

## Architettura
Modulo validatore Python invocato da task.sh.

## Alternative considerate
| Alternativa | Pro | Contro | Esito |
|---|---|---|---|
| Python3 inline | Zero dipendenze | Serve python3 | Adottata |

## Rischi e tradeoff
- Retrocompatibilità garantita per spec legacy.

## Piano di verifica
- Eseguire `bash tests/test-sdd-spec-phases.sh`.

## Copertura requisiti
| Requisito / AC | Scelta di design / componente | Verifica prevista |
|---|---|---|
| R1.AC1 | Parser EARS | test-sdd-spec-phases.sh |
| R1.AC2 | Parser EARS | test-sdd-spec-phases.sh |
| R1.AC3 | Parser EARS | test-sdd-spec-phases.sh |
| R1.AC4 | Output JSON | test-sdd-spec-phases.sh |
| R1.AC5 | Gestione errori | test-sdd-spec-phases.sh |
EOF

val_txt="$(cd "$repo_val" && bash tools/task.sh validate-spec SPEC-000)"
assert_eq "validate-spec valida (5 forme EARS + case-insensitive): exit 0" "$?" 0
assert_contains "validate-spec testo: esito positivo" "$val_txt" "validazione SDD superata"

val_json="$(cd "$repo_val" && bash tools/task.sh validate-spec SPEC-000 --json)"
assert_eq "validate-spec --json valido: exit 0" "$?" 0
val_json_check="$(VAL_JSON="$val_json" python3 - <<'PY'
import json, os
d = json.loads(os.environ["VAL_JSON"])
assert d["ok"] is True
assert d["spec"] == "SPEC-000"
assert d["phases"]["requirements"]["acs"] == ["R1.AC1", "R1.AC2", "R1.AC3", "R1.AC4", "R1.AC5"]
assert len(d["phases"]["design"]["sections"]) == 5
assert d["errors"] == []
print("VALID_JSON_OK")
PY
)"
assert_eq "validate-spec --json: struttura completa e 5 AC" "$val_json_check" "VALID_JSON_OK"

# Copertura in design tramite requisito padre R1
cp "$repo_val/specs/SPEC-000/design.md" "$TMP/design-valid.bak"
cat > "$repo_val/specs/SPEC-000/design.md" <<'EOF'
# SPEC-000 — Design
## Architettura
A
## Alternative considerate
B
## Rischi e tradeoff
C
## Piano di verifica
D
## Copertura requisiti
| Requisito | Componente | Test |
|---|---|---|
| R1 | Core | suite |
EOF
assert_eq "validate-spec: tabella design che cita requisito padre R1 passa" "$(cd "$repo_val" && as_exit bash tools/task.sh validate-spec SPEC-000)" 0
cp "$TMP/design-valid.bak" "$repo_val/specs/SPEC-000/design.md"

# Difetto: EARS invalida (IF senza THEN, SHOULD, prosa italiana, trigger vuoto)
cp "$repo_val/specs/SPEC-000/requirements.md" "$TMP/req-valid.bak"
cat > "$repo_val/specs/SPEC-000/requirements.md" <<'EOF'
# SPEC-000
- **R1.AC1**: IF error occurs, the system SHALL log it.
  - Acceptance check: `test 1`
- **R1.AC2**: The system SHOULD handle requests.
  - Acceptance check: `test 2`
- **R1.AC3**: Il sistema deve fare qualcosa.
  - Acceptance check: `test 3`
- **R1.AC4**: WHEN , the system SHALL fail.
  - Acceptance check: `test 4`
- **R1.AC5**: The system SHALL
  - Acceptance check: `test 5`
EOF
rc_ears=0
bad_ears_json="$(cd "$repo_val" && bash tools/task.sh validate-spec SPEC-000 --json)" || rc_ears=$?
assert_eq "validate-spec EARS invalida: exit non-zero" "$([ "$rc_ears" -ne 0 ] && echo 1 || echo 0)" 1
ears_err_count="$(VAL_JSON="$bad_ears_json" python3 - <<'PY'
import json, os
d = json.loads(os.environ["VAL_JSON"])
assert d["ok"] is False
print(sum(1 for e in d["errors"] if "sintassi EARS" in e))
PY
)"
assert_eq "validate-spec EARS invalida: segnala tutti e 5 gli AC errati" "$ears_err_count" 5

# Difetto: Acceptance check mancante o vuoto
cat > "$repo_val/specs/SPEC-000/requirements.md" <<'EOF'
# SPEC-000
- **R1.AC1**: The system SHALL do X.
- **R1.AC2**: The system SHALL do Y.
  - Acceptance check:
EOF
rc_chk=0
bad_chk_out="$(cd "$repo_val" && bash tools/task.sh validate-spec SPEC-000)" || rc_chk=$?
assert_eq "validate-spec Acceptance check mancante/vuoto: exit non-zero" "$([ "$rc_chk" -ne 0 ] && echo 1 || echo 0)" 1
assert_contains "validate-spec segnala Acceptance check per R1.AC1" "$bad_chk_out" "R1.AC1"
assert_contains "validate-spec segnala Acceptance check per R1.AC2" "$bad_chk_out" "R1.AC2"

# Difetto: ID AC duplicati
cat > "$repo_val/specs/SPEC-000/requirements.md" <<'EOF'
# SPEC-000
- **R1.AC1**: The system SHALL do X.
  - Acceptance check: `test 1`
- **R1.AC1**: The system SHALL do Y.
  - Acceptance check: `test 2`
EOF
rc_dup=0
bad_dup_out="$(cd "$repo_val" && bash tools/task.sh validate-spec SPEC-000)" || rc_dup=$?
assert_eq "validate-spec AC duplicato: exit non-zero" "$([ "$rc_dup" -ne 0 ] && echo 1 || echo 0)" 1
assert_contains "validate-spec segnala ID AC duplicato" "$bad_dup_out" "duplicato: R1.AC1"

# Difetto: nessun R*.AC* (solo blockquote)
cat > "$repo_val/specs/SPEC-000/requirements.md" <<'EOF'
# SPEC-000
> - **R1.AC1**: The system SHALL ignore blockquotes.
EOF
assert_eq "validate-spec senza R*.AC* reali: exit non-zero" "$(cd "$repo_val" && as_exit bash tools/task.sh validate-spec SPEC-000)" 1

# Ripristina requirements valido e testa difetti design.md
cp "$TMP/req-valid.bak" "$repo_val/specs/SPEC-000/requirements.md"
cat > "$repo_val/specs/SPEC-000/design.md" <<'EOF'
# SPEC-000
## Architettura
Solo architettura.
## Copertura requisiti
Nessuna tabella qui.
EOF
rc_des=0
bad_des_json="$(cd "$repo_val" && bash tools/task.sh validate-spec SPEC-000 --json)" || rc_des=$?
assert_eq "validate-spec design incompleto: exit non-zero" "$([ "$rc_des" -ne 0 ] && echo 1 || echo 0)" 1
des_check="$(VAL_JSON="$bad_des_json" python3 - <<'PY'
import json, os
d = json.loads(os.environ["VAL_JSON"])
assert d["ok"] is False
missing = d["phases"]["design"]["missing_sections"]
assert "Alternative considerate" in missing
assert "Rischi e tradeoff" in missing
assert "Piano di verifica" in missing
assert any("tabella Markdown" in e for e in d["errors"])
print("DESIGN_ERR_OK")
PY
)"
assert_eq "validate-spec --json segnala sezioni mancanti e tabella assente" "$des_check" "DESIGN_ERR_OK"

# Difetto: tabella di copertura che omette R1.AC5
cat > "$repo_val/specs/SPEC-000/design.md" <<'EOF'
# SPEC-000
## Architettura
A
## Alternative considerate
B
## Rischi e tradeoff
C
## Piano di verifica
D
## Copertura requisiti
| AC | Design | Verifica |
|---|---|---|
| R1.AC1 | x | y |
| R1.AC2 | x | y |
| R1.AC3 | x | y |
| R1.AC4 | x | y |
EOF
rc_cov=0
bad_cov_out="$(cd "$repo_val" && bash tools/task.sh validate-spec SPEC-000)" || rc_cov=$?
assert_eq "validate-spec design tabella incompleta: exit non-zero" "$([ "$rc_cov" -ne 0 ] && echo 1 || echo 0)" 1
assert_contains "validate-spec segnala R1.AC5 assente in tabella design" "$bad_cov_out" "R1.AC5"

# Ripristina design valido e testa covers: non esistente in un task
cp "$TMP/design-valid.bak" "$repo_val/specs/SPEC-000/design.md"
(cd "$repo_val" && bash tools/task.sh new-task SPEC-000 "Task con covers invalido" >/dev/null)
tf_val="$(find "$repo_val/tasks/SPEC-000" -name 'T-000-01-*.md' | head -1)"
python3 - "$tf_val" <<'PY'
from pathlib import Path
import sys
p = Path(sys.argv[1])
p.write_text(p.read_text().replace("depends_on:", "covers: R1.AC1, R9.AC9\ndepends_on:"))
PY
rc_badcov=0
bad_task_cov="$(cd "$repo_val" && bash tools/task.sh validate-spec SPEC-000)" || rc_badcov=$?
assert_eq "validate-spec covers: inesistente: exit non-zero" "$([ "$rc_badcov" -ne 0 ] && echo 1 || echo 0)" 1
assert_contains "validate-spec segnala R9.AC9 inesistente" "$bad_task_cov" "R9.AC9"

# Spec inesistente con --json restituisce JSON valido ed exit non-zero
rc_nospec=0
nospec_json="$(cd "$repo_val" && bash tools/task.sh validate-spec SPEC-999 --json)" || rc_nospec=$?
assert_eq "validate-spec SPEC-999 --json: exit non-zero" "$([ "$rc_nospec" -ne 0 ] && echo 1 || echo 0)" 1
nospec_ok="$(VAL_JSON="$nospec_json" python3 - <<'PY'
import json, os
d = json.loads(os.environ["VAL_JSON"])
print("OK" if d["ok"] is False and d["spec"] == "SPEC-999" else "BAD")
PY
)"
assert_eq "validate-spec SPEC-999 --json: JSON valido con ok=false" "$nospec_ok" "OK"

echo "=== 7. T-042-02 AC-2: approve-phase (identità persona, ordine, validazione, transact) ==="
BARE2="$TMP/remote-sdd2.git"
git init -q --bare -b develop "$BARE2"
clone_remote2() {
  git clone -q "$BARE2" "$1" 2>/dev/null
  git -C "$1" config user.name Test
  git -C "$1" config user.email test@example.invalid
  git -C "$1" config commit.gpgsign false
}
clone_remote2 "$TMP/sdd2-seed"
(
  cd "$TMP/sdd2-seed"
  mkdir -p tools specs tasks
  cp "$ROOT/tools/task.sh" tools/task.sh
  chmod +x tools/task.sh
  cp "$ROOT/scaffold/common/.taskflow" .taskflow
  cp "$ROOT/specs/_TEMPLATE.md" specs/_TEMPLATE.md
  cp "$ROOT/specs/_TEMPLATE_REQUIREMENTS.md" specs/_TEMPLATE_REQUIREMENTS.md
  cp "$ROOT/specs/_TEMPLATE_DESIGN.md" specs/_TEMPLATE_DESIGN.md
  cp "$ROOT/tasks/_TEMPLATE.md" tasks/_TEMPLATE.md
  touch tasks/.gitkeep
  git add -A && git commit -qm "chore: init sdd2"
  git push -q -u origin develop
)
clone_remote2 "$TMP/sdd2"

(cd "$TMP/sdd2" && TASKFLOW_ME="andrea@mac" bash tools/task.sh new-spec "Flusso Approvazione Fasi" >/dev/null)
mf_ap="$TMP/sdd2/specs/SPEC-000-flusso-approvazione-fasi.md"

# Identità agente rifiutata (contiene /agente)
assert_eq "approve-phase rifiuta identità agente (con /agente)" "$(cd "$TMP/sdd2" && TASKFLOW_ME="andrea/worker-1@mac" as_exit bash tools/task.sh approve-phase SPEC-000 requirements)" 1
assert_contains "approve-phase fallito non modifica phase_requirements" "$(cat "$mf_ap")" "phase_requirements: draft"

# Ordine forzato: design prima di requirements fallisce, tasks prima di design fallisce
assert_eq "approve-phase design prima di requirements fallisce" "$(cd "$TMP/sdd2" && TASKFLOW_ME="andrea@mac" as_exit bash tools/task.sh approve-phase SPEC-000 design)" 1
assert_eq "approve-phase tasks prima di design fallisce" "$(cd "$TMP/sdd2" && TASKFLOW_ME="andrea@mac" as_exit bash tools/task.sh approve-phase SPEC-000 tasks)" 1

# Validazione su requirements: rompe EARS -> approve-phase requirements fallisce
cp "$TMP/sdd2/specs/SPEC-000/requirements.md" "$TMP/sdd2-req.bak"
printf '# SPEC-000\n- **R1.AC1**: testo non EARS.\n' > "$TMP/sdd2/specs/SPEC-000/requirements.md"
git -C "$TMP/sdd2" add specs/SPEC-000/requirements.md && git -C "$TMP/sdd2" commit -qm "test: req rotto" && git -C "$TMP/sdd2" push -q origin develop
assert_eq "approve-phase requirements fallisce con requirements.md invalido" "$(cd "$TMP/sdd2" && TASKFLOW_ME="andrea@mac" as_exit bash tools/task.sh approve-phase SPEC-000 requirements)" 1
cp "$TMP/sdd2-req.bak" "$TMP/sdd2/specs/SPEC-000/requirements.md"
git -C "$TMP/sdd2" add specs/SPEC-000/requirements.md && git -C "$TMP/sdd2" commit -qm "test: req valido" && git -C "$TMP/sdd2" push -q origin develop

# Approva requirements con persona (PUSH_META=1 transact)
assert_eq "approve-phase requirements riesce con persona" "$(cd "$TMP/sdd2" && TASKFLOW_ME="andrea@mac" as_exit bash tools/task.sh approve-phase SPEC-000 requirements)" 0
assert_contains "manifest aggiornato: phase_requirements: approved" "$(cat "$mf_ap")" "phase_requirements: approved"
assert_eq "approve-phase transact: remoto allineato dopo requirements" "$(git -C "$TMP/sdd2" rev-parse HEAD)" "$(git --git-dir="$BARE2" rev-parse develop)"
assert_eq "approve-phase transact: working tree pulito" "$(git -C "$TMP/sdd2" status --porcelain)" ""
# Idempotenza
assert_eq "approve-phase requirements idempotente" "$(cd "$TMP/sdd2" && TASKFLOW_ME="andrea@mac" as_exit bash tools/task.sh approve-phase SPEC-000 requirements)" 0

# Ancora impossibile approvare tasks senza design approved
assert_eq "approve-phase tasks prima di design fallisce anche con requirements approved" "$(cd "$TMP/sdd2" && TASKFLOW_ME="andrea@mac" as_exit bash tools/task.sh approve-phase SPEC-000 tasks)" 1

# Approva design
assert_eq "approve-phase design riesce dopo requirements" "$(cd "$TMP/sdd2" && TASKFLOW_ME="andrea@mac" as_exit bash tools/task.sh approve-phase SPEC-000 design)" 0
assert_contains "manifest aggiornato: phase_design: approved" "$(cat "$mf_ap")" "phase_design: approved"

# Approva tasks: fallisce senza alcun task
assert_eq "approve-phase tasks fallisce con 0 task" "$(cd "$TMP/sdd2" && TASKFLOW_ME="andrea@mac" as_exit bash tools/task.sh approve-phase SPEC-000 tasks)" 1

# Crea task con covers invalido -> approve-phase tasks fallisce
(cd "$TMP/sdd2" && TASKFLOW_ME="andrea@mac" bash tools/task.sh new-task SPEC-000 "Task uno" >/dev/null)
tf_sdd2_1="$(find "$TMP/sdd2/tasks/SPEC-000" -name 'T-000-01-*.md' | head -1)"
python3 - "$tf_sdd2_1" <<'PY'
from pathlib import Path
import sys
p = Path(sys.argv[1])
p.write_text(p.read_text().replace("depends_on:", "covers: R1.AC99\ndepends_on:"))
PY
git -C "$TMP/sdd2" add "$tf_sdd2_1" && git -C "$TMP/sdd2" commit -qm "test: covers invalido" && git -C "$TMP/sdd2" push -q origin develop
assert_eq "approve-phase tasks fallisce se covers: punta ad AC inesistente" "$(cd "$TMP/sdd2" && TASKFLOW_ME="andrea@mac" as_exit bash tools/task.sh approve-phase SPEC-000 tasks)" 1

# Corregge covers su R1.AC1 (copertura parziale: AC2 ancora scoperto) -> approve-phase tasks riesce
python3 - "$tf_sdd2_1" <<'PY'
from pathlib import Path
import sys
p = Path(sys.argv[1])
p.write_text(p.read_text().replace("covers: R1.AC99", "covers: R1.AC1"))
PY
git -C "$TMP/sdd2" add "$tf_sdd2_1" && git -C "$TMP/sdd2" commit -qm "test: covers parziale R1.AC1" && git -C "$TMP/sdd2" push -q origin develop
assert_eq "approve-phase tasks riesce con task esistente e covers valido" "$(cd "$TMP/sdd2" && TASKFLOW_ME="andrea@mac" as_exit bash tools/task.sh approve-phase SPEC-000 tasks)" 0
assert_contains "manifest aggiornato: phase_tasks: approved" "$(cat "$mf_ap")" "phase_tasks: approved"
assert_eq "approve-phase transact: remoto allineato dopo tasks" "$(git -C "$TMP/sdd2" rev-parse HEAD)" "$(git --git-dir="$BARE2" rev-parse develop)"

echo "=== 8. T-042-02 AC-3: freeze SDD (blocco fasi/copertura, successo, --skip-sdd-check, --target, legacy) ==="
# Tutte e 3 le fasi approvate, ma R1.AC2 non coperto -> freeze bloccato!
rc_frz_cov=0
frz_cov_out="$(cd "$TMP/sdd2" && TASKFLOW_ME="andrea@mac" bash tools/task.sh freeze SPEC-000 2>&1)" || rc_frz_cov=$?
assert_eq "freeze SDD bloccato se manca copertura AC (R1.AC2)" "$([ "$rc_frz_cov" -ne 0 ] && echo 1 || echo 0)" 1
assert_contains "freeze SDD segnala R1.AC2 scoperto" "$frz_cov_out" "R1.AC2"
assert_contains "freeze bloccato mantiene status: draft" "$(cat "$mf_ap")" "status: draft"

# Aggiunge secondo task che copre R1.AC2 -> freeze riesce!
(cd "$TMP/sdd2" && TASKFLOW_ME="andrea@mac" bash tools/task.sh new-task SPEC-000 "Task due" >/dev/null)
tf_sdd2_2="$(find "$TMP/sdd2/tasks/SPEC-000" -name 'T-000-02-*.md' | head -1)"
python3 - "$tf_sdd2_2" <<'PY'
from pathlib import Path
import sys
p = Path(sys.argv[1])
p.write_text(p.read_text().replace("depends_on:", "covers: R1.AC2\ndepends_on:"))
PY
git -C "$TMP/sdd2" add "$tf_sdd2_2" && git -C "$TMP/sdd2" commit -qm "test: copre R1.AC2" && git -C "$TMP/sdd2" push -q origin develop
assert_eq "freeze SDD riesce con fasi approved e copertura 100% AC" "$(cd "$TMP/sdd2" && TASKFLOW_ME="andrea@mac" as_exit bash tools/task.sh freeze SPEC-000)" 0
assert_contains "freeze SDD: status: frozen" "$(cat "$mf_ap")" "status: frozen"
assert_eq "check passa dopo freeze SDD completo" "$(cd "$TMP/sdd2" && as_exit bash tools/task.sh check)" 0

# Seconda spec SDD senza fasi approvate: freeze bloccato; bypass con --skip-sdd-check vuoto rifiutato; bypass con motivo + --target riesce
(cd "$TMP/sdd2" && TASKFLOW_ME="andrea@mac" bash tools/task.sh new-spec "Spec Bypass Corsia" >/dev/null)
(cd "$TMP/sdd2" && TASKFLOW_ME="andrea@mac" bash tools/task.sh new-task SPEC-001 "Task bypass" >/dev/null)
mf_bp="$TMP/sdd2/specs/SPEC-001-spec-bypass-corsia.md"

rc_frz_ph=0
frz_ph_out="$(cd "$TMP/sdd2" && TASKFLOW_ME="andrea@mac" bash tools/task.sh freeze SPEC-001 2>&1)" || rc_frz_ph=$?
assert_eq "freeze SDD bloccato senza fasi approved" "$([ "$rc_frz_ph" -ne 0 ] && echo 1 || echo 0)" 1
assert_contains "freeze SDD segnala fase requirements non approvata" "$frz_ph_out" "requirements"
assert_eq "freeze --skip-sdd-check con motivo vuoto rifiutato" "$(cd "$TMP/sdd2" && TASKFLOW_ME="andrea@mac" as_exit bash tools/task.sh freeze SPEC-001 --skip-sdd-check '   ')" 1

assert_eq "freeze SDD con --skip-sdd-check + --target futura riesce" "$(cd "$TMP/sdd2" && TASKFLOW_ME="andrea@mac" as_exit bash tools/task.sh freeze SPEC-001 --target futura --skip-sdd-check 'urgenza rilascio')" 0
mf_bp_body="$(cat "$mf_bp")"
assert_contains "bypass freeze: status: frozen" "$mf_bp_body" "status: frozen"
assert_contains "bypass freeze: target: futura" "$mf_bp_body" "target: futura"
assert_contains "bypass freeze: lane_branch impostato" "$mf_bp_body" "lane_branch: lane/SPEC-001-spec-bypass-corsia"
assert_contains "bypass freeze: motivo nel frontmatter sdd_check_skipped" "$mf_bp_body" "sdd_check_skipped: urgenza rilascio"
assert_contains "bypass freeze: motivo nel log del manifest" "$mf_bp_body" "skip-sdd-check: urgenza rilascio"
assert_eq "check passa su spec SDD congelata con --skip-sdd-check" "$(cd "$TMP/sdd2" && as_exit bash tools/task.sh check)" 0

# Ordine inverso: --skip-sdd-check prima di --target
(cd "$TMP/sdd2" && TASKFLOW_ME="andrea@mac" bash tools/task.sh new-spec "Spec Bypass Ordine Inverso" >/dev/null)
(cd "$TMP/sdd2" && TASKFLOW_ME="andrea@mac" bash tools/task.sh new-task SPEC-002 "Task inv" >/dev/null)
assert_eq "freeze SDD con --skip-sdd-check prima di --target 2.0 riesce" "$(cd "$TMP/sdd2" && TASKFLOW_ME="andrea@mac" as_exit bash tools/task.sh freeze SPEC-002 --skip-sdd-check 'hotfix v2' --target 2.0)" 0
assert_contains "bypass ordine inverso: target 2.0" "$(cat "$TMP/sdd2/specs/SPEC-002-spec-bypass-ordine-inverso.md")" "target: 2.0"

# Spec --legacy in repo SDD si congela senza fasi né covers:
(cd "$TMP/sdd2" && TASKFLOW_ME="andrea@mac" bash tools/task.sh new-spec "Spec Legacy Nel Repo SDD" --legacy >/dev/null)
(cd "$TMP/sdd2" && TASKFLOW_ME="andrea@mac" bash tools/task.sh new-task SPEC-003 "Task legacy" >/dev/null)
assert_eq "approve-phase rifiuta spec legacy" "$(cd "$TMP/sdd2" && TASKFLOW_ME="andrea@mac" as_exit bash tools/task.sh approve-phase SPEC-003 requirements)" 1
assert_eq "freeze su spec --legacy riesce senza gate SDD" "$(cd "$TMP/sdd2" && TASKFLOW_ME="andrea@mac" as_exit bash tools/task.sh freeze SPEC-003)" 0
assert_eq "check passa su repo con SDD + bypass + legacy" "$(cd "$TMP/sdd2" && as_exit bash tools/task.sh check)" 0

echo "=== 9. T-042-02 AC-4: check su repo misto SDD + legacy e sul repository reale ==="
repo_mix="$TMP/repo-sdd-mix"
init_repo_base "$repo_mix"
cat > "$repo_mix/.taskflow" <<'EOF'
BASE_BRANCH=develop
REMOTE=origin
BRANCH_PREFIX=task/
PUSH=0
BRANCHES=0
AGENTIC=0
SPEC_ENGINE=sdd
EOF
git -C "$repo_mix" add -A && git -C "$repo_mix" commit -qm init

# SPEC-000 storica legacy congelata (senza spec_engine né specs/SPEC-000/)
(cd "$repo_mix" && TASKFLOW_ME="andrea@mac" bash tools/task.sh new-spec "Storica Legacy" --legacy >/dev/null)
(cd "$repo_mix" && TASKFLOW_ME="andrea@mac" bash tools/task.sh new-task SPEC-000 "Task storico" >/dev/null)
(cd "$repo_mix" && TASKFLOW_ME="andrea@mac" bash tools/task.sh freeze SPEC-000 >/dev/null)

# SPEC-001 SDD attiva valida in draft
(cd "$repo_mix" && TASKFLOW_ME="andrea@mac" bash tools/task.sh new-spec "SDD Attiva" >/dev/null)
assert_eq "check su repo misto (legacy frozen + SDD draft valida) passa" "$(cd "$repo_mix" && as_exit bash tools/task.sh check)" 0

# Corrompe EARS nella spec SDD attiva -> check fallisce
cp "$repo_mix/specs/SPEC-001/requirements.md" "$TMP/mix-req.bak"
printf '# SPEC-001\n- **R1.AC1**: nessuna sintassi EARS.\n' > "$repo_mix/specs/SPEC-001/requirements.md"
assert_eq "check rileva EARS invalida in spec SDD attiva" "$(cd "$repo_mix" && as_exit bash tools/task.sh check)" 1
cp "$TMP/mix-req.bak" "$repo_mix/specs/SPEC-001/requirements.md"

# Ordine fasi corrotto nel manifest (phase_design: approved senza phase_requirements: approved) -> check fallisce
mf_mix="$repo_mix/specs/SPEC-001-sdd-attiva.md"
cp "$mf_mix" "$TMP/mix-mf.bak"
python3 - "$mf_mix" <<'PY'
from pathlib import Path
import sys
p = Path(sys.argv[1])
p.write_text(p.read_text().replace("phase_design: draft", "phase_design: approved"))
PY
assert_eq "check rileva ordine fasi invalido nel manifest SDD" "$(cd "$repo_mix" && as_exit bash tools/task.sh check)" 1
cp "$TMP/mix-mf.bak" "$mf_mix"

# Spec SDD forzata a status: frozen senza fasi approved / senza copertura -> check fallisce
python3 - "$mf_mix" <<'PY'
from pathlib import Path
import sys
p = Path(sys.argv[1])
t = p.read_text().replace("status: draft", "status: frozen").replace("frozen_at:", "frozen_at: 2026-12-14T17:00Z")
p.write_text(t)
PY
assert_eq "check rileva spec SDD frozen senza fasi/copertura (e senza bypass)" "$(cd "$repo_mix" && as_exit bash tools/task.sh check)" 1
cp "$TMP/mix-mf.bak" "$mf_mix"

# approve-phase in modalità locale PUSH=0
assert_eq "approve-phase requirements in modalità locale PUSH=0 riesce" "$(cd "$repo_mix" && TASKFLOW_ME="andrea@mac" as_exit bash tools/task.sh approve-phase SPEC-001 requirements)" 0
assert_contains "PUSH=0 approve-phase aggiorna manifest" "$(cat "$mf_mix")" "phase_requirements: approved"
assert_eq "check su repo misto torna verde dopo ripristino" "$(cd "$repo_mix" && as_exit bash tools/task.sh check)" 0

# Spec con directory specs/SPEC-NNN/ presente anche senza spec_engine: sdd nel manifest è trattata come SDD
(cd "$repo_mix" && TASKFLOW_ME="andrea@mac" bash tools/task.sh new-spec "SDD Da Directory" --legacy >/dev/null)
(cd "$repo_mix" && TASKFLOW_ME="andrea@mac" bash tools/task.sh new-task SPEC-002 "Task dir" >/dev/null)
mkdir -p "$repo_mix/specs/SPEC-002"
cp "$repo_mix/specs/SPEC-001/requirements.md" "$repo_mix/specs/SPEC-002/requirements.md"
cp "$repo_mix/specs/SPEC-001/design.md" "$repo_mix/specs/SPEC-002/design.md"
assert_eq "freeze rileva spec SDD anche solo dalla presenza di specs/SPEC-002/" "$(cd "$repo_mix" && TASKFLOW_ME="andrea@mac" as_exit bash tools/task.sh freeze SPEC-002)" 1
rm -rf "$repo_mix/specs/SPEC-002"

# Repository reale con SPEC-000..SPEC-042 legacy
assert_eq "check sul repository reale (spec storiche legacy) passa" "$(cd "$ROOT" && as_exit bash tools/task.sh check)" 0

echo
fails="$(grep -c '^FAIL$' "$RESULTS" || true)"
total="$(wc -l < "$RESULTS" | tr -d ' ')"
echo "Totale: $total, falliti: $fails"
[ "$fails" = 0 ]
