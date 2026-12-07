#!/usr/bin/env bash
# Contratto del launcher con Herdr e client simulati. Non serve un server Herdr.
set -euo pipefail
HERE="$(cd "$(dirname "$0")/.." && pwd -P)"
LAUNCHER="$HERE/scaffold/common/tools/task-herdr.sh"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
TMP="$(cd "$TMP" && pwd -P)"
CHECKOUT="$TMP/checkout locale"
BIN="$TMP/bin"
mkdir "$CHECKOUT" "$BIN"
git init -q "$CHECKOUT"
git -C "$CHECKOUT" -c user.name=Fixture -c user.email=fixture@example.invalid \
  -c core.hooksPath=/dev/null -c commit.gpgsign=false commit --allow-empty -qm init
BEFORE="$(git -C "$CHECKOUT" rev-parse HEAD)"
printf 'Ruolo: revisore\nSpec e criterio AC-1\n\n' > "$TMP/brief"
BRIEF="$(cat "$TMP/brief"; printf .)"; BRIEF="${BRIEF%.}"

cat > "$BIN/herdr" <<'MOCK'
#!/usr/bin/env bash
set -eu
printf '%s\0' "$@" > "$MOCK_DIR/$1-$2"
case "$1 $2" in
  'workspace create') printf '%s\n' '{"result":{"root_pane":{"pane_id":"w1:p1"}}}' ;;
  'agent start')
    if [ "${FAIL_START:-0}" = 1 ]; then echo "modello non disponibile" >&2; exit 1; fi ;;
  'agent prompt') printf '%s\n' "${MOCK_STATUS:-done}" > "$MOCK_DIR/status" ;;
  *) exit 99 ;;
esac
MOCK
cat > "$BIN/client" <<'MOCK'
#!/usr/bin/env bash
set -eu
printf '%s\0' "$@" > "$MOCK_DIR/direct-args"
printf '%s\n' "$PWD" "$TASKFLOW_ME" > "$MOCK_DIR/direct-context"
if [ "${FAIL_START:-0}" = 1 ]; then echo "modello non disponibile" >&2; exit 9; fi
MOCK
chmod +x "$BIN/herdr" "$BIN/client"
for client in codex claude cursor-agent grok; do ln -s "$BIN/client" "$BIN/$client"; done

export MOCK_DIR="$TMP" PATH="$BIN:$PATH" TASKFLOW_ME=reviewer@fixture
for entry in codex:--model claude:--model cursor:--model grok:-m; do
  kind="${entry%%:*}"; flag="${entry#*:}"
  HERDR_ENV=1 bash "$LAUNCHER" "$CHECKOUT" reviewer "$kind" --brief "$TMP/brief" --model "Model Test"
  printf '%s\0' workspace create --cwd "$CHECKOUT" --label reviewer --no-focus --env TASKFLOW_ME=reviewer@fixture > "$TMP/expected"
  cmp "$TMP/expected" "$TMP/workspace-create"
  printf '%s\0' agent start reviewer --kind "$kind" --pane w1:p1 -- "$flag" "Model Test" > "$TMP/expected"
  cmp "$TMP/expected" "$TMP/agent-start"
  printf '%s\0' agent prompt reviewer "$BRIEF" > "$TMP/expected"
  cmp "$TMP/expected" "$TMP/agent-prompt"

  HERDR_ENV=0 bash "$LAUNCHER" "$CHECKOUT" reviewer "$kind" --direct --brief "$TMP/brief" --model "Model Test"
  printf '%s\0' "$flag" "Model Test" -- "$BRIEF" > "$TMP/expected"
  cmp "$TMP/expected" "$TMP/direct-args"
  printf '%s\n' "$CHECKOUT" reviewer@fixture > "$TMP/expected"
  cmp "$TMP/expected" "$TMP/direct-context"
done
HERDR_ENV=1 bash "$LAUNCHER" "$CHECKOUT" reviewer codex "Brief compatibile"
printf '%s\0' agent start reviewer --kind codex --pane w1:p1 > "$TMP/expected"
cmp "$TMP/expected" "$TMP/agent-start"

rm "$TMP/agent-prompt"
if HERDR_ENV=1 FAIL_START=1 bash "$LAUNCHER" "$CHECKOUT" reviewer codex --brief "$TMP/brief" --model unavailable > "$TMP/error" 2>&1; then
  echo 'Il modello rifiutato ha prodotto successo' >&2; exit 1
fi
grep -Fq 'modello non disponibile' "$TMP/error"
grep -Fq 'herdr pane read w1:p1' "$TMP/error"
test ! -e "$TMP/agent-prompt"
rc=0
HERDR_ENV=0 FAIL_START=1 bash "$LAUNCHER" "$CHECKOUT" reviewer codex --direct --model unavailable > "$TMP/error" 2>&1 || rc=$?
test "$rc" = 9
grep -Fq 'modello non disponibile' "$TMP/error"

# Il retry usa lo stesso checkout. Gli stati Herdr non diventano transizioni Git.
for badge in blocked done; do
  HERDR_ENV=1 MOCK_STATUS="$badge" bash "$LAUNCHER" "$CHECKOUT" reviewer codex --brief "$TMP/brief" --model recovered
  grep -Fxq "$badge" "$TMP/status"
  test "$(git -C "$CHECKOUT" rev-parse HEAD)" = "$BEFORE"
  test -z "$(git -C "$CHECKOUT" status --porcelain)"
done
printf '%s\n' 'Launcher: argomenti, brief, modello, errori e invarianza di Git verificati.'
