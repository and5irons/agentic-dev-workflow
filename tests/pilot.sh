#!/usr/bin/env bash
# Collaudi ripetibili del pilota in cartelle temporanee.
set -euo pipefail

source_dir="$(cd "$(dirname "$0")/.." && pwd)"
scratch="$(mktemp -d)"
trap 'rm -rf "$scratch"' EXIT

if [ "$#" -ne 0 ]; then
  [ "$#" = 3 ] && [ "$1" = --clone ] ||
    { echo "Uso: bash tests/pilot.sh [--clone <remoto> <ramo-o-tag>]" >&2; exit 2; }
  git -c advice.detachedHead=false clone -q --single-branch --branch "$3" -- "$2" "$scratch/skill"
  source_dir="$scratch/skill"
fi
printf 'Skill verificata su %s\n' "$(git -C "$source_dir" rev-parse HEAD)"

project="$scratch/progetto"
git init -q "$project"
git -C "$project" symbolic-ref HEAD refs/heads/develop
bash "$source_dir/install.sh" --local --agentic --ci none "$project" >/dev/null
(cd "$project" && bash tools/task.sh check)
for installed in tools/task.sh tools/task-herdr.sh tools/board-view.py AGENTIC.md review-report.schema.json; do
  cmp "$source_dir/scaffold/common/$installed" "$project/$installed"
done
printf 'Installazione da cartella: OK\n'

pack="$scratch/pacchetto"
mkdir -p "$pack/tools"
cp "$source_dir/SKILL.md" "$source_dir/VERSION" "$pack/"
cp "$source_dir/tools/build-single.py" "$pack/tools/"
cp -R "$source_dir/scaffold" "$pack/scaffold"
python3 "$pack/tools/build-single.py"
cmp -s "$pack/dist/SKILL.single.md" "$source_dir/dist/SKILL.single.md" ||
  { echo "Il file singolo della copia è da rigenerare con python3 tools/build-single.py." >&2; exit 1; }
printf 'Rigenerazione del file singolo: identica alla copia verificata\n'

for suite in tests/test.sh tests/test-herdr.sh tests/test-block-checks.sh; do
  printf '\n%s\n' "$suite"
  (cd "$source_dir" && bash "$suite")
done
