#!/usr/bin/env bash
# Collaudo end-to-end con un remoto locale e due "colleghi". Uso: bash tests/test.sh
set -uo pipefail
# I cloni di prova usano le proprie identità Git salvo dove il caso imposta un owner.
unset TASKFLOW_ME
HERE="$(cd "$(dirname "$0")/.." && pwd)"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
PASS=0; FAILN=0
# timeout non esiste su macOS: usa gtimeout se c'è, altrimenti esegue senza limite
if command -v timeout >/dev/null; then TO="timeout 30"; elif command -v gtimeout >/dev/null; then TO="gtimeout 30"; else TO=""; fi
t() { local name="$1"; shift; if $TO "$@" >"$T/out" 2>&1; then PASS=$((PASS+1)); echo "  ok   $name"; else FAILN=$((FAILN+1)); echo "  FAIL $name"; sed 's/^/       /' "$T/out" | tail -8; fi; }
nt() { local name="$1"; shift; if $TO "$@" >"$T/out" 2>&1; then FAILN=$((FAILN+1)); echo "  FAIL $name (doveva fallire)"; else PASS=$((PASS+1)); echo "  ok   $name"; fi; }
g() { git -C "$1" "${@:2}"; }

git init -q --bare "$T/remote.git"
git clone -q "$T/remote.git" "$T/alice" 2>/dev/null; git clone -q "$T/remote.git" "$T/bob" 2>/dev/null
for p in alice bob; do g "$T/$p" config user.name "$p"; g "$T/$p" config user.email "$p@x.it"; g "$T/$p" config init.defaultBranch develop; done
A="$T/alice"; L="$T/bob"
g $A switch -q -c develop; echo "# demo" > $A/README.md; g $A add -A; g $A commit -qm init; g $A push -q -u origin develop 2>/dev/null

echo "Installazione"
t "install generic"        bash "$HERE/install.sh" "$A"
t "install idempotente"    bash "$HERE/install.sh" "$A"
t "task.sh eseguibile"     test -x "$A/tools/task.sh"
t "hook attivi"            test "$(g $A config core.hooksPath)" = tools/hooks
g $A add -A; g $A commit -qm "chore: taskflow"; g $A push -q
g $L pull -q origin develop; g $L switch -q develop 2>/dev/null; g $L branch -q --set-upstream-to=origin/develop develop 2>/dev/null
( cd $L && bash tools/task.sh install-hooks >/dev/null )

echo "Spec e task"
cd $A
t "new-spec"               bash tools/task.sh new-spec "Prima spec"
t "new-task 1"             bash tools/task.sh new-task SPEC-000 "Primo"
t "new-task 2 (dipende)"   bash tools/task.sh new-task SPEC-000 "Secondo" --depends T-000-01
t "new-task 3"             bash tools/task.sh new-task SPEC-000 "Terzo"
nt "new-task con dipendenza inesistente" bash tools/task.sh new-task SPEC-000 "X" --depends T-000-99
rm -f tasks/SPEC-000/T-000-04-*.md
t "check"                  bash tools/task.sh check
nt "freeze con file nuovi non committati si ferma" bash tools/task.sh freeze SPEC-000
g $A add -A; g $A commit -qm "spec draft"; g $A push -q
t "freeze"                 bash tools/task.sh freeze SPEC-000
nt "spec congelata non modificabile (hook)" bash -c "cd $A && echo x >> specs/SPEC-000-*.md && git add -A && git commit -qm hack"
g $A reset -q --hard origin/develop

echo "Prenotazione"
cd $A; t "claim T-000-01 (Alice)" bash tools/task.sh claim T-000-01
g $L pull -q origin develop 2>/dev/null
cd $L; nt "claim T-000-01 (Bob) bloccato" bash tools/task.sh claim T-000-01
cd $L; nt "claim T-000-02 bloccato da dipendenza" bash tools/task.sh claim T-000-02
cd $L; t "claim T-000-03 (Bob)" bash tools/task.sh claim T-000-03
HEAD_PRIMA="$(git -C $T/remote.git rev-parse develop)"
cd $L; nt "finish sul task di un altro bloccato" bash tools/task.sh finish T-000-01
t "develop remoto intatto" test "$(git -C $T/remote.git rev-parse develop)" = "$HEAD_PRIMA"
cd $L; nt "pause sul task di un altro bloccato" bash tools/task.sh pause T-000-01 "prova"

