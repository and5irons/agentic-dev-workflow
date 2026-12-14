#!/usr/bin/env bash
# Suite isolata per SPEC-042 (T-042-03):
# covers: nei template e new-task --covers, task.sh trace [--json|--markdown] (+ STATE_BRANCH),
# task.sh brief con contesto SDD/EARS e riepilogo trace in finish e retro.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd -P)"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/test-sdd-trace-brief-finish.XXXXXXXX")"
trap 'rm -rf "$TMP"' EXIT

export GIT_TERMINAL_PROMPT=0
export TASKFLOW_ME="andrea@mac"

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

write_review_json() {
  local path="$1" tid="$2" rnd="$3" sha="$4" rev="$5" verdict="$6" outcome="$7"
  mkdir -p "$(dirname "$path")"
  cat > "$path" <<EOF
{
  "task": "$tid",
  "round": $rnd,
  "sha": "$sha",
  "reviewer": "$rev",
  "criteria": [
    {"id": "AC-1", "outcome": "$outcome", "evidence": "verifica $tid giro $rnd"},
    {"id": "AC-2", "outcome": "$outcome", "evidence": "build/test $tid giro $rnd"}
  ],
  "verdict": "$verdict"
}
EOF
}

echo "=== 1. Parità root <-> scaffold/common, sintassi bash 3.2 e covers: nei template ==="
assert_eq "tools/task.sh sintassi valida" "$(as_exit bash -n "$ROOT/tools/task.sh")" 0
assert_eq "tools/task.sh identico a scaffold/common" "$(as_exit diff -q "$ROOT/tools/task.sh" "$ROOT/scaffold/common/tools/task.sh")" 0
assert_eq "tasks/_TEMPLATE.md identico a scaffold/common" "$(as_exit diff -q "$ROOT/tasks/_TEMPLATE.md" "$ROOT/scaffold/common/tasks/_TEMPLATE.md")" 0
assert_contains "tasks/_TEMPLATE.md contiene covers:" "$(cat "$ROOT/tasks/_TEMPLATE.md")" "covers:"
assert_contains "scaffold/common/tasks/_TEMPLATE.md contiene covers:" "$(cat "$ROOT/scaffold/common/tasks/_TEMPLATE.md")" "covers:"

echo "=== 2. AC-1: new-task --covers (qualsiasi ordine con --depends, locale e transact) ==="
repo_nt="$TMP/repo-new-task"
init_repo_base "$repo_nt"
cat > "$repo_nt/.taskflow" <<'EOF'
BASE_BRANCH=develop
REMOTE=origin
BRANCH_PREFIX=task/
PUSH=0
BRANCHES=0
AGENTIC=0
SPEC_ENGINE=sdd
EOF
git -C "$repo_nt" add -A && git -C "$repo_nt" commit -qm init

(cd "$repo_nt" && bash tools/task.sh new-spec "Spec Covers" >/dev/null)
(cd "$repo_nt" && bash tools/task.sh new-task SPEC-000 "Task Uno" --covers "R1.AC1, R1.AC2" >/dev/null)
t1="$(find "$repo_nt/tasks/SPEC-000" -name 'T-000-01-*.md' | head -1)"
assert_contains "new-task --covers scrive covers: R1.AC1, R1.AC2" "$(cat "$t1")" "covers: R1.AC1, R1.AC2"

(cd "$repo_nt" && bash tools/task.sh new-task SPEC-000 "Task Due" --depends T-000-01 --covers "R1.AC2,R1.AC3" >/dev/null)
t2="$(find "$repo_nt/tasks/SPEC-000" -name 'T-000-02-*.md' | head -1)"
assert_contains "new-task --depends poi --covers: depends_on" "$(cat "$t2")" "depends_on: T-000-01"
assert_contains "new-task --depends poi --covers: covers normalizzato" "$(cat "$t2")" "covers: R1.AC2, R1.AC3"

(cd "$repo_nt" && bash tools/task.sh new-task SPEC-000 "Task Tre" --covers " R2.AC1 , R2.AC2 " --depends T-000-01,T-000-02 >/dev/null)
t3="$(find "$repo_nt/tasks/SPEC-000" -name 'T-000-03-*.md' | head -1)"
assert_contains "new-task --covers poi --depends: depends_on" "$(cat "$t3")" "depends_on: T-000-01,T-000-02"
assert_contains "new-task --covers poi --depends: covers trimmato" "$(cat "$t3")" "covers: R2.AC1, R2.AC2"

(cd "$repo_nt" && bash tools/task.sh new-task SPEC-000 "Task Senza Covers" >/dev/null)
t4="$(find "$repo_nt/tasks/SPEC-000" -name 'T-000-04-*.md' | head -1)"
t4_covers="$(awk '/^---/{n++; if(n==2) exit; next} n==1 && /^covers:/{print}' "$t4")"
assert_eq "new-task senza --covers mantiene covers: vuoto" "$t4_covers" "covers:"

