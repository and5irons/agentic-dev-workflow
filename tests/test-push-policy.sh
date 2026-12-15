#!/usr/bin/env bash
# Suite isolata per SPEC-017 RF-6 (T-017-06): politica push separata PUSH_META e PUSH_CODE.
set -euo pipefail

HERE="$(cd "$(dirname "$0")/.." && pwd -P)"
T="$(mktemp -d "${TMPDIR:-/tmp}/test-push-policy.XXXXXXXX")"
trap 'rm -rf "$T"' EXIT

RESULTS="$T/results.log"
: > "$RESULTS"
ok() { echo "OK" >> "$RESULTS"; echo "  ok   $*"; }
fail() { echo "FAIL" >> "$RESULTS"; echo "  FAIL $*"; }
assert_eq() {
  local label="$1" got="$2" exp="$3"
  if [ "$got" = "$exp" ]; then ok "$label"
  else fail "$label (atteso='$exp', ottenuto='$got')"; fi
}
assert_contains() {
  local label="$1" hay="$2" needle="$3"
  if printf '%s' "$hay" | grep -qF "$needle"; then ok "$label"
  else fail "$label (manca '$needle' in: $hay)"; fi
}

setup_repo() {
  local name="$1" extra_cfg="$2"
  local bare="$T/$name.git" work="$T/$name"
  git init -q --bare -b develop "$bare"
  git clone -q "$bare" "$work" 2>/dev/null
  (
    cd "$work"
    git config user.name "Test"
    git config user.email "test@example.invalid"
    mkdir -p src
    echo "v1" > src/app.txt
    git add src/app.txt
    git commit -qm "init"
    git push -q -u origin develop
    bash "$HERE/install.sh" --agentic --base develop --ci none --spec-engine legacy . >/dev/null
    if [ -n "$extra_cfg" ]; then
      printf '\n%s\n' "$extra_cfg" >> .taskflow
    fi
    git add -A
    git commit -qm "chore: installa flusso"
    git push -q origin develop
  )
}

add_spec_and_task() {
  local work="$1" commit_branch="${2:-develop}"
  (
    cd "$work"
    export TASKFLOW_ME="dev/claude@mac"
    bash tools/task.sh new-spec "Prova push" >/dev/null
    bash tools/task.sh new-task SPEC-000 "Modifica app" >/dev/null
    local sf tf
    sf="$(ls specs/SPEC-000-*.md)"
    tf="$(ls tasks/SPEC-000/T-000-01-*.md)"
    cat > "$sf" <<'EOF'
---
id: SPEC-000
title: Prova push
status: draft
author: dev/claude@mac
created_at: 2026-12-10T10:00Z
frozen_at:
amends:
target: corrente
lane_branch:
---

# SPEC-000 — Prova push

## 1. Requisito funzionale
Aggiorna src/app.txt.

## 2. Struttura
Un file.

## 3. Impatto sul codice
| Area / file | Nuovo / Modifica | Note |
|---|---|---|
| `src/app.txt` | Modifica | Aggiunge v2 |

## 4. Fuori scopo
Altro.

## 5. Task
| Task | Titolo | Dipende da |
|---|---|---|
| T-000-01 | Modifica app | — |
EOF
    cat > "$tf" <<'EOF'
---
id: T-000-01
spec: SPEC-000
title: Modifica app
status: todo
owner:
branch:
claimed_at:
depends_on:
level: base
---

# T-000-01 — Modifica app

## Obiettivo
Aggiornare src/app.txt.

## File toccati
- `src/app.txt`

## Criteri di accettazione
- [ ] AC-1: `src/app.txt` contiene `v2`

## Note / Log
EOF
    git add specs/ tasks/
    git commit -qm "spec: aggiungi SPEC-000 e T-000-01"
    if [ "$commit_branch" != "none" ]; then
      git push -q origin "$commit_branch"
    fi
  )
}

