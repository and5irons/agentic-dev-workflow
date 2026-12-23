#!/usr/bin/env bash
# Regressione T-048-26: in un hub con REPOS, new-task scrive repo: (--repo o deduzione) oppure
# si ferma con un errore chiaro prima di creare file, commit o consumare un numero di task.
# Prima del task new-task creava il task senza repo: e check/pre-commit lo rifiutavano a posteriori.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd -P)"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/test-new-task-hub-repo.XXXXXXXX")"
trap 'rm -rf "$TMP"' EXIT
export GIT_TERMINAL_PROMPT=0 TASKFLOW_ME="worker@fixture"

PASS=0; FAIL=0
ok()   { PASS=$((PASS + 1)); echo "  ok   $*"; }
fail() { FAIL=$((FAIL + 1)); echo "  FAIL $*"; }
check() { local label="$1"; shift; if "$@" >/dev/null 2>&1; then ok "$label"; else fail "$label"; fi; }
# Il comando deve fallire.
refuses() { local label="$1"; shift; if "$@" >/dev/null 2>&1; then fail "$label (doveva fallire)"; else ok "$label"; fi; }
nt() { bash tools/task.sh new-task "$@"; }
field() { sed -n "s/^$2: //p" "$1" | head -1; }
tasks_of() { find tasks/SPEC-000 -name 'T-000-*.md' 2>/dev/null | wc -l | tr -d ' '; }

# mkhub <nome> "<riga REPOS o vuoto>" [flag install]: hub PUSH=1 con remoto locale e hook di pre-commit attivi.
# Seed → bare → clone: lo stato arriva sul remoto solo dai push di task.sh.
mkhub() {
  local name="$1" repos="$2" seed="$TMP/$1-seed" bare="$TMP/$1.git"
  git init -q "$seed"; git -C "$seed" symbolic-ref HEAD refs/heads/develop
  git -C "$seed" config user.name h; git -C "$seed" config user.email h@x.it
  bash "$ROOT/install.sh" --agentic --ci none --spec-engine legacy "$seed" >/dev/null 2>&1
  [ -z "$repos" ] || printf '\nREPOS="%s"\n' "$repos" >> "$seed/.taskflow"
  git -C "$seed" add -A; git -C "$seed" commit -qm init
  git clone -q --bare "$seed" "$bare"
  git clone -q "$bare" "$TMP/$name" 2>/dev/null
  cd "$TMP/$name"; git config user.name h; git config user.email h@x.it
  git switch -q develop 2>/dev/null || true
  bash tools/task.sh install-hooks >/dev/null
  [ "$(git config core.hooksPath)" = tools/hooks ]
}
remote_head() { git -C "$TMP/$1.git" rev-parse develop; }

echo "=== 1. hub PUSH=1 con due repository (REPOS: mobile, web), hook attivi ==="
mkhub hub "mobile=../app-mobile web=../app-web"
bash tools/task.sh new-spec "Hub" >/dev/null
spec="$(ls specs/SPEC-000-*.md)"
before_local="$(git rev-parse HEAD)"; before_remote="$(remote_head hub)"
out="$(nt SPEC-000 "Senza repo" 2>&1)" && fail "senza --repo e due repo: doveva fallire" || ok "senza --repo e due repo: errore non zero"
case "$out" in *"--repo <nome> (mobile web)"*"--repo hub"*) ok "errore: elenca i repository dichiarati e --repo hub" ;; *) fail "errore poco chiaro: $out" ;; esac
case "$out" in *"senza repo: in un hub"*|*"Commit dei metadati fallito"*) fail "l'errore viene dall'hook a posteriori: $out" ;; *) ok "errore prima del commit, non dall'hook" ;; esac
[ "$(tasks_of)" = 0 ] && ok "nessun file task creato" || fail "file task creato dopo l'errore"
[ "$(git rev-parse HEAD)" = "$before_local" ] && [ "$(remote_head hub)" = "$before_remote" ] && ok "nessun commit locale né sul remoto" || fail "commit creato dopo l'errore"
[ -z "$(git status --porcelain)" ] && ok "albero pulito dopo l'errore" || fail "albero sporco dopo l'errore"