assert_eq "new-task --covers vuoto rifiutato" "$(cd "$repo_nt" && as_exit bash tools/task.sh new-task SPEC-000 'Vuoto' --covers '   ')" 1
assert_eq "new-task --covers senza argomento rifiutato" "$(cd "$repo_nt" && as_exit bash tools/task.sh new-task SPEC-000 'Manca' --covers)" 1
assert_eq "new-task opzione sconosciuta rifiutata" "$(cd "$repo_nt" && as_exit bash tools/task.sh new-task SPEC-000 'Boh' --unknown X)" 1

# Retrocompatibilità: template vecchio senza riga covers:
python3 - "$repo_nt/tasks/_TEMPLATE.md" <<'PY'
from pathlib import Path
import sys
p = Path(sys.argv[1])
p.write_text("\n".join(l for l in p.read_text().splitlines() if not l.startswith("covers:")) + "\n")
PY
(cd "$repo_nt" && bash tools/task.sh new-task SPEC-000 "Template Vecchio" --covers "R1.AC1" >/dev/null)
t5="$(find "$repo_nt/tasks/SPEC-000" -name 'T-000-05-*.md' | head -1)"
assert_contains "new-task --covers inserisce covers: anche su template legacy" "$(cat "$t5")" "covers: R1.AC1"

echo "=== 3. AC-2: task.sh trace [--json|--markdown] (matrice, referti multi-round, buchi) ==="
repo_tr="$TMP/repo-trace"
init_repo_base "$repo_tr"
cat > "$repo_tr/.taskflow" <<'EOF'
BASE_BRANCH=develop
REMOTE=origin
BRANCH_PREFIX=task/
PUSH=0
BRANCHES=0
AGENTIC=0
SPEC_ENGINE=sdd
EOF
git -C "$repo_tr" add -A && git -C "$repo_tr" commit -qm init

(cd "$repo_tr" && bash tools/task.sh new-spec "Tracciabilita Completa" >/dev/null)
cat > "$repo_tr/specs/SPEC-000/requirements.md" <<'EOF'
# SPEC-000 — Tracciabilità Completa · Requisiti

## Requisiti funzionali

### R1 — Flusso principale
- **R1.AC1**: The system SHALL persist every order atomically.
  - Acceptance check: `bash tests/order-atomic.sh`
- **R1.AC2**: WHEN a payload is invalid, the system SHALL return HTTP 400.
  - Acceptance check: `bash tests/order-400.sh`
- **R1.AC3**: WHILE read-only mode is active, the system SHALL block writes.
  - Acceptance check: `bash tests/readonly.sh`

### R2 — Osservabilità
- **R2.AC1**: WHERE --json is passed, the system SHALL print valid JSON.
  - Acceptance check: `bash tests/json-out.sh`
EOF

# Task 1: copre R1.AC1, stato done, round-1 changes -> round-2 approve (verificato!)
(cd "$repo_tr" && bash tools/task.sh new-task SPEC-000 "Ordini atomici" --covers "R1.AC1" >/dev/null)
tf1="$(find "$repo_tr/tasks/SPEC-000" -name 'T-000-01-*.md' | head -1)"
sha1="$(git -C "$repo_tr" rev-parse HEAD)"
write_review_json "$repo_tr/reviews/T-000-01/round-1.json" T-000-01 1 "$sha1" "andrea/revisore@mac" changes fallito
write_review_json "$repo_tr/reviews/T-000-01/round-2.json" T-000-01 2 "$sha1" "andrea/revisore@mac" approve passato
python3 - "$tf1" "$sha1" <<'PY'
from pathlib import Path
import sys
p = Path(sys.argv[1])
t = p.read_text()
t = t.replace("status: todo", "status: done")
t = t.replace("approved_commit:", f"approved_commit: {sys.argv[2]}")
t = t.replace("review_round:", "review_round: 2\nreview_report: reviews/T-000-01/round-2.json")
p.write_text(t)
PY

# Task 2: copre R1.AC2 + R9.AC9 (inesistente!), stato in-review, round-1 changes (non verificato!)
(cd "$repo_tr" && bash tools/task.sh new-task SPEC-000 "Validazione input" --covers "R1.AC2, R9.AC9" >/dev/null)
tf2="$(find "$repo_tr/tasks/SPEC-000" -name 'T-000-02-*.md' | head -1)"
write_review_json "$repo_tr/reviews/T-000-02/round-1.json" T-000-02 1 "$sha1" "andrea/revisore@mac" changes fallito
python3 - "$tf2" <<'PY'
from pathlib import Path
import sys
p = Path(sys.argv[1])
t = p.read_text()
t = t.replace("status: todo", "status: in-review")
t = t.replace("review_round:", "review_round: 1\nreview_report: reviews/T-000-02/round-1.json")
p.write_text(t)
PY

