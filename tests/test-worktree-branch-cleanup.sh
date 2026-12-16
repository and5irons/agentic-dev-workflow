#!/usr/bin/env bash
# Suite isolata per SPEC-038 RF-3 (T-038-02): pulizia automatica worktree gitignored e branch dopo finish, backport e prune-branches.
set -euo pipefail

HERE="$(cd "$(dirname "$0")/.." && pwd -P)"
T="$(cd "$(mktemp -d "${TMPDIR:-/tmp}/test-worktree-branch-cleanup.XXXXXXXX")" && pwd -P)"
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
local_has() { git -C "$1" rev-parse -q --verify "refs/heads/$2" >/dev/null; }
remote_has() { [ -n "$(git -C "$1" ls-remote --heads origin "$2" | awk 'NR==1{print $1}')" ]; }
assert_branch_state() {
  local label="$1" work="$2" br="$3" exp="$4" loc=absent rem=absent
  local_has "$work" "$br" && loc=present
  remote_has "$work" "$br" && rem=present
  assert_eq "$label: locale $br" "$loc" "$exp"
  assert_eq "$label: remoto $br" "$rem" "$exp"
}
assert_worktree_absent() {
  local label="$1" work="$2" wt="$3"
  if [ ! -e "$wt" ]; then ok "$label: directory rimossa"
  else fail "$label: directory ancora presente ($wt)"; fi
  if git -C "$work" worktree list --porcelain | grep -Fq "worktree $wt"; then
    fail "$label: ancora registrata in git worktree list"
  else
    ok "$label: rimossa da git worktree list"
  fi
}
assert_worktree_present() {
  local label="$1" work="$2" wt="$3"
  if [ -d "$wt" ]; then ok "$label: directory conservata"
  else fail "$label: directory rimossa inaspettatamente ($wt)"; fi
  if git -C "$work" worktree list --porcelain | grep -Fq "worktree $wt"; then
    ok "$label: presente in git worktree list"
  else
    fail "$label: assente da git worktree list"
  fi
}

export GIT_TERMINAL_PROMPT=0
printf 'sdk.dir=/tmp/fake-sdk\n' > "$T/shared-local.properties"

setup_repo() {
  local name="$1" bare="$T/$1.git" work="$T/$1"
  git init -q --bare -b develop "$bare"
  git clone -q "$bare" "$work" 2>/dev/null
  (
    cd "$work"
    git config user.name "Test"
    git config user.email "test@example.invalid"
    git config commit.gpgsign false
    cat > .gitignore <<'EOF'
build/
local.properties
EOF
    mkdir -p src
    echo "v1" > src/app.txt
    git add .gitignore src/app.txt
    git commit -qm "init"
    git push -q -u origin develop
    bash "$HERE/install.sh" --agentic --base develop --ci none --spec-engine legacy . >/dev/null
    git add -A
    git commit -qm "chore: installa flusso"
    git push -q origin develop
  )
}

write_report() {
  local out="$1" id="$2" sha="$3" tf="$4"
  python3 - "$id" "$sha" "$tf" > "$out" <<'PY'
import json, re, sys
tid, sha, tf = sys.argv[1], sys.argv[2], sys.argv[3]
text = open(tf, encoding="utf-8").read()
ids = re.findall(r'^- \[[ xX]\] (AC-[0-9]+):', text, re.M) or ["AC-1"]
json.dump({
    "task": tid,
    "round": 1,
    "sha": sha,
    "reviewer": "rev/codex@mac",
    "criteria": [{"id": cid, "outcome": "passato", "evidence": "ok"} for cid in ids],
    "verdict": "approve",
}, sys.stdout)
PY
}