write_report() {
  local out="$1" sha="$2"
  cat > "$out" <<EOF
{
  "task": "T-000-01",
  "round": 1,
  "sha": "$sha",
  "reviewer": "rev/codex@mac",
  "criteria": [
    {"id": "AC-1", "outcome": "passato", "evidence": "ok"}
  ],
  "verdict": "approve"
}
EOF
}

echo "Politica push separata (PUSH_META / PUSH_CODE)"

# 1. Allineamento file e documentazione .taskflow
if diff -q "$HERE/tools/task.sh" "$HERE/scaffold/common/tools/task.sh" >/dev/null; then
  ok "tools/task.sh e scaffold/common/tools/task.sh identici"
else
  fail "tools/task.sh diverge da scaffold/common/tools/task.sh"
fi
if grep -q "PUSH_META" "$HERE/scaffold/common/.taskflow" && grep -q "PUSH_CODE" "$HERE/scaffold/common/.taskflow"; then
  ok "scaffold/common/.taskflow documenta PUSH_META e PUSH_CODE"
else
  fail "scaffold/common/.taskflow non documenta PUSH_META/PUSH_CODE"
fi

# 2. Retrocompatibilità PUSH=1 (PUSH_META e PUSH_CODE omessi)
setup_repo "retro-push1" ""
add_spec_and_task "$T/retro-push1" "develop"
(
  cd "$T/retro-push1"
  export TASKFLOW_ME="dev/claude@mac"
  bash tools/task.sh freeze SPEC-000 >/dev/null
  bash tools/task.sh claim T-000-01 >/dev/null
  bash tools/task.sh worktree T-000-01 >/dev/null
  wt="../retro-push1.worktrees/T-000-01"
  (cd "$wt" && echo "v2" >> src/app.txt && git add src/app.txt && git commit -qm "T-000-01: v2" && bash tools/task.sh submit T-000-01 >/dev/null)
  sha="$(git -C "$wt" rev-parse HEAD)"
  br="$(git -C "$wt" rev-parse --abbrev-ref HEAD)"
  rem_br="$(git ls-remote --heads origin "$br" | awk 'NR==1{print $1}')"
  assert_eq "PUSH=1: submit pusha il ramo task sul remoto" "$rem_br" "$sha"
  bash tools/task.sh deliver T-000-01 "$sha" "dev/claude@mac" "ok" >/dev/null
  write_report "$T/rep1.json" "$sha"
  TASKFLOW_ME="rev/codex@mac" bash tools/task.sh review T-000-01 --report "$T/rep1.json" >/dev/null
  bash tools/task.sh finish T-000-01 >/dev/null
  assert_eq "PUSH=1: finish pusha develop sul remoto" "$(git rev-parse HEAD)" "$(git ls-remote --heads origin develop | awk 'NR==1{print $1}')"
)

# 3. Retrocompatibilità PUSH=0 (PUSH_META e PUSH_CODE omessi)
setup_repo "retro-push0" "PUSH=0"
add_spec_and_task "$T/retro-push0" "develop"
(
  cd "$T/retro-push0"
  export TASKFLOW_ME="dev/claude@mac"
  rem_init="$(git ls-remote --heads origin develop | awk 'NR==1{print $1}')"
  bash tools/task.sh freeze SPEC-000 >/dev/null
  bash tools/task.sh claim T-000-01 >/dev/null
  bash tools/task.sh worktree T-000-01 >/dev/null
  wt="../retro-push0.worktrees/T-000-01"
  (cd "$wt" && echo "v2" >> src/app.txt && git add src/app.txt && git commit -qm "T-000-01: v2" && bash tools/task.sh submit T-000-01 >/dev/null)
  sha="$(git -C "$wt" rev-parse HEAD)"
  br="$(git -C "$wt" rev-parse --abbrev-ref HEAD)"
  rem_br="$(git ls-remote --heads origin "$br" | awk 'NR==1{print $1}')"
  assert_eq "PUSH=0: submit non pusha il ramo task" "$rem_br" ""
  bash tools/task.sh deliver T-000-01 "$sha" "dev/claude@mac" "ok" >/dev/null
  write_report "$T/rep0.json" "$sha"
  TASKFLOW_ME="rev/codex@mac" bash tools/task.sh review T-000-01 --report "$T/rep0.json" >/dev/null
  bash tools/task.sh finish T-000-01 >/dev/null
  rem_after="$(git ls-remote --heads origin develop | awk 'NR==1{print $1}')"
  assert_eq "PUSH=0: nessun push su origin/develop" "$rem_after" "$rem_init"
)