# Task 3: copre R1.AC3 (lista YAML), stato done ma SENZA referto di revisione (non verificato!)
(cd "$repo_tr" && bash tools/task.sh new-task SPEC-000 "Modalita sola lettura" >/dev/null)
tf3="$(find "$repo_tr/tasks/SPEC-000" -name 'T-000-03-*.md' | head -1)"
python3 - "$tf3" <<'PY'
from pathlib import Path
import sys
p = Path(sys.argv[1])
t = p.read_text()
t = t.replace("status: todo", "status: done")
t = t.replace("covers:", "covers:\n  - R1.AC3")
p.write_text(t)
PY

# Task 4: senza covers:, stato todo
(cd "$repo_tr" && bash tools/task.sh new-task SPEC-000 "Refactoring senza covers" >/dev/null)

# Verifica trace formato testo (default)
tr_txt="$(cd "$repo_tr" && bash tools/task.sh trace SPEC-000)"
assert_eq "trace testo exit 0" "$?" 0
assert_contains "trace testo: intestazione SPEC-000" "$tr_txt" "Tracciabilità SPEC-000"
assert_contains "trace testo: riepilogo 3/4 coperti, 1/4 verificati" "$tr_txt" "3/4 AC coperti, 1/4 verificati"
assert_contains "trace testo: R1.AC1 verificato con round 2 approve" "$tr_txt" "approve (round 2, reviews/T-000-01/round-2.json)"
assert_contains "trace testo: R1.AC2 changes round 1" "$tr_txt" "changes (round 1, reviews/T-000-02/round-1.json)"
assert_contains "trace testo: segnala uncovered_acs R2.AC1" "$tr_txt" "uncovered_acs): R2.AC1"
assert_contains "trace testo: segnala unknown_acs T-000-02 -> R9.AC9" "$tr_txt" "T-000-02 -> R9.AC9"
assert_contains "trace testo: segnala unverified_acs" "$tr_txt" "R1.AC2, R1.AC3, R2.AC1"
assert_contains "trace testo: segnala task senza covers T-000-04" "$tr_txt" "T-000-04"

# Verifica trace --json
tr_json="$(cd "$repo_tr" && bash tools/task.sh trace SPEC-000 --json)"
assert_eq "trace --json exit 0" "$?" 0
tr_json_check="$(TR_JSON="$tr_json" python3 - <<'PY'
import json, os
d = json.loads(os.environ["TR_JSON"])
assert d["ok"] is True
assert d["complete"] is False
assert d["spec"] == "SPEC-000"
assert d["summary"]["total_acs"] == 4
assert d["summary"]["covered_acs"] == 3
assert d["summary"]["verified_acs"] == 1
assert d["summary"]["uncovered_acs"] == 1
assert d["summary"]["unverified_acs"] == 3
assert d["summary"]["unknown_acs"] == 1
assert d["summary"]["tasks_without_covers"] == 1
assert d["uncovered_acs"] == ["R2.AC1"]
assert d["unknown_acs"] == [{"task": "T-000-02", "ac": "R9.AC9"}]
assert d["unverified_acs"] == ["R1.AC2", "R1.AC3", "R2.AC1"]
assert d["tasks_without_covers"] == ["T-000-04"]

by_ac = {a["id"]: a for a in d["acs"]}
assert by_ac["R1.AC1"]["verified"] is True
assert by_ac["R1.AC1"]["tasks"][0]["id"] == "T-000-01"
assert by_ac["R1.AC1"]["tasks"][0]["review_verdict"] == "approve"
assert by_ac["R1.AC1"]["tasks"][0]["review_round"] == 2
assert by_ac["R1.AC1"]["tasks"][0]["review_report"] == "reviews/T-000-01/round-2.json"

assert by_ac["R1.AC2"]["covered"] is True and by_ac["R1.AC2"]["verified"] is False
assert by_ac["R1.AC2"]["tasks"][0]["status"] == "in-review"
assert by_ac["R1.AC2"]["tasks"][0]["review_verdict"] == "changes"

assert by_ac["R1.AC3"]["covered"] is True and by_ac["R1.AC3"]["verified"] is False
assert by_ac["R1.AC3"]["tasks"][0]["status"] == "done"
assert by_ac["R1.AC3"]["tasks"][0]["review_verdict"] is None

assert by_ac["R2.AC1"]["covered"] is False and by_ac["R2.AC1"]["verified"] is False
assert by_ac["R2.AC1"]["tasks"] == []
print("TRACE_JSON_OK")
PY
)"
assert_eq "trace --json: struttura e buchi esatti" "$tr_json_check" "TRACE_JSON_OK"