echo "Chiusura"
cd $A; echo "lavoro" > feature.txt
t "ramo task corrente"     test "$(g $A rev-parse --abbrev-ref HEAD)" = task/T-000-01-primo
t "finish"                 bash tools/task.sh finish
t "sono su develop"        test "$(g $A rev-parse --abbrev-ref HEAD)" = develop
t "feature su develop remoto" bash -c "git -C $T/remote.git show develop:feature.txt"
t "T-000-01 done"          bash -c "bash $A/tools/task.sh list | grep -q 'T-000-01 *done'"
t "ramo remoto cancellato" bash -c "! git -C $T/remote.git rev-parse -q --verify refs/heads/task/T-000-01-primo"

echo "Sospensione e ripresa"
cd $L; echo "wip" > wip.txt
t "pause"                  bash tools/task.sh pause "mi fermo"
t "T-000-03 suspended"     bash -c "bash $L/tools/task.sh list | grep -q 'T-000-03 *suspended'"
t "ramo WIP pushato"       bash -c "git -C $T/remote.git show task/T-000-03-terzo:wip.txt"
g $A pull -q origin develop 2>/dev/null
cd $A; t "Alice riprende T-000-03" bash tools/task.sh claim T-000-03
t "ritrova il lavoro di Bob" test -f $A/wip.txt
t "pause senza motivo fallisce" bash -c "! bash $A/tools/task.sh pause"
t "finish"                 bash tools/task.sh finish
cd $A; t "claim T-000-02 ora libero" bash tools/task.sh claim T-000-02
t "finish ultimo task"     bash tools/task.sh finish
t "spec passa a done"      bash -c "bash $A/tools/task.sh list | grep -q 'SPEC-000 *done'"

echo "Corsa: due colleghi prenotano insieme lo stesso task"
cd $A; g $A pull -q origin develop 2>/dev/null
bash tools/task.sh new-spec "Corsa" >/dev/null; bash tools/task.sh new-task SPEC-001 "Contesa" >/dev/null
g $A add -A; g $A commit -qm "spec corsa"; g $A push -q; bash tools/task.sh freeze SPEC-001 >/dev/null
g $L pull -q origin develop 2>/dev/null
( cd $A && bash tools/task.sh claim T-001-01 --no-branch >"$T/ra" 2>&1; echo $? >"$T/ra.rc" ) &
( cd $L && bash tools/task.sh claim T-001-01 --no-branch >"$T/rl" 2>&1; echo $? >"$T/rl.rc" ) &
wait
t "un solo vincitore" bash -c "[ \$(( \$(cat $T/ra.rc) + \$(cat $T/rl.rc) )) -eq 1 ]"
t "il perdente vede chi l'ha preso" bash -c "grep -q 'già prenotato' $T/ra $T/rl"
g $A pull -q origin develop 2>/dev/null
t "owner unico su develop" bash -c "bash $A/tools/task.sh list | grep -c 'T-001-01 *in-progress' | grep -qx 1"

echo "Modalità locale: due agenti nella stessa cartella, niente push"
W="$T/local"; git clone -q "$T/remote.git" "$W" 2>/dev/null; g $W config user.name andrea; g $W config user.email a@x.it
g $W switch -q develop 2>/dev/null || g $W switch -q -c develop origin/develop
( cd $W && bash tools/task.sh install-hooks >/dev/null )
sed -i.bak -e 's/^PUSH=.*/PUSH=0/' -e 's/^BRANCHES=.*/BRANCHES=0/' $W/.taskflow; rm -f $W/.taskflow.bak
grep -q '^PUSH=0' $W/.taskflow || printf 'PUSH=0\nBRANCHES=0\n' >> $W/.taskflow
g $W add .taskflow; g $W commit -qm "modalità locale"
REMOTE_PRIMA="$(git -C $T/remote.git rev-parse develop)"
cd $W
bash tools/task.sh new-spec "Locale" >/dev/null; bash tools/task.sh new-task SPEC-002 "Uno" >/dev/null; bash tools/task.sh new-task SPEC-002 "Due" >/dev/null
g $W add specs tasks; g $W commit -qm "spec locale"
t "freeze locale"          bash tools/task.sh freeze SPEC-002
( cd $W && TASKFLOW_ME=agente-a bash tools/task.sh claim T-002-01 >"$T/la" 2>&1; echo $? >"$T/la.rc" ) &
( cd $W && TASKFLOW_ME=agente-b bash tools/task.sh claim T-002-01 >"$T/lb" 2>&1; echo $? >"$T/lb.rc" ) &
wait
t "locale: un solo vincitore" bash -c "[ \$(( \$(cat $T/la.rc) + \$(cat $T/lb.rc) )) -eq 1 ]"
t "locale: il perdente vede chi l'ha preso" bash -c "grep -q 'già prenotato' $T/la $T/lb"
t "locale: nessun lock appeso" test ! -d $W/.git/taskflow.lock
t "locale: niente ramo, resto su develop" test "$(g $W rev-parse --abbrev-ref HEAD)" = develop
if [ "$(cat $T/la.rc)" = 0 ]; then VINCE=agente-a; PERDE=agente-b; else VINCE=agente-b; PERDE=agente-a; fi
echo "mio" > $W/mio.txt; echo "dell'altro agente" > $W/altrui.txt
nt "locale: finish sul task di un altro bloccato" env TASKFLOW_ME=$PERDE bash tools/task.sh finish T-002-01 -- mio.txt
t "locale: finish -- file" env TASKFLOW_ME=$VINCE bash tools/task.sh finish T-002-01 -- mio.txt
t "locale: committato solo il mio file" bash -c "git -C $W show develop:mio.txt >/dev/null && ! git -C $W show develop:altrui.txt 2>/dev/null"
t "locale: file altrui intatto e non tracciato" bash -c "test -f $W/altrui.txt && git -C $W status --short | grep -q '?? altrui.txt'"
t "locale: T-002-01 done" bash -c "bash $W/tools/task.sh list | grep -q 'T-002-01 *done'"
echo "- [x] spunta in corso" >> $W/tasks/SPEC-002/T-002-01-*.md
t "locale: claim T-002-02 con un task file altrui modificato" env TASKFLOW_ME=agente-b bash tools/task.sh claim T-002-02
t "locale: il task file altrui resta modificato e non committato" bash -c "git -C $W status --short | grep -q 'T-002-01'"
g $W checkout -q -- tasks/SPEC-002/
echo "wip" > $W/wip2.txt
t "locale: pause -- file (senza id: unico task in corso)" env TASKFLOW_ME=agente-b bash tools/task.sh pause "mi fermo" -- wip2.txt
t "locale: T-002-02 suspended" bash -c "bash $W/tools/task.sh list | grep -q 'T-002-02 *suspended'"
t "locale: develop remoto mai toccato" test "$(git -C $T/remote.git rev-parse develop)" = "$REMOTE_PRIMA"

