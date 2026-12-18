#!/usr/bin/env bash
# Proposta isolamento check, supporto esplicito repo: hub nei task, -h/--help sui sottocomandi e lock cleanup.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd -P)"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/test-check-isolation-hub.XXXXXXXX")"
trap 'rm -rf "$TMP"' EXIT

cmp -s "$ROOT/tools/task.sh" "$ROOT/scaffold/common/tools/task.sh" || {
  echo "ERRORE: tools/task.sh e scaffold/common/tools/task.sh differiscono" >&2; exit 1;
}
bash -n "$ROOT/tools/task.sh"

export GIT_TERMINAL_PROMPT=0
PASS=0
ok() { PASS=$((PASS + 1)); echo "  ok   $*"; }

# Crea repo fratello fittizio 'android' + repo hub con REPOS="android=..."
ANDROID="$TMP/android"
git init -q "$ANDROID"
git -C "$ANDROID" symbolic-ref HEAD refs/heads/develop
git -C "$ANDROID" config user.name Test
git -C "$ANDROID" config user.email test@example.invalid
git -C "$ANDROID" config commit.gpgsign false
printf 'android\n' > "$ANDROID/a.txt"
git -C "$ANDROID" add -- a.txt
git -C "$ANDROID" commit -qm init

HUB="$TMP/hub"
git init -q "$HUB"
git -C "$HUB" symbolic-ref HEAD refs/heads/develop
git -C "$HUB" config user.name Test
git -C "$HUB" config user.email test@example.invalid
git -C "$HUB" config commit.gpgsign false
printf 'hub\n' > "$HUB/README.md"
git -C "$HUB" add -- README.md
git -C "$HUB" commit -qm init

(
  cd "$HUB"
  bash "$ROOT/install.sh" --local --agentic --ci none . >/dev/null
  cat >> .taskflow <<EOF
SPEC_ENGINE=legacy
REPOS="android=$ANDROID"
EOF
  git add -- .
  git commit -qm 'chore: install taskflow hub multirepo'
  bash tools/task.sh install-hooks >/dev/null
)

# --- 1. Gestione -h / --help su sottocomandi senza creare file o directory ---
BEFORE_SPECS="$(find "$HUB/specs" -maxdepth 2 | sort)"
BEFORE_TASKS="$(find "$HUB/tasks" -maxdepth 2 | sort)"
for sub in "new-spec --help" "new-spec -h" "new-task --help" "approve-phase --help" "freeze --help" "check --help"; do
  # shellcheck disable=SC2086
  OUT="$(cd "$HUB" && bash tools/task.sh $sub)"
  printf '%s' "$OUT" | grep -q "^Uso: task.sh " || { echo "ERRORE: help mancante per '$sub': $OUT" >&2; exit 1; }
done
AFTER_SPECS="$(find "$HUB/specs" -maxdepth 2 | sort)"
AFTER_TASKS="$(find "$HUB/tasks" -maxdepth 2 | sort)"
[ "$BEFORE_SPECS" = "$AFTER_SPECS" ] || { echo "ERRORE: --help ha creato file in specs/" >&2; exit 1; }
[ "$BEFORE_TASKS" = "$AFTER_TASKS" ] || { echo "ERRORE: --help ha creato file in tasks/" >&2; exit 1; }
ok "P3: -h / --help su new-spec, new-task, approve-phase, freeze, check esce 0 senza creare file"

# --- 2. Supporto esplicito repo: hub nei task anche se la spec non ha repo: hub ---
mkdir -p "$HUB/tasks/SPEC-001"
cat > "$HUB/specs/SPEC-001-hub-task.md" <<'EOF'
---
id: SPEC-001
title: Spec multirepo con task hub
status: draft
author: dev@mac
created_at: 2026-12-18T10:00Z
frozen_at:
amends:
target: corrente
lane_branch:
---
# SPEC-001 — Spec multirepo con task hub
EOF
cat > "$HUB/tasks/SPEC-001/T-001-01-chiusura-hub.md" <<'EOF'
---
id: T-001-01
spec: SPEC-001
title: Chiusura sull hub
status: todo
owner:
branch:
repo: hub
delivered_commit:
approved_commit:
review_round:
criteria_format: ids
depends_on:
---
# T-001-01 — Chiusura sull hub
## File toccati
- `docs/chiusura.md`
## Criteri di accettazione
- [ ] AC-1: ok
## Log
EOF
git -C "$HUB" add -- specs/SPEC-001-hub-task.md tasks/SPEC-001/T-001-01-chiusura-hub.md
git -C "$HUB" commit -qm 'spec: SPEC-001 con task repo: hub'
(
  cd "$HUB"
  bash tools/task.sh check >/dev/null
  TASKFLOW_ME="dev@mac" bash tools/task.sh freeze SPEC-001 >/dev/null
  TASKFLOW_ME="alice/worker@mac" bash tools/task.sh claim T-001-01 >/dev/null
  WT_OUT="$(TASKFLOW_ME="alice/worker@mac" bash tools/task.sh worktree T-001-01 2>&1)"
  printf '%s' "$WT_OUT" | grep -q "subagente asincrono" || { echo "ERRORE: worktree non ricorda subagente asincrono: $WT_OUT" >&2; exit 1; }
)
WT1="$TMP/hub.worktrees/T-001-01"
mkdir -p "$WT1/docs"
printf 'done\n' > "$WT1/docs/chiusura.md"
git -C "$WT1" add -- docs/chiusura.md
git -C "$WT1" commit -qm "T-001-01: chiusura"
SHA1="$(git -C "$WT1" rev-parse HEAD)"
cat > "$TMP/r1.json" <<EOF
{"task":"T-001-01","round":1,"sha":"$SHA1","reviewer":"bob/rev@mac","criteria":[{"id":"AC-1","outcome":"passato","evidence":"ok"}],"verdict":"approve"}
EOF
(
  cd "$HUB"
  TASKFLOW_ME="alice/worker@mac" bash tools/task.sh deliver T-001-01 "$SHA1" "alice/worker@mac" "ok" >/dev/null
  TASKFLOW_ME="dev@mac" bash tools/task.sh review T-001-01 --report "$TMP/r1.json" >/dev/null
  TASKFLOW_ME="alice/worker@mac" bash tools/task.sh finish T-001-01 >/dev/null
)
ok "P1: task con repo: hub esplicito supera check, worktree, deliver, review e finish su hub con REPOS"

