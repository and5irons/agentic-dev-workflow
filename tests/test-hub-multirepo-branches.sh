#!/usr/bin/env bash
# Test isolato (SPEC-035 T-035-01, T-035-02, T-035-03): rami permanenti per-repo, risoluzione per-task, backport e chiusura spec.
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
  bash "$ROOT/install.sh" --local --agentic --ci none --spec-engine legacy . >/dev/null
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

  # AC-1 (T-035-03): con backport_pending non vuoto su entrambi i task, SPEC-000 resta frozen
  # e board / board --json espongono i backport pendenti.
  grep -Fxq 'status: frozen' specs/SPEC-000-*.md
  [[ ! -e docs/retrospettive/SPEC-000.md ]]
  bash tools/task.sh board > "$TMP/board.txt"
  grep -Fq 'decisione: backport T-000-01 (SPEC-000) verso develop' "$TMP/board.txt"
  grep -Fq 'decisione: backport T-000-02 (SPEC-000) verso develop' "$TMP/board.txt"
  bash tools/task.sh board --json | python3 -c '
import json, sys
b = json.load(sys.stdin)
spec = next(s for s in b["specs"] if s["id"] == "SPEC-000")
assert spec["status"] == "frozen", spec
tasks = {t["id"]: t for t in b["tasks"]}
assert tasks["T-000-01"]["backport_pending"] == ["develop"], tasks["T-000-01"]
assert tasks["T-000-02"]["backport_pending"] == ["develop"], tasks["T-000-02"]
bps = sorted((d["spec"], d["task"], d["target"]) for d in b["decisions"] if d["kind"] == "backport" and d["spec"] == "SPEC-000")
assert bps == [("SPEC-000", "T-000-01", "develop"), ("SPEC-000", "T-000-02", "develop")], bps
'

  # AC-3 (T-035-03): conflitto durante backport --into develop nel repo fratello android.
  android_dev_clean="$(git -C "$android" rev-parse develop)"
  printf 'versione in conflitto su develop\n' > "$android/android-fix.txt"
  git -C "$android" add -- android-fix.txt
  git -C "$android" commit -qm 'conflitto su android develop'
  android_dev_conflict="$(git -C "$android" rev-parse develop)"
  mkdir -p "$TMP/bp-conflict"
  if TMPDIR="$TMP/bp-conflict" bash tools/task.sh backport T-000-01 --into develop > "$TMP/bp-conflict.log" 2>&1; then
    echo 'Il backport in conflitto su android doveva fallire.' >&2; exit 1
  fi
  grep -Fq 'conflitto di backport su develop' "$TMP/bp-conflict.log"
  [[ "$(git -C "$android" rev-parse develop)" == "$android_dev_conflict" ]]
  [[ -z "$(git -C "$android" status --porcelain)" ]]
  [[ -z "$(git status --porcelain)" ]]
  grep -Fxq 'backport_pending: develop' "${t_and[0]}"
  grep -Fxq 'status: frozen' specs/SPEC-000-*.md
  # Ripristina develop di android prima del backport pulito.
  git -C "$android" reset -q --hard "$android_dev_clean"

  # AC-2 (T-035-03): backport selettivo --into develop su T-000-01 (android); SPEC-000 resta frozen
  # finché T-000-02 ha ancora backport_pending.
  bash tools/task.sh backport T-000-01 --into develop >/dev/null
  git -C "$android" cat-file -e develop:android-fix.txt
  [[ "$(git -C "$android" show develop:android-fix.txt)" == 'fix android' ]]
  grep -Eq '^backport_pending: *$' "${t_and[0]}"
  grep -Fq 'backport su develop a ' "${t_and[0]}"
  grep -Fxq 'status: frozen' specs/SPEC-000-*.md
  [[ ! -e docs/retrospettive/SPEC-000.md ]]

  # AC-2 + AC-4 (T-035-03): backport --all su T-000-02 (ios) chiude l'ultimo backport pendente;
  # SPEC-000 passa automaticamente a done con bozza di retrospettiva e checkout pulito.
  bash tools/task.sh backport T-000-02 --all >/dev/null
  git -C "$ios" cat-file -e develop:ios-fix.txt
  [[ "$(git -C "$ios" show develop:ios-fix.txt)" == 'fix ios' ]]
  grep -Eq '^backport_pending: *$' "${t_ios[0]}"
  grep -Fq 'backport su develop a ' "${t_ios[0]}"
  grep -Fxq 'status: done' specs/SPEC-000-*.md
  [[ -f docs/retrospettive/SPEC-000.md ]]
  [[ -z "$(git status --porcelain)" ]]
  bash tools/task.sh board --json | python3 -c '