# 4. Combinazione PUSH_META=1 e PUSH_CODE=0 (mono-repo agentico)
setup_repo "split-meta1-code0" $'PUSH_META=1\nPUSH_CODE=0'
add_spec_and_task "$T/split-meta1-code0" "develop"
(
  cd "$T/split-meta1-code0"
  export TASKFLOW_ME="dev/claude@mac"
  rem_0="$(git ls-remote --heads origin develop | awk 'NR==1{print $1}')"

  bash tools/task.sh freeze SPEC-000 >/dev/null
  rem_freeze="$(git ls-remote --heads origin develop | awk 'NR==1{print $1}')"
  [ "$rem_freeze" != "$rem_0" ] && ok "PUSH_META=1 PUSH_CODE=0: freeze pusha i metadati sul remoto" || fail "freeze non ha pushato"

  bash tools/task.sh claim T-000-01 >/dev/null
  rem_claim="$(git ls-remote --heads origin develop | awk 'NR==1{print $1}')"
  [ "$rem_claim" != "$rem_freeze" ] && ok "PUSH_META=1 PUSH_CODE=0: claim pusha i metadati sul remoto" || fail "claim non ha pushato"

  bash tools/task.sh worktree T-000-01 >/dev/null
  wt="../split-meta1-code0.worktrees/T-000-01"
  submit_out="$(cd "$wt" && echo "v2" >> src/app.txt && git add src/app.txt && git commit -qm "T-000-01: v2" && bash tools/task.sh submit T-000-01 2>&1)"
  sha="$(git -C "$wt" rev-parse HEAD)"
  br="$(git -C "$wt" rev-parse --abbrev-ref HEAD)"
  rem_br="$(git ls-remote --heads origin "$br" | awk 'NR==1{print $1}')"
  assert_eq "PUSH_META=1 PUSH_CODE=0: submit non pusha il ramo task" "$rem_br" ""
  assert_contains "PUSH_META=1 PUSH_CODE=0: submit segnala PUSH_CODE=0" "$submit_out" "PUSH_CODE=0"

  # pause metadati pusha su origin/develop, mentre il ramo task resta solo locale
  bash tools/task.sh pause T-000-01 "pausa di prova" >/dev/null
  rem_pause="$(git ls-remote --heads origin develop | awk 'NR==1{print $1}')"
  [ "$rem_pause" != "$rem_claim" ] && ok "PUSH_META=1 PUSH_CODE=0: pause pusha i metadati sul remoto" || fail "pause non ha pushato"

  # riprende, deliver e review pushano i metadati sul remoto
  bash tools/task.sh claim T-000-01 >/dev/null
  rem_claim2="$(git ls-remote --heads origin develop | awk 'NR==1{print $1}')"
  bash tools/task.sh deliver T-000-01 "$sha" "dev/claude@mac" "consegna locale" >/dev/null
  rem_deliver="$(git ls-remote --heads origin develop | awk 'NR==1{print $1}')"
  [ "$rem_deliver" != "$rem_claim2" ] && ok "PUSH_META=1 PUSH_CODE=0: deliver pusha i metadati sul remoto" || fail "deliver non ha pushato"

  write_report "$T/rep-split.json" "$sha"
  TASKFLOW_ME="rev/codex@mac" bash tools/task.sh review T-000-01 --report "$T/rep-split.json" >/dev/null
  rem_review="$(git ls-remote --heads origin develop | awk 'NR==1{print $1}')"
  [ "$rem_review" != "$rem_deliver" ] && ok "PUSH_META=1 PUSH_CODE=0: review pusha i metadati sul remoto" || fail "review non ha pushato"

  # finish integra in locale, NON pusha il codice su origin/develop e segnala PUSH_CODE=0
  finish_out="$(bash tools/task.sh finish T-000-01 2>&1)"
  rem_finish="$(git ls-remote --heads origin develop | awk 'NR==1{print $1}')"
  assert_eq "PUSH_META=1 PUSH_CODE=0: finish non pusha il codice su origin/develop" "$rem_finish" "$rem_review"
  assert_contains "PUSH_META=1 PUSH_CODE=0: finish segnala PUSH_CODE=0" "$finish_out" "PUSH_CODE=0"
  if grep -qx "v2" src/app.txt; then ok "PUSH_META=1 PUSH_CODE=0: codice integrato in locale su develop"; else fail "codice mancante su develop locale"; fi
)

