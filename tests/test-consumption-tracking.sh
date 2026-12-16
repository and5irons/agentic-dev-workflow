#!/usr/bin/env bash
# SPEC-044 / T-044-01: raccolta automatica modello da env, delta token da PI_SESSION_FILE
# senza doppio conteggio e campo reviewer in board --json.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd -P)"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/test-consumption-tracking.XXXXXXXX")"
trap 'rm -rf "$TMP"' EXIT

cmp -s "$ROOT/tools/task.sh" "$ROOT/scaffold/common/tools/task.sh" || {
  echo "ERRORE: tools/task.sh e scaffold/common/tools/task.sh differiscono" >&2; exit 1;
}
bash -n "$ROOT/tools/task.sh"

export GIT_TERMINAL_PROMPT=0
# Isola dall'ambiente della sessione padre
unset PI_MODEL PI_SESSION_FILE TASKFLOW_MODEL TASKFLOW_SESSION_FILE CLAUDE_MODEL ANTHROPIC_MODEL CODEX_MODEL OPENAI_MODEL

PASS=0
ok() { PASS=$((PASS + 1)); echo "  ok   $*"; }

REPO="$TMP/repo"
git init -q "$REPO"
git -C "$REPO" symbolic-ref HEAD refs/heads/develop
git -C "$REPO" config user.name Test
git -C "$REPO" config user.email test@example.invalid
git -C "$REPO" config commit.gpgsign false
mkdir -p "$REPO/src"
printf 'v1\n' > "$REPO/src/a.txt"
git -C "$REPO" add -- src/a.txt
git -C "$REPO" commit -qm init

(
  cd "$REPO"
  bash "$ROOT/install.sh" --local --agentic --ci none . >/dev/null
  printf '\nSPEC_ENGINE=legacy\n' >> .taskflow
  git add -- .
  git commit -qm 'chore: install taskflow'
)

mkdir -p "$REPO/specs" "$REPO/tasks/SPEC-002"
cat > "$REPO/specs/SPEC-002-consumi.md" <<'EOF'
---
id: SPEC-002
title: Consumi test
status: draft
author: dev@mac
created_at: 2026-12-16T09:00Z
frozen_at:
amends:
target: corrente
lane_branch:
---
# SPEC-002 — Consumi test
EOF

for idx in 01 02 03; do
  cat > "$REPO/tasks/SPEC-002/T-002-${idx}-task.md" <<EOF
