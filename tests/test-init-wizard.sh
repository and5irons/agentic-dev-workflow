#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
WIZARD="$ROOT/tools/init-wizard.sh"
cmp "$WIZARD" "$ROOT/scaffold/common/tools/init-wizard.sh"
for script in "$WIZARD" "$ROOT/install.sh"; do bash -n "$script"; done

repo() {
  git init -q "$1"
  git -C "$1" symbolic-ref HEAD refs/heads/develop
  git -C "$1" -c user.name=Test -c user.email=test@example.invalid -c commit.gpgsign=false commit -qm init --allow-empty
}
check() { (cd "$1" && bash tools/task.sh check); }
mono="$TMP/mono repo"
protected="$TMP/protected"
hub="$TMP/hub"
for path in "$mono" "$protected" "$hub"; do repo "$path"; done

cat > "$TMP/mono.env" <<'ANSWERS'
# Valori letti come dati, senza eseguire codice.
STRUCTURE=mono-repo
CI=none
PUSH=0
PUSH_META=0
PUSH_CODE=0
BRANCH_TEMPLATE=feat/{id}-{slug}
IGNORE_BRANCHES="release 3.1.*"
MAX_WORKERS=6
TEAM=generic
PERSON=ada@mac
PERSON_revisore=bo@dell
CLIENT_BASE=pi
MODEL_BASE=github-copilot/claude-haiku
CLIENT_FORTE=pi
MODEL_FORTE=github-copilot/claude-sonnet
CLIENT_REVIEWER=codex
MODEL_REVIEWER=default
CONFIRMED_BY=Ada
CONFIRM=yes
ANSWERS
cp "$mono/.git/config" "$TMP/git-config"
head_before="$(git -C "$mono" rev-parse HEAD)"
bash "$ROOT/install.sh" --wizard "$mono" --answers "$TMP/mono.env" --dry-run > "$TMP/preview"
grep -Fq 'Dry-run: nessuna modifica.' "$TMP/preview"
grep -Fq 'github-copilot/claude-haiku' "$TMP/preview"
grep -Fq 'BRANCH_TEMPLATE=' "$TMP/preview"
[[ ! -e "$mono/.taskflow" && ! -e "$mono/team.tsv" && ! -d "$mono/tools" ]]
[[ -z "$(git -C "$mono" status --porcelain)" ]]
cmp "$mono/.git/config" "$TMP/git-config"

# Il questionario interattivo legge anche da stdin; No non scrive nulla.
python3 -c 'print("\n" * 22 + "no")' > "$TMP/interactive"
bash "$WIZARD" "$mono" < "$TMP/interactive" > "$TMP/out" 2> "$TMP/prompts"
grep -Fq 'Confermi installazione e squadra?' "$TMP/prompts"
grep -Fq 'Installazione annullata' "$TMP/out"
[[ ! -e "$mono/.taskflow" ]]

bash "$WIZARD" "$mono" --answers "$TMP/mono.env" > "$TMP/out"
check "$mono"
[[ "$head_before" == "$(git -C "$mono" rev-parse HEAD)" ]]
[[ ! -e "$mono/CLAUDE.md" ]]
( . "$mono/.taskflow"; [[ "$PUSH:$PUSH_META:$PUSH_CODE:$MAX_WORKERS" == '0:0:0:6' && "$BRANCH_TEMPLATE" == 'feat/{id}-{slug}' && "$IGNORE_BRANCHES" == 'release 3.1.*' ]] )
grep -Fq $'sviluppatore-base\tada@mac\tworker\t-\tpi\tgithub-copilot/claude-haiku' "$mono/team.tsv"
grep -Fq $'revisore\tbo@dell\trevisore' "$mono/team.tsv"
if bash "$WIZARD" "$mono" --answers "$TMP/mono.env" > "$TMP/out" 2>&1; then
  echo 'Il wizard non deve sovrascrivere un progetto già configurato.' >&2; exit 1
fi
grep -Fq 'esiste già' "$TMP/out"

git init -q --bare "$TMP/remote.git"
git -C "$protected" remote add origin "$TMP/remote.git"
git -C "$protected" push -q origin develop
cat > "$TMP/protected.env" <<'ANSWERS'
STRUCTURE=protected-pr
BASE_BRANCH=develop
STATE_BRANCH=workflow/status
CI=github
TEAM=web
PUSH=1
CONFIRM=yes
ANSWERS
bash "$ROOT/install.sh" --wizard "$protected" --answers "$TMP/protected.env" --dry-run > "$TMP/out"
grep -Fq 'Ramo locale da creare: workflow/status' "$TMP/out"
[[ -z "$(git -C "$protected" for-each-ref refs/heads/workflow/status)" && ! -e "$protected/.taskflow" ]]
bash "$ROOT/install.sh" --wizard "$protected" --answers "$TMP/protected.env" > "$TMP/out"
check "$protected"
[[ -f "$protected/.github/workflows/taskflow.yml" ]]
protected_head="$(git -C "$protected" rev-parse HEAD)"
[[ "$protected_head" == "$(git -C "$protected" rev-parse refs/heads/workflow/status)" ]]
[[ "$protected_head" == "$(git --git-dir="$TMP/remote.git" rev-parse refs/heads/develop)" ]]
[[ -z "$(git --git-dir="$TMP/remote.git" for-each-ref refs/heads/workflow/status)" ]]
( . "$protected/.taskflow"; [[ "$STATE_BRANCH:$FINISH_MODE:$PUSH:$AGENTIC" == 'workflow/status:pr:1:1' ]] )

cat > "$TMP/hub.env" <<'ANSWERS'
STRUCTURE=hub-multi-repo
REPOS=app=../app backend=https://example.invalid/backend.git
BASE_BRANCH_app=integration
FINISH_MODE_backend=pr
PUSH=1
CI=gitlab
TEAM=kmp
CONFIRM=yes
ANSWERS
bash "$ROOT/scaffold/common/tools/init-wizard.sh" "$hub" --answers "$TMP/hub.env" > "$TMP/out"
check "$hub"
[[ -f "$hub/.gitlab-ci.yml" && -f "$hub/.claude/agents/mobile-dev.md" ]]
( . "$hub/.taskflow"; [[ "$REPOS" == 'app=../app backend=https://example.invalid/backend.git' && "$BASE_BRANCH_app:$FINISH_MODE_app:$FINISH_MODE_backend" == 'integration:merge:pr' ]] )

literal="$TMP/literal"
repo "$literal"
cat > "$TMP/literal.env" <<'ANSWERS'
IGNORE_BRANCHES=$(touch wizard-unexpected)
CONFIRM=yes
ANSWERS
bash "$WIZARD" "$literal" --answers "$TMP/literal.env" > "$TMP/out"
( cd "$literal"; . ./.taskflow; [[ "$IGNORE_BRANCHES" == '$(touch wizard-unexpected)' ]] )
[[ ! -e "$literal/wizard-unexpected" && ! -e wizard-unexpected ]]

printf 'OK: wizard mono-repo, ramo protetto e hub, interazione, anteprima e assenza di commit/push\n'
