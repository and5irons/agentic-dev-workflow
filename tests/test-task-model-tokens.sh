#!/usr/bin/env bash
# Tracciamento di model, review_model e tokens nel frontmatter e nel log dei task,
# ed esposizione in board --json (incluso fallback su task storici).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TMP="$(mktemp -d)"
trap '[ -n "${KEEP:-}" ] || rm -rf "$TMP"' EXIT

fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

cmp -s "$ROOT/tools/task.sh" "$ROOT/scaffold/common/tools/task.sh" ||
  fail "tools/task.sh e scaffold/common/tools/task.sh differiscono"
bash -n "$ROOT/tools/task.sh"

REPO="$TMP/repo"
mkdir -p "$REPO"
cd "$REPO"
git init -q -b develop
git config user.name "Test Model Tokens"
git config user.email "test@example.invalid"
git config commit.gpgsign false
git commit -qm init --allow-empty
git branch main

bash "$ROOT/install.sh" --local --agentic --ci none --spec-engine legacy "$REPO" >/dev/null
git add -- .
git commit -qm "install taskflow"

tf_orch() { TASKFLOW_ME=orch@local bash tools/task.sh "$@"; }
tf_dev()  { TASKFLOW_ME=dev/worker@local bash tools/task.sh "$@"; }

# Crea spec e 4 task
tf_orch new-spec "Tracciamento modello e token" >/dev/null
tf_orch new-task SPEC-000 "Task deliver review release" >/dev/null
tf_orch new-task SPEC-000 "Task solo release" >/dev/null
tf_orch new-task SPEC-000 "Task storico da log" >/dev/null
tf_orch new-task SPEC-000 "Task senza dati" >/dev/null

T1="$(ls tasks/SPEC-000/T-000-01-*.md)"
T2="$(ls tasks/SPEC-000/T-000-02-*.md)"
T3="$(ls tasks/SPEC-000/T-000-03-*.md)"
T4="$(ls tasks/SPEC-000/T-000-04-*.md)"

git add -- specs tasks
git commit -qm "spec e task"
tf_orch freeze SPEC-000 >/dev/null

# 1. Claim + commit nel ramo di T-000-01 + submit
tf_dev claim T-000-01 >/dev/null
WT="$TMP/wt-t1"
git worktree add -q -b "$(awk '/^branch:/{print $2; exit}' "$T1")" "$WT"
printf 'work\n' > "$WT/work.txt"
git -C "$WT" add -- work.txt
git -C "$WT" commit -qm "implement T-000-01"
SHA="$(git -C "$WT" rev-parse HEAD)"
(cd "$WT" && TASKFLOW_ME=dev/worker@local bash "$REPO/tools/task.sh" submit T-000-01 >/dev/null)

# Verifica validazione --tokens su deliver
if tf_orch deliver T-000-01 "$SHA" dev/worker@local "Bad" --tokens -5 >/dev/null 2>&1; then
  fail "deliver avrebbe dovuto rifiutare --tokens negativo"
fi
if tf_orch deliver T-000-01 "$SHA" dev/worker@local "Bad" --tokens abc >/dev/null 2>&1; then
  fail "deliver avrebbe dovuto rifiutare --tokens non numerico"
fi
if tf_orch deliver T-000-01 "$SHA" dev/worker@local "Bad" --tokens 10 --tokens 20 >/dev/null 2>&1; then
  fail "deliver avrebbe dovuto rifiutare --tokens duplicato"
fi

# 2. Deliver con --model e --tokens
tf_orch deliver T-000-01 "$SHA" dev/worker@local "Prima consegna" \
  --model gemini-4-neon --tokens 12000 >/dev/null

grep -qx 'model: gemini-4-neon' "$T1" || fail "frontmatter model mancante dopo deliver"
grep -qx 'tokens: 12000' "$T1" || fail "frontmatter tokens mancante dopo deliver"
grep -Fq 'modello=gemini-4-neon' "$T1" || fail "log modello= mancante dopo deliver"
grep -Fq 'token=12000' "$T1" || fail "log token= mancante dopo deliver"

# 3. Review con --model e --tokens
REPORT="$TMP/report.json"
cat > "$REPORT" <<JSON
{
  "task": "T-000-01",
  "round": 1,
  "sha": "$SHA",
  "reviewer": "rev/revisore@local",
  "criteria": [
    {"id": "AC-1", "outcome": "passato", "evidence": "ok"},
    {"id": "AC-2", "outcome": "passato", "evidence": "ok"}
  ],
  "verdict": "approve"
}
JSON

tf_orch review T-000-01 --report "$REPORT" \
  --model claude-sonnet-5.5 --tokens 3500 >/dev/null

