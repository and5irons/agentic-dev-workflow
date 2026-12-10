#!/usr/bin/env bash
# Test isolato (SPEC-035 T-035-01, T-035-02): rami permanenti per-repo, risoluzione per-task e flusso multi-repo.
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

# 5. Flusso end-to-end T-035-02: validazione base_branch/merge_into su task,
#    hotfix multi-repo con rami per-repo distinti e override esplicito per-task.
e2e="$TMP/e2e"
mkdir -p "$e2e"
android="$e2e/android"
ios="$e2e/ios"
e2e_hub="$e2e/hub"

mkrepo "$android"
git -C "$android" config user.name Test
git -C "$android" config user.email test@example.invalid
git -C "$android" config commit.gpgsign false
git -C "$android" switch -qc release
printf 'android-release\n' > "$android/base-android.txt"
git -C "$android" add -- base-android.txt
git -C "$android" commit -qm 'android release base'
android_release_tip="$(git -C "$android" rev-parse HEAD)"
git -C "$android" switch -q develop
git -C "$android" switch -qc custom-branch
printf 'android-custom\n' > "$android/custom-android.txt"
git -C "$android" add -- custom-android.txt
git -C "$android" commit -qm 'android custom base'
android_custom_tip="$(git -C "$android" rev-parse HEAD)"
git -C "$android" switch -q develop

mkrepo "$ios"
git -C "$ios" config user.name Test
git -C "$ios" config user.email test@example.invalid
git -C "$ios" config commit.gpgsign false
git -C "$ios" switch -qc develop-4.0.n
printf 'ios-release-4.0.n\n' > "$ios/base-ios.txt"
git -C "$ios" add -- base-ios.txt
git -C "$ios" commit -qm 'ios 4.0.n base'
ios_release_tip="$(git -C "$ios" rev-parse HEAD)"
git -C "$ios" switch -q develop

mkrepo "$e2e_hub"
git -C "$e2e_hub" config user.name Test
git -C "$e2e_hub" config user.email test@example.invalid
git -C "$e2e_hub" config commit.gpgsign false

