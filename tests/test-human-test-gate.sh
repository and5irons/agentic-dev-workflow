#!/usr/bin/env bash
# SPEC-041 / T-041-01: gate configurabile di test manuale umano (REQUIRE_HUMAN_TEST),
# comando task.sh confirm-test, blocco in finish (+ --skip-human-test) e decisione board --json.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd -P)"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/test-human-test-gate.XXXXXXXX")"
trap 'rm -rf "$TMP"' EXIT

cmp -s "$ROOT/tools/task.sh" "$ROOT/scaffold/common/tools/task.sh" || {
  echo "ERRORE: tools/task.sh e scaffold/common/tools/task.sh differiscono" >&2
  exit 1
}
bash -n "$ROOT/tools/task.sh"

export GIT_TERMINAL_PROMPT=0

PASS=0
ok() { PASS=$((PASS + 1)); echo "  ok   $*"; }

mkrepo() {
  local dir="$1" extra_cfg="${2:-}"
  git init -q "$dir"
  git -C "$dir" symbolic-ref HEAD refs/heads/develop
  git -C "$dir" config user.name Test
  git -C "$dir" config user.email test@example.invalid
  git -C "$dir" config commit.gpgsign false
  mkdir -p "$dir/src"
  printf 'v1\n' > "$dir/src/app.txt"
  git -C "$dir" add -- src/app.txt
  git -C "$dir" commit -qm init
  (
    cd "$dir"
    bash "$ROOT/install.sh" --local --agentic --ci none . >/dev/null
    if [ -n "$extra_cfg" ]; then
      printf '\n%s\n' "$extra_cfg" >> .taskflow
    fi
    git add -- .
    git commit -qm 'chore: install taskflow'
  )
}

write_spec_and_tasks() {
  local dir="$1" count="${2:-1}"
  mkdir -p "$dir/specs" "$dir/tasks/SPEC-000"
  cat > "$dir/specs/SPEC-000-gate-test.md" <<'EOF'
---
id: SPEC-000
title: Gate test manuale
status: draft
author: dev@mac
created_at: 2026-12-11T10:00Z
frozen_at:
amends:
target: corrente
lane_branch:
---

# SPEC-000 — Gate test manuale

## 1. Requisito funzionale
Modifica src/app.txt.

## 5. Task
| Task | Titolo | Dipende da |
|---|---|---|
| T-000-01 | Prima modifica | — |
EOF
  if [ "$count" -ge 2 ]; then
    printf '| T-000-02 | Seconda modifica | — |\n' >> "$dir/specs/SPEC-000-gate-test.md"
  fi
  cat > "$dir/tasks/SPEC-000/T-000-01-prima-modifica.md" <<'EOF'
---
id: T-000-01
spec: SPEC-000
title: Prima modifica
status: todo
owner:
branch:
claimed_at:
delivered_commit:
approved_commit:
review_round:
criteria_format: ids
depends_on:
level: base
requires:
created_at: 2026-12-11T10:00Z
---

# T-000-01 — Prima modifica

## Obiettivo
Aggiornare src/a.txt.

## File toccati
- `src/a.txt`

## Criteri di accettazione
- [ ] AC-1: `src/a.txt` creato

## Log
EOF
  if [ "$count" -ge 2 ]; then
    cat > "$dir/tasks/SPEC-000/T-000-02-seconda-modifica.md" <<'EOF'
---
id: T-000-02
spec: SPEC-000
title: Seconda modifica
status: todo
owner:
branch:
claimed_at:
delivered_commit:
approved_commit:
review_round:
criteria_format: ids
depends_on:
level: base
requires:
created_at: 2026-12-11T10:00Z
---

# T-000-02 — Seconda modifica

## Obiettivo
Aggiornare src/b.txt.

## File toccati
- `src/b.txt`

## Criteri di accettazione
- [ ] AC-1: `src/b.txt` creato

## Log
EOF
  fi
  git -C "$dir" add -- specs tasks
  git -C "$dir" commit -qm 'spec: aggiungi SPEC-000'
  (
    cd "$dir"
    TASKFLOW_ME="andrea@mac" bash tools/task.sh freeze SPEC-000 >/dev/null
  )
}

