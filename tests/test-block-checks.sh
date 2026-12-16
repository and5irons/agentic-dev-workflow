#!/usr/bin/env bash
# Due task reali su un remoto bare e una build ampia simulata.
set -euo pipefail

HERE="$(cd "$(dirname "$0")/.." && pwd)"
T="$(mktemp -d)"
trap 'rm -rf "$T"' EXIT
REPO="$T/repo"; PEER="$T/peer"; ORIGIN="$T/origin"
git init -q --bare "$ORIGIN"
git -C "$ORIGIN" symbolic-ref HEAD refs/heads/develop
git clone -q "$ORIGIN" "$REPO" 2>/dev/null
cd "$REPO"
git config user.name "Collaudo blocco"
git config user.email block-check@example.invalid
bash "$HERE/install.sh" --agentic --ci none --spec-engine legacy "$REPO" >/dev/null
printf '\nORCHESTRATOR_ID=org@fixture\n' >> .taskflow
printf 'shared=old\n' > gradle.properties
cat > gradlew <<'GRADLE'
#!/usr/bin/env bash
set -eu
printf '%s %s\n' "$1" "$(git rev-parse HEAD)" >> "$2"
case "$1" in
  gradle-config) grep -Fxq 'shared=valid' gradle.properties ;;
  feature) grep -Fxq 'funziona' feature.txt ;;
  full)
    if [ -n "${BLOCK_HOLD:-}" ]; then sleep "$BLOCK_HOLD"; fi
    grep -Fxq 'shared=valid' gradle.properties && grep -Fxq 'funziona' feature.txt ;;
  *) exit 2 ;;
esac
GRADLE
git add .
git commit -qm init
git push -qu origin develop

worker() { TASKFLOW_ME=worker@fixture bash tools/task.sh "$@"; }
control() { TASKFLOW_ME=org@fixture bash tools/task.sh "$@"; }
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
rejects() { if "$@" >"$T/rejected" 2>&1; then fail "doveva fallire: $*"; fi; }

worker new-spec "Verifiche" >/dev/null
worker new-task SPEC-000 "Gradle condiviso" >/dev/null
worker new-task SPEC-000 "Feature" >/dev/null
worker new-task SPEC-000 "Build di blocco" --depends T-000-01,T-000-02 >/dev/null
BLOCK=tasks/SPEC-000/T-000-03-build-di-blocco.md
sed -i.bak '/^level:/a\
block_profile: gradle-completo
' "$BLOCK"
rm -f "$BLOCK.bak"
git add specs tasks
git commit -qm spec
git push -q
control freeze SPEC-000 >/dev/null

COUNTER="$T/count"
block() { control block-check T-000-03 "$@" --env jdk17-fixture -- bash gradlew full "$COUNTER"; }
rejects block
grep -Fq 'dipendenza T-000-01 non ancora integrata' "$T/rejected"
if control available | grep -q '^T-000-03 '; then fail "verifica visibile prima delle dipendenze"; fi

ship_task() {
  local id="$1" file="$2" payload="$3" check="$4" wt="$T/$1" sha
  worker claim "$id" >/dev/null
  worker worktree "$id" "$wt" >/dev/null
  (
    cd "$wt"
    printf '%s\n' "$payload" > "$file"
    bash gradlew "$check" "$COUNTER"
    git add -- "$file"
    git commit -qm "Modifica di $id"
    worker submit "$id" >/dev/null
  )
  sha="$(git -C "$wt" rev-parse HEAD)"
  control deliver "$id" "$sha" worker@fixture "Prova mirata $check" >/dev/null
  printf '{"task":"%s","round":1,"sha":"%s","reviewer":"reviewer@fixture","verdict":"approve","criteria":[{"id":"AC-1","outcome":"passato","evidence":"modifica verificata"},{"id":"AC-2","outcome":"passato","evidence":"controllo mirato"}]}\n' "$id" "$sha" > "$T/report.json"
  control review "$id" --report "$T/report.json" >/dev/null
  control finish "$id" --verify bash gradlew "$check" "$COUNTER" >/dev/null
}
ship_task T-000-01 gradle.properties shared=valid gradle-config
rejects block
grep -Fq 'dipendenza T-000-02 non ancora integrata' "$T/rejected"
ship_task T-000-02 feature.txt funziona feature
available="$(control available)"
printf '%s\n' "$available" | grep -Eq '^T-000-03 .*verifica di blocco: gradle-completo'
grep -q '^gradle-config ' "$COUNTER"
grep -q '^feature ' "$COUNTER"
if grep -q '^full ' "$COUNTER"; then fail "build ampia eseguita sui microtask"; fi
rejects worker claim T-000-03
grep -Fq 'usa block-check' "$T/rejected"
rejects worker block-check T-000-03 --env jdk17-fixture -- bash gradlew full "$COUNTER"
grep -Fq 'riservata al ruolo orchestratore' "$T/rejected"
rejects block --status
grep -Fq 'prova mancante' "$T/rejected"

