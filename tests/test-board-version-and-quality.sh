#!/usr/bin/env bash
# SPEC-043 / T-043-03: versione factory sempre visibile (tools/VERSION, install.sh --upgrade,
# board --json, board-view.py) e distinzione changes qualità vs funzionale in dashboard.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd -P)"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/test-board-version-quality.XXXXXXXX")"
trap 'rm -rf "$TMP"' EXIT

cmp -s "$ROOT/tools/task.sh" "$ROOT/scaffold/common/tools/task.sh" || {
  echo "ERRORE: tools/task.sh e scaffold/common/tools/task.sh differiscono" >&2; exit 1;
}
cmp -s "$ROOT/tools/board-view.py" "$ROOT/scaffold/common/tools/board-view.py" || {
  echo "ERRORE: tools/board-view.py e scaffold/common/tools/board-view.py differiscono" >&2; exit 1;
}
cmp -s "$ROOT/tools/VERSION" "$ROOT/scaffold/common/tools/VERSION" || {
  echo "ERRORE: tools/VERSION e scaffold/common/tools/VERSION differiscono" >&2; exit 1;
}
cmp -s "$ROOT/VERSION" "$ROOT/tools/VERSION" || {
  echo "ERRORE: VERSION e tools/VERSION differiscono" >&2; exit 1;
}

bash -n "$ROOT/tools/task.sh"
PYTHONDONTWRITEBYTECODE=1 python3 -m py_compile "$ROOT/tools/board-view.py"

export GIT_TERMINAL_PROMPT=0

PASS=0
ok() { PASS=$((PASS + 1)); echo "  ok   $*"; }

EXPECTED_VER="$(tr -d ' \t\r\n' < "$ROOT/VERSION")"

# 1. Installazione e --upgrade su progetto esistente con referto storico
REPO="$TMP/proj"
git init -q "$REPO"
git -C "$REPO" symbolic-ref HEAD refs/heads/develop
git -C "$REPO" config user.name Test
git -C "$REPO" config user.email test@example.invalid
git -C "$REPO" config commit.gpgsign false
mkdir -p "$REPO/src"
printf 'v1\n' > "$REPO/src/app.txt"
git -C "$REPO" add -- src/app.txt
git -C "$REPO" commit -qm init

(
  cd "$REPO"
  bash "$ROOT/install.sh" --local --agentic --ci none . >/dev/null
  printf '\nSPEC_ENGINE=legacy\n' >> .taskflow
  git add -- .
  git commit -qm 'chore: install taskflow'
)
[ -f "$REPO/tools/VERSION" ] && [ "$(tr -d ' \t\r\n' < "$REPO/tools/VERSION")" = "$EXPECTED_VER" ] || {
  echo "ERRORE: install.sh non ha copiato tools/VERSION ($EXPECTED_VER)" >&2; exit 1;
}
ok "install.sh copia tools/VERSION=$EXPECTED_VER"

# Simula un upgrade da una versione precedente
printf '0.6.4\n' > "$REPO/tools/VERSION"
(cd "$REPO" && bash "$ROOT/install.sh" --upgrade . >/dev/null)
[ "$(tr -d ' \t\r\n' < "$REPO/tools/VERSION")" = "$EXPECTED_VER" ] || {
  echo "ERRORE: install.sh --upgrade non ha aggiornato tools/VERSION" >&2; exit 1;
}
ok "install.sh --upgrade aggiorna tools/VERSION a $EXPECTED_VER"

# 2. Crea SPEC-000 con 3 task in changes-requested: solo qualita, solo funzionale, entrambi
mkdir -p "$REPO/specs" "$REPO/tasks/SPEC-000"
cat > "$REPO/specs/SPEC-000-board-qualita.md" <<'EOF'
---
id: SPEC-000
title: Board qualita
status: draft
author: dev@mac
created_at: 2026-12-16T08:00Z
frozen_at:
amends:
target: corrente
lane_branch:
---

# SPEC-000 — Board qualita
EOF
for idx in 01 02 03; do
  cat > "$REPO/tasks/SPEC-000/T-000-${idx}-task.md" <<EOF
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
- [ ] AC-1: ok

## Log
EOF
done
git -C "$REPO" add -- .
git -C "$REPO" commit -qm 'spec: SPEC-000'
(cd "$REPO" && TASKFLOW_ME="dev@mac" bash tools/task.sh freeze SPEC-000 >/dev/null)

deliver_one() {
  local tid="$1" f="$2"
  (
    cd "$REPO"
    TASKFLOW_ME="alice/worker@mac" bash tools/task.sh claim "$tid" >/dev/null
    TASKFLOW_ME="alice/worker@mac" bash tools/task.sh worktree "$tid" >/dev/null
    local wt="$TMP/proj.worktrees/$tid"
    printf 'x\n' > "$wt/$f"
    git -C "$wt" add -- "$f"
    git -C "$wt" commit -qm "$tid: mod"
    local sha
    sha="$(git -C "$wt" rev-parse HEAD)"
    TASKFLOW_ME="alice/worker@mac" bash tools/task.sh deliver "$tid" "$sha" "alice/worker@mac" "consegna" >/dev/null
    echo "$sha"
  )
}

