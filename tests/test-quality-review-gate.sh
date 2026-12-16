#!/usr/bin/env bash
# SPEC-043 / T-043-01: gate di qualità del codice nella revisione (quality_findings),
# retrocompatibilità con referti storici e aggregazione in task.sh retro.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd -P)"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/test-quality-review-gate.XXXXXXXX")"
trap 'rm -rf "$TMP"' EXIT

cmp -s "$ROOT/tools/task.sh" "$ROOT/scaffold/common/tools/task.sh" || {
  echo "ERRORE: tools/task.sh e scaffold/common/tools/task.sh differiscono" >&2
  exit 1
}
bash -n "$ROOT/tools/task.sh"

export GIT_TERMINAL_PROMPT=0

PASS=0
ok() { PASS=$((PASS + 1)); echo "  ok   $*"; }

# 1. Validazione sintattica e strutturale dello schema JSON
python3 - "$ROOT/scaffold/common/review-report.schema.json" <<'PY'
import json, sys
schema = json.load(open(sys.argv[1], encoding="utf-8"))
assert "quality_findings" in schema["properties"], "quality_findings assente nello schema"
assert "quality_findings" not in schema["required"], "quality_findings non deve essere required (retrocompatibilità)"
qf_item = schema["properties"]["quality_findings"]["items"]
assert set(qf_item["required"]) == {"severity", "category", "location", "evidence"}
assert set(qf_item["properties"]["severity"]["enum"]) == {"blocking", "advisory"}
assert set(qf_item["properties"]["category"]["enum"]) == {"qualita", "complessita", "duplicazione", "dead-code", "architettura"}
assert "anyOf" in schema["else"], "else dello schema deve consentire changes funzionale o qualitativo"
PY
ok "review-report.schema.json valido e retrocompatibile"

mkrepo() {
  local dir="$1"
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
    printf '\nSPEC_ENGINE=legacy\n' >> .taskflow
    git add -- .
    git commit -qm 'chore: install taskflow'
  )
}

