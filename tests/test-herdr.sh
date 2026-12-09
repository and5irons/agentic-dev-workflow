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
  HERDR_ENV=1 bash "$LAUNCHER" "$CHECKOUT" reviewer "$kind" --brief "$TMP/brief" --model "Model Test" --no-board
  printf '%s\0' workspace create --cwd "$CHECKOUT" --label reviewer --no-focus --env TASKFLOW_ME=reviewer@fixture > "$TMP/expected"
  cmp "$TMP/expected" "$TMP/workspace-create"
  printf '%s\0' agent start reviewer --kind "$kind" --pane w1:p1 -- "$flag" "Model Test" > "$TMP/expected"
  cmp "$TMP/expected" "$TMP/agent-start"
  printf '%s\0' agent prompt reviewer "$BRIEF" > "$TMP/expected"
  cmp "$TMP/expected" "$TMP/agent-prompt"

  HERDR_ENV=0 bash "$LAUNCHER" "$CHECKOUT" reviewer "$kind" --direct --brief "$TMP/brief" --model "Model Test" --no-board
  printf '%s\0' "$flag" "Model Test" -- "$BRIEF" > "$TMP/expected"
  cmp "$TMP/expected" "$TMP/direct-args"
  printf '%s\n' "$CHECKOUT" reviewer@fixture > "$TMP/expected"
  cmp "$TMP/expected" "$TMP/direct-context"
done
HERDR_ENV=1 bash "$LAUNCHER" "$CHECKOUT" reviewer codex "Brief compatibile" --no-board
printf '%s\0' agent start reviewer --kind codex --pane w1:p1 > "$TMP/expected"
cmp "$TMP/expected" "$TMP/agent-start"

rm "$TMP/agent-prompt"
if HERDR_ENV=1 FAIL_START=1 bash "$LAUNCHER" "$CHECKOUT" reviewer codex --brief "$TMP/brief" --model unavailable --no-board > "$TMP/error" 2>&1; then
  echo 'Il modello rifiutato ha prodotto successo' >&2; exit 1
fi
grep -Fq 'modello non disponibile' "$TMP/error"
grep -Fq 'herdr pane read w1:p1' "$TMP/error"
test ! -e "$TMP/agent-prompt"
rc=0
HERDR_ENV=0 FAIL_START=1 bash "$LAUNCHER" "$CHECKOUT" reviewer codex --direct --model unavailable --no-board > "$TMP/error" 2>&1 || rc=$?
test "$rc" = 9
grep -Fq 'modello non disponibile' "$TMP/error"

# Il retry usa lo stesso checkout. Gli stati Herdr non diventano transizioni Git.
for badge in blocked done; do
  HERDR_ENV=1 MOCK_STATUS="$badge" bash "$LAUNCHER" "$CHECKOUT" reviewer codex --brief "$TMP/brief" --model recovered --no-board
  grep -Fxq "$badge" "$TMP/status"
  test "$(git -C "$CHECKOUT" rev-parse HEAD)" = "$BEFORE"
  test -z "$(git -C "$CHECKOUT" status --porcelain)"
done
# Postazione all'avvio: progetto fittizio con script reali e una pagina simulata.
PROJ="$TMP/progetto"
mkdir -p "$PROJ/tools"
git init -q "$PROJ"
git -C "$PROJ" -c user.name=Fixture -c user.email=fixture@example.invalid \
  -c core.hooksPath=/dev/null -c commit.gpgsign=false commit --allow-empty -qm init
printf 'PUSH=0\n' > "$PROJ/.taskflow"
printf '#!/usr/bin/env bash\nexit 0\n' > "$PROJ/tools/task.sh"
cp "$HERE/scaffold/common/tools/avvia.sh" "$HERE/scaffold/common/tools/task-herdr.sh" "$PROJ/tools/"
cat > "$PROJ/tools/board-view.py" <<'PY'
import os, sys, time
with open(os.environ["MOCK_DIR"] + "/events", "a") as f:
    f.write("board\n")