SHA1="$(deliver_one T-000-01 src/app-01.txt)"
SHA2="$(deliver_one T-000-02 src/app-02.txt)"
SHA3="$(deliver_one T-000-03 src/app-03.txt)"

# T-000-01: changes solo per qualità (2 blocking, 1 advisory)
cat > "$TMP/r1.json" <<EOF
{
  "task": "T-000-01", "round": 1, "sha": "$SHA1", "reviewer": "bob/rev@mac",
  "criteria": [{"id": "AC-1", "outcome": "passato", "evidence": "ok"}],
  "quality_findings": [
    {"severity": "blocking", "category": "complessita", "location": "src/app-01.txt:1", "evidence": "stato sparso"},
    {"severity": "blocking", "category": "dead-code", "location": "src/app-01.txt:2", "evidence": "metodo mai usato"},
    {"severity": "advisory", "category": "qualita", "location": "src/app-01.txt:3", "evidence": "nota"}
  ],
  "verdict": "changes"
}
EOF
(cd "$REPO" && TASKFLOW_ME="dev@mac" bash tools/task.sh review T-000-01 --report "$TMP/r1.json" >/dev/null)

# T-000-02: changes solo funzionale (formato storico senza quality_findings)
cat > "$TMP/r2.json" <<EOF
{
  "task": "T-000-02", "round": 1, "sha": "$SHA2", "reviewer": "bob/rev@mac",
  "criteria": [{"id": "AC-1", "outcome": "fallito", "evidence": "test fallito"}],
  "verdict": "changes"
}
EOF
(cd "$REPO" && TASKFLOW_ME="dev@mac" bash tools/task.sh review T-000-02 --report "$TMP/r2.json" >/dev/null)

# T-000-03: changes funzionale + qualità
cat > "$TMP/r3.json" <<EOF
{
  "task": "T-000-03", "round": 1, "sha": "$SHA3", "reviewer": "bob/rev@mac",
  "criteria": [{"id": "AC-1", "outcome": "fallito", "evidence": "test fallito"}],
  "quality_findings": [
    {"severity": "blocking", "category": "duplicazione", "location": "src/app-03.txt:1", "evidence": "duplicato"}
  ],
  "verdict": "changes"
}
EOF
(cd "$REPO" && TASKFLOW_ME="dev@mac" bash tools/task.sh review T-000-03 --report "$TMP/r3.json" >/dev/null)

# 3. Verifica board --json e HTML di board-view.py
(cd "$REPO" && bash tools/task.sh board --json) > "$TMP/board.json"
python3 - "$ROOT/tools/board-view.py" "$REPO" "$EXPECTED_VER" "$TMP/board.json" <<'PY'
import importlib.util, json, sys

bv_path, repo_dir, expected_ver, board_path = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4]
data = json.load(open(board_path, encoding="utf-8"))

assert data.get("factory_version") == expected_ver, f"factory_version atteso {expected_ver}, avuto {data.get('factory_version')}"
by_id = {t["id"]: t for t in data["tasks"]}
assert by_id["T-000-01"]["review_changes_reason"] == "qualita"
assert by_id["T-000-01"]["quality_blocking"] == 2
assert by_id["T-000-01"]["quality_advisory"] == 1
assert by_id["T-000-02"]["review_changes_reason"] == "funzionale"
assert by_id["T-000-02"]["quality_blocking"] == 0
assert by_id["T-000-03"]["review_changes_reason"] == "funzionale+qualita"
assert by_id["T-000-03"]["quality_blocking"] == 1

spec = importlib.util.spec_from_file_location("board_view", bv_path)
bv = importlib.util.module_from_spec(spec)
spec.loader.exec_module(bv)

page = bv.render_page([{"folder": repo_dir, "data": data}], every=20)
assert f"v{expected_ver}" in page, "Versione factory non visibile nella pagina HTML"
assert "changes · qualità (2)" in page, "Badge 'changes · qualità (2)' assente"
assert "advisory (1)" in page, "Badge 'advisory (1)' assente"
assert "changes · funzionale</span>" in page, "Badge 'changes · funzionale' assente"
assert "changes · funzionale + qualità (1)" in page, "Badge 'changes · funzionale + qualità (1)' assente"
PY
ok "board --json e board-view.py espongono versione v$EXPECTED_VER e motivo changes (qualità vs funzionale)"

# 4. Upgrade pulito mantiene task.sh check verde con referti misti (storico + quality_findings)
(cd "$REPO" && bash "$ROOT/install.sh" --upgrade . >/dev/null)
(cd "$REPO" && bash tools/task.sh check >/dev/null)
ok "install.sh --upgrade + task.sh check verde su referti storici e nuovi"

echo "PASS ($PASS controlli)"