git clone -q "$ORIGIN" "$PEER"
git -C "$PEER" config user.name Secondo
git -C "$PEER" config user.email peer@example.invalid
tested_commit="$(git rev-parse HEAD)"
BLOCK_HOLD=6 block > "$T/first-output" 2>&1 &
first=$!
for i in $(seq 1 50); do
  if grep -q '^full ' "$COUNTER"; then break; fi
  kill -0 "$first" 2>/dev/null || { cat "$T/first-output"; fail "prima build interrotta"; }
  sleep 0.1
done
grep -Fxq "full $tested_commit" "$COUNTER"
(
  cd "$PEER"
  git pull -q --ff-only
  block | grep -Fq 'già in corso'
  rejects block --status
  grep -Fq 'running' "$T/rejected"
)
if ! wait "$first"; then cat "$T/first-output"; fail "prima build fallita"; fi
grep -Fq "$tested_commit" "$T/first-output"
[ "$(grep -c '^full ' "$COUNTER")" = 1 ]
block --status | grep -Fq 'prova valida'
block | grep -Fq 'riuso prova'
grep -Fxq 'block_check_status: passed' "$BLOCK"
grep -Fxq "block_check_commit: $tested_commit" "$BLOCK"
grep -Eq '^block_check_(input|command): [0-9a-f]{40,64}$' "$BLOCK"
grep -Fxq 'block_check_environment: jdk17-fixture' "$BLOCK"
grep -Fxq 'block_check_exit: 0' "$BLOCK"
grep -Fxq 'status: done' "$BLOCK"

printf '\nNota di prova senza variazioni dell’applicazione.\n' >> "$BLOCK"
git add -- "$BLOCK"; git commit -qm 'Metadati del giro'; git push -q
block --status >/dev/null
block | grep -Fq 'riuso prova'
[ "$(grep -c '^full ' "$COUNTER")" = 1 ]
rejects control block-check T-000-03 --status --env jdk21-fixture -- bash gradlew full "$COUNTER"
grep -Fq 'ambiente cambiati' "$T/rejected"

printf 'shared=broken\n' > gradle.properties
git add -- gradle.properties; git commit -qm 'Cambia un input del blocco'; git push -q
rejects block --status
grep -Fq 'input, comando o ambiente cambiati' "$T/rejected"
rejects block
grep -Fq 'verifica fallita' "$T/rejected"
rejects block --status
grep -Fq 'failed' "$T/rejected"
grep -Fxq 'block_check_exit: 1' "$BLOCK"
[ "$(grep -c '^full ' "$COUNTER")" = 2 ]

printf 'shared=valid\n' > gradle.properties
git add -- gradle.properties; git commit -qm 'Corregge il blocco'; git push -q
block | grep -Fq 'prova passata'
block --status >/dev/null
[ "$(grep -c '^full ' "$COUNTER")" = 3 ]
rejects control block-check T-000-03 --abandon "$(printf '%040d' 1)"
worker new-spec "Verifiche future" >/dev/null
worker new-task SPEC-001 "Verifica futura" --depends T-000-01 >/dev/null
future_task=tasks/SPEC-001/T-001-01-verifica-futura.md
sed -i.bak '/^level:/a\
block_profile: gradle-completo
' "$future_task"
rm -f "$future_task.bak"
git add -- specs "$future_task"
git commit -qm 'Definisce la verifica della corsia futura'
git push -q
control freeze SPEC-001 --target futura >/dev/null
control block-check T-001-01 --env jdk17-fixture -- bash gradlew full "$COUNTER" >/dev/null
grep -Fxq 'status: done' "$future_task"
grep -Fxq 'status: ready' specs/SPEC-001-verifiche-future.md
control block-check T-001-01 --status --env jdk17-fixture -- bash gradlew full "$COUNTER" |
  grep -Fq 'prova valida'
printf 'Verifiche di blocco: dipendenze, preflight mirato, riuso, concorrenza, gate, invalidazione e corsia futura OK.\n'
