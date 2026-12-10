#!/usr/bin/env bash
# Collaudi ripetibili del pilota in cartelle temporanee.
set -euo pipefail

source_dir="$(cd "$(dirname "$0")/.." && pwd)"
scratch="$(mktemp -d)"
trap 'rm -rf "$scratch"' EXIT

SKIP_FULL_TEST=0
while [ "$#" -gt 0 ]; do
  case "$1" in
    --clone)
      [ "$#" -ge 3 ] || { echo "Uso: bash tests/pilot.sh [--fast] [--clone <remoto> <ramo-o-tag>]" >&2; exit 2; }
      git -c advice.detachedHead=false clone -q --single-branch --branch "$3" -- "$2" "$scratch/skill"
      source_dir="$scratch/skill"
      shift 3 ;;
    --fast)
      SKIP_FULL_TEST=1
      shift ;;
    *)
      echo "Uso: bash tests/pilot.sh [--fast] [--clone <remoto> <ramo-o-tag>]" >&2
      exit 2 ;;
  esac
done
printf 'Skill verificata su %s\n' "$(git -C "$source_dir" rev-parse HEAD)"

# 1. Installazione da cartella / clone fresco e controllo parità scaffold
project="$scratch/progetto"
git init -q "$project"
git -C "$project" symbolic-ref HEAD refs/heads/develop
bash "$source_dir/install.sh" --local --agentic --ci none "$project" >/dev/null
(cd "$project" && bash tools/task.sh check)
for installed in tools/task.sh tools/task-herdr.sh tools/board-view.py AGENTIC.md review-report.schema.json; do
  cmp "$source_dir/scaffold/common/$installed" "$project/$installed"
done
printf 'Installazione da cartella: OK\n'

# 2. Riproducibilità del file singolo dist/SKILL.single.md
pack="$scratch/pacchetto"
mkdir -p "$pack/tools"
cp "$source_dir/SKILL.md" "$source_dir/VERSION" "$pack/"
cp "$source_dir/tools/build-single.py" "$pack/tools/"
cp -R "$source_dir/scaffold" "$pack/scaffold"
python3 "$pack/tools/build-single.py" >/dev/null
cmp -s "$pack/dist/SKILL.single.md" "$source_dir/dist/SKILL.single.md" ||
  { echo "Il file singolo della copia è da rigenerare con python3 tools/build-single.py." >&2; exit 1; }
printf 'Rigenerazione del file singolo: identica alla copia verificata\n'