print("http://127.0.0.1:4799/", flush=True)
time.sleep(600)
PY
printf 'membro\tclient\tmodello\n# confermato: test\nrev\tclaude\tModel Test\n' > "$PROJ/team.tsv"
cat > "$BIN/client" <<'MOCK'
#!/usr/bin/env bash
set -eu
printf '%s\0' "$@" > "$MOCK_DIR/direct-args"
printf '%s\n' "$PWD" "$TASKFLOW_ME" > "$MOCK_DIR/direct-context"
printf 'agent\n' >> "$MOCK_DIR/events"
if [ "${FAIL_START:-0}" = 1 ]; then echo "modello non disponibile" >&2; exit 9; fi
MOCK
export SSH_CONNECTION=fixture TASKFLOW_BOARD_PORT=0
trap 'bash "$PROJ/tools/avvia.sh" --port 0 --stop >/dev/null 2>&1 || true; rm -rf "$TMP"' EXIT
board_active() { (cd "$PROJ" && bash tools/avvia.sh --port 0 --stato) | grep -Fq 'Postazione attiva'; }

# AC-1: avvia.sh apre la postazione e poi avvia l'agente.
: > "$TMP/events"
(cd "$PROJ" && bash tools/avvia.sh --port 0 --ruolo revisore --member rev --direct --brief "$TMP/brief") > "$TMP/avvia-out" 2>&1 || { cat "$TMP/avvia-out" >&2; exit 1; }
board_active
printf 'board\nagent\n' > "$TMP/expected"
cmp "$TMP/expected" "$TMP/events"
printf '%s\0' --model "Model Test" -- $'Membro assegnato: rev\nClient scelto: claude\nModello richiesto: Model Test\n\n'"$BRIEF" > "$TMP/expected"
cmp "$TMP/expected" "$TMP/direct-args"
grep -Fq 'Postazione: http://127.0.0.1:4799/' "$TMP/avvia-out"
# Con la postazione già attiva e con più avvii non nasce una seconda pagina.
(cd "$PROJ" && bash tools/avvia.sh --port 0 --ruolo revisore --member rev --direct) > /dev/null 2>&1
test "$(grep -c '^board$' "$TMP/events")" = 1
# Opzioni incoerenti: nessuna postazione e nessun agente.
(cd "$PROJ" && bash tools/avvia.sh --port 0 --stop) > /dev/null
: > "$TMP/events"
if (cd "$PROJ" && bash tools/avvia.sh --port 0 --member rev) > "$TMP/error" 2>&1; then echo 'Opzioni senza --ruolo accettate' >&2; exit 1; fi
if (cd "$PROJ" && bash tools/avvia.sh --port 0 --ruolo revisore) > "$TMP/error" 2>&1; then echo '--ruolo senza agente accettato' >&2; exit 1; fi
test ! -s "$TMP/events"; ! board_active

# AC-2: il launcher da solo apre la postazione se non è attiva, salvo --no-board.
HERDR_ENV=1 bash "$PROJ/tools/task-herdr.sh" "$PROJ" revisore claude --no-board "Brief"
! board_active
test ! -s "$TMP/events"
HERDR_ENV=1 bash "$PROJ/tools/task-herdr.sh" "$PROJ" revisore claude "Brief" > /dev/null
board_active
printf '%s\0' agent start revisore --kind claude --pane w1:p1 > "$TMP/expected"
cmp "$TMP/expected" "$TMP/agent-start"
HERDR_ENV=1 bash "$PROJ/tools/task-herdr.sh" "$PROJ" revisore claude "Brief" > /dev/null
test "$(grep -c '^board$' "$TMP/events")" = 1
(cd "$PROJ" && bash tools/avvia.sh --port 0 --stop) > /dev/null
# Una postazione che non si apre non blocca l'agente.
printf '#!/usr/bin/env bash\nexit 1\n' > "$PROJ/tools/task.sh"
HERDR_ENV=1 bash "$PROJ/tools/task-herdr.sh" "$PROJ" revisore claude "Brief" > /dev/null 2> "$TMP/error"
grep -Fq 'Postazione non aperta' "$TMP/error"
! board_active
# Anche da una worktree il launcher apre la postazione del progetto principale.
printf '#!/usr/bin/env bash\nexit 0\n' > "$PROJ/tools/task.sh"
git -C "$PROJ" worktree add -q "$TMP/wt" -b prova
HERDR_ENV=1 bash "$PROJ/tools/task-herdr.sh" "$TMP/wt" revisore claude "Brief" > /dev/null
board_active
printf '%s\n' 'Launcher: argomenti, brief, modello, errori, postazione all avvio e invarianza di Git verificati.'
