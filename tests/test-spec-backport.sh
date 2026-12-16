#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
cmp "$ROOT/tools/task.sh" "$ROOT/scaffold/common/tools/task.sh"
bash -n "$ROOT/tools/task.sh"
export TASKFLOW_ME=test/worker@local GIT_TERMINAL_PROMPT=0

mkdir "$TMP/project" "$TMP/staging"
cd "$TMP/project"
git init -q
git symbolic-ref HEAD refs/heads/develop
git config user.name Test
git config user.email test@example.invalid
git config commit.gpgsign false
printf 'originale\n' > line.txt
git add -- line.txt
git commit -qm init
bash "$ROOT/install.sh" --local --agentic --ci none --spec-engine legacy . >/dev/null
git add -- .
git commit -qm install
git branch maintenance
git switch -qc release
printf 'Solo release\n' > release-only.txt
git add -- release-only.txt
git commit -qm release
git switch -q develop
git switch -qc conflict
printf 'Versione in conflitto\n' > line.txt
git commit -qam conflict
git switch -q develop

bash tools/task.sh new-spec Standalone --type standalone --base release --merge-into none >/dev/null
bash tools/task.sh new-spec Singola --type hotfix --base release --merge-into release >/dev/null
bash tools/task.sh new-spec Multipla --type hotfix --base release --merge-into 'release, develop, maintenance' >/dev/null
bash tools/task.sh new-spec Conflitto --type hotfix --base release --merge-into 'release, conflict' >/dev/null
for spec in SPEC-000 SPEC-001 SPEC-002 SPEC-003; do
  bash tools/task.sh new-task "$spec" 'Modifica verificata' >/dev/null
done
git add -- specs tasks
git commit -qm 'Spec di prova'
for spec in SPEC-000 SPEC-001 SPEC-002 SPEC-003; do bash tools/task.sh freeze "$spec" >/dev/null; done

finish_edit() {
  local id="$1" path="$2" file="$3" content="$4" sha control="$PWD"
  bash tools/task.sh claim "$id" >/dev/null
  bash tools/task.sh worktree "$id" "$path" >/dev/null
  printf '%s\n' "$content" > "$path/$file"
  git -C "$path" add -- "$file"
  git -C "$path" commit -qm "$id: modifica approvata"
  sha="$(git -C "$path" rev-parse HEAD)"
  (cd "$path" && bash "$control/tools/task.sh" submit "$id" >/dev/null)
  bash tools/task.sh deliver "$id" "$sha" "$TASKFLOW_ME" 'Prova mirata' >/dev/null
  python3 - "$id" "$sha" > "$TMP/review.json" <<'PY'
import json, sys
json.dump(dict(task=sys.argv[1], round=1, sha=sys.argv[2], reviewer='test/reviewer@local', verdict='approve',
               criteria=[dict(id='AC-' + str(n), outcome='passato', evidence='Prova') for n in (1, 2)]), sys.stdout)
PY
  TASKFLOW_ME=test/reviewer@local bash tools/task.sh review "$id" --report "$TMP/review.json" >/dev/null
  bash tools/task.sh finish "$id" --verify test -f "$file" >/dev/null
}

release_before="$(git rev-parse release)"
finish_edit T-000-01 "$TMP/w0" standalone.txt 'Resta sul ramo'
[[ "$(git rev-parse release)" == "$release_before" && ! -e standalone.txt ]]
standalone_branch="$(git -C "$TMP/w0" symbolic-ref --short HEAD)"
git cat-file -e "$standalone_branch:standalone.txt"
bash tools/task.sh prune-branches > /dev/null
git show-ref --verify --quiet "refs/heads/$standalone_branch"
grep -Fxq 'status: done' tasks/SPEC-000/T-000-01-*.md

finish_edit T-001-01 "$TMP/w1" single.txt 'Solo destinazione primaria'
git cat-file -e release:single.txt
[[ ! -e single.txt ]]

finish_edit T-002-01 "$TMP/w2" multi.txt 'Da riallineare'
git cat-file -e release:multi.txt
[[ ! -e multi.txt ]]
bash tools/task.sh board | grep -F 'decisione: backport T-002-01 (SPEC-002) verso develop'
bash tools/task.sh board --json | python3 -c '
import json, sys
board = json.load(sys.stdin)
spec = next(s for s in board["specs"] if s["id"] == "SPEC-002")
assert (spec["spec_type"], spec["base_branch"], spec["merge_into"]) == ("hotfix", "release", "release, develop, maintenance"), spec
assert [(d["spec"], d["task"], d["target"]) for d in board["decisions"] if d["kind"] == "backport"] == [
    ("SPEC-002", "T-002-01", "develop"), ("SPEC-002", "T-002-01", "maintenance")]