grep -qx 'model: gemini-4-neon' "$T1" || fail "frontmatter model alterato dopo review"
grep -qx 'review_model: claude-sonnet-5.5' "$T1" || fail "frontmatter review_model mancante dopo review"
grep -qx 'tokens: 15500' "$T1" || fail "frontmatter tokens non sommato dopo review (atteso 15500)"
grep -Fq 'modello=claude-sonnet-5.5' "$T1" || fail "log modello= mancante dopo review"
grep -Fq 'token=3500' "$T1" || fail "log token= mancante dopo review"

# 4. Release --done --tokens 500 (in modalità non-agentica) somma a 16000
git worktree remove -f "$WT"
sed -i.bak 's/^AGENTIC=1/AGENTIC=0/' .taskflow
rm -f .taskflow.bak
# Riporta temporaneamente status a in-progress per esercitare release --done sullo stesso task
sed -i.bak 's/^status: in-review/status: in-progress/' "$T1"
rm -f "$T1.bak"
git add -- .taskflow "$T1"
git commit -q --no-verify -m "switch to non-agentic for release test"

# Verifica validazione --tokens / --model su release
if tf_dev release T-000-01 --done --tokens nope >/dev/null 2>&1; then
  fail "release avrebbe dovuto rifiutare --tokens non numerico"
fi
if tf_dev release T-000-01 --suspend "pausa" --tokens 100 >/dev/null 2>&1; then
  fail "release avrebbe dovuto rifiutare --tokens con --suspend"
fi

tf_dev release T-000-01 --done --tokens 500 >/dev/null

grep -qx 'model: gemini-4-neon' "$T1" || fail "frontmatter model alterato dopo release --done"
grep -qx 'review_model: claude-sonnet-5.5' "$T1" || fail "frontmatter review_model alterato dopo release --done"
grep -qx 'tokens: 16000' "$T1" || fail "frontmatter tokens non sommato dopo release --done (atteso 16000)"
grep -Fq 'done — token=500' "$T1" || fail "log done — token=500 mancante dopo release"

# 5. Release --done con --model e --tokens su T-000-02
tf_dev claim T-000-02 >/dev/null
git switch -q develop
tf_dev release T-000-02 --done --model gpt-5.4 --tokens 250 >/dev/null

grep -qx 'model: gpt-5.4' "$T2" || fail "frontmatter model mancante su T2 dopo release"
grep -qx 'tokens: 250' "$T2" || fail "frontmatter tokens mancante su T2 dopo release"
grep -Fq 'done — modello=gpt-5.4 — token=250' "$T2" || fail "log done con modello e token mancante su T2"

# 6. Task storico T-000-03 senza model/tokens nel frontmatter ma con log storico
cat >> "$T3" <<'EOF'
- 2026-12-01T10:00Z — ada — deliver 1111111111111111111111111111111111111111 — persona=ada — membro=dev — modello=legacy-v1 — token=400
- 2026-12-01T10:30Z — bea — review changes 1111111111111111111111111111111111111111 — persona=bea — membro=rev — modello=n/d — token=150
- 2026-12-01T11:00Z — ada — deliver 2222222222222222222222222222222222222222 — persona=ada — membro=dev — modello=legacy-v2 — token=600
EOF
git add -- "$T3"
git commit -q --no-verify -m "fixture log storico T3"

# 7. task.sh check deve passare senza errori
tf_orch check >/dev/null || fail "task.sh check fallito"

# 8. board --json espone model, review_model e tokens correttamente
BOARD_JSON="$(tf_orch board --json)"
BOARD_JSON="$BOARD_JSON" python3 - <<'PY'
import json, os

data = json.loads(os.environ["BOARD_JSON"])
tasks = {t["id"]: t for t in data["tasks"]}

t1 = tasks["T-000-01"]
assert t1["model"] == "gemini-4-neon", t1
assert t1["review_model"] == "claude-sonnet-5.5", t1
assert t1["tokens"] == 16000 and type(t1["tokens"]) is int, t1

t2 = tasks["T-000-02"]
assert t2["model"] == "gpt-5.4", t2
assert t2["review_model"] == "", t2
assert t2["tokens"] == 250 and type(t2["tokens"]) is int, t2

t3 = tasks["T-000-03"]
assert t3["model"] == "legacy-v2", t3
assert t3["review_model"] == "", t3
assert t3["tokens"] == 1150 and type(t3["tokens"]) is int, t3

t4 = tasks["T-000-04"]
assert t4["model"] == "", t4
assert t4["review_model"] == "", t4
assert t4["tokens"] is None, t4
PY

echo "OK: test-task-model-tokens.sh"