echo "Stack godot e update"
G="$T/godot"; git init -q "$G"; g $G config user.name g; g $G config user.email g@x.it
t "install godot"          bash "$HERE/install.sh" --stack godot --base main --ci none "$G"
t ".gdignore in specs"     test -f $G/specs/.gdignore
t ".gitignore .godot/"     grep -qx '.godot/' $G/.gitignore
t ".taskflow base=main"    grep -q 'BASE_BRANCH=main' $G/.taskflow
t "update"                 bash "$HERE/install.sh" --update "$G"
L2="$T/loc2"; git init -q "$L2"; g $L2 config user.name l; g $L2 config user.email l@x.it
t "install --local"        bash "$HERE/install.sh" --local --ci none "$L2"
t ".taskflow PUSH=0 BRANCHES=0" bash -c "grep -qx PUSH=0 $L2/.taskflow && grep -qx BRANCHES=0 $L2/.taskflow"
nt "update agentico non sovrascrive modalità locale" bash "$HERE/install.sh" --update --agentic "$L2"
sed -i.bak 's/^MAX_WORKERS=.*/MAX_WORKERS=3/' "$L2/.taskflow" && rm -f "$L2/.taskflow.bak"
t "update esplicito abilita worktree locali" bash "$HERE/install.sh" --update --local --agentic "$L2"
t "update mantiene PUSH=0 e il cap configurato" bash -c '
  . "$1/.taskflow" && [ "$PUSH:$BRANCHES:$AGENTIC:$MAX_WORKERS" = 0:1:1:3 ]
' _ "$L2"

