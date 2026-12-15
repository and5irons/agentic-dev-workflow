#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
cmp "$ROOT/tools/task.sh" "$ROOT/scaffold/common/tools/task.sh"
bash -n "$ROOT/tools/task.sh"
export TASKFLOW_ME=test/worker@local GIT_TERMINAL_PROMPT=0

init_repo() {
  git init -q "$1"
  git -C "$1" symbolic-ref HEAD refs/heads/develop
  git -C "$1" config user.name Test
  git -C "$1" config user.email test@example.invalid
  git -C "$1" config commit.gpgsign false
  git -C "$1" commit -qm init --allow-empty
}
install_local() {
  bash "$ROOT/install.sh" --local --agentic --ci none --spec-engine legacy . >/dev/null
  git add -- .
  git commit -qm install
}
new_spec() { bash tools/task.sh new-spec "$@" >/dev/null; }
new_task() { bash tools/task.sh new-task "$@" >/dev/null; }
set_repo() { # Scrive il metadato del task di prova, prima del freeze.
  awk -v repo="$2" '/^---$/{if (++n==2) print "repo: " repo} {print}' "$1" > "$TMP/task.md"
  mv "$TMP/task.md" "$1"
}
expect_error() {
  local text="$1"; shift
  if "$@" > "$TMP/out" 2>&1; then
    printf 'Il comando doveva fallire: %s\n' "$*" >&2; exit 1
  fi
  grep -Fq "$text" "$TMP/out" || { printf 'Errore atteso: %s\n' "$text" >&2; grep . "$TMP/out" >&2; exit 1; }
}

mono="$TMP/mono"
init_repo "$mono"
cd "$mono"
install_local
# Il ramo alternativo ha un commit proprio; il ramo di stato/checkout resta develop.
git switch -qc release/qa
git commit -qm release --allow-empty
release="$(git rev-parse HEAD)"
git switch -q develop
new_spec Legacy
legacy=(specs/SPEC-000-*.md)
! grep -Eq '^(spec_type|base_branch|merge_into):' "${legacy[0]}"
new_spec Hotfix --type hotfix --base release/qa --merge-into 'release/qa, develop'
hotfix=(specs/SPEC-001-*.md)
grep -Fxq 'spec_type: hotfix' "${hotfix[0]}"
grep -Fxq 'base_branch: release/qa' "${hotfix[0]}"
grep -Fxq 'merge_into: release/qa, develop' "${hotfix[0]}"
printf 'standalone\nrelease/qa\n\n' | new_spec Esperimento --wizard
wizard=(specs/SPEC-002-*.md)
grep -Fxq 'spec_type: standalone' "${wizard[0]}"
grep -Fxq 'base_branch: release/qa' "${wizard[0]}"
grep -Fxq 'merge_into: none' "${wizard[0]}"
files_before="$(git status --porcelain --untracked-files=all)"
expect_error 'spec_type non valido' new_spec Invalida --type sconosciuto
expect_error 'base_branch non valido' new_spec Invalida --base '@{-1}'
expect_error 'merge_into non valida' new_spec Invalida --merge-into 'develop,,release/qa'
expect_error 'merge_into non valida' new_spec Invalida --merge-into 'develop,none'
expect_error 'merge_into non valida' new_spec Invalida --merge-into 'develop,'
expect_error 'Questionario interrotto' new_spec Invalida --wizard </dev/null
[[ "$files_before" == "$(git status --porcelain --untracked-files=all)" ]]

new_task SPEC-000 Legacy
new_task SPEC-001 Hotfix
new_spec Mancante --base release/inexistente
new_task SPEC-003 Mancante
git add -- specs tasks
git commit -qm 'Spec di prova'
bash tools/task.sh check
# Anche un front matter compilato a mano deve essere validato.
for pair in 'spec_type: errata' 'base_branch: bad branch' 'merge_into: develop,bad branch'; do
  awk -v line="$pair" '/^---$/{if (++n==2) print line} {print}' "${legacy[0]}" > "$TMP/spec.md"
  cp "$TMP/spec.md" "${legacy[0]}"
  expect_error "${pair%%:*}" bash tools/task.sh check
  git restore -- "${legacy[0]}"