# Verifica trace --markdown
tr_md="$(cd "$repo_tr" && bash tools/task.sh trace SPEC-000 --markdown)"
assert_eq "trace --markdown exit 0" "$?" 0
assert_contains "trace --markdown: intestazione tabella" "$tr_md" "| AC | Stato AC | Task | Stato task | Referto revisione |"
assert_contains "trace --markdown: riga R1.AC1 verificato" "$tr_md" "| R1.AC1 | verificato | T-000-01 | done | approve (round 2 · \`reviews/T-000-01/round-2.json\`) |"
assert_contains "trace --markdown: riga R2.AC1 scoperto" "$tr_md" "| R2.AC1 | scoperto | — | — | — |"
assert_contains "trace --markdown: buchi rilevati" "$tr_md" "**Buchi rilevati:**"
assert_contains "trace --markdown: R9.AC9 segnalato" "$tr_md" "\`T-000-02\` → \`R9.AC9\`"

# Errori di trace: spec inesistente, spec legacy, flag incompatibili
assert_eq "trace SPEC-999 testo fallisce" "$(cd "$repo_tr" && as_exit bash tools/task.sh trace SPEC-999)" 1
rc_t999=0
t999_json="$(cd "$repo_tr" && bash tools/task.sh trace SPEC-999 --json)" || rc_t999=$?
assert_eq "trace SPEC-999 --json: exit non-zero" "$([ "$rc_t999" -ne 0 ] && echo 1 || echo 0)" 1
t999_ok="$(TR_JSON="$t999_json" python3 - <<'PY'
import json, os
d = json.loads(os.environ["TR_JSON"])
print("OK" if d["ok"] is False and d["spec"] == "SPEC-999" else "BAD")
PY
)"
assert_eq "trace SPEC-999 --json: JSON valido con ok=false" "$t999_ok" "OK"
assert_eq "trace --json --markdown insieme rifiutati" "$(cd "$repo_tr" && as_exit bash tools/task.sh trace SPEC-000 --json --markdown)" 1

(cd "$repo_tr" && bash tools/task.sh new-spec "Spec Legacy" --legacy >/dev/null)
(cd "$repo_tr" && bash tools/task.sh new-task SPEC-001 "Task Legacy" >/dev/null)
assert_eq "trace su spec legacy senza requirements.md fallisce" "$(cd "$repo_tr" && as_exit bash tools/task.sh trace SPEC-001)" 1

echo "=== 4. AC-3: task.sh brief T-NNN-NN [worker|revisore] ==="
brief_w="$(cd "$repo_tr" && bash tools/task.sh brief T-000-01 worker)"
assert_contains "brief worker: ruolo worker" "$brief_w" "Ruolo: worker"
assert_contains "brief worker: percorso requirements.md" "$brief_w" "Requisiti SDD: specs/SPEC-000/requirements.md"
assert_contains "brief worker: percorso design.md" "$brief_w" "Design SDD: specs/SPEC-000/design.md"
assert_contains "brief worker: testo EARS di R1.AC1" "$brief_w" "R1.AC1: The system SHALL persist every order atomically."
assert_contains "brief worker: Acceptance check di R1.AC1" "$brief_w" "Acceptance check: \`bash tests/order-atomic.sh\`"
assert_contains "brief worker: mantiene Criteri del task" "$brief_w" "AC-1:"

brief_r="$(cd "$repo_tr" && bash tools/task.sh brief T-000-02 revisore)"
assert_contains "brief revisore: ruolo revisore" "$brief_r" "Ruolo: revisore"
assert_contains "brief revisore: percorso requirements.md" "$brief_r" "Requisiti SDD: specs/SPEC-000/requirements.md"
assert_contains "brief revisore: testo EARS di R1.AC2" "$brief_r" "R1.AC2: WHEN a payload is invalid, the system SHALL return HTTP 400."
assert_contains "brief revisore: Acceptance check di R1.AC2" "$brief_r" "Acceptance check: \`bash tests/order-400.sh\`"
assert_contains "brief revisore: segnala AC inesistente R9.AC9" "$brief_r" "R9.AC9: (non trovato in specs/SPEC-000/requirements.md)"

brief_yaml="$(cd "$repo_tr" && bash tools/task.sh brief T-000-03 worker)"
assert_contains "brief con covers YAML list: testo EARS R1.AC3" "$brief_yaml" "R1.AC3: WHILE read-only mode is active, the system SHALL block writes."
assert_contains "brief con covers YAML list: Acceptance check R1.AC3" "$brief_yaml" "Acceptance check: \`bash tests/readonly.sh\`"

brief_empty="$(cd "$repo_tr" && bash tools/task.sh brief T-000-04 worker)"
assert_contains "brief task senza covers mostra (nessuno)" "$brief_empty" "AC coperti (covers): (nessuno)"

brief_legacy="$(cd "$repo_tr" && bash tools/task.sh brief T-001-01 worker)"
assert_not_contains "brief spec legacy: nessun Requisiti SDD" "$brief_legacy" "Requisiti SDD:"
assert_not_contains "brief spec legacy: nessun AC coperti (covers)" "$brief_legacy" "AC coperti (covers):"