echo "Modalità agentica: due cloni, worktree e revisione del commit"
R="$T/agentic.git"; AA="$T/agentic-alice"; AB="$T/agentic-bob"
AW="$T/worker alice"; AW2="$T/worker alice 2"; BW="$T/worker bob"
git init -q --bare "$R"
git -C "$R" symbolic-ref HEAD refs/heads/develop
git clone -q "$R" "$AA" 2>/dev/null
g "$AA" config user.name alice; g "$AA" config user.email alice@x.it
t "install agentico" bash "$HERE/install.sh" --agentic --ci none "$AA"
cd "$AA"
t "guida installata" test -f AGENTIC.md
t "istruzioni condivise installate" test -f AGENTS.md
t "AGENTIC=1" grep -qx AGENTIC=1 .taskflow
g "$AA" add -A; g "$AA" commit -qm setup; g "$AA" push -q -u origin develop
bash tools/task.sh new-spec "Pilota" >/dev/null
bash tools/task.sh new-task SPEC-000 "Feature" >/dev/null
bash tools/task.sh new-task SPEC-000 "Indipendente" >/dev/null
bash tools/task.sh new-task SPEC-000 "Contendente A" >/dev/null
bash tools/task.sh new-task SPEC-000 "Contendente B" >/dev/null
g "$AA" add specs tasks; g "$AA" commit -qm spec; g "$AA" push -q
t "freeze agentico" bash tools/task.sh freeze SPEC-000
git clone -q "$R" "$AB"
g "$AB" config user.name bob; g "$AB" config user.email bob@x.it
nt "worktree senza claim" bash tools/task.sh worktree T-000-01 "$AW"
t "Alice prenota task 1" bash tools/task.sh claim T-000-01
t "Alice crea worktree mantenendo il ramo base" bash tools/task.sh worktree T-000-01 "$AW"
t "checkout principale su develop" test "$(g "$AA" branch --show-current)" = develop
nt "sospensione richiede un ramo pubblicato" bash tools/task.sh pause T-000-01 "mi fermo"
t "secondo task indipendente prenotabile" bash tools/task.sh claim T-000-02
t "seconda worktree indipendente" bash tools/task.sh worktree T-000-02 "$AW2"
cd "$AW"
echo feature > feature.txt
nt "submit rifiuta modifiche locali" bash tools/task.sh submit T-000-01
git add feature.txt; git commit -qm feature
t "worker pubblica" bash tools/task.sh submit T-000-01
FIRST="$(git rev-parse HEAD)"
cd "$AA"
nt "finish richiede revisione" bash tools/task.sh finish T-000-01
nt "release non aggira la revisione" bash tools/task.sh release T-000-01 --done
nt "l'owner non può autoapprovare" bash tools/task.sh review T-000-01 "$FIRST" approve "autoapprovazione"
cd "$AB"
nt "Bob non può prenotare il task di Alice" bash tools/task.sh claim T-000-01
t "Bob richiede una correzione" bash tools/task.sh review T-000-01 "$FIRST" changes "Aggiungere una riga"
cd "$AA"
nt "un rilievo non autorizza il merge" bash tools/task.sh finish T-000-01
cd "$AB"
t "Bob approva il commit pubblicato" bash tools/task.sh review T-000-01 "$FIRST" approve "Verifica eseguita"
cd "$AW"
echo correzione >> feature.txt
git add feature.txt; git commit -qm correzione
t "nuovo commit pubblicato" bash tools/task.sh submit T-000-01
SECOND="$(git rev-parse HEAD)"
cd "$AA"
nt "il nuovo SHA richiede una nuova revisione" bash tools/task.sh finish T-000-01
t "Alice sospende dal checkout base" bash tools/task.sh pause T-000-01 "Da rivedere sul computer di Bob"
cd "$AB"
t "Bob riprende la prenotazione" bash tools/task.sh claim T-000-01
t "Bob apre il ramo pubblicato nella sua worktree" bash tools/task.sh worktree T-000-01 "$BW"
t "hand-off allo SHA esatto" test "$(g "$BW" rev-parse HEAD)" = "$SECOND"
nt "la nuova ownership richiede un verdetto" bash tools/task.sh finish T-000-01
cd "$AA"
nt "il revisore rifiuta uno SHA superato" bash tools/task.sh review T-000-01 "$FIRST" approve "Verifica vecchia"
t "Alice approva come revisore indipendente" bash tools/task.sh review T-000-01 "$SECOND" approve "Due righe verificate"
nt "Alice non è più owner" bash tools/task.sh finish T-000-01
cd "$AB"
t "Bob integra lo SHA approvato" bash tools/task.sh finish T-000-01
t "SHA approvato nella storia di develop" git -C "$R" merge-base --is-ancestor "$SECOND" develop
t "codice sul remoto" git -C "$R" show develop:feature.txt
t "task remoto done con evidenze" bash -c 'git -C "$1" show develop:tasks/SPEC-000/T-000-01-feature.md | grep -q "^status: done$" && git -C "$1" show develop:tasks/SPEC-000/T-000-01-feature.md | grep -Fq "Due righe verificate"' _ "$R"
t "update mantiene modalità agentica" bash "$HERE/install.sh" --update "$AB"
t "AGENTIC=1 dopo update" grep -qx AGENTIC=1 .taskflow

echo "Corsa agentica remota per l'ultimo slot"
( cd "$AA" && bash tools/task.sh claim T-000-03 >"$T/cap-remote-a" 2>&1; echo $? >"$T/cap-remote-a.rc" ) &
( cd "$AB" && bash tools/task.sh claim T-000-04 >"$T/cap-remote-b" 2>&1; echo $? >"$T/cap-remote-b.rc" ) &
wait
t "un solo vincitore fra due cloni" bash -c '
  a=$(cat "$1/cap-remote-a.rc"); b=$(cat "$1/cap-remote-b.rc")
  [ "$a:$b" = 0:1 ] || [ "$a:$b" = 1:0 ] || { cat "$1"/cap-remote-{a,b}; exit 1; }
