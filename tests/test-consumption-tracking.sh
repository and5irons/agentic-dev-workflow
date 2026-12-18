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

# --- SPEC-003: regressione subagenti Pi (<session>/<run-id>/run-0/session.jsonl), retry/timeout e reviewer Opus ---
mkdir -p "$REPO/tasks/SPEC-003"
cat > "$REPO/specs/SPEC-003-subagenti.md" <<'EOF'
---
id: SPEC-003
title: Consumi subagenti Pi
status: draft
author: dev@mac
created_at: 2026-12-18T14:00Z
frozen_at:
amends:
target: corrente
lane_branch:
---
# SPEC-003 — Consumi subagenti Pi
EOF
for idx in 01 02; do
  cat > "$REPO/tasks/SPEC-003/T-003-${idx}-sub.md" <<EOF
---
id: T-003-${idx}
spec: SPEC-003
title: Sub task ${idx}
status: todo
owner:
branch:
delivered_commit:
approved_commit:
review_round:
criteria_format: ids
depends_on:
---
# T-003-${idx} — Sub task ${idx}
## File toccati
- \`src/sub-${idx}.txt\`
## Criteri di accettazione
- [ ] AC-1: ok
## Log
EOF
done
git -C "$REPO" add -- specs/ tasks/
git -C "$REPO" commit -qm 'spec: SPEC-003'
(cd "$REPO" && TASKFLOW_ME="dev@mac" bash tools/task.sh freeze SPEC-003 >/dev/null)

SESS2="$TMP/pi-session-2026-12-18.jsonl"
SUBDIR="$TMP/pi-session-2026-12-18"
printf '{"type":"session","cwd":"%s"}\n' "$REPO" > "$SESS2"
printf '{"type":"message","message":{"role":"assistant","model":"gemini-4-neon","usage":{"input":500,"output":100,"cacheRead":1000,"cost":{"total":0.01}}}}\n' >> "$SESS2"

# Subagente pre-claim: NON deve essere attribuito a T-003-01
mkdir -p "$SUBDIR/pre-claim-run/run-0"
cat > "$SUBDIR/pre-claim-run/run-0/session.jsonl" <<EOF
{"type":"session","cwd":"$TMP/repo.worktrees/T-003-01"}
{"type":"session_info","name":"subagent-worker-pre"}
{"type":"message","message":{"role":"assistant","model":"gemini-4-neon","stopReason":"stop","usage":{"input":90000,"output":9999,"cacheRead":500000,"cost":{"total":5.00}}}}
EOF

CLAIM_OUT="$(cd "$REPO" && PI_MODEL="gemini-4-neon" PI_SESSION_FILE="$SESS2" TASKFLOW_ME="Andrea/worker@andferriw2" bash tools/task.sh claim T-003-01 2>&1)"
printf '%s' "$CLAIM_OUT" | grep -q "subagente asincrono" || { echo "ERRORE: claim non ricorda subagente asincrono: $CLAIM_OUT" >&2; exit 1; }
(cd "$REPO" && PI_MODEL="gemini-4-neon" PI_SESSION_FILE="$SESS2" TASKFLOW_ME="Andrea/worker@andferriw2" bash tools/task.sh worktree T-003-01 >/dev/null)
WT31="$TMP/repo.worktrees/T-003-01"
printf 'sub1\n' > "$WT31/src/sub-01.txt"
git -C "$WT31" add -- src/sub-01.txt
git -C "$WT31" commit -qm "T-003-01: sub1"
SHA31="$(git -C "$WT31" rev-parse HEAD)"

# 1) Subagente worker fallito/timeout (deve essere incluso + failed_runs=1)
mkdir -p "$SUBDIR/run-fail/run-0"
cat > "$SUBDIR/run-fail/run-0/session.jsonl" <<EOF
{"type":"session","cwd":"$WT31"}
{"type":"model_change","modelId":"gemini-4-neon"}
{"type":"session_info","name":"subagent-worker-fail"}
{"type":"message","message":{"role":"assistant","model":"gemini-4-neon","stopReason":"error","errorMessage":"timeout","usage":{"input":18000,"output":2000,"cacheRead":100000,"cost":{"total":1.15}}}}
EOF

# 2) Subagente worker riuscito
mkdir -p "$SUBDIR/run-ok/run-0"
cat > "$SUBDIR/run-ok/run-0/session.jsonl" <<EOF
{"type":"session","cwd":"$WT31"}
{"type":"model_change","modelId":"gemini-4-neon"}
{"type":"session_info","name":"subagent-worker-ok"}
{"type":"message","message":{"role":"assistant","model":"gemini-4-neon","stopReason":"stop","usage":{"input":9000,"output":1000,"cacheRead":50000,"cost":{"total":0.85}}}}
EOF

# 3) Subagente reviewer Opus (presente prima/dopo deliver: deliver DEVE lasciarlo a review!)
mkdir -p "$SUBDIR/run-rev/run-0"
cat > "$SUBDIR/run-rev/run-0/session.jsonl" <<EOF
{"type":"session","cwd":"$WT31"}
{"type":"model_change","modelId":"claude-opus-5.5"}
{"type":"session_info","name":"subagent-irt-reviewer-52d1"}
{"type":"message","message":{"role":"assistant","model":"claude-opus-5.5","stopReason":"stop","usage":{"input":4000,"output":1000,"cacheRead":40000,"cost":{"total":0.40}}}}
EOF

# 4) Subagente di un altro task (T-003-02): NON deve finire su T-003-01
mkdir -p "$SUBDIR/run-t2/run-0"
cat > "$SUBDIR/run-t2/run-0/session.jsonl" <<EOF
{"type":"session","cwd":"$TMP/repo.worktrees/T-003-02"}
{"type":"model_change","modelId":"gpt-5.4"}
{"type":"session_info","name":"subagent-worker-t2"}
{"type":"message","message":{"role":"assistant","model":"gpt-5.4","stopReason":"stop","usage":{"input":7000,"output":1000,"cacheRead":10000,"cost":{"total":0.50}}}}
EOF

# Padre aggiunge 1000 net + $0.05 durante coordinamento worker
printf '{"type":"message","message":{"role":"assistant","model":"gemini-4-neon","usage":{"input":800,"output":200,"cacheRead":5000,"cost":{"total":0.05}}}}\n' >> "$SESS2"

(
  cd "$REPO"
  PI_MODEL="gemini-4-neon" PI_SESSION_FILE="$SESS2" TASKFLOW_ME="Andrea/worker@andferriw2" \
    bash tools/task.sh deliver T-003-01 "$SHA31" "Andrea/worker@andferriw2" "consegna T-003-01" >/dev/null
)

cat > "$TMP/r31.json" <<EOF
{"task":"T-003-01","round":1,"sha":"$SHA31","reviewer":"bob/rev@mac-b","criteria":[{"id":"AC-1","outcome":"passato","evidence":"ok"}],"verdict":"approve"}
EOF
(
  cd "$REPO"
  # Anche con PI_MODEL=gemini-4-neon sul padre, review deve rilevare claude-opus-5.5 dal subagente reviewer!
  PI_MODEL="gemini-4-neon" PI_SESSION_FILE="$SESS2" TASKFLOW_ME="dev@mac" \
    bash tools/task.sh review T-003-01 --report "$TMP/r31.json" >/dev/null
  PI_MODEL="gemini-4-neon" PI_SESSION_FILE="$SESS2" TASKFLOW_ME="Andrea/worker@andferriw2" \
    bash tools/task.sh finish T-003-01 >/dev/null
)

# Ora lavoriamo T-003-02: il subagente run-t2 creato prima del claim NON era stato consumato,
# creiamo un nuovo run dopo il claim di T-003-02 per verificare isolamento tra task.
(
  cd "$REPO"
  PI_MODEL="gemini-4-neon" PI_SESSION_FILE="$SESS2" TASKFLOW_ME="andrea/worker@mac" bash tools/task.sh claim T-003-02 >/dev/null
  PI_MODEL="gemini-4-neon" PI_SESSION_FILE="$SESS2" TASKFLOW_ME="andrea/worker@mac" bash tools/task.sh worktree T-003-02 >/dev/null
)
WT32="$TMP/repo.worktrees/T-003-02"
printf 'sub2\n' > "$WT32/src/sub-02.txt"
git -C "$WT32" add -- src/sub-02.txt
git -C "$WT32" commit -qm "T-003-02: sub2"
SHA32="$(git -C "$WT32" rev-parse HEAD)"
mkdir -p "$SUBDIR/run-t2-after/run-0"
cat > "$SUBDIR/run-t2-after/run-0/session.jsonl" <<EOF
{"type":"session","cwd":"$WT32"}
{"type":"model_change","modelId":"gpt-5.4"}
{"type":"session_info","name":"subagent-worker-t2-after"}
{"type":"message","message":{"role":"assistant","model":"gpt-5.4","stopReason":"stop","usage":{"input":7000,"output":1000,"cacheRead":10000,"cost":{"total":0.50}}}}
EOF
(
  cd "$REPO"
  PI_MODEL="gemini-4-neon" PI_SESSION_FILE="$SESS2" TASKFLOW_ME="andrea/worker@mac" \
    bash tools/task.sh deliver T-003-02 "$SHA32" "andrea/worker@mac" "consegna T-003-02" >/dev/null
)
cat > "$TMP/r32.json" <<EOF
{"task":"T-003-02","round":1,"sha":"$SHA32","reviewer":"bob/rev@mac-b","criteria":[{"id":"AC-1","outcome":"passato","evidence":"ok"}],"verdict":"approve"}
EOF
(
  cd "$REPO"
  PI_MODEL="gemini-4-neon" PI_SESSION_FILE="$SESS2" TASKFLOW_ME="dev@mac" \
    bash tools/task.sh review T-003-02 --report "$TMP/r32.json" >/dev/null
  PI_MODEL="gemini-4-neon" PI_SESSION_FILE="$SESS2" TASKFLOW_ME="andrea/worker@mac" \
    bash tools/task.sh finish T-003-02 >/dev/null
)

(cd "$REPO" && bash tools/task.sh board --json) > "$TMP/board3.json"
python3 - "$TMP/board3.json" <<'PY'
import json, sys
data = json.load(open(sys.argv[1], encoding="utf-8"))
assert abs(data["credit_usd_rate"] - 0.01) < 1e-6, data.get("credit_usd_rate")
by_id = {t["id"]: t for t in data["tasks"]}

t31 = by_id["T-003-01"]
# Padre (1000, $0.05) + fail (20000, $1.15) + ok (10000, $0.85) + rev (5000, $0.40) = 36000 net, 195000 cache, $2.45, 245 cr
assert t31["tokens"] == 36000, t31
assert t31["cache_tokens"] == 195000, t31
assert abs(t31["cost_usd"] - 2.45) < 0.001, t31
assert abs(t31["credits"] - 245.0) < 0.05, t31
assert t31["model"] == "gemini-4-neon", t31
assert t31["review_model"] == "claude-opus-5.5", t31
assert t31["credit_source"] == "estimated", t31
bd = {(x["role"], x["model"]): x for x in t31["usage_breakdown"]}
assert ("worker", "gemini-4-neon") in bd, bd
assert ("review", "claude-opus-5.5") in bd, bd
assert bd[("worker", "gemini-4-neon")]["tokens"] == 31000, bd
assert bd[("worker", "gemini-4-neon")]["failed_runs"] == 1, bd
assert bd[("review", "claude-opus-5.5")]["tokens"] == 5000, bd
assert bd[("review", "claude-opus-5.5")]["failed_runs"] == 0, bd

t32 = by_id["T-003-02"]
assert t32["tokens"] == 8000, t32
assert t32["cache_tokens"] == 10000, t32
assert abs(t32["cost_usd"] - 0.50) < 0.001, t32
assert t32["model"] == "gpt-5.4", t32
PY
ok "SPEC-003: raccolta ricorsiva subagenti Pi (worker + retry/timeout + reviewer Opus + isolamento task)"

echo "PASS ($PASS controlli)"