echo "=== 5. AC-2/AC-3 con STATE_BRANCH separato (state_view su specs, tasks e reviews) ==="
BARE_ST="$TMP/remote-state.git"
git init -q --bare -b develop "$BARE_ST"
git clone -q "$BARE_ST" "$TMP/st-seed" 2>/dev/null
(
  cd "$TMP/st-seed"
  git config user.name Test
  git config user.email test@example.invalid
  git config commit.gpgsign false
  mkdir -p tools specs tasks src
  cp "$ROOT/tools/task.sh" tools/task.sh
  chmod +x tools/task.sh
  cp "$ROOT/specs/_TEMPLATE.md" specs/_TEMPLATE.md
  cp "$ROOT/specs/_TEMPLATE_REQUIREMENTS.md" specs/_TEMPLATE_REQUIREMENTS.md
  cp "$ROOT/specs/_TEMPLATE_DESIGN.md" specs/_TEMPLATE_DESIGN.md
  cp "$ROOT/tasks/_TEMPLATE.md" tasks/_TEMPLATE.md
  touch tasks/.gitkeep src/app.txt
  cat > .taskflow <<'EOF'
BASE_BRANCH=develop
STATE_BRANCH=taskflow/state
REMOTE=origin
BRANCH_PREFIX=task/
PUSH=1
BRANCHES=1
AGENTIC=1
SPEC_ENGINE=sdd
EOF
  git add -A && git commit -qm "chore: init state split"
  git push -q -u origin develop
)

git clone -q "$BARE_ST" "$TMP/st-hub" 2>/dev/null
git -C "$TMP/st-hub" config user.name Test
git -C "$TMP/st-hub" config user.email test@example.invalid
git -C "$TMP/st-hub" config commit.gpgsign false

(
  cd "$TMP/st-hub"
  # new-spec crea automaticamente taskflow/state e vi si sposta
  TASKFLOW_ME="andrea@mac" bash tools/task.sh new-spec "Spec Stato Separato" >/dev/null
  TASKFLOW_ME="andrea@mac" bash tools/task.sh new-task SPEC-000 "Task Stato 1" --covers "R1.AC1" >/dev/null
  TASKFLOW_ME="andrea@mac" bash tools/task.sh new-task SPEC-000 "Task Stato 2" --covers "R1.AC2" >/dev/null
  TASKFLOW_ME="andrea@mac" bash tools/task.sh approve-phase SPEC-000 requirements >/dev/null
  TASKFLOW_ME="andrea@mac" bash tools/task.sh approve-phase SPEC-000 design >/dev/null
  TASKFLOW_ME="andrea@mac" bash tools/task.sh approve-phase SPEC-000 tasks >/dev/null
  TASKFLOW_ME="andrea@mac" bash tools/task.sh freeze SPEC-000 >/dev/null

  # Simula T-000-01 done con referto di revisione su taskflow/state
  tf_st1="$(find tasks/SPEC-000 -name 'T-000-01-*.md' | head -1)"
  sha_st="$(git rev-parse HEAD)"
  write_review_json "reviews/T-000-01/round-1.json" T-000-01 1 "$sha_st" "andrea/revisore@mac" approve passato
  python3 - "$tf_st1" "$sha_st" <<'PY'
from pathlib import Path
import sys
p = Path(sys.argv[1])
t = p.read_text()
t = t.replace("status: todo", "status: done")
t = t.replace("approved_commit:", f"approved_commit: {sys.argv[2]}")
t = t.replace("review_round:", "review_round: 1\nreview_report: reviews/T-000-01/round-1.json")
p.write_text(t)
PY
  git add "$tf_st1" reviews/T-000-01/round-1.json
  git commit -qm "test: T-000-01 done + referto su state branch"
  git push -q origin taskflow/state

  # Passa a develop (dove specs/SPEC-000, tasks/SPEC-000 e reviews/ NON esistono nel checkout!)
  git switch -q develop
)
assert_not_exists "su develop specs/SPEC-000 non esiste nel working tree" "$TMP/st-hub/specs/SPEC-000"
assert_not_exists "su develop reviews/T-000-01 non esiste nel working tree" "$TMP/st-hub/reviews/T-000-01"

st_trace_json="$(cd "$TMP/st-hub" && bash tools/task.sh trace SPEC-000 --json)"
assert_eq "STATE_BRANCH: trace --json da develop riesce via state_view" "$?" 0
st_trace_ok="$(TR_JSON="$st_trace_json" python3 - <<'PY'
import json, os
d = json.loads(os.environ["TR_JSON"])
assert d["ok"] is True
assert d["summary"]["total_acs"] == 2
assert d["summary"]["covered_acs"] == 2
assert d["summary"]["verified_acs"] == 1
assert d["unverified_acs"] == ["R1.AC2"]
by_ac = {a["id"]: a for a in d["acs"]}
assert by_ac["R1.AC1"]["verified"] is True
assert by_ac["R1.AC1"]["tasks"][0]["review_verdict"] == "approve"
assert by_ac["R1.AC1"]["tasks"][0]["review_report"] == "reviews/T-000-01/round-1.json"
print("STATE_VIEW_TRACE_OK")
PY
)"
assert_eq "STATE_BRANCH: trace legge specs, tasks e reviews dal ramo di stato" "$st_trace_ok" "STATE_VIEW_TRACE_OK"