check "--repo mobile: crea il task con i hook attivi" nt SPEC-000 "Mobile" --repo mobile
f="$(ls tasks/SPEC-000/T-000-01-*.md)"
[ "$(field "$f" repo)" = mobile ] && ok "il primo numero è libero (T-000-01) e repo: mobile" || fail "repo/numero errati: $(field "$f" repo) $f"
check "check passa con il task creato" bash tools/task.sh check
git -C "$TMP/hub.git" show "develop:$f" | grep -qx 'repo: mobile' && ok "il remoto ha il task con repo: mobile" || fail "task non pubblicato con repo:"
check "--repo=web (forma con =)" nt SPEC-000 "Web" --repo=web --depends T-000-01 --covers R1.AC1
f2="$(ls tasks/SPEC-000/T-000-02-*.md)"
[ "$(field "$f2" repo)" = web ] && [ "$(field "$f2" depends_on)" = T-000-01 ] && [ "$(field "$f2" covers)" = R1.AC1 ] && ok "repo: web insieme a --depends e --covers" || fail "campi errati in $f2"
check "--repo hub: task dell'hub" nt SPEC-000 "Doc" --repo hub
f3="$(ls tasks/SPEC-000/T-000-03-*.md)"
[ "$(field "$f3" repo)" = hub ] && ok "repo: hub scritto" || fail "repo: hub assente"
check "check passa con mobile, web e hub" bash tools/task.sh check

refuses "--repo ios (non dichiarato)" nt SPEC-000 "X" --repo ios
out="$(nt SPEC-000 "X" --repo ios 2>&1 || true)"
case "$out" in *"non dichiarato in REPOS"*"mobile web"*) ok "--repo non dichiarato: messaggio con i repository dichiarati" ;; *) fail "messaggio --repo ios: $out" ;; esac
refuses "--repo senza valore" nt SPEC-000 "X" --repo
refuses "--repo= vuoto" nt SPEC-000 "X" --repo=
refuses "--repo seguito da un'altra opzione" nt SPEC-000 "X" --repo --covers R1.AC1
[ "$(tasks_of)" = 3 ] && [ -z "$(git status --porcelain)" ] && ok "nessun task né modifica dopo gli errori di --repo" || fail "residui dopo gli errori di --repo"

echo "=== 2. spec con repo: hub: i task senza --repo restano dell'hub ==="
sed -i.bak '/^id:/a\
repo: hub
' "$spec"; rm -f "$spec.bak"; git add -A; git commit -qm "spec: repo hub"
check "senza --repo con spec repo: hub" nt SPEC-000 "Hub implicito"
f4="$(ls tasks/SPEC-000/T-000-04-*.md)"
[ -z "$(field "$f4" repo)" ] && ok "nessun repo: scritto sul task" || fail "repo: inatteso: $(field "$f4" repo)"
check "check passa (task dell'hub per spec)" bash tools/task.sh check
check "--repo mobile prevale sulla spec repo: hub" nt SPEC-000 "Esplicito" --repo mobile
[ "$(field "$(ls tasks/SPEC-000/T-000-05-*.md)" repo)" = mobile ] && ok "repo: mobile con spec repo: hub" || fail "repo esplicito perso"

echo "=== 3. hub con un solo repository: dedotto ==="
mkhub uno "mobile=../app-mobile"
bash tools/task.sh new-spec "Uno" >/dev/null
out="$(nt SPEC-000 "Dedotto" 2>&1)" && ok "un solo repo: task creato senza --repo" || fail "un solo repo: $out"
case "$out" in *"dedotto da REPOS: mobile"*) ok "il comando dice quale repository ha dedotto" ;; *) fail "manca l'avviso di deduzione: $out" ;; esac
[ "$(field "$(ls tasks/SPEC-000/T-000-01-*.md)" repo)" = mobile ] && ok "repo: mobile dedotto" || fail "repo non dedotto"
check "check passa con il repo dedotto" bash tools/task.sh check
check "un solo repo: --repo hub per un task dell'hub" nt SPEC-000 "Hub" --repo hub
[ "$(field "$(ls tasks/SPEC-000/T-000-02-*.md)" repo)" = hub ] && ok "repo: hub esplicito con un solo repo" || fail "repo: hub non scritto"