deliver_and_approve() {
  local dir="$1" tid="$2" file="$3" content="$4"
  (
    cd "$dir"
    local wt="$TMP/wt-$(basename "$dir")-$tid"
    local worker="andrea/worker@mac"
    local reviewer="andrea/reviewer@mac"
    local orch="andrea/orch@mac"
    TASKFLOW_ME="$worker" bash tools/task.sh claim "$tid" >/dev/null
    TASKFLOW_ME="$worker" bash tools/task.sh worktree "$tid" "$wt" >/dev/null
    mkdir -p "$wt/$(dirname "$file")"
    printf '%s\n' "$content" > "$wt/$file"
    git -C "$wt" add -- "$file"
    git -C "$wt" commit -qm "$tid: aggiorna $file"
    local sha
    sha="$(git -C "$wt" rev-parse HEAD)"
    (cd "$wt" && TASKFLOW_ME="$worker" bash tools/task.sh submit "$tid" >/dev/null)
    TASKFLOW_ME="$orch" bash tools/task.sh deliver "$tid" "$sha" "$worker" "Consegna $tid" >/dev/null
    local rep="$TMP/report-$(basename "$dir")-$tid.json"
    cat > "$rep" <<EOF
{
  "task": "$tid",
  "round": 1,
  "sha": "$sha",
  "reviewer": "$reviewer",
  "criteria": [
    {"id": "AC-1", "outcome": "passato", "evidence": "$file verificato"}
  ],
  "verdict": "approve"
}
EOF
    TASKFLOW_ME="$orch" bash tools/task.sh review "$tid" --report "$rep" >/dev/null
    printf '%s\n' "$sha"
  )
}

echo "=== 1. Default REQUIRE_HUMAN_TEST=0 (retrocompatibile) ==="
repo0="$TMP/repo-default"
mkrepo "$repo0"
write_spec_and_tasks "$repo0" 1
sha0="$(deliver_and_approve "$repo0" T-000-01 src/a.txt "ok-default")"

(
  cd "$repo0"
  TASKFLOW_ME="andrea@mac" bash tools/task.sh check >/dev/null
  bjson="$(bash tools/task.sh board --json)"
  BOARD_JSON="$bjson" python3 - <<'PY'
import json, os
d = json.loads(os.environ["BOARD_JSON"])
ct = [x for x in d["decisions"] if x["kind"] == "confirm_test"]
assert ct == [], f"Non deve emettere confirm_test con REQUIRE_HUMAN_TEST=0: {ct}"
PY
  TASKFLOW_ME="andrea/worker@mac" bash tools/task.sh finish T-000-01 >/dev/null
  [ "$(cat src/a.txt)" = "ok-default" ]
  grep -q '^status: done$' tasks/SPEC-000/T-000-01-prima-modifica.md
  TASKFLOW_ME="andrea@mac" bash tools/task.sh check >/dev/null
)
ok "REQUIRE_HUMAN_TEST=0 (default): nessuna decisione confirm_test e finish riesce senza confirm-test"

echo "=== 2. Validazione REQUIRE_HUMAN_TEST in cmd_check ==="
repo_bad="$TMP/repo-bad"
mkrepo "$repo_bad"
printf '\nREQUIRE_HUMAN_TEST=2\n' >> "$repo_bad/.taskflow"
(
  cd "$repo_bad"
  set +e
  out="$(bash tools/task.sh check 2>&1)"
  rc=$?
  set -e
  [ "$rc" -ne 0 ]
  printf '%s' "$out" | grep -qF -- "REQUIRE_HUMAN_TEST deve essere 0 o 1"
)
ok "cmd_check rifiuta REQUIRE_HUMAN_TEST non valido"

echo "=== 3. REQUIRE_HUMAN_TEST=1: blocco finish, board --json confirm_test, confirm-test e finish ==="
repo1="$TMP/repo-gate"
mkrepo "$repo1" "REQUIRE_HUMAN_TEST=1"
write_spec_and_tasks "$repo1" 2
sha1="$(deliver_and_approve "$repo1" T-000-01 src/a.txt "ok-gate-1")"

(
  cd "$repo1"
  TASKFLOW_ME="andrea@mac" bash tools/task.sh check >/dev/null

  # confirm-test su task non approvato (todo) deve fallire
  set +e
  ct_todo_out="$(TASKFLOW_ME="andrea@mac" bash tools/task.sh confirm-test T-000-02 "non pronto" 2>&1)"
  ct_todo_rc=$?
  set -e
  [ "$ct_todo_rc" -ne 0 ]

  # finish prima di confirm-test deve fallire con messaggio chiaro
  set +e
  fin_err="$(TASKFLOW_ME="andrea/worker@mac" bash tools/task.sh finish T-000-01 2>&1)"
  fin_rc=$?
  set -e
  [ "$fin_rc" -ne 0 ]
  printf '%s' "$fin_err" | grep -qF -- "confirm-test T-000-01"
  printf '%s' "$fin_err" | grep -qF -- "--skip-human-test"

  # --skip-human-test con motivo vuoto deve fallire
  set +e
  empty_err="$(TASKFLOW_ME="andrea/worker@mac" bash tools/task.sh finish T-000-01 --skip-human-test "" 2>&1)"
  empty_rc=$?
  set -e
  [ "$empty_rc" -ne 0 ]

  # board --json emette la decisione confirm_test
  bjson_before="$(bash tools/task.sh board --json)"
  btext_before="$(bash tools/task.sh board)"
  BOARD_JSON="$bjson_before" BOARD_TEXT="$btext_before" EXP_SHA="$sha1" python3 - <<'PY'
import json, os
d = json.loads(os.environ["BOARD_JSON"])
ct = [x for x in d["decisions"] if x["kind"] == "confirm_test"]
assert len(ct) == 1, f"Attesa 1 decisione confirm_test, trovata: {ct}"
assert ct[0] == {
    "kind": "confirm_test",
    "task": "T-000-01",
    "spec": "SPEC-000",
    "sha": os.environ["EXP_SHA"],
    "title": "Prima modifica",
}, ct[0]
assert "confermare test manuale T-000-01" in os.environ["BOARD_TEXT"], os.environ["BOARD_TEXT"]
PY
)
ok "REQUIRE_HUMAN_TEST=1: finish bloccato prima di confirm-test e board --json emette confirm_test"