st_brief="$(cd "$TMP/st-hub" && bash tools/task.sh brief T-000-01 worker)"
assert_contains "STATE_BRANCH: brief da develop mostra requirements.md sul ramo di stato" "$st_brief" "Requisiti SDD: specs/SPEC-000/requirements.md sul ramo taskflow/state"
assert_contains "STATE_BRANCH: brief da develop mostra design.md sul ramo di stato" "$st_brief" "Design SDD: specs/SPEC-000/design.md sul ramo taskflow/state"
assert_contains "STATE_BRANCH: brief da develop mostra EARS R1.AC1" "$st_brief" "R1.AC1:"
assert_contains "STATE_BRANCH: brief da develop mostra Acceptance check" "$st_brief" "Acceptance check:"

echo "=== 6. AC-4: chiusura spec SDD con finish (agentico E2E) e bozza retrospettiva ==="
BARE_E2E="$TMP/remote-e2e.git"
git init -q --bare -b develop "$BARE_E2E"
git clone -q "$BARE_E2E" "$TMP/e2e-seed" 2>/dev/null
(
  cd "$TMP/e2e-seed"
  git config user.name Test
  git config user.email test@example.invalid
  git config commit.gpgsign false
  mkdir -p tools specs tasks src
  cp "$ROOT/tools/task.sh" tools/task.sh
  chmod +x tools/task.sh
  cp "$ROOT/specs/_TEMPLATE.md" specs/_TEMPLATE.md
  cp "$ROOT/specs/_TEMPLATE_REQUIREMENTS.md" specs/_TEMPLATE_REQUIREMENTS.md
  cp "$ROOT/specs/_TEMPLATE_DESIGN.md" specs/_TEMPLATE_DESIGN.md
  cp "$ROOT/tasks/_TEMPLATE.md" tasks/_TEMPLATE.md
  touch tasks/.gitkeep src/base.txt
  cat > .taskflow <<'EOF'
BASE_BRANCH=develop
REMOTE=origin
BRANCH_PREFIX=task/
PUSH=1
BRANCHES=1
AGENTIC=1
ORCHESTRATOR_ID="andrea/orch@mac"
SPEC_ENGINE=sdd
EOF
  git add -A && git commit -qm "chore: init e2e sdd"
  git push -q -u origin develop
)

git clone -q "$BARE_E2E" "$TMP/e2e" 2>/dev/null
git -C "$TMP/e2e" config user.name Test
git -C "$TMP/e2e" config user.email test@example.invalid
git -C "$TMP/e2e" config commit.gpgsign false

(
  cd "$TMP/e2e"
  TASKFLOW_ME="andrea@mac" bash tools/task.sh new-spec "Feature SDD Completa" >/dev/null
  TASKFLOW_ME="andrea@mac" bash tools/task.sh approve-phase SPEC-000 requirements >/dev/null
  TASKFLOW_ME="andrea@mac" bash tools/task.sh approve-phase SPEC-000 design >/dev/null
  TASKFLOW_ME="andrea@mac" bash tools/task.sh new-task SPEC-000 "Prima parte" --covers "R1.AC1" >/dev/null
  TASKFLOW_ME="andrea@mac" bash tools/task.sh new-task SPEC-000 "Seconda parte" --covers "R1.AC2" --depends T-000-01 >/dev/null
  TASKFLOW_ME="andrea@mac" bash tools/task.sh approve-phase SPEC-000 tasks >/dev/null
  TASKFLOW_ME="andrea@mac" bash tools/task.sh freeze SPEC-000 >/dev/null

  # --- Task 1: ciclo completo claim -> worktree -> submit -> deliver -> review -> finish ---
  TASKFLOW_ME="andrea/worker-1@mac" bash tools/task.sh claim T-000-01 >/dev/null
  TASKFLOW_ME="andrea/worker-1@mac" bash tools/task.sh worktree T-000-01 "$TMP/wt-1" >/dev/null
  printf 'parte 1\n' > "$TMP/wt-1/src/p1.txt"
  git -C "$TMP/wt-1" add src/p1.txt && git -C "$TMP/wt-1" commit -qm "feat: parte 1"
  (cd "$TMP/wt-1" && TASKFLOW_ME="andrea/worker-1@mac" bash tools/task.sh submit T-000-01 >/dev/null)
  sha_t1="$(git -C "$TMP/wt-1" rev-parse HEAD)"
  TASKFLOW_ME="andrea/orch@mac" bash tools/task.sh deliver T-000-01 "$sha_t1" "andrea/worker-1@mac" "parte 1 pronta" >/dev/null
  write_review_json "$TMP/rep-t1.json" T-000-01 1 "$sha_t1" "andrea/revisore@mac" approve passato
  TASKFLOW_ME="andrea/orch@mac" bash tools/task.sh review T-000-01 --report "$TMP/rep-t1.json" >/dev/null
  fin1_out="$(TASKFLOW_ME="andrea/orch@mac" bash tools/task.sh finish T-000-01)"
  printf '%s' "$fin1_out" > "$TMP/fin1.out"
)

