#!/usr/bin/env bash
# SPEC-039 / T-039-01: board --json filtro merge_main multi-repo, external_id_url,
# avanzamento by_repo e checklist missing_to_close per macro-spec.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

cmp -s "$ROOT/tools/task.sh" "$ROOT/scaffold/common/tools/task.sh" || {
  echo "ERRORE: tools/task.sh e scaffold/common/tools/task.sh differiscono" >&2
  exit 1
}
bash -n "$ROOT/tools/task.sh"

export TASKFLOW_ME=test/worker@local GIT_TERMINAL_PROMPT=0

mkrepo() {
  git init -q "$1"
  git -C "$1" symbolic-ref HEAD refs/heads/develop
  git -C "$1" config user.name Test
  git -C "$1" config user.email test@example.invalid
  git -C "$1" config commit.gpgsign false
  git -C "$1" commit -qm init --allow-empty
}

add_fm_line() {
  awk -v line="$2" '/^---$/{if (++n==2) print line} {print}' "$1" > "$TMP/fm.md"
  mv "$TMP/fm.md" "$1"
}

# --- 1. Mono-repo: merge_main emesso normalmente ed external_id_url vuoto / configurato ---
mono="$TMP/mono"
mkrepo "$mono"
cd "$mono"
git branch main
bash "$ROOT/install.sh" --local --agentic --ci none --spec-engine legacy . >/dev/null
git add -- .
git commit -qm 'install taskflow'
printf 'extra\n' > extra.txt
git add -- extra.txt
git commit -qm 'second commit ahead of main'

mono_json="$(bash tools/task.sh board --json)"
mono_text="$(bash tools/task.sh board)"
BOARD_JSON="$mono_json" BOARD_TEXT="$mono_text" python3 - <<'PY'
import json, os
d = json.loads(os.environ["BOARD_JSON"])
assert d["external_id_url"] == "", repr(d.get("external_id_url"))
mm = [x for x in d["decisions"] if x["kind"] == "merge_main"]
assert len(mm) == 1 and mm[0]["commits"] == 2, mm
assert "merge su main — 2 commit in attesa" in os.environ["BOARD_TEXT"]
PY

# Configurazione EXTERNAL_ID_URL sul ramo di stato (e verifica che .taskflow non committato non influenzi board).
printf '\nEXTERNAL_ID_URL="https://jira.example.com/browse/{id}" # ticket tracker\n' >> .taskflow
git add -- .taskflow
git commit -qm 'configure EXTERNAL_ID_URL'
printf '\nEXTERNAL_ID_URL="https://uncommitted.example.invalid/{id}"\n' >> .taskflow

BOARD_JSON="$(bash tools/task.sh board --json)" python3 - <<'PY'
import json, os
d = json.loads(os.environ["BOARD_JSON"])
assert d["external_id_url"] == "https://jira.example.com/browse/{id}", repr(d.get("external_id_url"))
mm = [x for x in d["decisions"] if x["kind"] == "merge_main"]
assert len(mm) == 1 and mm[0]["commits"] == 3, mm
PY
git checkout -q -- .taskflow

# --- 2. Hub multi-repo: soppressione merge_main di default, opt-in SHOW_MERGE_MAIN=1,
#        external_id_url, by_repo e missing_to_close ---
android="$TMP/android"
ios="$TMP/ios"
hub="$TMP/hub"

mkrepo "$android"
git -C "$android" switch -qc release
printf 'android-release\n' > "$android/base-android.txt"
git -C "$android" add -- base-android.txt
git -C "$android" commit -qm 'android release base'
git -C "$android" switch -q develop

mkrepo "$ios"
git -C "$ios" switch -qc develop-4.0.n
printf 'ios-release\n' > "$ios/base-ios.txt"
git -C "$ios" add -- base-ios.txt
git -C "$ios" commit -qm 'ios release base'
git -C "$ios" switch -q develop

mkrepo "$hub"
cd "$hub"
git branch main
bash "$ROOT/install.sh" --local --agentic --ci none --spec-engine legacy . >/dev/null
cat >> .taskflow <<'CFG'

REPOS="android=../android ios=../ios"
EXTERNAL_ID_URL="https://tracker.example.org/issues/{id}"
BASE_BRANCH_android=develop
BRANCH_DEV_android=develop
BRANCH_RELEASE_android=release
BRANCH_STORE_android=master
HOTFIX_MERGE_INTO_android="release, develop"
BASE_BRANCH_ios=develop
BRANCH_DEV_ios=develop
BRANCH_RELEASE_ios=develop-4.0.n
BRANCH_STORE_ios=master
HOTFIX_MERGE_INTO_ios="develop-4.0.n, develop"
CFG
git add -- .
git commit -qm 'hub multi-repo config'