' _ "$T"
t "il perdente remoto vede il cap aggiornato" grep -Fq 'Nessuno slot worker libero (2/2)' "$T"/cap-remote-{a,b}
t "due soli slot occupati su develop remoto" bash -c '
  [ "$(git -C "$1" grep -l "^status: in-progress$" develop -- tasks | wc -l)" -eq 2 ]
' _ "$R"

echo "Worktree agentiche locali, cap e handoff"
LC="$T/local-agentic"; LW="$T/worktree locale Alice"; LW2="$T/worktree locale Bob"
git init -q "$LC"
g "$LC" switch -q -c develop
g "$LC" config user.name operatore; g "$LC" config user.email operatore@x.it
t "install --local --agentic" bash "$HERE/install.sh" --local --agentic --ci none "$LC"
cd "$LC"
t "modalità locale agentica con cap 2" bash -c '
  . ./.taskflow && [ "$PUSH:$BRANCHES:$AGENTIC:$MAX_WORKERS" = 0:1:1:2 ]
'
# Il default vale anche quando si aggiorna un'installazione priva della nuova opzione.
sed -i.bak '/^MAX_WORKERS=/d' .taskflow && rm -f .taskflow.bak
g "$LC" add -A; g "$LC" commit -qm setup

LOCAL_GIT_BIN="$T/no-network"; mkdir "$LOCAL_GIT_BIN"
export TASKFLOW_TEST_GIT="$(command -v git)" TASKFLOW_TEST_NETWORK="$T/network-attempt"
cat > "$LOCAL_GIT_BIN/git" <<'EOF'
#!/usr/bin/env bash
case "$1" in
  fetch|pull|push|ls-remote) printf '%s\n' "$1" >> "$TASKFLOW_TEST_NETWORK"; exit 1 ;;
esac
exec "$TASKFLOW_TEST_GIT" "$@"
EOF
chmod +x "$LOCAL_GIT_BIN/git"
PATH_BEFORE_LOCAL_TESTS="$PATH"
export PATH="$LOCAL_GIT_BIN:$PATH"

bash tools/task.sh new-spec "Locale agentica" >/dev/null
bash tools/task.sh new-task SPEC-000 "Sviluppo" >/dev/null
bash tools/task.sh new-task SPEC-000 "Corsa due" >/dev/null
bash tools/task.sh new-task SPEC-000 "Corsa tre" >/dev/null
bash tools/task.sh new-task SPEC-000 "In attesa" >/dev/null
git add specs tasks; git commit -qm spec
t "freeze senza remoto" bash tools/task.sh freeze SPEC-000
REJECT_HOOKS="$T/reject-hooks"; mkdir "$REJECT_HOOKS"
printf '#!/usr/bin/env bash\nexit 1\n' > "$REJECT_HOOKS/pre-commit"
chmod +x "$REJECT_HOOKS/pre-commit"
git config core.hooksPath "$REJECT_HOOKS"
BEFORE_FAILED_CLAIM="$(git rev-parse HEAD)"
nt "un commit rifiutato annulla il claim locale" env TASKFLOW_ME=alice/worker@mac bash tools/task.sh claim T-000-01
t "un claim fallito lascia checkout e ref pronti per un nuovo tentativo" bash -c '
  [ "$(git rev-parse HEAD)" = "$1" ] && [ -z "$(git status --porcelain)" ]
' _ "$BEFORE_FAILED_CLAIM"
git config core.hooksPath tools/hooks
t "Alice occupa il primo slot" env TASKFLOW_ME=alice/worker@mac bash tools/task.sh claim T-000-01
t "Alice apre un ramo in una worktree locale" env TASKFLOW_ME=alice/worker@mac bash tools/task.sh worktree T-000-01 "$LW"
t "checkout di controllo e worker su rami distinti" bash -c '
  [ "$(git branch --show-current)" = develop ] &&
    [ "$(git -C "$1" branch --show-current)" = task/T-000-01-sviluppo ]
' _ "$LW"
nt "un altro owner non può aprire la worktree" env TASKFLOW_ME=bob/worker@mac bash tools/task.sh worktree T-000-01 "$LW2"