assert_not_contains "finish task intermedio NON stampa riepilogo trace chiusura spec" "$(cat "$TMP/fin1.out")" "Tracciabilità SPEC-000"
assert_not_exists "finish task intermedio NON crea ancora retrospettiva" "$TMP/e2e/docs/retrospettive/SPEC-000.md"

(
  cd "$TMP/e2e"
  # --- Task 2 (ultimo task della spec!): ciclo completo fino a finish ---
  TASKFLOW_ME="andrea/worker-2@mac" bash tools/task.sh claim T-000-02 >/dev/null
  TASKFLOW_ME="andrea/worker-2@mac" bash tools/task.sh worktree T-000-02 "$TMP/wt-2" >/dev/null
  printf 'parte 2\n' > "$TMP/wt-2/src/p2.txt"
  git -C "$TMP/wt-2" add src/p2.txt && git -C "$TMP/wt-2" commit -qm "feat: parte 2"
  (cd "$TMP/wt-2" && TASKFLOW_ME="andrea/worker-2@mac" bash tools/task.sh submit T-000-02 >/dev/null)
  sha_t2="$(git -C "$TMP/wt-2" rev-parse HEAD)"
  TASKFLOW_ME="andrea/orch@mac" bash tools/task.sh deliver T-000-02 "$sha_t2" "andrea/worker-2@mac" "parte 2 pronta" >/dev/null
  write_review_json "$TMP/rep-t2.json" T-000-02 1 "$sha_t2" "andrea/revisore@mac" approve passato
  TASKFLOW_ME="andrea/orch@mac" bash tools/task.sh review T-000-02 --report "$TMP/rep-t2.json" >/dev/null
  fin2_out="$(TASKFLOW_ME="andrea/orch@mac" bash tools/task.sh finish T-000-02)"
  printf '%s' "$fin2_out" > "$TMP/fin2.out"
)

fin2_body="$(cat "$TMP/fin2.out")"
assert_contains "finish ultimo task SDD stampa riepilogo trace" "$fin2_body" "Tracciabilità SPEC-000"
assert_contains "finish ultimo task SDD: 2/2 coperti, 2/2 verificati" "$fin2_body" "2/2 AC coperti, 2/2 verificati"
assert_contains "finish ultimo task SDD: R1.AC1 + approve" "$fin2_body" "reviews/T-000-01/round-1.json"
assert_contains "finish ultimo task SDD: R1.AC2 + approve" "$fin2_body" "reviews/T-000-02/round-1.json"
assert_contains "finish ultimo task SDD: copertura completa" "$fin2_body" "Copertura completa"

retro_md="$TMP/e2e/docs/retrospettive/SPEC-000.md"
assert_file "finish ultimo task SDD genera docs/retrospettive/SPEC-000.md" "$retro_md"
retro_body="$(cat "$retro_md")"
assert_contains "retro generata da finish: sezione Copertura requisiti (trace)" "$retro_body" "## Copertura requisiti (trace)"
assert_contains "retro generata da finish: tabella AC" "$retro_body" "| AC | Stato AC | Task | Stato task | Referto revisione |"
assert_contains "retro generata da finish: riga R1.AC1 verificato" "$retro_body" "| R1.AC1 | verificato | T-000-01 | done | approve (round 1 · \`reviews/T-000-01/round-1.json\`) |"
assert_contains "retro generata da finish: riga R1.AC2 verificato" "$retro_body" "| R1.AC2 | verificato | T-000-02 | done | approve (round 1 · \`reviews/T-000-02/round-1.json\`) |"
assert_contains "retro generata da finish: copertura completa" "$retro_body" "Copertura completa"
assert_eq "working tree pulito dopo finish + retro automatica" "$(git -C "$TMP/e2e" status --porcelain)" ""
assert_eq "remoto allineato dopo finish + retro automatica" "$(git -C "$TMP/e2e" rev-parse HEAD)" "$(git --git-dir="$BARE_E2E" rev-parse develop)"

# Comando standalone task.sh retro SPEC-000 mantiene sezione trace e non duplica README; --metrics resta TSV puro
(cd "$TMP/e2e" && bash tools/task.sh retro SPEC-000 >/dev/null)
assert_contains "retro standalone mantiene ## Copertura requisiti (trace)" "$(cat "$retro_md")" "## Copertura requisiti (trace)"
assert_eq "retro standalone non duplica voce in README" "$(grep -cF '[SPEC-000](SPEC-000.md)' "$TMP/e2e/docs/retrospettive/README.md")" 1