# 3. Fixture separata: worktree locali senza push, limite MAX_WORKERS=1 e blocco 3° giro
(
  cd "$project"
  git config user.name "Pilota"; git config user.email "pilota@example.invalid"
  sed -i.bak 's/^MAX_WORKERS=.*/MAX_WORKERS=1/' .taskflow && rm -f .taskflow.bak
  echo "x0" > x.txt
  git add -A && git commit -qm "init locale"
  export TASKFLOW_ME="pilota/claude@mac"
  bash tools/task.sh new-spec "Pilota locale" >/dev/null
  bash tools/task.sh new-task SPEC-000 "Locale 1" >/dev/null
  bash tools/task.sh new-task SPEC-000 "Locale 2" >/dev/null
  for n in 1 2; do
    tf="$(ls tasks/SPEC-000/T-000-0$n-*.md)"
    cat > "$tf" <<EOF
---
id: T-000-0$n
spec: SPEC-000
title: Locale $n
status: todo
owner:
branch:
claimed_at:
depends_on:
level: base
---
# T-000-0$n — Locale $n
## Obiettivo
Aggiorna x.txt.
## File toccati
- \`x.txt\`
## Criteri di accettazione
- [ ] AC-1: \`x.txt\` aggiornato
## Note / Log
EOF
  done
  git add specs/ tasks/ && git commit -qm "spec locale"
  bash tools/task.sh freeze SPEC-000 >/dev/null
  bash tools/task.sh claim T-000-01 >/dev/null
  if bash tools/task.sh claim T-000-02 >/dev/null 2>&1; then
    echo "FAIL: MAX_WORKERS=1 non ha bloccato il secondo claim" >&2; exit 1
  fi
  bash tools/task.sh worktree T-000-01 >/dev/null
  for g in 1 2; do
    (cd "$scratch/progetto.worktrees/T-000-01" && echo "g$g" >> x.txt && git add x.txt && git commit -qm "T-000-01: g$g" && bash tools/task.sh submit T-000-01 >/dev/null)
    sha="$(git -C "$scratch/progetto.worktrees/T-000-01" rev-parse HEAD)"
    bash tools/task.sh deliver T-000-01 "$sha" "pilota/claude@mac" "giro $g" >/dev/null
    cat > "$scratch/rep-g$g.json" <<EOF
{"task":"T-000-01","round":$g,"sha":"$sha","reviewer":"pilota/revisore@mac","criteria":[{"id":"AC-1","outcome":"fallito","evidence":"r$g"}],"verdict":"changes"}
EOF
    TASKFLOW_ME="pilota/revisore@mac" bash tools/task.sh review T-000-01 --report "$scratch/rep-g$g.json" >/dev/null
    if [ "$g" = 1 ]; then bash tools/task.sh claim T-000-01 >/dev/null; fi
  done
  if bash tools/task.sh claim T-000-01 >/dev/null 2>&1; then
    echo "FAIL: blocco del terzo giro automatico non scattato" >&2; exit 1
  fi
)
printf 'Fixture locale (senza push, MAX_WORKERS=1, blocco 3° giro): OK\n'

# 4. Fixture a due cloni distinti: 2 task paralleli, rilievo changes, handoff da Git e integrazione
git init -q --bare -b develop "$scratch/remote.git"
git clone -q "$scratch/remote.git" "$scratch/clone-a" 2>/dev/null
(
  cd "$scratch/clone-a"
  git config user.name "Clone A"; git config user.email "a@example.invalid"
  mkdir -p src; echo "a0" > src/a.txt; echo "b0" > src/b.txt
  git add -A && git commit -qm "init" && git push -q -u origin develop
  bash "$source_dir/install.sh" --agentic --base develop --ci none . >/dev/null
  git add -A && git commit -qm "install" && git push -q origin develop
  export TASKFLOW_ME="pilota/claude@mac"
  bash tools/task.sh new-spec "Due cloni" >/dev/null
  bash tools/task.sh new-task SPEC-000 "Task A" >/dev/null
  bash tools/task.sh new-task SPEC-000 "Task B" >/dev/null
  cat > "$(ls tasks/SPEC-000/T-000-01-*.md)" <<'EOF'
---
id: T-000-01
spec: SPEC-000
title: Task A
status: todo
owner:
branch:
claimed_at:
depends_on:
level: base
---
# T-000-01 — Task A
## Obiettivo
Aggiorna src/a.txt.
## File toccati
- `src/a.txt`
## Criteri di accettazione
- [ ] AC-1: `src/a.txt` contiene `a2`
## Note / Log
EOF
  cat > "$(ls tasks/SPEC-000/T-000-02-*.md)" <<'EOF'
---
id: T-000-02
spec: SPEC-000
title: Task B
status: todo
owner:
branch:
claimed_at:
depends_on:
level: base
---
# T-000-02 — Task B
## Obiettivo
Aggiorna src/b.txt.
## File toccati
- `src/b.txt`
## Criteri di accettazione
- [ ] AC-1: `src/b.txt` contiene `b2`
## Note / Log
EOF
  git add specs/ tasks/ && git commit -qm "spec" && git push -q origin develop
  bash tools/task.sh freeze SPEC-000 >/dev/null
)
git clone -q "$scratch/remote.git" "$scratch/clone-b" 2>/dev/null
git -C "$scratch/clone-b" config user.name "Clone B"
git -C "$scratch/clone-b" config user.email "b@example.invalid"

(cd "$scratch/clone-a" && TASKFLOW_ME="pilota/claude@mac" bash tools/task.sh claim T-000-01 >/dev/null && TASKFLOW_ME="pilota/claude@mac" bash tools/task.sh worktree T-000-01 >/dev/null)
(cd "$scratch/clone-b" && TASKFLOW_ME="pilota/codex@mac" bash tools/task.sh claim T-000-02 >/dev/null && TASKFLOW_ME="pilota/codex@mac" bash tools/task.sh worktree T-000-02 >/dev/null)
(cd "$scratch/clone-a.worktrees/T-000-01" && echo "a1" >> src/a.txt && git add src/a.txt && git commit -qm "T-000-01: bozza" && TASKFLOW_ME="pilota/claude@mac" bash tools/task.sh submit T-000-01 >/dev/null)
sha1="$(git -C "$scratch/clone-a.worktrees/T-000-01" rev-parse HEAD)"
(cd "$scratch/clone-a" && TASKFLOW_ME="pilota/claude@mac" bash tools/task.sh deliver T-000-01 "$sha1" "pilota/claude@mac" "bozza" >/dev/null)
cat > "$scratch/c1.json" <<EOF
{"task":"T-000-01","round":1,"sha":"$sha1","reviewer":"pilota/revisore@mac","criteria":[{"id":"AC-1","outcome":"fallito","evidence":"manca a2"}],"verdict":"changes"}
EOF
(cd "$scratch/clone-a" && TASKFLOW_ME="pilota/revisore@mac" bash tools/task.sh review T-000-01 --report "$scratch/c1.json" >/dev/null)
(cd "$scratch/clone-b" && TASKFLOW_ME="pilota/codex@mac" bash tools/task.sh claim T-000-01 >/dev/null && TASKFLOW_ME="pilota/codex@mac" bash tools/task.sh worktree T-000-01 >/dev/null)
(cd "$scratch/clone-b.worktrees/T-000-01" && echo "a2" >> src/a.txt && git add src/a.txt && git commit -qm "T-000-01: a2" && TASKFLOW_ME="pilota/codex@mac" bash tools/task.sh submit T-000-01 >/dev/null)
sha2="$(git -C "$scratch/clone-b.worktrees/T-000-01" rev-parse HEAD)"
(cd "$scratch/clone-b" && TASKFLOW_ME="pilota/codex@mac" bash tools/task.sh deliver T-000-01 "$sha2" "pilota/codex@mac" "a2" >/dev/null)
cat > "$scratch/c2.json" <<EOF
{"task":"T-000-01","round":2,"sha":"$sha2","reviewer":"pilota/revisore@mac","criteria":[{"id":"AC-1","outcome":"passato","evidence":"ok"}],"verdict":"approve"}
EOF
(cd "$scratch/clone-b" && TASKFLOW_ME="pilota/revisore@mac" bash tools/task.sh review T-000-01 --report "$scratch/c2.json" >/dev/null)
(cd "$scratch/clone-b" && TASKFLOW_ME="pilota/codex@mac" bash tools/task.sh finish T-000-01 >/dev/null)
printf 'Fixture due cloni (parallelo + rilievo + handoff + integrazione): OK\n'

# 5. Suite di test
suites=(tests/test-herdr.sh tests/test-block-checks.sh)
for extra in tests/test-push-policy.sh tests/test-ignore-branches.sh tests/test-board-done-order.sh tests/test-board-estimate.sh; do
  [ -f "$source_dir/$extra" ] && suites+=("$extra")
done
if [ "$SKIP_FULL_TEST" = 0 ]; then
  suites=(tests/test.sh "${suites[@]}")
fi
for suite in "${suites[@]}"; do
  printf '\n%s\n' "$suite"
  (cd "$source_dir" && bash "$suite")
done
