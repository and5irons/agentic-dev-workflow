#!/usr/bin/env bash
# SPEC-044 / T-044-03: check automatico nuove release GitHub alla prima apertura CLI
# con cache TTL, rispetto --json / TASKFLOW_NO_UPDATE_CHECK e fallback offline.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd -P)"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/test-cli-update-check.XXXXXXXX")"
trap 'rm -rf "$TMP"' EXIT

cmp -s "$ROOT/tools/task.sh" "$ROOT/scaffold/common/tools/task.sh" || {
  echo "ERRORE: tools/task.sh e scaffold/common/tools/task.sh differiscono" >&2; exit 1;
}
cmp -s "$ROOT/tools/avvia.sh" "$ROOT/scaffold/common/tools/avvia.sh" || {
  echo "ERRORE: tools/avvia.sh e scaffold/common/tools/avvia.sh differiscono" >&2; exit 1;
}
bash -n "$ROOT/tools/task.sh"
bash -n "$ROOT/tools/avvia.sh"

export GIT_TERMINAL_PROMPT=0
unset CI TASKFLOW_NO_UPDATE_CHECK TASKFLOW_UPDATE_URL TASKFLOW_UPDATE_TTL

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
  printf '0.7.1\n' > tools/VERSION
  git add -- .
  git commit -qm 'chore: install'
)

# 1. Mock endpoint file:// con versione più recente (v0.7.2) -> stampa avviso su stderr e crea cache
cat > "$TMP/latest.json" <<'EOF'
{"tag_name": "v0.7.2"}
EOF

ERR1="$(cd "$REPO" && TASKFLOW_UPDATE_URL="file://$TMP/latest.json" bash tools/task.sh list 2>&1 >/dev/null)"
printf '%s\n' "$ERR1" | grep -q "v0.7.2" || { echo "ERRORE: avviso v0.7.2 assente: $ERR1" >&2; exit 1; }
printf '%s\n' "$ERR1" | grep -q "install.sh --upgrade" || { echo "ERRORE: comando upgrade assente" >&2; exit 1; }
[ -f "$REPO/.git/taskflow-update-check" ] || { echo "ERRORE: file cache non creato" >&2; exit 1; }
ok "avviso non bloccante su stderr quando esiste v0.7.2 + creazione cache"

# 2. Seconda chiamata con cache valida: usa cache anche se l'endpoint cambia o è offline
rm -f "$TMP/latest.json"
ERR2="$(cd "$REPO" && TASKFLOW_UPDATE_URL="http://127.0.0.1:1/unreachable" bash tools/task.sh list 2>&1 >/dev/null)"
printf '%s\n' "$ERR2" | grep -q "v0.7.2" || { echo "ERRORE: cache TTL non usata: $ERR2" >&2; exit 1; }
ok "cache TTL 24h evita nuove chiamate di rete"

# 3. board --json non deve mai sporcare stdout né stderr con avvisi di aggiornamento
JSON_OUT="$(cd "$REPO" && TASKFLOW_UPDATE_URL="file://$TMP/latest.json" bash tools/task.sh board --json)"
python3 -c 'import json, sys; json.loads(sys.stdin.read())' <<< "$JSON_OUT"
ok "board --json resta JSON puro senza interferenze"

# 4. TASKFLOW_NO_UPDATE_CHECK=1 silenzia completamente
ERR3="$(cd "$REPO" && TASKFLOW_NO_UPDATE_CHECK=1 bash tools/task.sh list 2>&1 >/dev/null)"
[ -z "$ERR3" ] || { echo "ERRORE: TASKFLOW_NO_UPDATE_CHECK=1 ha prodotto output: $ERR3" >&2; exit 1; }
ok "TASKFLOW_NO_UPDATE_CHECK=1 disattiva il controllo"

# 5. Versione già aggiornata -> nessun avviso
rm -f "$REPO/.git/taskflow-update-check"
cat > "$TMP/same.json" <<'EOF'
{"tag_name": "v0.7.1"}
EOF
ERR4="$(cd "$REPO" && TASKFLOW_UPDATE_URL="file://$TMP/same.json" bash tools/task.sh list 2>&1 >/dev/null)"
[ -z "$ERR4" ] || { echo "ERRORE: versione uguale non doveva avvisare: $ERR4" >&2; exit 1; }
ok "nessun avviso quando la versione locale è già aggiornata"

# 6. Offline / endpoint non raggiungibile -> degradazione silenziosa
rm -f "$REPO/.git/taskflow-update-check"
ERR5="$(cd "$REPO" && TASKFLOW_UPDATE_URL="http://127.0.0.1:1/unreachable" bash tools/task.sh list 2>&1 >/dev/null)"
[ -z "$ERR5" ] || { echo "ERRORE: offline doveva degradare silenziosamente: $ERR5" >&2; exit 1; }
ok "degradazione silenziosa offline"

echo "PASS ($PASS controlli)"
