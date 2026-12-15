#!/usr/bin/env bash
# Suite isolata per SPEC-023 (T-023-01): pulizia branch al finish e comando prune-branches.
set -euo pipefail

HERE="$(cd "$(dirname "$0")/.." && pwd -P)"
T="$(mktemp -d "${TMPDIR:-/tmp}/test-prune-branches.XXXXXXXX")"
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
  if printf '%s' "$hay" | grep -qF -- "$needle"; then ok "$label"
  else fail "$label (manca '$needle' in: $hay)"; fi
}
assert_not_contains() {
  local label="$1" hay="$2" needle="$3"
  if printf '%s' "$hay" | grep -qF -- "$needle"; then fail "$label (trovato '$needle' in: $hay)"
  else ok "$label"; fi
}
local_has() { git -C "$1" rev-parse -q --verify "refs/heads/$2" >/dev/null; }
remote_has() { [ -n "$(git -C "$1" ls-remote --heads origin "$2" | awk 'NR==1{print $1}')" ]; }
assert_branch_state() { # etichetta repo ramo atteso(present|absent)
  local label="$1" work="$2" br="$3" exp="$4" loc=absent rem=absent
  local_has "$work" "$br" && loc=present
  remote_has "$work" "$br" && rem=present
  assert_eq "$label: locale $br" "$loc" "$exp"
  assert_eq "$label: remoto $br" "$rem" "$exp"
}