---
id: T-002-${idx}
spec: SPEC-002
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
# T-002-${idx} — Task ${idx}
## File toccati
- \`src/f-${idx}.txt\`
## Criteri di accettazione
- [ ] AC-1: ok
## Log
EOF
done
git -C "$REPO" add -- specs/ tasks/
git -C "$REPO" commit -qm 'spec: SPEC-002'
(cd "$REPO" && TASKFLOW_ME="dev@mac" bash tools/task.sh freeze SPEC-002 >/dev/null)

# File sessione JSONL fittizio con storico preesistente (20000 net + 100000 cache che NON devono finire su T-002-01)
SESS="$TMP/session.jsonl"
printf '{"message":{"model":"gemini-4-neon","usage":{"input":18000,"output":2000,"cacheRead":100000,"totalTokens":120000}}}\n' > "$SESS"

# --- T-002-01: claim segna baseline -> lavoro +4000 net (+50000 cache) -> deliver -> review +1000 net (+20000 cache) -> finish ---
(
  cd "$REPO"
  PI_MODEL="gemini-4-neon" PI_SESSION_FILE="$SESS" TASKFLOW_ME="alice/worker@mac-a" bash tools/task.sh claim T-002-01 >/dev/null
  PI_MODEL="gemini-4-neon" PI_SESSION_FILE="$SESS" TASKFLOW_ME="alice/worker@mac-a" bash tools/task.sh worktree T-002-01 >/dev/null
)
WT1="$TMP/repo.worktrees/T-002-01"
printf 'one\n' > "$WT1/src/f-01.txt"
git -C "$WT1" add -- src/f-01.txt
git -C "$WT1" commit -qm "T-002-01: one"
SHA1="$(git -C "$WT1" rev-parse HEAD)"

# Aggiunge 4000 token netti (2000+500+1000+500), 50000 cacheRead e $0.25 ($0.15+$0.10) al file sessione
printf '{"message":{"model":"gemini-4-neon","usage":{"input":2000,"output":500,"cacheRead":30000,"totalTokens":32500,"cost":{"total":0.15}}}}\n' >> "$SESS"
printf '{"message":{"model":"gemini-4-neon","usage":{"input":1000,"output":500,"cacheRead":20000,"totalTokens":21500,"cost":{"total":0.10}}}}\n' >> "$SESS"

(
  cd "$REPO"
  PI_MODEL="gemini-4-neon" PI_SESSION_FILE="$SESS" TASKFLOW_ME="alice/worker@mac-a" \
    bash tools/task.sh deliver T-002-01 "$SHA1" "alice/worker@mac-a" "consegna T-002-01" >/dev/null
)

# Aggiunge 1000 token netti, 20000 cacheRead e $0.05 per la review con modello diverso
printf '{"message":{"model":"claude-sonnet-5.5","usage":{"input":800,"output":200,"cacheRead":20000,"totalTokens":21000,"cost":{"total":0.05}}}}\n' >> "$SESS"
cat > "$TMP/r1.json" <<EOF
{"task":"T-002-01","round":1,"sha":"$SHA1","reviewer":"bob/rev@mac-b","criteria":[{"id":"AC-1","outcome":"passato","evidence":"ok"}],"verdict":"approve"}
EOF
(
  cd "$REPO"
  PI_MODEL="claude-sonnet-5.5" PI_SESSION_FILE="$SESS" TASKFLOW_ME="dev@mac" \
    bash tools/task.sh review T-002-01 --report "$TMP/r1.json" >/dev/null
  TASKFLOW_ME="alice/worker@mac-a" bash tools/task.sh finish T-002-01 >/dev/null
)
ok "T-002-01: auto-rilevamento modello e delta 4000+1000=5000 (esclusi 20000 preesistenti)"

# --- T-002-02: nella stessa sessione, +1500 token -> nessun doppio conteggio ---
(
  cd "$REPO"
  PI_MODEL="gpt-5.4" PI_SESSION_FILE="$SESS" TASKFLOW_ME="carlo/worker@mac-c" bash tools/task.sh claim T-002-02 >/dev/null
  PI_MODEL="gpt-5.4" PI_SESSION_FILE="$SESS" TASKFLOW_ME="carlo/worker@mac-c" bash tools/task.sh worktree T-002-02 >/dev/null
)
WT2="$TMP/repo.worktrees/T-002-02"
printf 'two\n' > "$WT2/src/f-02.txt"
git -C "$WT2" add -- src/f-02.txt
git -C "$WT2" commit -qm "T-002-02: two"
SHA2="$(git -C "$WT2" rev-parse HEAD)"
printf '{"message":{"model":"gpt-5.4","usage":{"totalTokens":1500}}}\n' >> "$SESS"
(
  cd "$REPO"
  PI_MODEL="gpt-5.4" PI_SESSION_FILE="$SESS" TASKFLOW_ME="carlo/worker@mac-c" \
    bash tools/task.sh deliver T-002-02 "$SHA2" "carlo/worker@mac-c" "consegna T-002-02" >/dev/null
)
cat > "$TMP/r2.json" <<EOF
{"task":"T-002-02","round":1,"sha":"$SHA2","reviewer":"bob/rev@mac-b","criteria":[{"id":"AC-1","outcome":"passato","evidence":"ok"}],"verdict":"approve"}
EOF
(
  cd "$REPO"
  TASKFLOW_ME="dev@mac" bash tools/task.sh review T-002-02 --report "$TMP/r2.json" --model explicit-rev >/dev/null
  TASKFLOW_ME="carlo/worker@mac-c" bash tools/task.sh finish T-002-02 >/dev/null
)
ok "T-002-02: delta 1500 senza doppio conteggio e --model esplicito rispettato"

# --- T-002-03: nessuna sessione né --tokens -> tokens rimane null (non inventato) ---
(
  cd "$REPO"
  TASKFLOW_ME="carlo/worker@mac-c" bash tools/task.sh claim T-002-03 >/dev/null
  TASKFLOW_ME="carlo/worker@mac-c" bash tools/task.sh worktree T-002-03 >/dev/null
)
WT3="$TMP/repo.worktrees/T-002-03"
printf 'three\n' > "$WT3/src/f-03.txt"
git -C "$WT3" add -- src/f-03.txt
git -C "$WT3" commit -qm "T-002-03: three"
SHA3="$(git -C "$WT3" rev-parse HEAD)"
(
  cd "$REPO"
  TASKFLOW_ME="carlo/worker@mac-c" bash tools/task.sh deliver T-002-03 "$SHA3" "carlo/worker@mac-c" "consegna T-002-03" >/dev/null
)
cat > "$TMP/r3.json" <<EOF
{"task":"T-002-03","round":1,"sha":"$SHA3","reviewer":"bob/rev@mac-b","criteria":[{"id":"AC-1","outcome":"passato","evidence":"ok"}],"verdict":"approve"}
EOF
(
  cd "$REPO"
  TASKFLOW_ME="dev@mac" bash tools/task.sh review T-002-03 --report "$TMP/r3.json" >/dev/null
  TASKFLOW_ME="carlo/worker@mac-c" bash tools/task.sh finish T-002-03 >/dev/null
)

(cd "$REPO" && bash tools/task.sh board --json) > "$TMP/board.json"
python3 - "$TMP/board.json" <<'PY'
import json, sys
data = json.load(open(sys.argv[1], encoding="utf-8"))
by_id = {t["id"]: t for t in data["tasks"]}

t1 = by_id["T-002-01"]
assert t1["model"] == "gemini-4-neon", t1
assert t1["review_model"] == "claude-sonnet-5.5", t1
assert t1["reviewer"] == "bob/rev@mac-b", t1
assert t1["owner"] == "alice/worker@mac-a", t1
assert t1["tokens"] == 5000, t1
assert t1["cache_tokens"] == 70000, t1
assert abs(t1["cost_usd"] - 0.30) < 0.001, t1
assert abs(t1["credits"] - 30.0) < 0.05, t1

t2 = by_id["T-002-02"]
assert t2["model"] == "gpt-5.4", t2
assert t2["review_model"] == "explicit-rev", t2
assert t2["reviewer"] == "bob/rev@mac-b", t2
assert t2["tokens"] == 1500, t2
assert t2["cache_tokens"] is None, t2

t3 = by_id["T-002-03"]
assert t3["tokens"] is None, t3
assert t3["cache_tokens"] is None, t3
assert t3["reviewer"] == "bob/rev@mac-b", t3
PY
ok "board --json espone model, review_model, reviewer, owner e tokens esatti (null se assenti)"

echo "PASS ($PASS controlli)"