# La prima prenotazione resta nel pre-commit, con l'indice già preparato.
RACE_HOOKS="$T/race-hooks"; mkdir "$RACE_HOOKS"
export TASKFLOW_TEST_RACE="$T"
cat > "$RACE_HOOKS/pre-commit" <<'EOF'
#!/usr/bin/env bash
set -e
test -d "$(git rev-parse --git-common-dir)/taskflow.lock"
touch "$TASKFLOW_TEST_RACE/first-in-hook"
for i in $(seq 1 50); do
  if [ -e "$TASKFLOW_TEST_RACE/allow-commit" ]; then
    exec bash tools/task.sh check --staged
  fi
  sleep 0.1
done
exit 1
EOF
chmod +x "$RACE_HOOKS/pre-commit"
git config core.hooksPath "$RACE_HOOKS"
( TASKFLOW_ME=due bash tools/task.sh claim T-000-02 >"$T/cap-local-a" 2>&1; echo $? >"$T/cap-local-a.rc" ) &
for i in $(seq 1 50); do [ ! -e "$T/first-in-hook" ] || break; sleep 0.1; done
t "il mutex è ancora presente durante il commit" bash -c '
  [ -e "$1/first-in-hook" ] && [ -d .git/taskflow.lock ]
' _ "$T"
( TASKFLOW_ME=tre bash tools/task.sh claim T-000-03 >"$T/cap-local-b" 2>&1; echo $? >"$T/cap-local-b.rc" ) &
t "il secondo claim resta in attesa con l'indice in uso" bash -c 'sleep 0.4; test ! -f "$1/cap-local-b.rc"' _ "$T"
touch "$T/allow-commit"
wait
git config core.hooksPath tools/hooks
t "ultimo slot locale assegnato a un solo worker" bash -c '
  [ "$(cat "$1/cap-local-a.rc"):$(cat "$1/cap-local-b.rc")" = 0:1 ] || { cat "$1"/cap-local-{a,b}; exit 1; }
' _ "$T"
t "il perdente locale vede il cap, non un indice sporco" grep -Fq 'Nessuno slot worker libero (2/2)' "$T/cap-local-b"
t "il mutex è rilasciato al termine del claim" test ! -d .git/taskflow.lock

cd "$LW"
echo feature > feature.txt
nt "submit locale rifiuta una worktree sporca" env TASKFLOW_ME=alice/worker@mac bash tools/task.sh submit T-000-01
git add feature.txt; git commit -qm feature
LOCAL_SHA="$(git rev-parse HEAD)"
t "submit locale rende disponibile lo SHA nel Git comune" env TASKFLOW_ME=alice/worker@mac bash tools/task.sh submit T-000-01
cd "$LC"
t "il checkout base legge lo SHA salvato dal worker" test "$(git rev-parse task/T-000-01-sviluppo)" = "$LOCAL_SHA"
t "Alice sospende e libera lo slot" env TASKFLOW_ME=alice/worker@mac bash tools/task.sh pause T-000-01 "Handoff a Bob"
t "un altro task occupa lo slot liberato" env TASKFLOW_ME=tre bash tools/task.sh claim T-000-03
t "la ripresa in un nuovo processo deve riacquisire lo slot" bash -c '
  output="$(TASKFLOW_ME=bob/worker@mac bash tools/task.sh claim T-000-01 2>&1)" && exit 1
  printf "%s\n" "$output" | grep -Fq "Nessuno slot worker libero (2/2)"
'
t "il claim rifiutato lascia la sospensione registrata" bash -c '
  git show develop:tasks/SPEC-000/T-000-01-sviluppo.md | grep -Fxq "status: suspended"
'

printf '\nMAX_WORKERS=3\n' >> .taskflow
t "un cap non committato non cambia la capacità di develop" bash -c '
  output="$(TASKFLOW_ME=bob/worker@mac bash tools/task.sh claim T-000-01 2>&1)" && exit 1
  printf "%s\n" "$output" | grep -Fq "Committa .taskflow sul ramo develop"
'
git add .taskflow; git commit -qm "cap a tre"
t "con cap a tre Bob acquisisce il terzo slot" env TASKFLOW_ME=bob/worker@mac bash tools/task.sh claim T-000-01
t "il ramo di integrazione registra il nuovo owner" bash -c '
  git show develop:tasks/SPEC-000/T-000-01-sviluppo.md | grep -Fxq "owner: bob/worker@mac"
'
nt "il ramo attivo non si apre in una seconda worktree" env TASKFLOW_ME=bob/worker@mac bash tools/task.sh worktree T-000-01 "$LW2"
cd "$LW"
t "il vecchio checkout rifiuta Alice dopo il cambio di owner" bash -c '
  output="$(TASKFLOW_ME=alice/worker@mac bash tools/task.sh submit T-000-01 2>&1)" && exit 1
  printf "%s\n" "$output" | grep -Fq "è di bob/worker@mac"