write_spec_and_tasks() {
  local dir="$1"
  mkdir -p "$dir/specs" "$dir/tasks/SPEC-000"
  cat > "$dir/specs/SPEC-000-quality-gate.md" <<'EOF'
---
id: SPEC-000
title: Quality gate test
status: draft
author: dev@mac
created_at: 2026-12-16T08:00Z
frozen_at:
amends:
target: corrente
lane_branch:
---

# SPEC-000 — Quality gate test

## 1. Requisito funzionale
Modifica src/app.txt.
EOF
  for idx in 01 02 03; do
    cat > "$dir/tasks/SPEC-000/T-000-${idx}-task.md" <<EOF
---
id: T-000-${idx}
spec: SPEC-000
title: Task ${idx}
status: todo
owner:
branch:
delivered_commit:
approved_commit:
review_round:
criteria_format: ids
depends_on:
---

# T-000-${idx} — Task ${idx}

## File toccati
- \`src/app-${idx}.txt\`

## Criteri di accettazione
- [ ] AC-1: comportamento verificato

## Log
EOF
  done
  git -C "$dir" add -- specs/ tasks/
  git -C "$dir" commit -qm 'spec: aggiungi SPEC-000 e task'
}

deliver_task() {
  local dir="$1" tid="$2" file="$3" content="$4"
  (
    cd "$dir"
    TASKFLOW_ME="alice/worker@mac" bash tools/task.sh claim "$tid" >/dev/null
    TASKFLOW_ME="alice/worker@mac" bash tools/task.sh worktree "$tid" >/dev/null
    local wt="$dir/../$(basename "$dir").worktrees/$tid"
    printf '%s\n' "$content" > "$wt/$file"
    git -C "$wt" add -- "$file"
    git -C "$wt" commit -qm "$tid: $content"
    local sha
    sha="$(git -C "$wt" rev-parse HEAD)"
    TASKFLOW_ME="alice/worker@mac" bash tools/task.sh deliver "$tid" "$sha" "alice/worker@mac" "consegna $tid" >/dev/null
    echo "$sha"
  )
}

REPO="$TMP/repo"
mkrepo "$REPO"
write_spec_and_tasks "$REPO"
(cd "$REPO" && TASKFLOW_ME="dev@mac" bash tools/task.sh freeze SPEC-000 >/dev/null)

# 2. T-000-01: tutti AC passato + quality_findings blocking -> changes accettato, approve rifiutato
SHA1="$(deliver_task "$REPO" T-000-01 src/app-01.txt "v1")"

cat > "$TMP/r1-bad-approve.json" <<EOF
{
  "task": "T-000-01",
  "round": 1,
  "sha": "$SHA1",
  "reviewer": "bob/reviewer@mac",
  "criteria": [
    {"id": "AC-1", "outcome": "passato", "evidence": "test ok"}
  ],
  "quality_findings": [
    {"severity": "blocking", "category": "duplicazione", "location": "src/app-01.txt:1", "evidence": "logica duplicata"}
  ],
  "verdict": "approve"
}
EOF
if (cd "$REPO" && TASKFLOW_ME="dev@mac" bash tools/task.sh review T-000-01 --report "$TMP/r1-bad-approve.json" >/dev/null 2>&1); then
  echo "ERRORE: approve con quality_findings blocking doveva fallire" >&2
  exit 1
fi
ok "approve rifiutato quando esiste un quality_findings blocking"

cat > "$TMP/r1-bad-shape.json" <<EOF
{
  "task": "T-000-01",
  "round": 1,
  "sha": "$SHA1",
  "reviewer": "bob/reviewer@mac",
  "criteria": [
    {"id": "AC-1", "outcome": "passato", "evidence": "test ok"}
  ],
  "quality_findings": [
    {"severity": "blocking", "category": "inesistente", "location": "src/app-01.txt:1", "evidence": "x"}
  ],
  "verdict": "changes"
}
EOF
if (cd "$REPO" && TASKFLOW_ME="dev@mac" bash tools/task.sh review T-000-01 --report "$TMP/r1-bad-shape.json" >/dev/null 2>&1); then
  echo "ERRORE: category non valida doveva fallire" >&2
  exit 1
fi
ok "quality_findings con categoria non valida rifiutato"

cat > "$TMP/r1-advisory-changes.json" <<EOF
{
  "task": "T-000-01",
  "round": 1,
  "sha": "$SHA1",
  "reviewer": "bob/reviewer@mac",
  "criteria": [
    {"id": "AC-1", "outcome": "passato", "evidence": "test ok"}
  ],
  "quality_findings": [
    {"severity": "advisory", "category": "qualita", "location": "src/app-01.txt:1", "evidence": "nota minore"}
  ],
  "verdict": "changes"
}
EOF
if (cd "$REPO" && TASKFLOW_ME="dev@mac" bash tools/task.sh review T-000-01 --report "$TMP/r1-advisory-changes.json" >/dev/null 2>&1); then
  echo "ERRORE: changes con solo advisory e tutti AC passato doveva fallire" >&2
  exit 1
fi
ok "changes rifiutato con tutti AC passato e soli rilievi advisory"

cat > "$TMP/r1-quality-changes.json" <<EOF
{
  "task": "T-000-01",
  "round": 1,
  "sha": "$SHA1",
  "reviewer": "bob/reviewer@mac",
  "criteria": [
    {"id": "AC-1", "outcome": "passato", "evidence": "test ok"}
  ],
  "quality_findings": [
    {"severity": "blocking", "category": "duplicazione", "location": "src/app-01.txt:1", "evidence": "logica duplicata"}
  ],
  "verdict": "changes"
}
EOF
(cd "$REPO" && TASKFLOW_ME="dev@mac" bash tools/task.sh review T-000-01 --report "$TMP/r1-quality-changes.json" >/dev/null)
ok "changes accettato con tutti AC passato e rilievo quality_findings blocking"

# Secondo giro su T-000-01: ripresa (claim) + fix + approve con solo advisory -> accettato e finish ok
(cd "$REPO" && TASKFLOW_ME="alice/worker@mac" bash tools/task.sh claim T-000-01 >/dev/null)
WT1="$TMP/repo.worktrees/T-000-01"
printf 'v2-clean\n' > "$WT1/src/app-01.txt"
git -C "$WT1" add -- src/app-01.txt
git -C "$WT1" commit -qm "T-000-01: rimuovi duplicazione"
SHA1B="$(git -C "$WT1" rev-parse HEAD)"
(cd "$REPO" && TASKFLOW_ME="alice/worker@mac" bash tools/task.sh deliver T-000-01 "$SHA1B" "alice/worker@mac" "fix qualita" >/dev/null)

cat > "$TMP/r2-approve-advisory.json" <<EOF
{
  "task": "T-000-01",
  "round": 2,
  "sha": "$SHA1B",
  "reviewer": "bob/reviewer@mac",
  "criteria": [
    {"id": "AC-1", "outcome": "passato", "evidence": "test ok"}
  ],
  "quality_findings": [
    {"severity": "advisory", "category": "qualita", "location": "src/app-01.txt:1", "evidence": "suggerimento opzionale"}
  ],
  "verdict": "approve"
}
EOF
(cd "$REPO" && TASKFLOW_ME="dev@mac" bash tools/task.sh review T-000-01 --report "$TMP/r2-approve-advisory.json" >/dev/null)
(cd "$REPO" && TASKFLOW_ME="alice/worker@mac" bash tools/task.sh finish T-000-01 >/dev/null)
ok "approve con solo advisory accettato e integrato con finish"

# 3. T-000-02: retrocompatibilità — referto classico senza quality_findings
SHA2="$(deliver_task "$REPO" T-000-02 src/app-02.txt "v1")"
cat > "$TMP/r-legacy-approve.json" <<EOF
{
  "task": "T-000-02",
  "round": 1,
  "sha": "$SHA2",
  "reviewer": "bob/reviewer@mac",
  "criteria": [
    {"id": "AC-1", "outcome": "passato", "evidence": "test ok"}
  ],
  "verdict": "approve"
}
EOF
(cd "$REPO" && TASKFLOW_ME="dev@mac" bash tools/task.sh review T-000-02 --report "$TMP/r-legacy-approve.json" >/dev/null)
(cd "$REPO" && TASKFLOW_ME="alice/worker@mac" bash tools/task.sh finish T-000-02 >/dev/null)
ok "retrocompatibilità: referto senza quality_findings approvato e integrato"

# 4. T-000-03: secondo rilievo blocking con stessa categoria "duplicazione" per verificare retro
SHA3="$(deliver_task "$REPO" T-000-03 src/app-03.txt "v1")"
cat > "$TMP/r3-quality-changes.json" <<EOF
{
  "task": "T-000-03",
  "round": 1,
  "sha": "$SHA3",
  "reviewer": "bob/reviewer@mac",
  "criteria": [
    {"id": "AC-1", "outcome": "passato", "evidence": "test ok"}
  ],
  "quality_findings": [
    {"severity": "blocking", "category": "duplicazione", "location": "src/app-03.txt:1", "evidence": "altra duplicazione"}
  ],
  "verdict": "changes"
}
EOF
(cd "$REPO" && TASKFLOW_ME="dev@mac" bash tools/task.sh review T-000-03 --report "$TMP/r3-quality-changes.json" >/dev/null)
(cd "$REPO" && TASKFLOW_ME="alice/worker@mac" bash tools/task.sh claim T-000-03 >/dev/null)
WT3="$TMP/repo.worktrees/T-000-03"
printf 'v2-clean\n' > "$WT3/src/app-03.txt"
git -C "$WT3" add -- src/app-03.txt
git -C "$WT3" commit -qm "T-000-03: clean"
SHA3B="$(git -C "$WT3" rev-parse HEAD)"
(cd "$REPO" && TASKFLOW_ME="alice/worker@mac" bash tools/task.sh deliver T-000-03 "$SHA3B" "alice/worker@mac" "fix" >/dev/null)
cat > "$TMP/r3-approve.json" <<EOF
{
  "task": "T-000-03",
  "round": 2,
  "sha": "$SHA3B",
  "reviewer": "bob/reviewer@mac",
  "criteria": [
    {"id": "AC-1", "outcome": "passato", "evidence": "test ok"}
  ],
  "verdict": "approve"
}
EOF
(cd "$REPO" && TASKFLOW_ME="dev@mac" bash tools/task.sh review T-000-03 --report "$TMP/r3-approve.json" >/dev/null)
(cd "$REPO" && TASKFLOW_ME="alice/worker@mac" bash tools/task.sh finish T-000-03 >/dev/null)

(cd "$REPO" && bash tools/task.sh retro SPEC-000 >/dev/null)
grep -q "duplicazione" "$REPO/docs/retrospettive/SPEC-000.md" || {
  echo "ERRORE: task.sh retro non ha aggregato la categoria 'duplicazione' da quality_findings" >&2
  cat "$REPO/docs/retrospettive/SPEC-000.md" >&2
  exit 1
}
ok "task.sh retro aggrega le categorie dei quality_findings bloccanti"

# 5. task.sh check sul repo temporaneo e sul repository reale (referti storici)
(cd "$REPO" && bash tools/task.sh check >/dev/null)
(cd "$ROOT" && bash tools/task.sh check >/dev/null)
ok "task.sh check verde su repo di test e referti storici del repo reale"

# 6. task.sh brief <task> revisore vs worker (T-043-02)
BRIEF_REV="$(cd "$REPO" && bash tools/task.sh brief T-000-01 revisore)"
printf '%s\n' "$BRIEF_REV" | grep -q "Checklist qualita" || { echo "ERRORE: brief revisore senza Checklist qualita" >&2; exit 1; }
printf '%s\n' "$BRIEF_REV" | grep -q "Proporzionalita e semplicita" || { echo "ERRORE: brief revisore senza Proporzionalita" >&2; exit 1; }
printf '%s\n' "$BRIEF_REV" | grep -q "Nessuna duplicazione" || { echo "ERRORE: brief revisore senza duplicazione" >&2; exit 1; }
printf '%s\n' "$BRIEF_REV" | grep -q "Nessun dead code" || { echo "ERRORE: brief revisore senza dead code" >&2; exit 1; }
printf '%s\n' "$BRIEF_REV" | grep -q "blocking" || { echo "ERRORE: brief revisore senza regola blocking" >&2; exit 1; }
printf '%s\n' "$BRIEF_REV" | grep -q "advisory" || { echo "ERRORE: brief revisore senza regola advisory" >&2; exit 1; }
BRIEF_WRK="$(cd "$REPO" && bash tools/task.sh brief T-000-01 worker)"
if printf '%s\n' "$BRIEF_WRK" | grep -q "Checklist qualita"; then
  echo "ERRORE: brief worker non dovrebbe stampare la checklist revisore" >&2
  exit 1
fi
printf '%s\n' "$BRIEF_WRK" | grep -q "Autonomia di esecuzione (post-claim)" || {
  echo "ERRORE: brief worker senza sezione Autonomia di esecuzione (post-claim)" >&2
  exit 1
}
ok "task.sh brief revisore stampa la checklist qualità; brief worker stampa autonomia post-claim"

# 7. Guide e template allineati (AGENTIC.md, agents/reviewer.md, template)
cmp -s "$ROOT/AGENTIC.md" "$ROOT/scaffold/common/AGENTIC.md" || {
  echo "ERRORE: AGENTIC.md e scaffold/common/AGENTIC.md differiscono" >&2
  exit 1
}
for f in "$ROOT/AGENTIC.md" "$ROOT/agents/reviewer.md"; do
  grep -q "quality_findings" "$f" || { echo "ERRORE: $f senza quality_findings" >&2; exit 1; }
  grep -q "blocking" "$f" || { echo "ERRORE: $f senza blocking" >&2; exit 1; }
  grep -q "advisory" "$f" || { echo "ERRORE: $f senza advisory" >&2; exit 1; }
done
grep -q "duplicazione" "$ROOT/scaffold/common/specs/_TEMPLATE_DESIGN.md" || { echo "ERRORE: _TEMPLATE_DESIGN.md senza richiamo qualità" >&2; exit 1; }
grep -q "dead code" "$ROOT/scaffold/common/tasks/_TEMPLATE.md" || { echo "ERRORE: _TEMPLATE.md senza richiamo qualità" >&2; exit 1; }
ok "AGENTIC.md, agents/reviewer.md e template aggiornati e allineati"

echo "PASS ($PASS controlli)"