setup_repo() {
  local name="$1" bare="$T/$1.git" work="$T/$1"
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
    git add -A
    git commit -qm "chore: installa flusso"
    git push -q origin develop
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

add_spec_and_task() {
  local work="$1"
  (
    cd "$work"
    export TASKFLOW_ME="dev/claude@mac"
    bash tools/task.sh new-spec "Prova prune" >/dev/null
    bash tools/task.sh new-task SPEC-000 "Modifica app" >/dev/null
    local sf tf
    sf="$(ls specs/SPEC-000-*.md)"
    tf="$(ls tasks/SPEC-000/T-000-01-*.md)"
    cat > "$sf" <<'EOF'
---
id: SPEC-000
title: Prova prune
status: draft
author: dev/claude@mac
created_at: 2026-12-10T10:00Z
frozen_at:
amends:
target: corrente
lane_branch:
---

# SPEC-000 — Prova prune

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
    git push -q origin develop
  )
}

# Porta T-000-01 fino alla revisione positiva; imposta SHA, BR e WT.
deliver_and_approve() {
  local work="$1" name="$2"
  cd "$work"
  export TASKFLOW_ME="dev/claude@mac"
  bash tools/task.sh freeze SPEC-000 >/dev/null
  bash tools/task.sh claim T-000-01 >/dev/null
  bash tools/task.sh worktree T-000-01 >/dev/null
  WT="../$name.worktrees/T-000-01"
  (cd "$WT" && echo "v2" >> src/app.txt && git add src/app.txt && git commit -qm "T-000-01: v2" && bash tools/task.sh submit T-000-01 >/dev/null)
  SHA="$(git -C "$WT" rev-parse HEAD)"
  BR="$(git -C "$WT" rev-parse --abbrev-ref HEAD)"
  bash tools/task.sh deliver T-000-01 "$SHA" "dev/claude@mac" "ok" >/dev/null
  write_report "$T/rep-$name.json" "$SHA"
  TASKFLOW_ME="rev/codex@mac" bash tools/task.sh review T-000-01 --report "$T/rep-$name.json" >/dev/null
}

echo "Pulizia branch al finish e prune-branches"

# 0. Allineamento file e usage
if diff -q "$HERE/tools/task.sh" "$HERE/scaffold/common/tools/task.sh" >/dev/null; then
  ok "tools/task.sh e scaffold/common/tools/task.sh identici"
else
  fail "tools/task.sh diverge da scaffold/common/tools/task.sh"
fi
assert_contains "usage elenca prune-branches" "$(bash "$HERE/tools/task.sh" help 2>&1)" "prune-branches [--dry-run]"

# 1. finish elimina branch locale e remoto del task
setup_repo "finish-del"
add_spec_and_task "$T/finish-del"
(
  deliver_and_approve "$T/finish-del" "finish-del"
  remote_has "$T/finish-del" "$BR" && ok "prima del finish: il remoto ha $BR" || fail "prima del finish: remoto senza $BR"
  bash tools/task.sh finish T-000-01 >/dev/null
  assert_branch_state "finish" "$T/finish-del" "$BR" absent
  grep -qx "v2" src/app.txt && ok "finish: codice integrato in develop" || fail "finish: codice non integrato"
  assert_eq "finish: develop locale = remoto" "$(git rev-parse develop)" "$(git ls-remote --heads origin develop | awk 'NR==1{print $1}')"
)

# 2. finish non fallisce se il branch locale è già assente
setup_repo "finish-absent"
add_spec_and_task "$T/finish-absent"
(
  deliver_and_approve "$T/finish-absent" "finish-absent"
  git worktree remove --force "$WT"
  git branch -q -D "$BR"
  local_has . "$BR" && fail "preparazione: il branch locale esiste ancora" || ok "preparazione: branch locale già assente"
  if bash tools/task.sh finish T-000-01 >/dev/null 2>&1; then ok "finish con branch locale già assente: riuscito"
  else fail "finish con branch locale già assente: fallito"; fi
  assert_branch_state "finish (locale già assente)" "$T/finish-absent" "$BR" absent
  assert_eq "finish (locale già assente): task done" "$(grep -m1 '^status:' tasks/SPEC-000/T-000-01-*.md | awk '{print $2}')" "done"
)

# 3. prune-branches: --dry-run e pulizia selettiva
setup_repo "prune"
(
  cd "$T/prune"
  export TASKFLOW_ME="dev/claude@mac"
  git config core.hooksPath /dev/null
  mkdir -p tasks/SPEC-999
  mk_task() { # id stato ramo
    cat > "tasks/SPEC-999/$1-prova.md" <<EOF
---
id: $1
spec: SPEC-999
title: Prova $1
status: $2
level: base
owner:
branch: $3
---

# $1
EOF
  }
  mk_task T-999-01 done task/done-merged
  mk_task T-999-02 done task/done-unmerged
  mk_task T-999-03 in-progress task/in-progress
  mk_task T-999-04 todo task/todo
  mk_task T-999-05 suspended task/suspended
  mk_task T-999-06 done task/done-merged-local-only
  git add tasks
  git commit -q --no-verify -m "stato: task di prova"
  git push -q origin develop
  # rami integrati (tip antenato di develop): locali e remoti
  for b in done-merged in-progress todo suspended orphan; do git branch "task/$b" develop; git push -q origin "task/$b"; done
  [ "$(git rev-parse --abbrev-ref HEAD)" = develop ]
  git branch task/done-merged-local-only develop
  # ramo done non mergiato: un commit in più rispetto a develop
  git switch -q -c task/done-unmerged
  echo "wip" > src/unmerged.txt && git add src/unmerged.txt && git commit -qm "wip non integrato"
  git push -q origin task/done-unmerged
  git switch -q develop
  git branch -f task/orphan develop

  out="$(bash tools/task.sh prune-branches --dry-run 2>&1)"
  assert_contains "dry-run: elenca il branch locale done+mergiato" "$out" "task/done-merged"
  assert_contains "dry-run: elenca il branch remoto done+mergiato" "$out" "origin/task/done-merged"
  assert_contains "dry-run: elenca il branch locale-only" "$out" "task/done-merged-local-only"
  assert_not_contains "dry-run: ignora il done non mergiato" "$out" "done-unmerged"
  assert_not_contains "dry-run: ignora in-progress" "$out" "task/in-progress"
  assert_not_contains "dry-run: ignora todo" "$out" "task/todo"
  assert_not_contains "dry-run: ignora suspended" "$out" "task/suspended"
  assert_not_contains "dry-run: ignora rami non collegati" "$out" "task/orphan"
  assert_branch_state "dry-run non elimina" "$T/prune" "task/done-merged" present
  local_has . task/done-merged-local-only && ok "dry-run non elimina il locale-only" || fail "dry-run ha eliminato il locale-only"

  bash tools/task.sh prune-branches >/dev/null
  assert_branch_state "prune: done+mergiato eliminato" "$T/prune" "task/done-merged" absent
  local_has . task/done-merged-local-only && fail "prune: locale-only non eliminato" || ok "prune: locale-only eliminato"
  assert_branch_state "prune: done non mergiato intatto" "$T/prune" "task/done-unmerged" present
  assert_branch_state "prune: in-progress intatto" "$T/prune" "task/in-progress" present
  assert_branch_state "prune: todo intatto" "$T/prune" "task/todo" present
  assert_branch_state "prune: suspended intatto" "$T/prune" "task/suspended" present
  assert_branch_state "prune: ramo non collegato intatto" "$T/prune" "task/orphan" present
  assert_branch_state "prune: develop intatto" "$T/prune" "develop" present

  if bash tools/task.sh prune-branches >/dev/null 2>&1; then ok "prune ripetuto: nessun errore"; else fail "prune ripetuto: fallito"; fi
  if bash tools/task.sh prune-branches --bogus >/dev/null 2>&1; then fail "opzione sconosciuta accettata"; else ok "opzione sconosciuta rifiutata"; fi
)

fails="$(grep -c '^FAIL$' "$RESULTS" || true)"
oks="$(grep -c '^OK$' "$RESULTS" || true)"
echo
echo "Risultato: $oks ok, $fails falliti"
[ "$fails" = 0 ]