echo "=== 4. progetto mono-repo (senza REPOS): invariato ==="
mkhub mono ""
bash tools/task.sh new-spec "Mono" >/dev/null
check "new-task senza REPOS" nt SPEC-000 "Semplice"
[ -z "$(field "$(ls tasks/SPEC-000/T-000-01-*.md)" repo)" ] && ok "nessun repo: nel task mono-repo" || fail "repo: inatteso in mono-repo"
before_local="$(git rev-parse HEAD)"
out="$(nt SPEC-000 "Con repo" --repo mobile 2>&1)" && fail "--repo senza REPOS: doveva fallire" || ok "--repo senza REPOS: errore non zero"
case "$out" in *"mono-repo"*) ok "messaggio: il progetto è mono-repo" ;; *) fail "messaggio --repo senza REPOS: $out" ;; esac
[ "$(git rev-parse HEAD)" = "$before_local" ] && [ "$(tasks_of)" = 1 ] && ok "nessun commit né file dopo --repo senza REPOS" || fail "residui dopo --repo senza REPOS"

echo "=== 5. new-task --walden-task in un hub ==="
mkhub wal "mobile=../app-mobile web=../app-web"
mkdir -p .walden/specs/checkout
cat > .walden/specs/checkout/tasks.md <<'MD'
---
walden_schema_version: v1alpha1
status: approved
---

# Implementation Plan

- [ ] 1. Checkout
  - [ ] 1.1 Carrello
    - Requirements: `R1.AC1`
    - Verification:
      - command: "bash tests/cart.sh"
        expect_output: "OK"
        covers: ["R1.AC1"]
  - [ ] 1.2 Ordine
    - Requirements: `R1.AC2`
    - Verification:
      - command: "bash tests/order.sh"
        expect_output: "OK"
        covers: ["R1.AC2"]
MD
git add -A; git commit -qm walden-fixture
bash tools/task.sh new-spec "Walden hub" --walden-feature checkout >/dev/null
before_local="$(git rev-parse HEAD)"
refuses "walden-task con due repo e senza --repo" nt SPEC-000 "Carrello" --walden-task 1.1
[ "$(tasks_of)" = 0 ] && [ "$(git rev-parse HEAD)" = "$before_local" ] && ok "nessun task né commit dopo l'errore Walden" || fail "residui dopo l'errore Walden"
check "walden-task con --repo web" nt SPEC-000 "Carrello" --walden-task 1.1 --repo web
fw="$(ls tasks/SPEC-000/T-000-01-*.md)"
[ "$(field "$fw" repo)" = web ] && [ "$(field "$fw" walden_task)" = 1.1 ] && ok "task Walden con repo: web" || fail "task Walden senza repo: $(field "$fw" repo)"
sed -i.bak 's/^repo: web$/repo: mobile/' "$fw"; rm -f "$fw.bak"; git add -A; git commit -qm "repo mobile"
check "walden-task già sincronizzato: --repo diverso non sovrascrive" nt SPEC-000 "Carrello" --walden-task 1.1 --repo web
[ "$(field "$fw" repo)" = mobile ] && ok "repo: già presente non sovrascritto" || fail "repo: sovrascritto: $(field "$fw" repo)"
check "check passa nel hub Walden" bash tools/task.sh check

echo "=== 6. aiuto e copia dello scaffold ==="
cd "$ROOT"
bash tools/task.sh new-task --help 2>&1 | grep -Fq -- '[--repo <nome|hub>]' && ok "new-task --help cita --repo" || fail "new-task --help senza --repo"
bash tools/task.sh help 2>&1 | grep -Fq -- '[--repo <nome|hub>]' && ok "task.sh help cita --repo" || fail "help senza --repo"
cmp -s tools/task.sh scaffold/common/tools/task.sh && ok "tools/task.sh e scaffold/common/tools/task.sh identici" || fail "copia scaffold divergente"

echo
echo "Risultato: $PASS ok, $FAIL falliti"
[ "$FAIL" = 0 ]