(
  cd "$repo1"
  # confirm-test con nota
  TASKFLOW_ME="andrea@mac" bash tools/task.sh confirm-test T-000-01 "Verificato su device" >/dev/null
  tf="tasks/SPEC-000/T-000-01-prima-modifica.md"
  grep -q "^manual_test_commit: $sha1$" "$tf"
  grep -q "^manual_test_by: andrea@mac$" "$tf"
  grep -Eq '^manual_test_at: [0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}Z$' "$tf"
  grep -qF -- "confirm-test $sha1 — Verificato su device" "$tf"
  TASKFLOW_ME="andrea@mac" bash tools/task.sh check >/dev/null

  # board --json non emette più confirm_test per T-000-01
  bjson_after="$(bash tools/task.sh board --json)"
  BOARD_JSON="$bjson_after" EXP_SHA="$sha1" python3 - <<'PY'
import json, os
d = json.loads(os.environ["BOARD_JSON"])
ct = [x for x in d["decisions"] if x["kind"] == "confirm_test"]
assert ct == [], f"La decisione confirm_test doveva sparire: {ct}"
t1 = next(t for t in d["tasks"] if t["id"] == "T-000-01")
assert t1["manual_test_commit"] == os.environ["EXP_SHA"], t1
assert t1["manual_test_by"] == "andrea@mac", t1
assert t1["manual_test_at"].endswith("Z"), t1
PY

  # ora finish riesce
  TASKFLOW_ME="andrea/worker@mac" bash tools/task.sh finish T-000-01 >/dev/null
  [ "$(cat src/a.txt)" = "ok-gate-1" ]
  grep -q '^status: done$' "$tf"
  TASKFLOW_ME="andrea@mac" bash tools/task.sh check >/dev/null
)
ok "confirm-test registra frontmatter+log, rimuove confirm_test da board --json e sblocca finish"

echo "=== 4. REQUIRE_HUMAN_TEST=1: bypass esplicito --skip-human-test registra motivo nel log ==="
sha2="$(deliver_and_approve "$repo1" T-000-02 src/b.txt "ok-gate-2")"
(
  cd "$repo1"
  bjson2="$(bash tools/task.sh board --json)"
  BOARD_JSON="$bjson2" EXP_SHA="$sha2" python3 - <<'PY'
import json, os
d = json.loads(os.environ["BOARD_JSON"])
ct = [x for x in d["decisions"] if x["kind"] == "confirm_test"]
assert len(ct) == 1 and ct[0]["task"] == "T-000-02" and ct[0]["sha"] == os.environ["EXP_SHA"], ct
PY

  TASKFLOW_ME="andrea/worker@mac" bash tools/task.sh finish T-000-02 --skip-human-test "test su hardware delegato" >/dev/null
  tf2="tasks/SPEC-000/T-000-02-seconda-modifica.md"
  [ "$(cat src/b.txt)" = "ok-gate-2" ]
  grep -q '^status: done$' "$tf2"
  grep -qF -- "skip-human-test: test su hardware delegato" "$tf2"

  bjson_final="$(bash tools/task.sh board --json)"
  BOARD_JSON="$bjson_final" python3 - <<'PY'
import json, os
d = json.loads(os.environ["BOARD_JSON"])
ct = [x for x in d["decisions"] if x["kind"] == "confirm_test"]
assert ct == [], f"Nessuna confirm_test attesa su task done: {ct}"
PY
  TASKFLOW_ME="andrea@mac" bash tools/task.sh check >/dev/null
)
ok "finish --skip-human-test riesce e registra il motivo nel log del task"

echo
echo "Risultato: $PASS passati, 0 falliti."