'
cd "$LC"
git worktree remove "$LW"
t "Bob riapre il ramo esistente" env TASKFLOW_ME=bob/worker@mac bash tools/task.sh worktree T-000-01 "$LW2"
t "Bob ritrova lo SHA esatto del lavoro di Alice" test "$(g "$LW2" rev-parse HEAD)" = "$LOCAL_SHA"
cd "$LW2"
t "Bob consegna anche se la worktree conserva i metadati precedenti" env TASKFLOW_ME=bob/worker@mac bash tools/task.sh submit T-000-01
cd "$LC"
t "revisore locale registra lo SHA del ramo condiviso" env TASKFLOW_ME=reviewer bash tools/task.sh review T-000-01 "$LOCAL_SHA" approve "Verificato"
t "il flusso locale integra lo SHA approvato" env TASKFLOW_ME=bob/worker@mac bash tools/task.sh finish T-000-01
t "lo SHA approvato è nella storia di develop locale" git merge-base --is-ancestor "$LOCAL_SHA" develop

for cap in 0 4 02 ''; do
  sed -i.bak "s/^MAX_WORKERS=.*/MAX_WORKERS=$cap/" .taskflow && rm -f .taskflow.bak
  t "rifiuta MAX_WORKERS='$cap'" bash -c '
    output="$(bash tools/task.sh check 2>&1)" && exit 1
    printf "%s\n" "$output" | grep -Fq "MAX_WORKERS deve essere 1, 2 o 3"
  '
done
sed -i.bak 's/^MAX_WORKERS=.*/MAX_WORKERS=1/' .taskflow && rm -f .taskflow.bak
t "accetta MAX_WORKERS=1" bash tools/task.sh check
git add .taskflow; git commit -qm "cap a uno"
t "il cap a uno blocca nuovi claim se gli slot attivi lo superano" bash -c '
  output="$(TASKFLOW_ME=quattro bash tools/task.sh claim T-000-04 2>&1)" && exit 1
  printf "%s\n" "$output" | grep -Fq "Nessuno slot worker libero (2/1)"
'
t "il flusso agentico locale non tenta operazioni di rete" test ! -e "$TASKFLOW_TEST_NETWORK"
export PATH="$PATH_BEFORE_LOCAL_TESTS"
unset TASKFLOW_TEST_GIT TASKFLOW_TEST_NETWORK TASKFLOW_TEST_RACE
cd "$AB"

echo "Launcher Herdr (CLI simulata)"
H="$T/mock-bin"; mkdir "$H"
cat > "$H/herdr" <<'EOF'
#!/usr/bin/env bash
printf '[%s]' "$@" >> "$HERDR_TEST_LOG"
printf '\n' >> "$HERDR_TEST_LOG"
case "$1 $2" in
  'workspace create') printf '%s\n' '{"result":{"root_pane":{"pane_id":"w1:p1"}}}' ;;
  'agent start'|'agent prompt') ;;
  *) exit 1 ;;
esac
EOF
chmod +x "$H/herdr"
nt "launcher richiede un terminale Herdr" env HERDR_ENV=0 bash tools/task-herdr.sh "$BW" reviewer codex
t "launcher apre una sessione nuova con identità e prompt espliciti" env "PATH=$H:$PATH" HERDR_ENV=1 "HERDR_TEST_LOG=$T/herdr.log" TASKFLOW_ME=reviewer bash tools/task-herdr.sh "$BW" reviewer codex "Verifica commit $SECOND"
t "Herdr apre il checkout con l'identità scelta" grep -Fq "[--cwd][$(cd "$BW" && pwd -P)][--label][reviewer][--no-focus][--env][TASKFLOW_ME=reviewer]" "$T/herdr.log"
t "Herdr avvia Codex nel pane restituito" grep -Fxq "[agent][start][reviewer][--kind][codex][--pane][w1:p1]" "$T/herdr.log"
t "Herdr consegna il prompt all'agente" grep -Fxq "[agent][prompt][reviewer][Verifica commit $SECOND]" "$T/herdr.log"

echo "Disponibilità, metadati di revisione e ID dei criteri"
V="$T/review-metadata"
git init -q "$V"; g "$V" config user.name validator; g "$V" config user.email validator@x.it
t "installazione per validare i metadati" bash "$HERE/install.sh" --agentic --ci none "$V"
cd "$V"
bash tools/task.sh new-spec "Metadati" >/dev/null
bash tools/task.sh new-task SPEC-000 "Da revisionare" >/dev/null
bash tools/task.sh new-task SPEC-000 "Dipendente" --depends T-000-01 >/dev/null
V_SPEC=specs/SPEC-000-metadati.md
V_TASK=tasks/SPEC-000/T-000-01-da-revisionare.md
V_DEP=tasks/SPEC-000/T-000-02-dipendente.md