'
bash tools/task.sh backport T-002-01 >/dev/null
[[ -f multi.txt && ! -e release-only.txt && ! -e single.txt ]]
git cat-file -e maintenance:multi.txt
! git cat-file -e maintenance:single.txt 2>/dev/null
! git cat-file -e maintenance:release-only.txt 2>/dev/null
before="$(git rev-parse HEAD)"
bash tools/task.sh backport SPEC-002 >/dev/null
[[ "$(git rev-parse HEAD)" == "$before" ]]
bash tools/task.sh board --json | python3 -c 'import json,sys; assert not any(d["kind"]=="backport" for d in json.load(sys.stdin)["decisions"])'

finish_edit T-003-01 "$TMP/w3" line.txt 'Modifica del task'
[[ "$(git show release:line.txt)" == 'Modifica del task' ]]
conflict_before="$(git rev-parse conflict)"
if TMPDIR="$TMP/staging" bash tools/task.sh backport SPEC-003 > "$TMP/conflict.log" 2>&1; then
  echo 'Il backport in conflitto doveva fermarsi.' >&2; exit 1
fi
grep -Fq 'conflitto di backport su conflict' "$TMP/conflict.log"
[[ "$(git rev-parse conflict)" == "$conflict_before" && -z "$(git status --porcelain)" ]]
grep -Fxq 'backport_pending: conflict' tasks/SPEC-003/T-003-01-*.md
# Il comando di spec ha lasciato il checkout di risoluzione separato, non il ramo di controllo in conflitto.
conflict_stage=("$TMP"/staging/taskflow-backport.*/code)
[[ -n "$(git -C "${conflict_stage[0]}" ls-files -u)" ]]
# Una risoluzione manuale con trailer chiude la decisione al retry senza duplicare il commit.
sha="$(awk '/^approved_commit:/ {print $2}' tasks/SPEC-003/T-003-01-*.md)"
resolved="${conflict_stage[0]}"
printf 'Risoluzione manuale\n' > "$resolved/line.txt"
git -C "$resolved" add -- line.txt
git -C "$resolved" commit -qm 'Risolvi il backport' -m "Taskflow-backport: T-003-01 $sha"
resolution="$(git -C "$resolved" rev-parse HEAD)"
git update-ref refs/heads/conflict "$resolution" "$conflict_before"
bash tools/task.sh backport SPEC-003 >/dev/null
[[ "$(git rev-parse conflict)" == "$resolution" ]]
bash tools/task.sh board --json | python3 -c 'import json,sys; assert not any(d["kind"]=="backport" for d in json.load(sys.stdin)["decisions"])'
bash tools/task.sh check

# Lo stesso flusso con remoto bare: finish pubblica solo il primo target per il
# codice, backport pubblica il diff sul secondo e poi aggiorna il task.
repo="$TMP/online"
remote="$TMP/online.git"
git init -q "$repo"
git init -q --bare "$remote"
cd "$repo"
git symbolic-ref HEAD refs/heads/develop
git config user.name Test
git config user.email test@example.invalid
git config commit.gpgsign false
git commit -qm init --allow-empty
bash "$ROOT/install.sh" --agentic --ci none --spec-engine legacy . >/dev/null
git add -- .
git commit -qm install
git switch -qc release
printf 'Non entra in develop\n' > release-only.txt
git add -- release-only.txt
git commit -qm release
git switch -q develop
git remote add origin "$remote"
git push -qu origin develop release
bash tools/task.sh new-spec Remoto --type hotfix --base release --merge-into 'release, develop' >/dev/null
bash tools/task.sh new-task SPEC-000 'Modifica remota' >/dev/null
git add -- specs tasks
git diff --cached --quiet || git commit -qm 'Spec di prova remota'
git push -q origin develop
bash tools/task.sh freeze SPEC-000 >/dev/null
finish_edit T-000-01 "$TMP/w-online" online.txt 'Da integrare'
git --git-dir="$remote" cat-file -e release:online.txt
! git --git-dir="$remote" cat-file -e develop:online.txt 2>/dev/null
bash tools/task.sh backport SPEC-000 >/dev/null
git --git-dir="$remote" cat-file -e develop:online.txt
! git --git-dir="$remote" cat-file -e develop:release-only.txt 2>/dev/null
[[ -f online.txt && ! -e release-only.txt && -z "$(git status --porcelain)" ]]
git --git-dir="$remote" show develop:tasks/SPEC-000/T-000-01-modifica-remota.md | grep -q '^backport_pending: *$'
printf 'OK: standalone, target singolo, backport locale e remoto, conflitto e ripresa\n'