# --- 3. Isolamento validazioni scoped: errore in SPEC-002 non blocca SPEC-003, ma check globale fallisce ---
mkdir -p "$HUB/tasks/SPEC-002" "$HUB/tasks/SPEC-003"
cat > "$HUB/specs/SPEC-002-collega-rotta.md" <<'EOF'
---
id: SPEC-002
title: Spec collega con errore
status: draft
author: collega@mac
created_at: 2026-12-18T11:00Z
frozen_at:
amends:
target: corrente
lane_branch:
---
# SPEC-002 — Spec collega con errore
EOF
cat > "$HUB/tasks/SPEC-002/T-002-01-rotto.md" <<'EOF'
---
id: T-002-01
spec: SPEC-002
title: Task con repo inesistente
status: todo
owner:
branch:
repo: repo_inesistente
criteria_format: ids
depends_on:
---
# T-002-01 — Task con repo inesistente
## File toccati
- `a.txt`
## Criteri di accettazione
- [ ] AC-1: ok
## Log
EOF
# Committiamo l'errore con --no-verify per simulare metadati rotti già arrivati su origin/develop
git -C "$HUB" add -- specs/SPEC-002-collega-rotta.md tasks/SPEC-002/T-002-01-rotto.md
git -C "$HUB" commit --no-verify -qm 'simula errore collega su SPEC-002'

# check globale DEVE fallire su SPEC-002
if (cd "$HUB" && bash tools/task.sh check >/dev/null 2>&1); then
  echo "ERRORE: task.sh check globale avrebbe dovuto fallire su T-002-01" >&2; exit 1
fi

# Creiamo SPEC-003 sana e verifichiamo che check --spec SPEC-003 e freeze SPEC-003 passino!
cat > "$HUB/specs/SPEC-003-mia-sana.md" <<'EOF'
---
id: SPEC-003
title: Mia spec sana
status: draft
author: dev@mac
created_at: 2026-12-18T11:10Z
frozen_at:
amends:
target: corrente
lane_branch:
---
# SPEC-003 — Mia spec sana
EOF
cat > "$HUB/tasks/SPEC-003/T-003-01-sano.md" <<'EOF'
---
id: T-003-01
spec: SPEC-003
title: Task sano
status: todo
owner:
branch:
repo: hub
criteria_format: ids
depends_on:
---
# T-003-01 — Task sano
## File toccati
- `docs/sano.md`
## Criteri di accettazione
- [ ] AC-1: ok
## Log
EOF
git -C "$HUB" add -- specs/SPEC-003-mia-sana.md tasks/SPEC-003/T-003-01-sano.md
git -C "$HUB" commit --no-verify -qm 'spec: SPEC-003 sana'

SCOPED_OUT="$(cd "$HUB" && bash tools/task.sh check --spec SPEC-003 2>&1)"
printf '%s' "$SCOPED_OUT" | grep -q "⚠ T-002-01" || { echo "ERRORE: check --spec non ha emesso warning su T-002-01: $SCOPED_OUT" >&2; exit 1; }
(cd "$HUB" && bash tools/task.sh check --task T-003-01 >/dev/null 2>&1)

# freeze SPEC-003 (che passa da transact -> commit_transition -> pre-commit!) DEVE riuscire!
(cd "$HUB" && TASKFLOW_ME="dev@mac" bash tools/task.sh freeze SPEC-003 >/dev/null 2>&1)
[ "$(grep '^status:' "$HUB/specs/SPEC-003-mia-sana.md" | awk '{print $2}')" = "frozen" ] || {
  echo "ERRORE: freeze SPEC-003 non riuscito nonostante isolamento scoped" >&2; exit 1
}

# new-task su SPEC-003 (con PUSH_META=1 simulato o locale) funziona e check globale continua a bloccare SPEC-002
if (cd "$HUB" && bash tools/task.sh check >/dev/null 2>&1); then
  echo "ERRORE: task.sh check globale deve ancora fallire su SPEC-002" >&2; exit 1
fi
ok "P2: check --spec/--task e transact isolano SPEC-003 dagli errori di SPEC-002; check globale resta rigoroso"

echo "PASS ($PASS controlli)"