# Verifica soppressione merge_main di default (develop avanti di 1 commit rispetto a main)
hub_json_default="$(bash tools/task.sh board --json)"
hub_text_default="$(bash tools/task.sh board)"
BOARD_JSON="$hub_json_default" BOARD_TEXT="$hub_text_default" python3 - <<'PY'
import json, os
d = json.loads(os.environ["BOARD_JSON"])
assert d["external_id_url"] == "https://tracker.example.org/issues/{id}", repr(d.get("external_id_url"))
mm = [x for x in d["decisions"] if x["kind"] == "merge_main"]
assert mm == [], mm
assert "merge su main" not in os.environ["BOARD_TEXT"]
PY

# Anche con SHOW_MERGE_MAIN=0 non deve comparire
printf '\nSHOW_MERGE_MAIN=0\n' >> .taskflow
git add -- .taskflow
git commit -qm 'SHOW_MERGE_MAIN=0'
BOARD_JSON="$(bash tools/task.sh board --json)" python3 - <<'PY'
import json, os
d = json.loads(os.environ["BOARD_JSON"])
assert not any(x["kind"] == "merge_main" for x in d["decisions"]), d["decisions"]
PY

# Con SHOW_MERGE_MAIN=1 deve comparire
printf '\nSHOW_MERGE_MAIN=1\n' >> .taskflow
git add -- .taskflow
git commit -qm 'SHOW_MERGE_MAIN=1'
hub_json_optin="$(bash tools/task.sh board --json)"
hub_text_optin="$(bash tools/task.sh board)"
BOARD_JSON="$hub_json_optin" BOARD_TEXT="$hub_text_optin" python3 - <<'PY'
import json, os
d = json.loads(os.environ["BOARD_JSON"])
mm = [x for x in d["decisions"] if x["kind"] == "merge_main"]
assert len(mm) == 1 and mm[0]["commits"] >= 3, mm
assert "merge su main" in os.environ["BOARD_TEXT"]
PY

# Ripristina SHOW_MERGE_MAIN="" per il resto del test
printf '\nSHOW_MERGE_MAIN=""\n' >> .taskflow
git add -- .taskflow
git commit -qm 'reset SHOW_MERGE_MAIN'

# Macro-spec SPEC-000 multi-repo con stati misti e backport_pending
bash tools/task.sh new-spec 'Macro hotfix multi-repo' --type hotfix >/dev/null
bash tools/task.sh new-task SPEC-000 'Android hotfix con backport' >/dev/null
bash tools/task.sh new-task SPEC-000 'Android fix solo release' >/dev/null
bash tools/task.sh new-task SPEC-000 'iOS in corso' >/dev/null
bash tools/task.sh new-task SPEC-000 'iOS in review' >/dev/null
bash tools/task.sh new-task SPEC-000 'iOS da fare' >/dev/null
add_fm_line tasks/SPEC-000/T-000-01-*.md 'repo: android'
add_fm_line tasks/SPEC-000/T-000-02-*.md 'repo: android'
add_fm_line tasks/SPEC-000/T-000-02-*.md 'base_branch: develop'
add_fm_line tasks/SPEC-000/T-000-02-*.md 'merge_into: develop'
add_fm_line tasks/SPEC-000/T-000-03-*.md 'repo: ios'
add_fm_line tasks/SPEC-000/T-000-04-*.md 'repo: ios'
add_fm_line tasks/SPEC-000/T-000-05-*.md 'repo: ios'

# SPEC-001 completata senza backport_pending -> missing_to_close deve essere []
bash tools/task.sh new-spec 'Spec gia chiusa' >/dev/null
bash tools/task.sh new-task SPEC-001 'Fix chiuso Android' >/dev/null
add_fm_line tasks/SPEC-001/T-001-01-*.md 'repo: android'

git add -- specs tasks
git commit -qm 'create SPEC-000 and SPEC-001'
bash tools/task.sh check >/dev/null
bash tools/task.sh freeze SPEC-000 >/dev/null
bash tools/task.sh freeze SPEC-001 >/dev/null

deliver_task() {
  local id="$1" wt="$2" file="$3" sha
  bash tools/task.sh claim "$id" >/dev/null
  bash tools/task.sh worktree "$id" "$wt" >/dev/null
  printf 'change %s\n' "$id" > "$wt/$file"
  git -C "$wt" add -- "$file"
  git -C "$wt" commit -qm "$id: change"
  sha="$(git -C "$wt" rev-parse HEAD)"
  (cd "$wt" && bash "$hub/tools/task.sh" submit "$id" >/dev/null)
  bash tools/task.sh deliver "$id" "$sha" "$TASKFLOW_ME" "Consegna $id" >/dev/null
  printf '%s\n' "$sha"
}

finish_task() {
  local id="$1" sha="$2" file="$3"
  python3 - "$id" "$sha" > "$TMP/review-$id.json" <<'PY'
import json, sys
json.dump(dict(task=sys.argv[1], round=1, sha=sys.argv[2], reviewer='test/reviewer@local', verdict='approve',
               criteria=[dict(id='AC-' + str(n), outcome='passato', evidence='OK') for n in (1, 2)]), sys.stdout)
PY
  TASKFLOW_ME=test/reviewer@local bash tools/task.sh review "$id" --report "$TMP/review-$id.json" >/dev/null
  bash tools/task.sh finish "$id" --verify test -f "$file" >/dev/null
}

