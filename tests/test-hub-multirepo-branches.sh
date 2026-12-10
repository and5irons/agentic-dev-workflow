#!/usr/bin/env bash
# Test isolato (SPEC-035 T-035-01): rami permanenti per-repo in .taskflow, init-wizard e task.sh check.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

cmp "$ROOT/tools/task.sh" "$ROOT/scaffold/common/tools/task.sh"
cmp "$ROOT/tools/init-wizard.sh" "$ROOT/scaffold/common/tools/init-wizard.sh"
bash -n "$ROOT/tools/task.sh"
bash -n "$ROOT/tools/init-wizard.sh"

mkrepo() {
  git init -q "$1"
  git -C "$1" symbolic-ref HEAD refs/heads/develop
  git -C "$1" -c user.name=Test -c user.email=test@example.invalid -c commit.gpgsign=false commit -qm init --allow-empty
}

hub="$TMP/hub"
mkrepo "$hub"

# 1. Wizard hub-multi-repo con chiavi permanenti per-repo: anteprima --dry-run e applicazione.
cat > "$TMP/hub-branches.env" <<'ANSWERS'
STRUCTURE=hub-multi-repo
REPOS=android=../android ios=../ios
BASE_BRANCH_android=develop
FINISH_MODE_android=merge
BRANCH_DEV_android=develop
BRANCH_RELEASE_android=release
BRANCH_STORE_android=master
HOTFIX_MERGE_INTO_android=release, develop
BASE_BRANCH_ios=develop
FINISH_MODE_ios=merge
BRANCH_DEV_ios=develop
BRANCH_RELEASE_ios=develop-4.0.n
BRANCH_STORE_ios=master
PUSH=1
CI=github
TEAM=kmp
PERSON=ada@mac
CONFIRMED_BY=ada@mac
CONFIRM=yes
ANSWERS

bash "$ROOT/install.sh" --wizard "$hub" --answers "$TMP/hub-branches.env" --dry-run > "$TMP/preview"
grep -Fq 'Dry-run: nessuna modifica.' "$TMP/preview"
grep -Fq 'BRANCH_RELEASE_android=release' "$TMP/preview"
grep -Fq 'BRANCH_RELEASE_ios=develop-4.0.n' "$TMP/preview"
grep -Fq 'HOTFIX_MERGE_INTO_ios=develop-4.0.n, develop' "$TMP/preview"
[[ ! -e "$hub/.taskflow" ]]

bash "$ROOT/install.sh" --wizard "$hub" --answers "$TMP/hub-branches.env" > "$TMP/out"
(cd "$hub" && bash tools/task.sh check)
(
  . "$hub/.taskflow"
  [[ "$BRANCH_DEV_android:$BRANCH_RELEASE_android:$BRANCH_STORE_android:$HOTFIX_MERGE_INTO_android" == 'develop:release:master:release, develop' ]]
  [[ "$BRANCH_DEV_ios:$BRANCH_RELEASE_ios:$BRANCH_STORE_ios:$HOTFIX_MERGE_INTO_ios" == 'develop:develop-4.0.n:master:develop-4.0.n, develop' ]]
)