metrics_tsv="$(cd "$TMP/e2e" && bash tools/task.sh retro SPEC-000 --metrics)"
assert_contains "retro --metrics intestazione TSV intatta" "$metrics_tsv" "task	attivo_s"
assert_not_contains "retro --metrics non include markdown trace" "$metrics_tsv" "Copertura requisiti"

assert_eq "check passa sul repo E2E dopo chiusura spec SDD" "$(cd "$TMP/e2e" && as_exit bash tools/task.sh check)" 0

echo "=== 7. AC-4 locale (AGENTIC=0, PUSH=0) e retrocompatibilità spec legacy ==="
repo_loc="$TMP/repo-loc-finish"
init_repo_base "$repo_loc"
cat > "$repo_loc/.taskflow" <<'EOF'
BASE_BRANCH=develop
REMOTE=origin
BRANCH_PREFIX=task/
PUSH=0
BRANCHES=0
AGENTIC=0
SPEC_ENGINE=sdd
EOF
git -C "$repo_loc" add -A && git -C "$repo_loc" commit -qm init

(
  cd "$repo_loc"
  TASKFLOW_ME="andrea@mac" bash tools/task.sh new-spec "Locale SDD" >/dev/null
  TASKFLOW_ME="andrea@mac" bash tools/task.sh approve-phase SPEC-000 requirements >/dev/null
  TASKFLOW_ME="andrea@mac" bash tools/task.sh approve-phase SPEC-000 design >/dev/null
  TASKFLOW_ME="andrea@mac" bash tools/task.sh new-task SPEC-000 "Unico task" --covers "R1.AC1, R1.AC2" >/dev/null
  TASKFLOW_ME="andrea@mac" bash tools/task.sh approve-phase SPEC-000 tasks >/dev/null
  TASKFLOW_ME="andrea@mac" bash tools/task.sh freeze SPEC-000 >/dev/null
  TASKFLOW_ME="andrea@mac" bash tools/task.sh claim T-000-01 >/dev/null
  printf 'locale\n' > app.txt
  loc_fin="$(TASKFLOW_ME="andrea@mac" bash tools/task.sh finish T-000-01 -- app.txt)"
  printf '%s' "$loc_fin" > "$TMP/loc_fin.out"
)
assert_contains "finish locale SDD stampa riepilogo trace" "$(cat "$TMP/loc_fin.out")" "Tracciabilità SPEC-000"
assert_file "finish locale SDD crea docs/retrospettive/SPEC-000.md" "$repo_loc/docs/retrospettive/SPEC-000.md"
assert_contains "retro locale SDD contiene ## Copertura requisiti (trace)" "$(cat "$repo_loc/docs/retrospettive/SPEC-000.md")" "## Copertura requisiti (trace)"
assert_contains "retro locale SDD segnala AC non verificati senza referto" "$(cat "$repo_loc/docs/retrospettive/SPEC-000.md")" "unverified_acs"

# Spec legacy: finish + retro non aggiungono sezione trace
(
  cd "$repo_loc"
  TASKFLOW_ME="andrea@mac" bash tools/task.sh new-spec "Locale Legacy" --legacy >/dev/null
  TASKFLOW_ME="andrea@mac" bash tools/task.sh new-task SPEC-001 "Task legacy" >/dev/null
  TASKFLOW_ME="andrea@mac" bash tools/task.sh freeze SPEC-001 >/dev/null
  TASKFLOW_ME="andrea@mac" bash tools/task.sh claim T-001-01 >/dev/null
  printf 'legacy\n' > legacy.txt
  leg_fin="$(TASKFLOW_ME="andrea@mac" bash tools/task.sh finish T-001-01 -- legacy.txt)"
  printf '%s' "$leg_fin" > "$TMP/leg_fin.out"
)
assert_not_contains "finish spec legacy NON stampa trace SDD" "$(cat "$TMP/leg_fin.out")" "Tracciabilità SPEC-001"
assert_file "finish spec legacy crea retrospettiva standard" "$repo_loc/docs/retrospettive/SPEC-001.md"
assert_not_contains "retro spec legacy NON include sezione trace SDD" "$(cat "$repo_loc/docs/retrospettive/SPEC-001.md")" "## Copertura requisiti (trace)"

echo "=== 8. Validazione sul repository reale ==="
assert_eq "task.sh check sul repository reale passa" "$(cd "$ROOT" && as_exit bash tools/task.sh check)" 0

echo
fails="$(grep -c '^FAIL$' "$RESULTS" || true)"
total="$(wc -l < "$RESULTS" | tr -d ' ')"
echo "Totale: $total, falliti: $fails"
[ "$fails" = 0 ]
