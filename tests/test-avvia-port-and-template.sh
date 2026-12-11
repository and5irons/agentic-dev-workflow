#!/usr/bin/env bash
# Suite isolata per SPEC-038 (T-038-05): diagnostica porta occupata in avvia.sh
# e gate preliminare di fattibilità build/test in template e AGENTIC.md.
set -euo pipefail

HERE="$(cd "$(dirname "$0")/.." && pwd -P)"
T="$(mktemp -d "${TMPDIR:-/tmp}/test-avvia-port-and-template.XXXXXXXX")"
SERVER_PID=""
cleanup() {
  if [ -n "$SERVER_PID" ]; then
    kill "$SERVER_PID" 2>/dev/null || true
    wait "$SERVER_PID" 2>/dev/null || true
  fi
  rm -rf "$T"
}
trap cleanup EXIT

RESULTS="$T/results.log"
: > "$RESULTS"
ok() { echo "OK" >> "$RESULTS"; echo "  ok   $*"; }
fail() { echo "FAIL" >> "$RESULTS"; echo "  FAIL $*"; }
assert_contains() {
  local label="$1" hay="$2" needle="$3"
  if printf '%s' "$hay" | grep -qF -- "$needle"; then ok "$label"
  else fail "$label (manca '$needle' in: $hay)"; fi
}

echo "1. Sintassi e allineamento file con scaffold/common/"
if bash -n "$HERE/tools/avvia.sh"; then ok "bash -n tools/avvia.sh"
else fail "bash -n tools/avvia.sh"; fi
if bash -n "$HERE/scaffold/common/tools/avvia.sh"; then ok "bash -n scaffold/common/tools/avvia.sh"
else fail "bash -n scaffold/common/tools/avvia.sh"; fi

for pair in \
  "tools/avvia.sh:scaffold/common/tools/avvia.sh" \
  "tasks/_TEMPLATE.md:scaffold/common/tasks/_TEMPLATE.md" \
  "AGENTIC.md:scaffold/common/AGENTIC.md"; do
  left="${pair%%:*}"
  right="${pair#*:}"
  if cmp -s "$HERE/$left" "$HERE/$right"; then ok "allineato $left == $right"
  else fail "allineato $left != $right"; fi
done

echo "2. Presenza gate preliminare di fattibilità build/test"
for f in tasks/_TEMPLATE.md scaffold/common/tasks/_TEMPLATE.md; do
  content="$(cat "$HERE/$f")"
  assert_contains "$f contiene sezione Verifica preliminare fattibilità" "$content" "Verifica preliminare fattibilità"
  assert_contains "$f richiede verifica build e suite di test prima di scrivere codice" "$content" "build e suite di test"
  assert_contains "$f richiede stop su toolchain mancante" "$content" "Xcode"
done

for f in AGENTIC.md scaffold/common/AGENTIC.md; do
  content="$(cat "$HERE/$f")"
  assert_contains "$f cita gate preliminare di fattibilità" "$content" "gate preliminare obbligatorio di fattibilità"
  assert_contains "$f indica verifica prima di scrivere codice o consumare token" "$content" "prima di scrivere codice o consumare token"
  assert_contains "$f indica verifica build e suite di test" "$content" "build e suite di test"
done

echo "3. Diagnostica porta occupata in avvia.sh"
BARE="$T/origin.git"
REPO="$T/repo"
git init -q --bare "$BARE"
git init -q "$REPO"
git -C "$REPO" symbolic-ref HEAD refs/heads/develop
bash "$HERE/install.sh" --ci none "$REPO" >/dev/null
git -C "$REPO" add --all
git -C "$REPO" -c user.name=Test -c user.email=test@example.invalid -c commit.gpgsign=false -c core.hooksPath=/dev/null commit -qm "init"
git -C "$REPO" remote add origin "$BARE"
git -C "$REPO" push -qu origin develop

PORT_FILE="$T/port.txt"
python3 - "$PORT_FILE" <<'PY' &
import socket, sys, time
with socket.create_server(("127.0.0.1", 0)) as sock:
    with open(sys.argv[1], "w", encoding="utf-8") as fh:
        fh.write(str(sock.getsockname()[1]))
    while True:
        time.sleep(1)
PY
SERVER_PID=$!

PORT=""
for _ in $(seq 1 50); do
  if [ -s "$PORT_FILE" ]; then
    PORT="$(cat "$PORT_FILE")"
    break
  fi
  sleep 0.1
done
[ -n "$PORT" ] || { fail "avvio server python3 temporaneo fallito"; exit 1; }
ok "server python3 temporaneo in ascolto su porta $PORT (PID $SERVER_PID)"

# Caso A: porta già occupata con ambiente standard
rc=0
err_a="$(
  cd "$REPO"
  SSH_CONNECTION=fixture GIT_TERMINAL_PROMPT=0 bash tools/avvia.sh --port "$PORT" 2>&1 >/dev/null
)" || rc=$?
if [ "$rc" -ne 0 ]; then ok "avvia.sh esce con errore ($rc) su porta occupata $PORT"
else fail "avvia.sh doveva fallire su porta occupata $PORT"; fi
assert_contains "diagnostica contiene il numero di porta" "$err_a" "$PORT"
assert_contains "diagnostica suggerisce --port" "$err_a" "--port"
assert_contains "diagnostica segnala porta occupata" "$err_a" "occupata"
if command -v lsof >/dev/null 2>&1; then
  assert_contains "diagnostica include PID del processo occupante via lsof" "$err_a" "PID $SERVER_PID"
fi

# Caso B: porta già occupata quando lsof/ss falliscono o non restituiscono risultati
FAKEBIN="$T/fakebin"
mkdir -p "$FAKEBIN"
printf '#!/bin/sh\nexit 127\n' > "$FAKEBIN/lsof"
printf '#!/bin/sh\nexit 127\n' > "$FAKEBIN/ss"
chmod +x "$FAKEBIN/lsof" "$FAKEBIN/ss"

rc_b=0
err_b="$(
  cd "$REPO"
  PATH="$FAKEBIN:$PATH" SSH_CONNECTION=fixture GIT_TERMINAL_PROMPT=0 bash tools/avvia.sh --port "$PORT" 2>&1 >/dev/null
)" || rc_b=$?
if [ "$rc_b" -ne 0 ]; then ok "avvia.sh esce con errore ($rc_b) anche senza lsof/ss"
else fail "avvia.sh doveva fallire anche senza lsof/ss"; fi
assert_contains "fallback diagnostica contiene la porta" "$err_b" "$PORT"
assert_contains "fallback diagnostica suggerisce --port" "$err_b" "--port"
assert_contains "fallback diagnostica segnala Address already in use" "$err_b" "Address already in use"

OK_COUNT="$(grep -c '^OK$' "$RESULTS" || true)"
FAIL_COUNT="$(grep -c '^FAIL$' "$RESULTS" || true)"
echo "Risultato: $OK_COUNT ok, $FAIL_COUNT falliti"
[ "$FAIL_COUNT" -eq 0 ]
