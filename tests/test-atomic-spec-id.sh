#!/usr/bin/env bash
# Suite isolata per SPEC-030 (T-030-01): prenotazione atomica degli ID in new-spec/new-task
# e blocco degli ID duplicati in `task.sh check`.
set -euo pipefail

HERE="$(cd "$(dirname "$0")/.." && pwd -P)"
T="$(mktemp -d "${TMPDIR:-/tmp}/test-atomic-spec-id.XXXXXXXX")"
trap 'rm -rf "$T"' EXIT
export TASKFLOW_ME="dev/claude@mac"

RESULTS="$T/results.log"
: > "$RESULTS"
ok() { echo "OK" >> "$RESULTS"; echo "  ok   $*"; }
fail() { echo "FAIL" >> "$RESULTS"; echo "  FAIL $*"; }
assert_eq() {
  if [ "$2" = "$3" ]; then ok "$1"; else fail "$1 (atteso='$3', ottenuto='$2')"; fi
}
assert_contains() {
  if printf '%s' "$2" | grep -qF -- "$3"; then ok "$1"; else fail "$1 (manca '$3' in: $2)"; fi
}
count_files() { find "$1" -maxdepth 1 -name "$2" | wc -l | tr -d ' '; }
as_exit() { if "$@" >/dev/null 2>&1; then echo 0; else echo 1; fi; }

# Remoto bare + clone iniziale con il flusso installato (PUSH=1, ramo develop).
BARE="$T/remote.git"
git init -q --bare -b develop "$BARE"
clone_remote() {
  git clone -q "$BARE" "$1" 2>/dev/null
  git -C "$1" config user.name Test
  git -C "$1" config user.email test@example.invalid
}
clone_remote "$T/seed"
(
  cd "$T/seed"
  echo v1 > README.md
  git add README.md && git commit -qm init
  bash "$HERE/install.sh" --base develop --ci none . >/dev/null
  git add -A && git commit -qm "chore: installa flusso"
  git push -q -u origin develop
)
clone_remote "$T/a"
clone_remote "$T/b"

# ---- 1. Due cloni concorrenti: ID distinti anche col secondo clone indietro ----
echo "== new-spec con PUSH=1 =="
(cd "$T/a" && bash tools/task.sh new-spec "Spec di A" >/dev/null)
# b non ha ancora fatto pull: è indietro rispetto al remoto.
(cd "$T/b" && bash tools/task.sh new-spec "Spec di B" >/dev/null)
assert_eq "a: SPEC-000 creata" "$(count_files "$T/a/specs" 'SPEC-000-spec-di-a*')" 1
assert_eq "b: SPEC-001 (non SPEC-000)" "$(count_files "$T/b/specs" 'SPEC-001-spec-di-b*')" 1
assert_eq "b: SPEC-000 di A non sovrascritta" "$(count_files "$T/b/specs" 'SPEC-000-spec-di-a*')" 1
git -C "$T/seed" pull -q origin develop
assert_eq "remoto: due spec distinte" "$(count_files "$T/seed/specs" 'SPEC-00[01]-*')" 2
assert_contains "commit con [skip ci]" "$(git -C "$T/seed" log -2 --format=%s)" "[skip ci]"

echo "== new-task con PUSH=1 =="
(cd "$T/a" && git pull -q origin develop && bash tools/task.sh new-task SPEC-000 "Task di A" >/dev/null)
(cd "$T/b" && bash tools/task.sh new-task SPEC-000 "Task di B" >/dev/null)
assert_eq "b: T-000-02 (non T-000-01)" "$(count_files "$T/b/tasks/SPEC-000" 'T-000-02-task-di-b*')" 1
assert_eq "b: T-000-01 di A presente" "$(count_files "$T/b/tasks/SPEC-000" 'T-000-01-task-di-a*')" 1
git -C "$T/seed" pull -q origin develop
assert_eq "remoto: due task distinti" "$(count_files "$T/seed/tasks/SPEC-000" 'T-000-0[12]-*')" 2
assert_eq "remoto == b (push avvenuto)" "$(git -C "$T/b" rev-parse HEAD)" "$(git --git-dir="$BARE" rev-parse develop)"

# ---- 2. PUSH=0: locale, nessun push ----
echo "== PUSH=0 =="
clone_remote "$T/c"
sed -i.bak 's/^PUSH=1/PUSH=0/' "$T/c/.taskflow" && rm -f "$T/c/.taskflow.bak"
before="$(git --git-dir="$BARE" rev-parse develop)"
local_head="$(git -C "$T/c" rev-parse HEAD)"
(cd "$T/c" && bash tools/task.sh new-spec "Solo locale" >/dev/null &&
  bash tools/task.sh new-task SPEC-001 "Task locale" >/dev/null)
assert_eq "PUSH=0: remoto invariato" "$(git --git-dir="$BARE" rev-parse develop)" "$before"
assert_eq "PUSH=0: nessun commit automatico" "$(git -C "$T/c" rev-parse HEAD)" "$local_head"
assert_eq "PUSH=0: SPEC-002 creata in locale" "$(count_files "$T/c/specs" 'SPEC-002-solo-locale*')" 1
assert_eq "PUSH=0: T-001-01 creato in locale" "$(count_files "$T/c/tasks/SPEC-001" 'T-001-01-task-locale*')" 1

# ---- 3. check: ID duplicati ----
echo "== check ID duplicati =="
out="$(cd "$T/b" && bash tools/task.sh check 2>&1 || true)"
assert_eq "check: nessun duplicato di partenza" "$(printf '%s' "$out" | grep -c 'ID duplicato' || true)" 0

cp "$T/b/specs/SPEC-000-spec-di-a.md" "$T/b/specs/SPEC-000-copia.md"
assert_eq "check: due spec con stesso SPEC-NNN falliscono" "$(cd "$T/b" && as_exit bash tools/task.sh check)" 1
out="$(cd "$T/b" && bash tools/task.sh check 2>&1 || true)"
assert_contains "check: segnala SPEC-000 duplicato" "$out" "ID duplicato: SPEC-000"
assert_contains "check: elenca il primo file spec" "$out" "SPEC-000-spec-di-a.md"
assert_contains "check: elenca il secondo file spec" "$out" "SPEC-000-copia.md"
rm -f "$T/b/specs/SPEC-000-copia.md"

cp "$T/b/tasks/SPEC-000/T-000-01-task-di-a.md" "$T/b/tasks/SPEC-000/T-000-01-copia.md"
assert_eq "check: due task con stesso T-NNN-NN falliscono" "$(cd "$T/b" && as_exit bash tools/task.sh check)" 1
out="$(cd "$T/b" && bash tools/task.sh check 2>&1 || true)"
assert_contains "check: segnala T-000-01 duplicato" "$out" "ID duplicato: T-000-01"
assert_contains "check: elenca il primo file task" "$out" "T-000-01-task-di-a.md"
assert_contains "check: elenca il secondo file task" "$out" "T-000-01-copia.md"
rm -f "$T/b/tasks/SPEC-000/T-000-01-copia.md"

out="$(cd "$T/b" && bash tools/task.sh check 2>&1 || true)"
assert_eq "check: rimossi i duplicati, nessun errore di ID" "$(printf '%s' "$out" | grep -c 'ID duplicato' || true)" 0

echo
fails="$(grep -c '^FAIL$' "$RESULTS" || true)"
total="$(wc -l < "$RESULTS" | tr -d ' ')"
echo "Totale: $total, falliti: $fails"
[ "$fails" = 0 ]