done
for id in SPEC-000 SPEC-001 SPEC-003; do bash tools/task.sh freeze "$id" >/dev/null; done
bash tools/task.sh claim T-001-01 >/dev/null
bash tools/task.sh worktree T-001-01 "$TMP/w-hotfix" >/dev/null
[[ "$(git -C "$TMP/w-hotfix" rev-parse HEAD)" == "$release" ]]
bash tools/task.sh claim T-000-01 >/dev/null
bash tools/task.sh worktree T-000-01 "$TMP/w-legacy" >/dev/null
[[ "$(git -C "$TMP/w-legacy" rev-parse HEAD)" == "$(git rev-parse develop)" ]]
# Libera uno slot prima della verifica del ramo mancante.
bash tools/task.sh pause T-000-01 'Verifica completata' >/dev/null
bash tools/task.sh claim T-003-01 >/dev/null
expect_error "base_branch 'release/inexistente' non disponibile" bash tools/task.sh worktree T-003-01 "$TMP/w-missing"
[[ ! -e "$TMP/w-missing" && "$(git symbolic-ref --short HEAD)" == develop ]]

sibling="$TMP/sibling"
init_repo "$sibling"
git -C "$sibling" switch -qc release/qa
git -C "$sibling" commit -qm 'Release nel fratello' --allow-empty
sibling_release="$(git -C "$sibling" rev-parse HEAD)"
git -C "$sibling" switch -q develop
remote="$TMP/sibling.git"
git init -q --bare "$remote"
git -C "$sibling" push -q "$remote" develop release/qa

hub="$TMP/hub"
init_repo "$hub"
cd "$hub"
install_local
printf '\nREPOS="app=../sibling rem=file://%s"\nBASE_BRANCH_rem=ramo-default-assente\n' "$remote" >> .taskflow
new_spec 'Fix sui fratelli' --type custom --base release/qa --merge-into develop
new_task SPEC-000 'Locale'
new_task SPEC-000 'Da clonare'
paths=(tasks/SPEC-000/T-000-01-*.md tasks/SPEC-000/T-000-02-*.md)
set_repo "${paths[0]}" app
set_repo "${paths[1]}" rem
git add -- .taskflow specs tasks
git commit -qm 'Fixture hub e fratelli'
bash tools/task.sh check
bash tools/task.sh freeze SPEC-000 >/dev/null
bash tools/task.sh claim T-000-01 >/dev/null
bash tools/task.sh worktree T-000-01 "$TMP/w-sibling" >/dev/null
[[ "$(git -C "$TMP/w-sibling" rev-parse HEAD)" == "$sibling_release" ]]
[[ "$(git -C "$sibling" symbolic-ref --short HEAD)" == develop ]]
# I metadati restano locali; il codice usa il ref remoto anche se il default
# del fratello non esiste. Al primo accesso il clone parte dal ramo esplicito.
printf '\nPUSH_CODE=1\n' >> .taskflow
git add -- .taskflow
git commit -qm 'Codice remoto, stato locale'
bash tools/task.sh claim T-000-02 >/dev/null
bash tools/task.sh worktree T-000-02 "$TMP/w-remote" >/dev/null
[[ "$(git -C "$TMP/w-remote" rev-parse HEAD)" == "$sibling_release" ]]
[[ "$(git -C "$hub.worktrees/.repos/rem" symbolic-ref --short HEAD)" == release/qa ]]
[[ "$(git symbolic-ref --short HEAD)" == develop ]]

printf 'OK: campi, wizard, validazione e worktree da base_branch in mono-repo e hub\n'
