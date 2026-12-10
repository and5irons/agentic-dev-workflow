#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

cmp "$ROOT/tools/task.sh" "$ROOT/scaffold/common/tools/task.sh"
git init -q --bare "$TMP/remote.git"
git init -q "$TMP/repo"
cd "$TMP/repo"
git symbolic-ref HEAD refs/heads/develop
git config user.name 'Board test'
git config user.email board@example.invalid
git config core.hooksPath /dev/null
git config commit.gpgsign false
mkdir -p tools specs tasks
cp "$ROOT/tools/task.sh" tools/
printf '%s\n' 'BASE_BRANCH=develop' 'PUSH=1' 'STATE_BRANCH=workflow-state' > .taskflow
git add .taskflow
git commit -qm 'Config without filter'
git branch workflow-state
# A matching file must not expand the glob before branch matching.
touch 3.1.file
for branch in release release-next 3.1.0 3.1.5 3.10.0; do git branch "$branch"; done
git remote add origin "$TMP/remote.git"
git push -q --all origin

assert_branches() {
  local expected="$1" text json
  text="$(bash tools/task.sh board)"
  json="$(bash tools/task.sh board --json)"
  BOARD_TEXT="$text" BOARD_JSON="$json" python3 - "$expected" <<'PY'
import json
import os
import sys

expected = sorted(sys.argv[1].split())
data = json.loads(os.environ['BOARD_JSON'])
assert data['source']['ref'] == 'origin/workflow-state', data['source']
assert not data['offline'], data['source']
actual = sorted(row['branch'] for row in data['non_collegati'])
assert actual == expected, (actual, expected)
lines = os.environ['BOARD_TEXT'].splitlines()
start = lines.index('non_collegati') + 1
actual = []
for line in lines[start:]:
    if not line.startswith('  ') or ' → ' not in line:
        break
    actual.append(line.split(' → ', 1)[0].strip())
assert sorted(actual) == expected, (actual, expected)
PY
}

assert_branches 'release release-next 3.1.0 3.1.5 3.10.0'
git checkout -q workflow-state
printf '%s\n' 'IGNORE_BRANCHES=" release   3.1.* " # filtre de test' >> .taskflow
git commit -qam 'Filter an exact name and a glob'
git push -q origin workflow-state
git checkout -q develop
# Uncommitted configuration in the local checkout must not affect the board.
printf '%s\n' 'IGNORE_BRANCHES="*"' >> .taskflow
assert_branches 'release-next 3.10.0'

git checkout -q -- .taskflow
git checkout -q workflow-state
printf '%s\n' 'IGNORE_BRANCHES=""' >> .taskflow
git commit -qam 'Disable the filter'
git push -q origin workflow-state
git checkout -q develop
assert_branches 'release release-next 3.1.0 3.1.5 3.10.0'

echo 'OK: exact name, glob, omitted and empty filters (text and JSON)'