# 2. Helper di risoluzione per-repo con fallback ordinato (BRANCH_DEV_<repo> -> BASE_BRANCH_<repo> -> BRANCH_DEV -> BASE_BRANCH).
resolved="$(
  cd "$hub"
  bash -c '
    eval "$(sed -n "/^REPO_HUB=/,/^# URL/p" tools/task.sh)"
    BASE_BRANCH=develop; REPOS="android=../android ios=../ios config=../config"
    BASE_BRANCH_android=develop; BASE_BRANCH_ios=develop; BASE_BRANCH_config=cfg-dev
    BRANCH_DEV=""; BRANCH_RELEASE="global-rel"; BRANCH_STORE="global-store"; HOTFIX_MERGE_INTO="global-rel, develop"
    BRANCH_DEV_android=android-dev; BRANCH_RELEASE_android=release; BRANCH_STORE_android=master; HOTFIX_MERGE_INTO_android="release, android-dev"
    BRANCH_RELEASE_ios=develop-4.0.n
    printf "android=%s|%s|%s|%s\n" "$(repo_branch_dev android)" "$(repo_branch_release android)" "$(repo_branch_store android)" "$(repo_hotfix_merge_into android)"
    printf "ios=%s|%s|%s|%s\n" "$(repo_branch_dev ios)" "$(repo_branch_release ios)" "$(repo_branch_store ios)" "$(repo_hotfix_merge_into ios)"
    printf "config=%s|%s|%s|%s\n" "$(repo_branch_dev config)" "$(repo_branch_release config)" "$(repo_branch_store config)" "$(repo_hotfix_merge_into config)"
    BRANCH_DEV=develop; BASE_BRANCH_ios=main
    printf "ios-base-over-global=%s\n" "$(repo_branch_dev ios)"
  '
)"
grep -Fq 'android=android-dev|release|master|release, android-dev' <<< "$resolved"
grep -Fq 'ios=develop|develop-4.0.n|global-store|global-rel, develop' <<< "$resolved"
grep -Fq 'config=cfg-dev|global-rel|global-store|global-rel, develop' <<< "$resolved"
grep -Fq 'ios-base-over-global=main' <<< "$resolved"

# 3. Validazione errori in task.sh check: nomi non validi, duplicati, repo non dichiarato.
cp "$hub/.taskflow" "$TMP/taskflow.ok"

expect_check_fail() {
  local extra="$1" expected="$2"
  cp "$TMP/taskflow.ok" "$hub/.taskflow"
  printf '\n%s\n' "$extra" >> "$hub/.taskflow"
  if (cd "$hub" && bash tools/task.sh check) > "$TMP/chk" 2>&1; then
    echo "check doveva fallire per: $extra" >&2; exit 1
  fi
  grep -Fq "$expected" "$TMP/chk" || { echo "Output inatteso per [$extra]:"; cat "$TMP/chk"; exit 1; }
}

expect_check_fail 'BRANCH_RELEASE_android="bad name"' "BRANCH_RELEASE_android 'bad name' non è un nome di ramo valido"
expect_check_fail 'BRANCH_STORE_ios=-bad' "BRANCH_STORE_ios '-bad' non è un nome di ramo valido"
expect_check_fail 'BRANCH_RELEASE_android=develop' 'BRANCH_DEV_android, BRANCH_RELEASE_android e BRANCH_STORE_android devono essere rami distinti'
expect_check_fail 'HOTFIX_MERGE_INTO_android="release, release"' "HOTFIX_MERGE_INTO_android: ramo duplicato 'release'"
expect_check_fail 'HOTFIX_MERGE_INTO_ios="develop-4.0.n, bad name"' "HOTFIX_MERGE_INTO_ios: nome ramo non valido 'bad name'"
expect_check_fail 'BRANCH_RELEASE_ghost=release' "BRANCH_RELEASE_ghost: repo 'ghost' non dichiarato in REPOS"
expect_check_fail 'HOTFIX_MERGE_INTO_ghost="release, develop"' "HOTFIX_MERGE_INTO_ghost: repo 'ghost' non dichiarato in REPOS"

# Ripristina valido e verifica passaggio.
cp "$TMP/taskflow.ok" "$hub/.taskflow"
(cd "$hub" && bash tools/task.sh check)

# 4. Wizard rifiuta valori per-repo invalidi/duplicati senza scrivere nulla.
badhub="$TMP/badhub"
mkrepo "$badhub"
for bad in 'BRANCH_RELEASE_android=develop' 'BRANCH_STORE_android=bad name' 'HOTFIX_MERGE_INTO_android=release,release'; do
  cat > "$TMP/bad.env" <<EOF
STRUCTURE=hub-multi-repo
REPOS=android=../android
BRANCH_DEV_android=develop
$bad
PUSH=1
CONFIRM=yes
EOF
  if bash "$ROOT/tools/init-wizard.sh" "$badhub" --answers "$TMP/bad.env" > "$TMP/out" 2>&1; then
    echo "Wizard doveva rifiutare: $bad" >&2; exit 1
  fi
  [[ ! -e "$badhub/.taskflow" ]]
done

printf 'OK: rami permanenti per-repo (.taskflow, init-wizard, helper e task.sh check)\n'