# 5. Combinazione PUSH_META=1 e PUSH_CODE=0 con STATE_BRANCH separato
setup_repo "state-meta1-code0" $'STATE_BRANCH=taskflow/state\nPUSH_META=1\nPUSH_CODE=0'
git -C "$T/state-meta1-code0" checkout -q -b taskflow/state
git -C "$T/state-meta1-code0" push -q -u origin taskflow/state
add_spec_and_task "$T/state-meta1-code0" "taskflow/state"
(
  cd "$T/state-meta1-code0"
  export TASKFLOW_ME="dev/claude@mac"
  rem_code_init="$(git ls-remote --heads origin develop | awk 'NR==1{print $1}')"
  bash tools/task.sh freeze SPEC-000 >/dev/null
  bash tools/task.sh claim T-000-01 >/dev/null
  bash tools/task.sh worktree T-000-01 >/dev/null
  wt="../state-meta1-code0.worktrees/T-000-01"
  (cd "$wt" && echo "v2" >> src/app.txt && git add src/app.txt && git commit -qm "T-000-01: v2" && bash tools/task.sh submit T-000-01 >/dev/null)
  sha="$(git -C "$wt" rev-parse HEAD)"
  bash tools/task.sh deliver T-000-01 "$sha" "dev/claude@mac" "consegna" >/dev/null
  write_report "$T/rep-state.json" "$sha"
  TASKFLOW_ME="rev/codex@mac" bash tools/task.sh review T-000-01 --report "$T/rep-state.json" >/dev/null
  rem_state_before="$(git ls-remote --heads origin taskflow/state | awk 'NR==1{print $1}')"
  finish_out="$(bash tools/task.sh finish T-000-01 2>&1)"
  rem_code_after="$(git ls-remote --heads origin develop | awk 'NR==1{print $1}')"
  rem_state_after="$(git ls-remote --heads origin taskflow/state | awk 'NR==1{print $1}')"
  assert_eq "STATE_BRANCH + PUSH_META=1 PUSH_CODE=0: codice non pushato su origin/develop" "$rem_code_after" "$rem_code_init"
  [ "$rem_state_after" != "$rem_state_before" ] && ok "STATE_BRANCH + PUSH_META=1 PUSH_CODE=0: metadati done pushati su origin/taskflow/state" || fail "metadati done non pushati su taskflow/state"
  assert_contains "STATE_BRANCH + PUSH_META=1 PUSH_CODE=0: finish segnala PUSH_CODE=0" "$finish_out" "PUSH_CODE=0"
)

# 6. Valori non validi rifiutati
setup_repo "invalid-cfg" ""
printf '\nPUSH_CODE=2\n' >> "$T/invalid-cfg/.taskflow"
(
  cd "$T/invalid-cfg"
  if out="$(bash tools/task.sh list 2>&1)"; then
    fail "PUSH_CODE=2 dovrebbe essere rifiutato"
  else
    assert_contains "PUSH_CODE=2 rifiutato con errore chiaro" "$out" "PUSH_CODE deve essere 0 o 1"
  fi
)

PASS="$(grep -c '^OK$' "$RESULTS" || true)"
FAIL="$(grep -c '^FAIL$' "$RESULTS" || true)"
echo "Risultato: $PASS ok, $FAIL falliti"
[ "$FAIL" = 0 ]