(
  cd "$e2e_hub"
  export TASKFLOW_ME=test/worker@local GIT_TERMINAL_PROMPT=0
  bash "$ROOT/install.sh" --local --agentic --ci none . >/dev/null
  cat >> .taskflow <<'CFG'

REPOS="android=../android ios=../ios"
BASE_BRANCH_android=develop
FINISH_MODE_android=merge
BRANCH_DEV_android=develop
BRANCH_RELEASE_android=release
BRANCH_STORE_android=master
HOTFIX_MERGE_INTO_android="release, develop"
BASE_BRANCH_ios=develop
FINISH_MODE_ios=merge
BRANCH_DEV_ios=develop
BRANCH_RELEASE_ios=develop-4.0.n
BRANCH_STORE_ios=master
HOTFIX_MERGE_INTO_ios="develop-4.0.n, develop"
CFG
  git add -- .
  git commit -qm 'install e2e hub'

  add_fm_line() {
    local file="$1" line="$2"
    awk -v line="$line" '/^---$/{if (++n==2) print line} {print}' "$file" > "$TMP/fm.md"
    mv "$TMP/fm.md" "$file"
  }

  # 5a. Singola SPEC hotfix senza base_branch/merge_into espliciti, con due task su android e ios.
  bash tools/task.sh new-spec 'Hotfix condiviso' --type hotfix >/dev/null
  bash tools/task.sh new-task SPEC-000 'Fix Android' >/dev/null
  bash tools/task.sh new-task SPEC-000 'Fix iOS' >/dev/null
  t_and=(tasks/SPEC-000/T-000-01-*.md)
  t_ios=(tasks/SPEC-000/T-000-02-*.md)
  add_fm_line "${t_and[0]}" 'repo: android'
  add_fm_line "${t_ios[0]}" 'repo: ios'

  # 5b. Seconda SPEC standard con task dotato di override esplicito base_branch/merge_into.
  bash tools/task.sh new-spec 'Feature con override' --type standard >/dev/null
  bash tools/task.sh new-task SPEC-001 'Override Android' >/dev/null
  t_ovr=(tasks/SPEC-001/T-001-01-*.md)
  add_fm_line "${t_ovr[0]}" 'repo: android'
  add_fm_line "${t_ovr[0]}" 'base_branch: custom-branch'
  add_fm_line "${t_ovr[0]}" 'merge_into: custom-branch, develop'

  git add -- specs tasks
  git commit -qm 'spec e task multi-repo'
  bash tools/task.sh check

  # 5c. Validazione base_branch e merge_into validi e invalidi nei task.
  cp "${t_ovr[0]}" "$TMP/t_ovr.ok"
  for pair in \
    'base_branch: bad name|base_branch non valido' \
    'base_branch: -bad|base_branch non valido' \
    'merge_into: release, release|merge_into: ramo ripetuto' \
    'merge_into: release, none|merge_into non valida' \
    'merge_into: bad name|merge_into non valida'; do
    line="${pair%%|*}"; expected="${pair#*|}"
    cp "${t_and[0]}" "$TMP/t_and.ok"
    add_fm_line "${t_and[0]}" "$line"
    if bash tools/task.sh check > "$TMP/chk-task" 2>&1; then
      echo "check doveva fallire per task con: $line" >&2; exit 1
    fi
    grep -Fq "$expected" "$TMP/chk-task" || { echo "Output inatteso per [$line]:"; cat "$TMP/chk-task"; exit 1; }
    mv "$TMP/t_and.ok" "${t_and[0]}"
  done
  # merge_into: none è valido su un task.
  cp "${t_and[0]}" "$TMP/t_and.ok"
  add_fm_line "${t_and[0]}" 'merge_into: none'
  bash tools/task.sh check
  mv "$TMP/t_and.ok" "${t_and[0]}"

  bash tools/task.sh freeze SPEC-000 >/dev/null
  bash tools/task.sh freeze SPEC-001 >/dev/null

  run_task_flow() {
    local id="$1" wt="$2" expected_base="$3" file="$4" content="$5" sha control="$PWD"
    bash tools/task.sh claim "$id" >/dev/null
    bash tools/task.sh worktree "$id" "$wt" >/dev/null
    [[ "$(git -C "$wt" rev-parse HEAD)" == "$expected_base" ]] || {
      echo "$id: worktree base $(git -C "$wt" rev-parse HEAD) != attesa $expected_base" >&2; exit 1
    }
    printf '%s\n' "$content" > "$wt/$file"
    git -C "$wt" add -- "$file"
    git -C "$wt" commit -qm "$id: modifica"
    sha="$(git -C "$wt" rev-parse HEAD)"
    (cd "$wt" && bash "$control/tools/task.sh" submit "$id" >/dev/null)
    bash tools/task.sh deliver "$id" "$sha" "$TASKFLOW_ME" 'Prova multi-repo' >/dev/null
    python3 - "$id" "$sha" > "$TMP/review.json" <<'PY'
import json, sys
json.dump(dict(task=sys.argv[1], round=1, sha=sys.argv[2], reviewer='test/reviewer@local', verdict='approve',
               criteria=[dict(id='AC-' + str(n), outcome='passato', evidence='Prova') for n in (1, 2)]), sys.stdout)
PY
    TASKFLOW_ME=test/reviewer@local bash tools/task.sh review "$id" --report "$TMP/review.json" >/dev/null
    bash tools/task.sh finish "$id" --verify test -f "$file" >/dev/null
  }

  # Android hotfix: stacca da release, integra in release, backport_pending: develop.
  run_task_flow T-000-01 "$TMP/wt-android" "$android_release_tip" android-fix.txt 'fix android'
  git -C "$android" cat-file -e release:android-fix.txt
  ! git -C "$android" cat-file -e develop:android-fix.txt 2>/dev/null
  grep -Fxq 'backport_pending: develop' "${t_and[0]}"

  # iOS hotfix: stacca da develop-4.0.n, integra in develop-4.0.n, backport_pending: develop.
  run_task_flow T-000-02 "$TMP/wt-ios" "$ios_release_tip" ios-fix.txt 'fix ios'
  git -C "$ios" cat-file -e develop-4.0.n:ios-fix.txt
  ! git -C "$ios" cat-file -e develop:ios-fix.txt 2>/dev/null
  grep -Fxq 'backport_pending: develop' "${t_ios[0]}"

  # Override esplicito sul singolo task: stacca da custom-branch, integra in custom-branch, backport_pending: develop.
  run_task_flow T-001-01 "$TMP/wt-override" "$android_custom_tip" override-fix.txt 'fix override'
  git -C "$android" cat-file -e custom-branch:override-fix.txt
  ! git -C "$android" cat-file -e develop:override-fix.txt 2>/dev/null
  grep -Fxq 'backport_pending: develop' "${t_ovr[0]}"

  bash tools/task.sh check
)

printf 'OK: rami permanenti per-repo, risoluzione per-task e flusso hotfix/override multi-repo\n'