import json, sys
b = json.load(sys.stdin)
spec = next(s for s in b["specs"] if s["id"] == "SPEC-000")
assert spec["status"] == "done", spec
tasks = {t["id"]: t for t in b["tasks"]}
assert tasks["T-000-01"]["backport_pending"] == [], tasks["T-000-01"]
assert tasks["T-000-02"]["backport_pending"] == [], tasks["T-000-02"]
assert not any(d["kind"] == "backport" and d["spec"] == "SPEC-000" for d in b["decisions"]), b["decisions"]
'

  # Bonus T-035-02: in task_effective_merge_targets, se spec_type=hotfix e il repo ha
  # BRANCH_RELEASE_<r> esplicito ma HOTFIX_MERGE_INTO_<r> vuoto, deriva "$rel,$dev" del repo
  # invece di ereditare una HOTFIX_MERGE_INTO globale.
  derived_targets="$(
    bash -c '
      . ./.taskflow
      SPECS_DIR=specs
      die() { echo "$*" >&2; exit 1; }
      HOTFIX_MERGE_INTO="global-rel, develop"
      HOTFIX_MERGE_INTO_ios=""
      BRANCH_RELEASE_ios="develop-4.0.n"
      BRANCH_DEV_ios="develop"
      eval "$(sed -n "/^fm_get()/,/^}/p" tools/task.sh)"
      eval "$(sed -n "/^spec_file()/,/^}/p" tools/task.sh)"
      eval "$(sed -n "/^spec_merge_targets()/,/^}/p" tools/task.sh)"
      eval "$(sed -n "/^REPO_HUB=/,/^# URL/p" tools/task.sh)"
      eval "$(sed -n "/^task_effective_merge_targets()/,/^}/p" tools/task.sh)"
      task_effective_merge_targets "$1"
    ' _ "${t_ios[0]}"
  )"
  [[ "$derived_targets" == 'develop-4.0.n,develop' ]] || {
    echo "Atteso develop-4.0.n,develop, ottenuto: $derived_targets" >&2; exit 1
  }

  # Override esplicito sul singolo task: stacca da custom-branch, integra in custom-branch, backport_pending: develop.
  run_task_flow T-001-01 "$TMP/wt-override" "$android_custom_tip" override-fix.txt 'fix override'
  git -C "$android" cat-file -e custom-branch:override-fix.txt
  ! git -C "$android" cat-file -e develop:override-fix.txt 2>/dev/null
  grep -Fxq 'backport_pending: develop' "${t_ovr[0]}"
  grep -Fxq 'status: frozen' specs/SPEC-001-*.md
  bash tools/task.sh backport T-001-01 --into develop >/dev/null
  git -C "$android" cat-file -e develop:override-fix.txt
  grep -Eq '^backport_pending: *$' "${t_ovr[0]}"
  grep -Fxq 'status: done' specs/SPEC-001-*.md
  [[ -f docs/retrospettive/SPEC-001.md ]]
  [[ -z "$(git status --porcelain)" ]]

  bash tools/task.sh check
)

printf 'OK: rami permanenti per-repo, risoluzione per-task, backport multi-repo e chiusura spec\n'