fixture_field() {
  sed -i.bak "s|^$2:.*|$2: $3|" "$1" && rm -f "$1.bak"
}
expect_check_error() {
  t "$1" bash -c '
    if output="$(bash tools/task.sh check 2>&1)"; then
      printf "%s\n" "$output"
      exit 1
    fi
    printf "%s\n" "$output" | grep -Fq "$1" || { printf "%s\n" "$output"; exit 1; }
  ' _ "$2"
}

empty_queue='queue="$(bash tools/task.sh available)" && [ -z "$queue" ]'
t "available su una spec in bozza restituisce una lista vuota e codice 0" bash -c "$empty_queue"
fixture_field "$V_SPEC" status frozen
fixture_field "$V_SPEC" frozen_at 2026-12-06T01:00Z
t "available ha codice 0 anche se l'ultimo task ha una dipendenza aperta" bash -c '
  queue="$(bash tools/task.sh available)" &&
    printf "%s\n" "$queue" | grep -E "^T-000-01 +todo" &&
    ! printf "%s\n" "$queue" | grep -q "^T-000-02 "
'
fixture_field "$V_DEP" depends_on T-000-99
nt "available segnala una dipendenza inesistente" bash tools/task.sh available
fixture_field "$V_DEP" depends_on T-000-01
t "il template generico genera criteri distinti" grep -Fq -- '- [ ] AC-2:' "$V_TASK"
t "il template Godot installato genera criteri distinti" grep -Fq -- '- [ ] AC-2:' "$G/tasks/_TEMPLATE.md"

DELIVERED="$(printf '%040d' 1)"
OTHER="$(printf '%040d' 2)"
fixture_field "$V_TASK" status in-review
fixture_field "$V_TASK" branch task/T-000-01-da-revisionare
fixture_field "$V_TASK" claimed_at 2026-12-06T01:00Z
fixture_field "$V_TASK" delivered_commit "$DELIVERED"
fixture_field "$V_TASK" review_round 0
expect_check_error "check rifiuta una revisione senza owner" "T-000-01 in-review senza owner/claimed_at"
fixture_field "$V_TASK" owner alice
t "check accetta in-review prima del primo verdetto" bash tools/task.sh check
t "available ha codice 0 se tutti i task sono in revisione o bloccati" bash -c "$empty_queue"
fixture_field "$V_TASK" delivered_commit ""
expect_check_error "check rifiuta una revisione senza consegna" "T-000-01 in-review senza branch/delivered_commit"
fixture_field "$V_TASK" delivered_commit "$DELIVERED"
fixture_field "$V_TASK" approved_commit "$OTHER"
fixture_field "$V_TASK" review_round 1
expect_check_error "check rifiuta un'approvazione per un altro SHA" "approved_commit non coincide con delivered_commit"
fixture_field "$V_TASK" approved_commit "$DELIVERED"
t "check accetta in-review con approvazione sullo stesso SHA" bash tools/task.sh check
t "list mostra consegna, approvazione e contatore" bash -c '
  list="$(bash tools/task.sh list in-review)" &&
    printf "%s\n" "$list" | grep -Eq "^T-000-01 +in-review +alice " &&
    printf "%s\n" "$list" | grep -Fq "[consegna=$1] [approvazione=$1] [giro=1]"
' _ "$DELIVERED"
fixture_field "$V_TASK" status changes-requested
expect_check_error "check rifiuta changes-requested con un'approvazione" "changes-requested con approved_commit"
fixture_field "$V_TASK" approved_commit ""
fixture_field "$V_TASK" review_round invalid
expect_check_error "check rifiuta un contatore non numerico" "review_round deve essere un intero non negativo"
fixture_field "$V_TASK" review_round 1
t "check accetta changes-requested dopo un verdetto negativo" bash tools/task.sh check
t "list riconosce changes-requested" bash -c 'bash tools/task.sh list changes-requested | grep -Eq "^T-000-01 +changes-requested "'

sed -i.bak 's/AC-2:/AC-1:/' "$V_DEP"; rm -f "$V_DEP.bak"
expect_check_error "check rifiuta ID duplicati in un nuovo task" "T-000-02: criterio duplicato AC-1"
sed -i.bak 's/AC-1: //' "$V_DEP"; rm -f "$V_DEP.bak"
expect_check_error "check richiede ID nei nuovi task agentici" "T-000-02: criterio senza ID AC-N"
sed -i.bak '/^criteria_format:/d' "$V_DEP"; rm -f "$V_DEP.bak"
t "check continua a leggere task storici senza ID" bash tools/task.sh check

echo
echo "Risultato: $PASS ok, $FAILN falliti"; [ "$FAILN" = 0 ]
