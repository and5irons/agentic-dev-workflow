#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
for file in tools/clients.sh tools/task.sh; do cmp "$ROOT/$file" "$ROOT/scaffold/common/$file"; done

mkdir "$TMP/project" "$TMP/bin"
cd "$TMP/project"
git init -q
git symbolic-ref HEAD refs/heads/develop
git config user.name Ada
git config user.email ada@example.invalid
git config commit.gpgsign false
git commit -q --allow-empty -m init
bash "$ROOT/install.sh" --local --agentic --ci none --spec-engine legacy . >/dev/null
printf '\nMAX_WORKERS=3\n' >> .taskflow
git add -- .
git commit -qm install
export TASKFLOW_ME=ada/console@mac
bash tools/task.sh new-spec 'Supporto pi' >/dev/null
for title in Modello Senza-membro Default; do bash tools/task.sh new-task SPEC-000 "$title" >/dev/null; done
git add -- specs tasks
git commit -qm spec
bash tools/task.sh freeze SPEC-000 >/dev/null

{
  printf '# confermato: prova\n'
  printf 'membro\tpersona@macchina\truolo\tprofilo\tclient\tmodello\teffort\tskill\tcapacità\tlivelli\n'
  printf 'forte\tada@mac\tworker\t-\tpi\tgithub-copilot/Claude-Sonnet-4.5\t-\t-\t\tbase forte\n'
  printf 'leggero\tada@mac\tworker\t-\tpi\tgithub-copilot/claude-haiku\t-\t-\t\tbase\n'
  printf 'collega\tbob@mac\tworker\t-\tpi\tgithub-copilot/claude-sonnet\t-\t-\t\tbase forte\n'
  printf 'predefinito\tada@mac\tworker\t-\tpi\tdefault\t-\t-\t\tbase forte\n'
} > team.tsv
git add -- team.tsv
git commit -qm team
bash tools/task.sh check >/dev/null
bash tools/task.sh who-can T-000-01 --mine > "$TMP/who"
grep -Eq '^  forte .*pi/github-copilot/Claude-Sonnet-4.5' "$TMP/who"

head_before="$(git rev-parse HEAD)"
for member in leggero collega inesistente; do
  if bash tools/task.sh claim T-000-01 --member "$member" > "$TMP/error" 2>&1; then
    printf 'Il membro %s non doveva poter prenotare il task\n' "$member" >&2
    exit 1
  fi
  grep -Fq "Membro '$member' non univoco o non compatibile" "$TMP/error"
  [[ "$(git rev-parse HEAD)" == "$head_before" && -z "$(git status --porcelain)" ]]
done

bash tools/task.sh claim T-000-01 --member forte > "$TMP/claim"
owner=ada/github-copilot-claude-sonnet-4.5@mac
grep -Fxq "owner: $owner" tasks/SPEC-000/T-000-01-*.md
grep -Fq " — $owner — claim" tasks/SPEC-000/T-000-01-*.md
grep -Fq "TASKFLOW_ME=$owner" "$TMP/claim"
TASKFLOW_ME="$owner" bash tools/task.sh mine | grep -q '^T-000-01 '
bash tools/task.sh board --json | python3 -c '
import json, sys
owners = {row["id"]: row["owner"] for row in json.load(sys.stdin)["tasks"]}
assert owners["T-000-01"] == sys.argv[1], owners
' "$owner"
bash tools/task.sh claim T-000-02 >/dev/null
grep -Fxq 'owner: ada/console@mac' tasks/SPEC-000/T-000-02-*.md
bash tools/task.sh claim T-000-03 --member predefinito >/dev/null
grep -Fxq 'owner: ada/console@mac' tasks/SPEC-000/T-000-03-*.md

cat > "$TMP/bin/pi" <<'MOCK'
#!/bin/sh
printf '%s\n' "$@" > "$PI_ARGS"
MOCK
chmod +x "$TMP/bin/pi"
PATH="$TMP/bin:$PATH" PI_ARGS="$TMP/pi-args" bash tools/task-herdr.sh "$PWD" prova-pi --member forte --direct --no-board
printf '%s\n' --model github-copilot/Claude-Sonnet-4.5 > "$TMP/expected"
cmp "$TMP/expected" "$TMP/pi-args"
PATH="$TMP/bin:$PATH" PI_ARGS="$TMP/pi-args" bash tools/task-herdr.sh "$PWD" prova-pi pi --model github-copilot/claude-haiku --direct --no-board 'brief di prova'
printf '%s\n' --model github-copilot/claude-haiku -- 'brief di prova' > "$TMP/expected"
cmp "$TMP/expected" "$TMP/pi-args"

printf 'OK: client pi, argv provider/id e claim con/senza membro\n'