# T-000-01: done + backport_pending: develop (android)
sha1="$(deliver_task T-000-01 "$TMP/wt-1" a1.txt)"
finish_task T-000-01 "$sha1" a1.txt
grep -Fxq 'backport_pending: develop' tasks/SPEC-000/T-000-01-*.md

# T-000-02: done senza backport_pending (android)
sha2="$(deliver_task T-000-02 "$TMP/wt-2" a2.txt)"
finish_task T-000-02 "$sha2" a2.txt

# T-000-03: in-progress (ios)
bash tools/task.sh claim T-000-03 >/dev/null

# T-000-04: in-review (ios)
deliver_task T-000-04 "$TMP/wt-4" i4.txt >/dev/null

# T-000-05: rimane todo (ios)

# T-001-01: done senza backport_pending (android)
sha_s1="$(deliver_task T-001-01 "$TMP/wt-s1" s1.txt)"
finish_task T-001-01 "$sha_s1" s1.txt

bash tools/task.sh check >/dev/null

# Validazione JSON completa + asserzioni puntuali su by_repo e missing_to_close
board_out="$(bash tools/task.sh board --json)"
printf '%s\n' "$board_out" | python3 -m json.tool >/dev/null

BOARD_JSON="$board_out" python3 - <<'PY'
import json, os

d = json.loads(os.environ["BOARD_JSON"])
assert not any(x["kind"] == "merge_main" for x in d["decisions"]), d["decisions"]
assert d["external_id_url"] == "https://tracker.example.org/issues/{id}", d["external_id_url"]

specs = {s["id"]: s for s in d["specs"]}

# SPEC-000: android (2 total, 2 done, 1 backport_pending), ios (3 total, 1 in_progress, 1 in_review, 1 todo)
s0 = specs["SPEC-000"]
assert s0["tasks_total"] == 5 and s0["tasks_done"] == 2, s0
assert s0["by_repo"] == [
    {
        "repo": "android",
        "total": 2,
        "done": 2,
        "in_progress": 0,
        "in_review": 0,
        "integrating": 0,
        "changes_requested": 0,
        "suspended": 0,
        "todo": 0,
        "backport_pending": 1,
    },
    {
        "repo": "ios",
        "total": 3,
        "done": 0,
        "in_progress": 1,
        "in_review": 1,
        "integrating": 0,
        "changes_requested": 0,
        "suspended": 0,
        "todo": 1,
        "backport_pending": 0,
    },
], s0["by_repo"]

missing = s0["missing_to_close"]
assert len(missing) == 4, missing
by_task = {(m["task"], m["kind"]): m for m in missing}
assert ("T-000-01", "backport") in by_task, missing
assert by_task[("T-000-01", "backport")]["repo"] == "android"
assert by_task[("T-000-01", "backport")]["target"] == "develop"
assert by_task[("T-000-01", "backport")]["status"] == "backport_pending"
assert "develop" in by_task[("T-000-01", "backport")]["label"]

assert ("T-000-03", "task") in by_task, missing
assert by_task[("T-000-03", "task")]["repo"] == "ios"
assert by_task[("T-000-03", "task")]["status"] == "in-progress"

assert ("T-000-04", "review") in by_task, missing
assert by_task[("T-000-04", "review")]["repo"] == "ios"
assert by_task[("T-000-04", "review")]["status"] == "in-review"

assert ("T-000-05", "task") in by_task, missing
assert by_task[("T-000-05", "task")]["repo"] == "ios"
assert by_task[("T-000-05", "task")]["status"] == "todo"

# SPEC-001: tutti i task done e nessun backport_pending -> missing_to_close == []
s1 = specs["SPEC-001"]
assert s1["tasks_total"] == 1 and s1["tasks_done"] == 1, s1
assert s1["by_repo"] == [
    {
        "repo": "android",
        "total": 1,
        "done": 1,
        "in_progress": 0,
        "in_review": 0,
        "integrating": 0,
        "changes_requested": 0,
        "suspended": 0,
        "todo": 0,
        "backport_pending": 0,
    }
], s1["by_repo"]
assert s1["missing_to_close"] == [], s1["missing_to_close"]
PY

# Esegue il backport su T-000-01 e verifica che backport_pending scenda a 0 e sparisca da missing_to_close
bash tools/task.sh backport SPEC-000 --all >/dev/null
BOARD_JSON="$(bash tools/task.sh board --json)" python3 - <<'PY'
import json, os
d = json.loads(os.environ["BOARD_JSON"])
s0 = {s["id"]: s for s in d["specs"]}["SPEC-000"]
android = [r for r in s0["by_repo"] if r["repo"] == "android"][0]
assert android["backport_pending"] == 0, android
assert not any(m["kind"] == "backport" for m in s0["missing_to_close"]), s0["missing_to_close"]
assert len(s0["missing_to_close"]) == 3, s0["missing_to_close"]
PY

echo "OK: test-board-json-v062 superato"