add_single_spec_and_task() {
  local work="$1"
  (
    cd "$work"
    export TASKFLOW_ME="dev/claude@mac"
    bash tools/task.sh new-spec "Prova cleanup" >/dev/null
    bash tools/task.sh new-task SPEC-000 "Modifica app" >/dev/null
    local sf tf
    sf="$(ls specs/SPEC-000-*.md)"
    tf="$(ls tasks/SPEC-000/T-000-01-*.md)"
    cat > "$sf" <<'EOF'
---
id: SPEC-000
title: Prova cleanup
status: draft
author: dev/claude@mac
created_at: 2026-12-11T10:00Z
frozen_at:
amends:
target: corrente
lane_branch:
---

# SPEC-000 — Prova cleanup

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

deliver_and_approve() {
  local work="$1" id="$2" wt="$3" file="$4" content="$5" rep="$6"
  cd "$work"
  export TASKFLOW_ME="dev/claude@mac"
  bash tools/task.sh claim "$id" >/dev/null
  bash tools/task.sh worktree "$id" "$wt" >/dev/null
  printf '%s\n' "$content" >> "$wt/$file"
  git -C "$wt" add -- "$file"
  git -C "$wt" commit -qm "$id: aggiorna $file"
  (cd "$wt" && bash "$work/tools/task.sh" submit "$id" >/dev/null)
  SHA="$(git -C "$wt" rev-parse HEAD)"
  BR="$(git -C "$wt" rev-parse --abbrev-ref HEAD)"
  local tf
  tf="$(ls "$work"/tasks/*/"$id"-*.md)"
  bash tools/task.sh deliver "$id" "$SHA" "dev/claude@mac" "ok" >/dev/null
  write_report "$rep" "$id" "$SHA" "$tf"
  TASKFLOW_ME="rev/codex@mac" bash tools/task.sh review "$id" --report "$rep" >/dev/null
}

echo "Pulizia automatica worktree gitignored e branch (SPEC-038 RF-3)"

# 0. Allineamento e sintassi
if cmp -s "$HERE/tools/task.sh" "$HERE/scaffold/common/tools/task.sh"; then
  ok "tools/task.sh e scaffold/common/tools/task.sh identici"
else
  fail "tools/task.sh diverge da scaffold/common/tools/task.sh"
fi
if bash -n "$HERE/tools/task.sh"; then
  ok "bash -n tools/task.sh superato"
else
  fail "bash -n tools/task.sh fallito"
fi

# 1. finish su ramo singolo con file gitignored (build/out.txt + symlink local.properties)
setup_repo "finish-ignored"
add_single_spec_and_task "$T/finish-ignored"
(
  cd "$T/finish-ignored"
  export TASKFLOW_ME="dev/claude@mac"
  bash tools/task.sh freeze SPEC-000 >/dev/null
  WT="$T/wt-finish-ignored"
  deliver_and_approve "$T/finish-ignored" T-000-01 "$WT" src/app.txt "v2" "$T/rep-1.json"
  mkdir -p "$WT/build"
  echo "compiled artifact" > "$WT/build/out.txt"
  ln -s "$T/shared-local.properties" "$WT/local.properties"
  assert_eq "worktree con soli file gitignored: status --porcelain vuoto" "$(git -C "$WT" status --porcelain)" ""
  out="$(bash tools/task.sh finish T-000-01 2>&1)"
  assert_contains "finish con gitignored: segnala Worktree rimossa" "$out" "Worktree rimossa:"
  assert_worktree_absent "finish con gitignored" "$T/finish-ignored" "$WT"
  assert_branch_state "finish con gitignored" "$T/finish-ignored" "$BR" absent
  grep -qx "v2" "$T/finish-ignored/src/app.txt" && ok "finish con gitignored: codice integrato in develop" || fail "finish con gitignored: codice non integrato"
)

# 2a. finish conserva worktree con file untracked NON ignorato
setup_repo "finish-untracked"
add_single_spec_and_task "$T/finish-untracked"
(
  cd "$T/finish-untracked"
  export TASKFLOW_ME="dev/claude@mac"
  bash tools/task.sh freeze SPEC-000 >/dev/null
  WT="$T/wt-finish-untracked"
  deliver_and_approve "$T/finish-untracked" T-000-01 "$WT" src/app.txt "v2" "$T/rep-2a.json"
  mkdir -p "$WT/build"
  echo "ignored" > "$WT/build/out.txt"
  echo "bozza importante" > "$WT/notes-non-ignored.txt"
  out="$(bash tools/task.sh finish T-000-01 2>&1)"
  assert_contains "finish con untracked non ignorato: segnala Worktree conservata" "$out" "Worktree conservata:"
  assert_worktree_present "finish con untracked non ignorato" "$T/finish-untracked" "$WT"
  [ -f "$WT/notes-non-ignored.txt" ] && ok "finish con untracked non ignorato: file preservato" || fail "finish con untracked non ignorato: file perso"
  local_has "$T/finish-untracked" "$BR" && ok "finish con untracked non ignorato: branch locale conservato" || fail "finish con untracked non ignorato: branch locale rimosso"
)

# 2b. finish conserva worktree con modifica tracciata non committata
setup_repo "finish-tracked-dirty"
add_single_spec_and_task "$T/finish-tracked-dirty"
(
  cd "$T/finish-tracked-dirty"
  export TASKFLOW_ME="dev/claude@mac"
  bash tools/task.sh freeze SPEC-000 >/dev/null
  WT="$T/wt-finish-tracked-dirty"
  deliver_and_approve "$T/finish-tracked-dirty" T-000-01 "$WT" src/app.txt "v2" "$T/rep-2b.json"
  echo "modifica locale wip" >> "$WT/src/app.txt"
  out="$(bash tools/task.sh finish T-000-01 2>&1)"
  assert_contains "finish con modifica tracciata: segnala Worktree conservata" "$out" "Worktree conservata:"
  assert_worktree_present "finish con modifica tracciata" "$T/finish-tracked-dirty" "$WT"
  grep -qx "modifica locale wip" "$WT/src/app.txt" && ok "finish con modifica tracciata: modifica preservata" || fail "finish con modifica tracciata: modifica persa"
  local_has "$T/finish-tracked-dirty" "$BR" && ok "finish con modifica tracciata: branch locale conservato" || fail "finish con modifica tracciata: branch locale rimosso"
)

# 3. prune-branches rimuove worktree pulita (anche con gitignored) e branch residuo di task done
setup_repo "prune-wt"
(
  cd "$T/prune-wt"
  export TASKFLOW_ME="dev/claude@mac"
  git config core.hooksPath /dev/null
  mkdir -p specs tasks/SPEC-999
  cat > specs/SPEC-999-prova.md <<'EOF'
---
id: SPEC-999
title: Prova prune
status: frozen
author: dev/claude@mac
created_at: 2026-12-11T10:00Z
frozen_at: 2026-12-11T10:01Z
target: corrente
lane_branch:
---

# SPEC-999 — Prova prune
EOF
  mk_task() {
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
  mk_task T-999-01 done task/T-999-01-pulito
  mk_task T-999-02 done task/T-999-02-sporco
  mk_task T-999-03 done task/T-999-03-non-integrato
  git add specs tasks
  git commit -q --no-verify -m "stato: task per prune-branches"
  git push -q origin develop

  # Task 1: integrato + worktree con soli file gitignored
  WT1="$T/wt-prune-clean"
  git worktree add -q -b task/T-999-01-pulito "$WT1" develop
  git push -q origin task/T-999-01-pulito
  mkdir -p "$WT1/build"
  echo "artifact" > "$WT1/build/out.txt"
  ln -s "$T/shared-local.properties" "$WT1/local.properties"

  # Task 2: integrato + worktree con file untracked non ignorato
  WT2="$T/wt-prune-dirty"
  git worktree add -q -b task/T-999-02-sporco "$WT2" develop
  git push -q origin task/T-999-02-sporco
  echo "da tenere" > "$WT2/untracked.txt"

  # Task 3: NON integrato + worktree pulita
  WT3="$T/wt-prune-unmerged"
  git worktree add -q -b task/T-999-03-non-integrato "$WT3" develop
  echo "extra" > "$WT3/src/extra.txt"
  git -C "$WT3" add src/extra.txt
  git -C "$WT3" commit -qm "commit non integrato"
  git push -q origin task/T-999-03-non-integrato

  dry_out="$(bash tools/task.sh prune-branches --dry-run 2>&1)"
  assert_contains "prune --dry-run: elenca task/T-999-01-pulito" "$dry_out" "task/T-999-01-pulito"
  assert_worktree_present "prune --dry-run non rimuove WT1" "$T/prune-wt" "$WT1"

  prune_out="$(bash tools/task.sh prune-branches 2>&1)"
  assert_contains "prune-branches: segnala Worktree rimossa per WT1" "$prune_out" "Worktree rimossa: $WT1"
  assert_worktree_absent "prune-branches WT1 (gitignored)" "$T/prune-wt" "$WT1"
  assert_branch_state "prune-branches task/T-999-01-pulito" "$T/prune-wt" "task/T-999-01-pulito" absent

  assert_worktree_present "prune-branches conserva WT2 sporca" "$T/prune-wt" "$WT2"
  local_has "$T/prune-wt" "task/T-999-02-sporco" && ok "prune-branches conserva branch locale di WT2 sporca" || fail "prune-branches ha rimosso branch locale di WT2 sporca"

  assert_worktree_present "prune-branches conserva WT3 non integrata" "$T/prune-wt" "$WT3"
  assert_branch_state "prune-branches conserva branch non integrato" "$T/prune-wt" "task/T-999-03-non-integrato" present
)

# 4. finish multi-ramo e backport ripuliscono worktree e branch residui al completamento
setup_repo "backport-cleanup"
(
  cd "$T/backport-cleanup"
  export TASKFLOW_ME="dev/claude@mac"
  git branch maintenance develop
  git switch -qc release
  echo "solo release" > release-only.txt
  git add release-only.txt
  git commit -qm "init release"
  git switch -q develop
  git push -q origin release maintenance

  bash tools/task.sh new-spec "Hotfix multi" --type hotfix --base release --merge-into 'release, develop, maintenance' >/dev/null
  bash tools/task.sh new-task SPEC-000 "Fix uno" >/dev/null
  bash tools/task.sh new-task SPEC-000 "Fix due" >/dev/null
  git add specs tasks
  git diff --cached --quiet || git commit -qm "spec: hotfix multi-ramo"
  git push -q origin develop
  bash tools/task.sh freeze SPEC-000 >/dev/null

  # 4a: finish su multi-ramo rimuove subito worktree con gitignored + branch locale e remoto
  WT1="$T/wt-bp-1"
  deliver_and_approve "$T/backport-cleanup" T-000-01 "$WT1" src/fix1.txt "fix1" "$T/rep-bp1.json"
  BR1="$BR"
  mkdir -p "$WT1/build"
  echo "out" > "$WT1/build/out.txt"
  ln -s "$T/shared-local.properties" "$WT1/local.properties"
  bash tools/task.sh finish T-000-01 >/dev/null
  assert_worktree_absent "finish multi-ramo WT1" "$T/backport-cleanup" "$WT1"
  assert_branch_state "finish multi-ramo BR1" "$T/backport-cleanup" "$BR1" absent

  # 4b: T-000-02 mantiene worktree al finish per un file temporaneo; poi pulita prima del backport
  WT2="$T/wt-bp-2"
  deliver_and_approve "$T/backport-cleanup" T-000-02 "$WT2" src/fix2.txt "fix2" "$T/rep-bp2.json"
  BR2="$BR"
  mkdir -p "$WT2/build"
  echo "out2" > "$WT2/build/out.txt"
  echo "temporaneo" > "$WT2/temp-untracked.txt"
  bash tools/task.sh finish T-000-02 >/dev/null
  assert_worktree_present "finish multi-ramo conserva WT2 sporca" "$T/backport-cleanup" "$WT2"
  local_has "$T/backport-cleanup" "$BR2" && ok "finish multi-ramo: BR2 locale ancora presente" || fail "finish multi-ramo: BR2 locale già rimosso"

  # Rimuove il file temporaneo lasciando solo artefatti gitignored e simula anche un ref remoto residuo
  rm -f "$WT2/temp-untracked.txt"
  git push -q origin "$BR2:refs/heads/$BR2"

  # Primo backport parziale (--into develop): resta ancora maintenance pendente -> nessun cleanup prematuro su T-000-02
  bash tools/task.sh backport T-000-02 --into develop >/dev/null
  assert_worktree_present "backport parziale conserva WT2 finché restano target pendenti" "$T/backport-cleanup" "$WT2"
  assert_branch_state "backport parziale conserva BR2" "$T/backport-cleanup" "$BR2" present

  # Completamento dell'ultimo backport (--into maintenance): ripulisce WT2 (con gitignored) e BR2 locale+remoto
  bp_out="$(bash tools/task.sh backport T-000-02 --into maintenance 2>&1)"
  assert_contains "backport finale: segnala Worktree rimossa" "$bp_out" "Worktree rimossa: $WT2"
  assert_worktree_absent "backport finale WT2" "$T/backport-cleanup" "$WT2"
  assert_branch_state "backport finale BR2" "$T/backport-cleanup" "$BR2" absent

  # Verifica che il codice di T-000-02 sia arrivato su tutti i target
  git cat-file -e origin/release:src/fix2.txt && ok "backport finale: fix2 su origin/release" || fail "backport finale: manca fix2 su origin/release"
  git cat-file -e develop:src/fix2.txt && ok "backport finale: fix2 su develop" || fail "backport finale: manca fix2 su develop"
  git cat-file -e origin/maintenance:src/fix2.txt && ok "backport finale: fix2 su origin/maintenance" || fail "backport finale: manca fix2 su origin/maintenance"

  # Anche backport a livello di SPEC completa il resto (T-000-01) senza errori
  bash tools/task.sh backport SPEC-000 >/dev/null
  git cat-file -e develop:src/fix1.txt && ok "backport SPEC-000: fix1 su develop" || fail "backport SPEC-000: manca fix1 su develop"
  git cat-file -e origin/maintenance:src/fix1.txt && ok "backport SPEC-000: fix1 su origin/maintenance" || fail "backport SPEC-000: manca fix1 su origin/maintenance"
)

OK_N="$(grep -c '^OK$' "$RESULTS" || true)"
FAIL_N="$(grep -c '^FAIL$' "$RESULTS" || true)"
echo "Riepilogo: $OK_N ok, $FAIL_N falliti."
[ "$FAIL_N" -eq 0 ]
