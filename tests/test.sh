#!/usr/bin/env bash
# Collaudo end-to-end con un remoto locale e due "colleghi". Uso: bash tests/test.sh
set -uo pipefail
# I cloni di prova usano le proprie identità Git salvo dove il caso imposta un owner.
unset TASKFLOW_ME
# Il rilevamento automatico del modello (SPEC-044 RF-3, _detect_runtime_model) legge queste variabili e scriverebbe
# un modello al posto di n/d nei registri: la suite non deve dipendere dalla sessione del client che la lancia.
unset TASKFLOW_MODEL PI_MODEL CLAUDE_MODEL ANTHROPIC_MODEL CODEX_MODEL OPENAI_MODEL TASKFLOW_SESSION_FILE PI_SESSION_FILE
HERE="$(cd "$(dirname "$0")/.." && pwd)"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
PASS=0; FAILN=0
# timeout non esiste su macOS: usa gtimeout se c'è, altrimenti esegue senza limite
if command -v timeout >/dev/null; then TO="timeout 30"; elif command -v gtimeout >/dev/null; then TO="gtimeout 30"; else TO=""; fi
t() { local name="$1"; shift; if $TO "$@" >"$T/out" 2>&1; then PASS=$((PASS+1)); echo "  ok   $name"; else FAILN=$((FAILN+1)); echo "  FAIL $name"; sed 's/^/       /' "$T/out" | tail -8; fi; }
nt() { local name="$1"; shift; if $TO "$@" >"$T/out" 2>&1; then FAILN=$((FAILN+1)); echo "  FAIL $name (doveva fallire)"; else PASS=$((PASS+1)); echo "  ok   $name"; fi; }
g() { git -C "$1" "${@:2}"; }

# Progetto appena installato: primo commit del flusso e ramo base pubblicato, come chiede l'installer
# ("git add -A && git commit … && git push" prima di new-spec). Da SPEC-030 new-spec e new-task con PUSH=1
# prenotano l'ID con pull, commit e push: servono HEAD e un remoto.
publish_install() { # cartella ramo-base
  git init -q --bare "$1.git"; git -C "$1.git" symbolic-ref HEAD "refs/heads/$2"
  g "$1" symbolic-ref HEAD "refs/heads/$2"; g "$1" remote add origin "$1.git"
  g "$1" add -A; g "$1" commit -qm "chore: flusso spec/task" --no-verify; g "$1" push -q -u origin "$2" 2>/dev/null
}

write_review_report() {
  local file="$1"; shift
  python3 - "$@" > "$file" <<'PYREPORT'
import json
import sys

task, round_number, sha, reviewer, result, *options = sys.argv[1:]
criteria = [
    {"id": "AC-1", "outcome": result, "evidence": "Verifica eseguita sullo SHA consegnato"},
    {"id": "AC-2", "outcome": "passato", "evidence": "Suite eseguita"},
]
if "incomplete" in options:
    criteria.pop()
json.dump({"task": task, "round": int(round_number), "sha": sha, "reviewer": reviewer,
           "criteria": criteria, "verdict": "approve" if result == "passato" else "changes"}, sys.stdout)
PYREPORT
}

git init -q --bare "$T/remote.git"
git clone -q "$T/remote.git" "$T/alice" 2>/dev/null; git clone -q "$T/remote.git" "$T/bob" 2>/dev/null
for p in alice bob; do g "$T/$p" config user.name "$p"; g "$T/$p" config user.email "$p@x.it"; g "$T/$p" config init.defaultBranch develop; done
A="$T/alice"; L="$T/bob"
g $A switch -q -c develop; echo "# demo" > $A/README.md; g $A add -A; g $A commit -qm init; g $A push -q -u origin develop 2>/dev/null

echo "Installazione"
t "install generic"        bash "$HERE/install.sh" --spec-engine legacy "$A"
t "install idempotente"    bash "$HERE/install.sh" --spec-engine legacy "$A"
t "task.sh eseguibile"     test -x "$A/tools/task.sh"
t "avvia.sh installato e identico allo scaffold" bash -c '
  test -x "$1/tools/avvia.sh" && cmp "$1/tools/avvia.sh" "$2/tools/avvia.sh"
' _ "$A" "$HERE"
t "installer copia lo schema del referto" cmp "$HERE/scaffold/common/review-report.schema.json" "$A/review-report.schema.json"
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
DEP_SPEC=specs/SPEC-000-prima-spec.md
DEP_TASK=tasks/SPEC-000/T-000-02-secondo.md
cp "$DEP_SPEC" "$T/dep-spec"
cp "$DEP_TASK" "$T/dep-task"
cat >> "$DEP_SPEC" <<'DEP_TABLE'

## 5. Task

| ID | Obiettivo | Dipende da |
|---|---|---|
| T-000-02 | Secondo | 01, T-000-03 |
DEP_TABLE
t "check indica una dipendenza in tabella assente nel task" bash -c '
  output="$(bash tools/task.sh check 2>&1)" && exit 1
  grep -Fq "T-000-02: T-000-03 dichiarata nella tabella di SPEC-000 ma assente in depends_on" <<<"$output"
'
sed -i.bak 's/^depends_on:.*/depends_on: T-000-01,T-000-03/' "$DEP_TASK"
rm -f -- "$DEP_TASK.bak"
t "check accetta le dipendenze in tabella complete" bash tools/task.sh check
cp "$T/dep-spec" "$DEP_SPEC"
cp "$T/dep-task" "$DEP_TASK"
t "check"                  bash tools/task.sh check
# SPEC-030: new-spec e new-task hanno già committato e pushato; il file nuovo va creato a mano (require_base).
cp "$DEP_TASK" tasks/SPEC-000/bozza-a-mano.md
t "freeze con file nuovi non committati si ferma" bash -c '
  output="$(bash tools/task.sh freeze SPEC-000 2>&1)" && exit 1
  grep -Fq "File nuovi non committati" <<<"$output" && grep -Fxq "status: draft" specs/SPEC-000-prima-spec.md
'
rm -f tasks/SPEC-000/bozza-a-mano.md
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
bash tools/task.sh freeze SPEC-001 >/dev/null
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

echo "Retrospettiva alla chiusura della spec"
t "chiusura: l'ultimo task chiude la spec" env TASKFLOW_ME=agente-b bash tools/task.sh claim T-002-02
t "chiusura: finish dell'ultimo task, senza id" env TASKFLOW_ME=agente-b bash tools/task.sh finish
t "AC-1: la spec è chiusa e la bozza nasce senza comandi in più" bash -c "
  grep -Fxq 'status: done' $W/specs/SPEC-002-*.md &&
  head -1 $W/docs/retrospettive/SPEC-002.md | grep -Fq 'retrospettiva in bozza' &&
  grep -Fq '# Retrospettiva di SPEC-002' $W/docs/retrospettive/SPEC-002.md"
t "AC-1: la voce è nell'indice, una sola volta" bash -c "
  test \"\$(grep -cF '[SPEC-002](SPEC-002.md)' $W/docs/retrospettive/README.md)\" = 1"
t "AC-1: la bozza è un commit di metadati e il checkout è pulito" bash -c "
  git -C $W log -1 --format=%s | grep -Fq 'retro(SPEC-002)' && test -z \"\$(git -C $W status --porcelain -- docs specs tasks)\""
t "AC-2: rigenerare con retro non duplica la voce" bash -c "
  cd $W && bash tools/task.sh retro SPEC-002 >/dev/null &&
  test \"\$(grep -cF '[SPEC-002](SPEC-002.md)' docs/retrospettive/README.md)\" = 1"
RETRO_HAND="$(mktemp)"; printf '# Retrospettiva di SPEC-002\n\nRivista a mano.\n' > "$RETRO_HAND"
cp "$RETRO_HAND" $W/docs/retrospettive/SPEC-002.md; g $W add docs; g $W commit -qm "scheda rivista a mano"
nt "AC-2: retro non sovrascrive una scheda rivista a mano" bash -c "cd $W && bash tools/task.sh retro SPEC-002"
t "AC-2: la scheda rivista a mano è intatta" cmp -s "$RETRO_HAND" $W/docs/retrospettive/SPEC-002.md
t "AC-3: scheda rivista, nessuna decisione pendente" bash -c "
  cd $W && ! bash tools/task.sh board | grep -Fq 'retrospettiva da rivedere'"
printf '<!-- taskflow: retrospettiva in bozza -->\n# Retrospettiva di SPEC-002 (bozza)\n\n### Sonda · git\n\nRiferimento per la decisione: retro:SPEC-002:sonda-git.\nStato: aperta.\n' > $W/docs/retrospettive/SPEC-002.md
g $W add docs; g $W commit -qm "bozza con una proposta"
t "AC-3: board mostra la retrospettiva da rivedere" bash -c "
  cd $W && bash tools/task.sh board | grep -Fq 'decisione: retrospettiva da rivedere: SPEC-002'"
t "AC-3: board --json riporta la decisione retro" bash -c "
  cd $W && bash tools/task.sh board --json | python3 -c \"
import json, sys
d = json.load(sys.stdin)
assert {'kind': 'retro', 'spec': 'SPEC-002'} in d['decisions'], d['decisions']\""
printf '\n- Accolta retro:SPEC-002:sonda-git.\n' >> $W/docs/decisioni.md; g $W add docs; g $W commit -qm "decisione registrata"
t "AC-3: con la proposta decisa la voce sparisce" bash -c "
  cd $W && ! bash tools/task.sh board | grep -Fq 'retrospettiva da rivedere' &&
  bash tools/task.sh board --json | python3 -c \"
import json, sys
assert not [x for x in json.load(sys.stdin)['decisions'] if x['kind'] == 'retro']\""
rm -f "$RETRO_HAND"

echo "Avvio della postazione"
LAUNCH="$T/launch"
mkdir -p "$LAUNCH/bin"
for repo in "$LAUNCH/primo progetto" "$LAUNCH/secondo progetto"; do
  git init -q "$repo"
  git -C "$repo" symbolic-ref HEAD refs/heads/develop
  bash "$HERE/install.sh" --local --ci none --spec-engine legacy "$repo" > /dev/null
  git -C "$repo" add -A
  git -C "$repo" -c user.name=Fixture -c user.email=fixture@example.invalid \
    -c commit.gpgsign=false commit -qm setup
done
LAUNCH_A="$LAUNCH/primo progetto"
LAUNCH_B="$LAUNCH/secondo progetto"
LAUNCH_W="$LAUNCH/worktree di controllo"
git -C "$LAUNCH_A" worktree add -q --detach "$LAUNCH_W" HEAD
rm "$LAUNCH_A/tools/avvia.sh"
t "update reinstalla avvia.sh come eseguibile" bash -c '
  bash "$1/install.sh" --update "$2" &&
  test -x "$2/tools/avvia.sh" && cmp "$1/tools/avvia.sh" "$2/tools/avvia.sh"
' _ "$HERE" "$LAUNCH_A"
cat > "$LAUNCH/bin/open" <<'BROWSER_STUB'
#!/usr/bin/env bash
printf '%s\n' "$1" >> "$BOARD_TEST_BROWSER"
BROWSER_STUB
cp "$LAUNCH/bin/open" "$LAUNCH/bin/xdg-open"
chmod +x "$LAUNCH/bin/open" "$LAUNCH/bin/xdg-open"
(
  cd "$LAUNCH_A" || exit 1
  trap 'bash tools/avvia.sh --port 0 --stop >/dev/null 2>&1 || true' EXIT
  export PATH="$LAUNCH/bin:$PATH" BOARD_TEST_BROWSER="$LAUNCH/browser.log"
  export DISPLAY=:fixture
  unset SSH_CONNECTION SSH_TTY
  bash tools/avvia.sh --port 0 "$LAUNCH_A" "$LAUNCH_B" > "$LAUNCH/first" &&
  url="$(cat .git/taskflow-board/0/url)" &&
  pid="$(cat .git/taskflow-board/0/pid)" &&
  grep -Fxq "$url" "$BOARD_TEST_BROWSER" &&
  bash tools/avvia.sh --port 0 "$LAUNCH_A" "$LAUNCH_B" > "$LAUNCH/second" &&
  test "$pid" = "$(cat .git/taskflow-board/0/pid)" &&
  bash tools/avvia.sh --port 0 --stato | grep -Fq "$url" &&
  (cd "$LAUNCH_W" && bash tools/avvia.sh --port 0 --stato) | grep -Fq "$url" &&
  python3 - "$url" "$LAUNCH_A" "$LAUNCH_B" <<'BOARD_PROJECTS'
import json
import os
import sys
import urllib.request

with urllib.request.urlopen(sys.argv[1] + "status.json", timeout=10) as response:
    entries = json.load(response)
assert len(entries) == 2, entries
assert [entry["folder"] for entry in entries] == [os.path.realpath(path) for path in sys.argv[2:]], entries
assert all("data" in entry and "error" not in entry for entry in entries), entries
BOARD_PROJECTS
  result=$?
  printf '%s\n' "$result" > "$LAUNCH/start-result"
  if [ "$result" != 0 ]; then exit "$result"; fi
  SSH_CONNECTION="fixture" bash tools/avvia.sh --port 0 "$LAUNCH_A" "$LAUNCH_B" > "$LAUNCH/ssh" &&
  grep -Fq 'ssh -N -L' "$LAUNCH/ssh" &&
  grep -Fq "$url" "$LAUNCH/ssh" &&
  test "$(wc -l < "$BOARD_TEST_BROWSER" | tr -d ' ')" = 2 &&
  bash tools/avvia.sh --port 0 --stop &&
  bash tools/avvia.sh --port 0 --stato | grep -Fq 'Postazione ferma'
)
printf '%s\n' "$?" > "$LAUNCH/lifecycle-result"
t "avvia usa il browser, riusa la porta e mostra insieme due progetti" grep -Fxq 0 "$LAUNCH/start-result"
t "avvia stampa il tunnel via SSH e può fermare la postazione" grep -Fxq 0 "$LAUNCH/lifecycle-result"
t "avvia rifiuta il remoto irraggiungibile prima di aprire la postazione" bash -c '
  cd "$1" || exit 1
  git remote add origin "$2/assente.git"
  printf "\nPUSH=1\n" >> .taskflow
  output="$(bash tools/avvia.sh --port 0 2>&1)" && exit 1
  grep -Fq "Remoto origin irraggiungibile" <<<"$output"
' _ "$LAUNCH_A" "$LAUNCH"
t "avvia rifiuta un progetto con check non verde" bash -c '
  cd "$1" || exit 1
  printf "\nPUSH=0\n" >> .taskflow
  mkdir -p specs
  printf -- "---\nid: SPEC-000\nstatus: fuori-elenco\n---\n" > specs/SPEC-000-rotta.md
  output="$(bash tools/avvia.sh --port 0 2>&1)" && exit 1
  grep -Fq "Prerequisiti non soddisfatti" <<<"$output"
' _ "$LAUNCH_A"

echo "Stack godot e update"
G="$T/godot"; git init -q "$G"; g $G config user.name g; g $G config user.email g@x.it
t "install godot"          bash "$HERE/install.sh" --stack godot --base main --ci none --spec-engine legacy "$G"
t ".gdignore in specs"     test -f $G/specs/.gdignore
t ".gitignore .godot/"     grep -qx '.godot/' $G/.gitignore
t ".taskflow base=main"    grep -q 'BASE_BRANCH=main' $G/.taskflow
t "update"                 bash "$HERE/install.sh" --update "$G"
L2="$T/loc2"; git init -q "$L2"; g $L2 config user.name l; g $L2 config user.email l@x.it
t "install --local"        bash "$HERE/install.sh" --local --ci none --spec-engine legacy "$L2"
t ".taskflow PUSH=0 BRANCHES=0" bash -c "grep -qx PUSH=0 $L2/.taskflow && grep -qx BRANCHES=0 $L2/.taskflow"
nt "update agentico non sovrascrive modalità locale" bash "$HERE/install.sh" --update --agentic "$L2"
sed -i.bak 's/^MAX_WORKERS=.*/MAX_WORKERS=3/' "$L2/.taskflow" && rm -f "$L2/.taskflow.bak"
t "update esplicito abilita worktree locali" bash "$HERE/install.sh" --update --local --agentic "$L2"
t "update mantiene PUSH=0 e il cap configurato" bash -c '
  . "$1/.taskflow" && [ "$PUSH:$BRANCHES:$AGENTIC:$MAX_WORKERS" = 0:1:1:3 ]
' _ "$L2"

echo "Ambiente richiesto: requires e catalogo delle capacità"
t "template comune con requires e Ambiente richiesto" bash -c "grep -q '^requires:$' '$L2/tasks/_TEMPLATE.md' && grep -q '^## Ambiente richiesto' '$L2/tasks/_TEMPLATE.md'"
t "template godot chiede godot4 e dice perché" bash -c "grep -q '^requires: godot4$' '$G/tasks/_TEMPLATE.md' && grep -q '^- \`godot4\`: ' '$G/tasks/_TEMPLATE.md'"
publish_install "$G" main
cd "$G"; bash tools/task.sh new-spec "Gioco" >/dev/null; bash tools/task.sh new-task SPEC-000 "Livello" >/dev/null
t "un task godot nuovo con requires: godot4 è valido" bash -c "grep -q '^requires: godot4$' tasks/SPEC-000/T-000-01-*.md && bash tools/task.sh check"
cd "$L2"; bash tools/task.sh new-spec "Ambiente" >/dev/null; bash tools/task.sh new-task SPEC-000 "Con emulatore" >/dev/null
RQ="$(ls "$L2"/tasks/SPEC-000/T-000-01-*.md)"
sed -i.bak '/^requires:/d' "$RQ" && rm -f "$RQ.bak"
t "task senza requires: resta valido (solo git e shell)" bash tools/task.sh check
rq_set() { awk -v v="$1" '/^requires:/ { next } { print } /^depends_on:/ { print "requires: " v }' "$RQ" > "$RQ.new" && mv "$RQ.new" "$RQ"; }
rq_set "jdk17, android-sdk, android-emulator, network:maven.google.com, network:localhost:8080"
t "capacità del catalogo, jdk<N> e network:<host> accettate" bash tools/task.sh check
rq_set "android-emulator kubectl"
t "check indica task e capacità sconosciuta" bash -c "bash tools/task.sh check 2>&1 | grep -q \"T-000-01: capacità sconosciuta 'kubectl'\""
nt "check fallisce su una capacità sconosciuta" bash tools/task.sh check
mkdir -p tools/probes.local; printf '#!/usr/bin/env bash\ncommand -v kubectl >/dev/null && echo ok || { echo "manca: installa kubectl"; exit 1; }\n' > tools/probes.local/kubectl.sh
t "una sonda del progetto in tools/probes.local/ rende nota la capacità" bash tools/task.sh check
rq_set "jdk"
nt "jdk senza versione rifiutato" bash tools/task.sh check
rq_set "network:"
nt "network senza host rifiutato" bash tools/task.sh check
rq_set "../../etc/passwd"
nt "nome di capacità con percorso rifiutato" bash tools/task.sh check
rq_set ""
t "requires vuoto è valido" bash tools/task.sh check
cd "$HERE"

echo "Livello del modello: level: base | forte"
t "template con level: forte e il motivo" bash -c "grep -q '^level: forte$' '$L2/tasks/_TEMPLATE.md' && grep -q '^## Livello del modello' '$L2/tasks/_TEMPLATE.md' && grep -q '^level: forte$' '$G/tasks/_TEMPLATE.md'"
cd "$L2"
lv_set() { awk -v v="$1" '/^level:/ { next } { print } /^depends_on:/ { if (v != "-") print "level: " v }' "$RQ" > "$RQ.new" && mv "$RQ.new" "$RQ"
  git -C "$L2" add -A >/dev/null; git -C "$L2" commit -qm "livello $1" --no-verify >/dev/null 2>&1 || true; }
git -C "$L2" switch -q -c develop 2>/dev/null || git -C "$L2" switch -q develop
lv_set -
t "senza level: il task è valido e vale forte" bash -c "bash tools/task.sh check >/dev/null && bash tools/task.sh list | grep -Eq '^T-000-01 +[a-z-]+ +.* forte +Con emulatore' && bash tools/task.sh board --json | python3 -c 'import json,sys; d=json.load(sys.stdin); assert {x[\"id\"]:x for x in d[\"tasks\"]}[\"T-000-01\"][\"level\"]==\"forte\"'"
lv_set base
t "level: base accettato, in list e nella postazione" bash -c "bash tools/task.sh check >/dev/null && bash tools/task.sh list | grep -Eq '^TASK +STATO +OWNER +CORSIA +LIVELLO ' && bash tools/task.sh list | grep -Eq '^T-000-01 .* base +Con emulatore' && bash tools/task.sh board --json | python3 -c 'import json,sys; d=json.load(sys.stdin); assert {x[\"id\"]:x for x in d[\"tasks\"]}[\"T-000-01\"][\"level\"]==\"base\"'"
lv_set medio
nt "check rifiuta un livello diverso da base e forte" bash tools/task.sh check
t "il messaggio indica task e valori ammessi" bash -c "bash tools/task.sh check 2>&1 | grep -q \"T-000-01: level 'medio' non valido (base o forte)\""
lv_set forte
cd "$HERE"

echo "Sonde dell'ambiente: catalogo di base e sonde di progetto"
PRB="$L2/tools/probes/run.sh"; FB="$T/fakebin"; NOH="$T/nohome"; mkdir -p "$FB" "$NOH"
fake() { printf '#!/bin/sh\n%s\n' "$2" > "$FB/$1"; chmod +x "$FB/$1"; }
unfake() { rm -f "$FB/$1"; }
probe() { env -u ANDROID_HOME -u ANDROID_SDK_ROOT -u JAVA_HOME HOME="$NOH" PATH="$FB:/usr/bin:/bin" TASKFLOW_GODOT_APP=/nonexistent/Godot bash "$PRB" "$@"; }
t "install copia le sonde eseguibili" bash -c "test -x '$L2/tools/probes/run.sh' && test -x '$L2/tools/probes/android-emulator.sh' && test -f '$L2/tools/probes/_lib.sh'"
t "c'è una sonda per ogni capacità di RF-2" bash -c "cd '$L2/tools/probes' && test -f param/network.sh && test -f param/jdk.sh && for c in git python3 node android-sdk android-emulator adb-device xcode ios-simulator godot4 gh glab herdr; do test -f \$c.sh || exit 1; done"
fake emulator 'case "$1" in -list-avds) echo Pixel_8_API_35 ;; esac'
t "android-emulator ok con un AVD elencato" bash -c "$(declare -f probe); PRB='$PRB' FB='$FB' NOH='$NOH'; probe android-emulator | grep -q '^ok: 1 AVD'"
fake emulator 'exit 0'
t "android-emulator manca senza AVD, con il comando per crearlo" bash -c "$(declare -f probe); PRB='$PRB' FB='$FB' NOH='$NOH'; o=\"\$(probe android-emulator)\"; test \$? = 1 && printf '%s' \"\$o\" | grep -q '^manca: nessun AVD — .*avdmanager create avd'"
unfake emulator
t "android-emulator manca senza emulatore" bash -c "$(declare -f probe); PRB='$PRB' FB='$FB' NOH='$NOH'; ! probe android-emulator >/dev/null && probe android-emulator | grep -q '^manca: emulatore Android — sdkmanager'"
fake uname 'echo Darwin'; fake xcodebuild 'echo "Xcode 16.1"; echo "Build version 16B40"'
t "xcode ok su macOS con Xcode" bash -c "$(declare -f probe); PRB='$PRB' FB='$FB' NOH='$NOH'; probe xcode | grep -qx 'ok: Xcode 16.1'"
fake xcodebuild 'echo "xcode-select: error: tool xcodebuild requires Xcode" >&2; exit 1'
t "xcode manca con i soli Command Line Tools" bash -c "$(declare -f probe); PRB='$PRB' FB='$FB' NOH='$NOH'; ! probe xcode >/dev/null && probe xcode | grep -q '^manca: Xcode completo .* — installa Xcode e: sudo xcode-select'"
unfake xcodebuild
# Su macOS /usr/bin/xcodebuild resta presente anche senza una toolchain.
fake xcode-select 'exit 1'
t "xcode manca senza xcodebuild utilizzabile" bash -c "$(declare -f probe); PRB='$PRB' FB='$FB' NOH='$NOH'; probe xcode | grep -q '^manca: xcodebuild — installa Xcode dall.App Store'"
unfake xcode-select
fake uname 'echo Linux'
t "xcode manca fuori da macOS" bash -c "$(declare -f probe); PRB='$PRB' FB='$FB' NOH='$NOH'; probe xcode | grep -q '^manca: Xcode (serve macOS) — '"
unfake uname
fake godot 'echo 4.3.stable.official.77dcf97d8'
t "godot4 ok con Godot 4" bash -c "$(declare -f probe); PRB='$PRB' FB='$FB' NOH='$NOH'; probe godot4 | grep -q '^ok: Godot 4.3'"
fake godot 'echo 3.5.3.stable'
t "godot4 manca con Godot 3" bash -c "$(declare -f probe); PRB='$PRB' FB='$FB' NOH='$NOH'; ! probe godot4 >/dev/null && probe godot4 | grep -q \"^manca: Godot 4 (trovato '3.5.3.stable'.* — .*godotengine.org\""
unfake godot
t "godot4 manca senza Godot" bash -c "$(declare -f probe); PRB='$PRB' FB='$FB' NOH='$NOH'; probe godot4 | grep -q '^manca: Godot 4 — scarica'"
t "ogni sonda dà una riga, ok o manca con suggerimento, e un exit coerente" bash -c "$(declare -f probe); PRB='$PRB' FB='$FB' NOH='$NOH'
  for c in git python3 node jdk17 android-sdk android-emulator adb-device xcode ios-simulator godot4 gh glab herdr network:127.0.0.1:1; do
    o=\"\$(probe \$c)\"; rc=\$?
    test \"\$(printf '%s\n' \"\$o\" | wc -l | tr -d ' ')\" = 1 || { echo \"\$c: più righe\"; exit 1; }
    case \"\$rc:\$o\" in 0:ok:\ *) ;; 1:manca:\ *\ —\ ?*) ;; *) echo \"\$c: \$rc \$o\"; exit 1 ;; esac
  done"
fake curl 'printf 000; exit 56'
t "network manca se il proxy nega l'host (curl 56)" bash -c "$(declare -f probe); PRB='$PRB' FB='$FB' NOH='$NOH'; ! probe network:negato.example >/dev/null && probe network:negato.example | grep -q '^manca: negato.example:443 non raggiungibile (curl 56) — '"
fake curl 'printf 000; exit 6'
t "network manca se il nome non si risolve" bash -c "$(declare -f probe); PRB='$PRB' FB='$FB' NOH='$NOH'; ! probe network:nessuno.example >/dev/null"
fake curl 'printf 403; exit 0'
t "network ok con una risposta HTTP qualsiasi" bash -c "$(declare -f probe); PRB='$PRB' FB='$FB' NOH='$NOH'; probe network:repo.example:8443 | grep -qx 'ok: repo.example:8443 raggiungibile (HTTP 403)'"
fake curl 'printf 000; exit 35'
t "network ok se la connessione si apre e fallisce il TLS" bash -c "$(declare -f probe); PRB='$PRB' FB='$FB' NOH='$NOH'; probe network:ssh.example:22 | grep -q '^ok: ssh.example:22 raggiungibile (connessione aperta'"
unfake curl
mkdir -p "$L2/tools/probes.local"
printf '#!/usr/bin/env bash\necho "ok: godot di progetto"\n' > "$L2/tools/probes.local/godot4.sh"
t "una sonda di progetto sostituisce quella di base" bash -c "$(declare -f probe); PRB='$PRB' FB='$FB' NOH='$NOH'; probe godot4 | grep -qx 'ok: godot di progetto'"
printf '#!/usr/bin/env bash\necho "manca: cluster — kubectl config use-context dev"; exit 1\n' > "$L2/tools/probes.local/kubectl.sh"
t "una sonda di progetto aggiunge una capacità al catalogo" bash -c "$(declare -f probe); PRB='$PRB' FB='$FB' NOH='$NOH'; ! probe kubectl >/dev/null && probe kubectl | grep -qx 'manca: cluster — kubectl config use-context dev'"
printf '#!/usr/bin/env bash\nsleep 30\necho "ok: troppo tardi"\n' > "$L2/tools/probes.local/lenta.sh"
t "una sonda oltre il limite di tempo risulta mancante" bash -c "s=\$(date +%s); o=\"\$(PROBE_TIMEOUT=1 bash '$PRB' lenta)\"; rc=\$?; test \$rc = 1 && test \$((\$(date +%s) - s)) -le 5 && printf '%s' \"\$o\" | grep -q 'entro 1s'"
cat > "$L2/tools/probes.local/figli.sh" <<'CHILD_PROBE'
#!/usr/bin/env bash
sleep 37 &
printf '%s\n' "$!" > "$TASKFLOW_TEST_CHILD_PID"
wait
CHILD_PROBE
t "al timeout si fermano i figli della sonda e resta attivo un sleep estraneo" bash -c '
  set -e
  sleep 37 &
  outside=$!
  trap '"'"'kill "$outside" 2>/dev/null || true; wait "$outside" 2>/dev/null || true'"'"' EXIT
  if TASKFLOW_TEST_CHILD_PID="$2" PROBE_TIMEOUT=1 bash "$1" figli >/dev/null; then exit 1; fi
  read -r child < "$2"
  test "$child" != "$outside"
  kill -0 "$outside"
  state="$(ps -p "$child" -o stat= 2>/dev/null || true)"
  case "$state" in ""|*Z*) ;; *) printf "Figlio %s ancora attivo (%s)\n" "$child" "$state"; exit 1 ;; esac
' _ "$PRB" "$T/probe-child.pid"
rm -f "$L2/tools/probes.local/figli.sh"
nt "PROBE_TIMEOUT non numerico rifiutato" env PROBE_TIMEOUT=abc bash "$PRB" git
nt "nome di capacità con percorso rifiutato" bash "$PRB" "../../etc/passwd"
t "capacità senza sonda: manca con l'indicazione del file da aggiungere" bash -c "bash '$PRB' boh | grep -q 'tools/probes.local/boh.sh'"
rm -f "$L2/tools/probes.local/godot4.sh" "$L2/tools/probes.local/lenta.sh"

echo "Modalità agentica: due cloni, worktree e revisione del commit"
R="$T/agentic.git"; AA="$T/agentic-alice"; AB="$T/agentic-bob"
AW="$T/worker alice"; AW2="$T/worker alice 2"; BW="$T/worker bob"
git init -q --bare "$R"
git -C "$R" symbolic-ref HEAD refs/heads/develop
git clone -q "$R" "$AA" 2>/dev/null
g "$AA" config user.name alice; g "$AA" config user.email alice@x.it
t "install agentico" bash "$HERE/install.sh" --agentic --ci none --spec-engine legacy "$AA"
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
sed -i.bak 's/^MAX_WORKERS=.*/MAX_WORKERS=2/' .taskflow && rm -f .taskflow.bak
git add .taskflow; git commit -qm "cap a due per test corsa remota"; git push -q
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

echo "Consegna agentica remota ripetibile"
cd "$AW2"
echo pronto > deliver.txt
nt "deliver: submit rifiuta una worktree sporca" bash tools/task.sh submit T-000-02
git add deliver.txt; git commit -qm "pronto per la revisione"
DELIVERY_SHA="$(git rev-parse HEAD)"
cd "$AA"
DELIVERY_TASK=tasks/SPEC-000/T-000-02-indipendente.md
DELIVERY_OWNER="$(git -C "$R" show "develop:$DELIVERY_TASK" | sed -n 's/^owner: //p')"
nt "deliver remoto rifiuta uno SHA ancora non pubblicato" env TASKFLOW_ME=orchestrator bash tools/task.sh deliver T-000-02 "$DELIVERY_SHA" "$DELIVERY_OWNER" "Prove verdi"
cd "$AW2"
t "deliver: il worker pubblica da una worktree pulita" bash tools/task.sh submit T-000-02
cd "$AA"
nt "deliver remoto rifiuta una consegna associata a un altro owner" env TASKFLOW_ME=orchestrator bash tools/task.sh deliver T-000-02 "$DELIVERY_SHA" altro "Prove verdi"
nt "deliver remoto rifiuta uno SHA diverso dalla punta pubblicata" env TASKFLOW_ME=orchestrator bash tools/task.sh deliver T-000-02 "$FIRST" "$DELIVERY_OWNER" "Prove verdi"
DELIVERY_BASE="$(git -C "$R" rev-parse develop)"
printf '#!/bin/sh\nexit 1\n' > "$R/hooks/pre-receive"
chmod +x "$R/hooks/pre-receive"
nt "deliver: errore dopo il push del worker, prima della registrazione" env TASKFLOW_ME=orchestrator bash tools/task.sh deliver T-000-02 "$DELIVERY_SHA" "$DELIVERY_OWNER" "Prove verdi"
rm "$R/hooks/pre-receive"
t "deliver fallito conserva la base remota e lascia il checkout pulito" bash -c '
  [ "$(git -C "$1" rev-parse develop)" = "$2" ] &&
  [ "$(git rev-parse HEAD)" = "$2" ] &&
  [ -z "$(git status --porcelain)" ] &&
  git -C "$1" show "develop:$3" | grep -qx "status: in-progress"
' _ "$R" "$DELIVERY_BASE" "$DELIVERY_TASK"
t "il retry registra la consegna in precedenza pubblicata" env TASKFLOW_ME=orchestrator bash tools/task.sh deliver T-000-02 "$DELIVERY_SHA" "$DELIVERY_OWNER" "Prove verdi"
t "deliver registra stato, SHA e nota sul remoto" bash -c '
  data="$(git -C "$1" show "develop:$2")" &&
  grep -qx "status: in-review" <<<"$data" &&
  grep -qx "delivered_commit: $3" <<<"$data" &&
  grep -Fq "Prove verdi" <<<"$data"
' _ "$R" "$DELIVERY_TASK" "$DELIVERY_SHA"
DELIVERY_REGISTERED="$(git rev-parse HEAD)"
cd "$AB"
t "il clone del revisore recupera develop e il ramo consegnato" git fetch origin develop task/T-000-02-indipendente
t "il clone del revisore legge il commit registrato" bash -c '
  git show "origin/develop:$1" | grep -qx "delivered_commit: $2" &&
  test "$(git show "$2:deliver.txt")" = pronto
' _ "$DELIVERY_TASK" "$DELIVERY_SHA"
t "ripetere deliver da un altro clone comunica nessuna modifica" bash -c '
  output="$(TASKFLOW_ME=orchestrator bash tools/task.sh deliver T-000-02 "$1" "$2" "Nota diversa")" &&
  grep -Fq "nessuna modifica" <<<"$output"
' _ "$DELIVERY_SHA" "$DELIVERY_OWNER"
t "il retry non crea un commit remoto né un secondo log" test "$(git -C "$R" rev-parse develop)" = "$DELIVERY_REGISTERED"
if [ "$(cat "$T/cap-remote-a.rc")" = 0 ]; then DELIVERY_NEXT=T-000-04; else DELIVERY_NEXT=T-000-03; fi
t "dopo deliver un altro worker acquisisce lo slot liberato" bash tools/task.sh claim "$DELIVERY_NEXT"
cd "$AA"
nt "finish remoto in-review richiede un'approvazione" bash tools/task.sh finish T-000-02
cd "$AB"
REPORT="$T/review.json"
write_review_report "$REPORT" T-000-02 1 "$FIRST" reviewer passato
t "review remoto rifiuta uno SHA diverso dalla consegna" bash -c '
  output="$(bash tools/task.sh review T-000-02 --report "$1" 2>&1)" && exit 1
  grep -Fq "non coincide con la consegna registrata" <<<"$output"
' _ "$REPORT"
write_review_report "$REPORT" T-000-02 1 "$DELIVERY_SHA" reviewer passato incomplete
nt "il referto incompleto non è accettato" bash tools/task.sh review T-000-02 --report "$REPORT"
write_review_report "$REPORT" T-000-02 1 "$DELIVERY_SHA" "$DELIVERY_OWNER" passato
nt "un referto dell'owner viene rifiutato" bash tools/task.sh review T-000-02 --report "$REPORT"
nt "il verdetto inline non aggira il referto per criterio" bash tools/task.sh review T-000-02 "$DELIVERY_SHA" approve "Verificato"
write_review_report "$REPORT" T-000-02 1 "$DELIVERY_SHA" reviewer passato
REVIEW_BEFORE="$(git -C "$R" rev-parse develop)"
printf '#!/bin/sh\nexit 1\n' > "$R/hooks/pre-receive"
chmod +x "$R/hooks/pre-receive"
nt "push rifiutato: referto e metadati non vengono pubblicati" bash tools/task.sh review T-000-02 --report "$REPORT"
rm "$R/hooks/pre-receive"
t "registrazione interrotta lascia giro e referto recuperabili" bash -c '
  [ "$(git rev-parse HEAD)" = "$1" ] && [ -z "$(git status --porcelain)" ] &&
  [ ! -e reviews/T-000-02/round-1.json ]
' _ "$REVIEW_BEFORE"
t "il revisore remoto approva lo SHA registrato in-review" bash tools/task.sh review T-000-02 --report "$REPORT"
t "referto e task sono nello stesso commit remoto" bash -c '
  files="$(git -C "$1" diff-tree --no-commit-id --name-only -r develop)" &&
  grep -Fxq "$2" <<<"$files" && grep -Fxq "reviews/T-000-02/round-1.json" <<<"$files" &&
  git -C "$1" show develop:reviews/T-000-02/round-1.json | python3 -m json.tool >/dev/null
' _ "$R" "$DELIVERY_TASK"
REVIEW_APPROVED="$(git rev-parse HEAD)"
nt "un giro già registrato non è ripetibile" bash tools/task.sh review T-000-02 --report "$REPORT"
t "i rifiuti non cambiano l’approvazione" test "$(git -C "$R" rev-parse develop)" = "$REVIEW_APPROVED"
cd "$AA"
t "finish remoto integra lo SHA approvato dopo deliver e verifica il merge" bash tools/task.sh finish T-000-02 --verify bash -c '
  grep -qx pronto deliver.txt && grep -qx correzione feature.txt
'
t "finish remoto rimuove la worktree pulita" test ! -e "$AW2"
t "il remoto conserva lo SHA integrato e il task in done" bash -c '
  git -C "$1" merge-base --is-ancestor "$2" develop &&
  git -C "$1" show "develop:$3" | grep -qx "status: done"
' _ "$R" "$DELIVERY_SHA" "$DELIVERY_TASK"

echo "Worktree agentiche locali, cap e handoff"
LC="$T/local-agentic"; LW="$LC.worktrees/T-000-01"; LW2="$T/worktree locale Bob"
git init -q "$LC"
g "$LC" switch -q -c develop
g "$LC" config user.name operatore; g "$LC" config user.email operatore@x.it
t "install --local --agentic" bash "$HERE/install.sh" --local --agentic --ci none --spec-engine legacy "$LC"
cd "$LC"
t "modalità locale agentica con cap default 100" bash -c '
  . ./.taskflow && [ "$PUSH:$BRANCHES:$AGENTIC:$MAX_WORKERS" = 0:1:1:100 ]
'
# Il default (100) vale anche quando si aggiorna un'installazione priva della nuova opzione.
sed -i.bak '/^MAX_WORKERS=/d' .taskflow && rm -f .taskflow.bak
g "$LC" add -A; g "$LC" commit -qm setup
t "default MAX_WORKERS=100 anche senza chiave in .taskflow" bash -c '
  bash tools/task.sh board --json | python3 -c "import json,sys; d=json.load(sys.stdin); assert d[\"workers\"][\"max\"]==100, d[\"workers\"]"
'
printf '\nMAX_WORKERS=2\n' >> .taskflow
g "$LC" add .taskflow; g "$LC" commit -qm "cap a due per test corsa locale"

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
DELIVERY_LOCAL_TASK=tasks/SPEC-000/T-000-03-corsa-tre.md
sed -i.bak 's/^level:.*/level: base/' "$DELIVERY_LOCAL_TASK" && rm -f "$DELIVERY_LOCAL_TASK.bak"
printf '# confermato: fixture\nmembro\tpersona@macchina\truolo\tprofilo\tclient\tmodello\teffort\tskill\tcapacità\tlivelli\nrevisore\tbea@dell\trevisore\t-\tcodex\tmodello-preset\thigh\t-\tgit\tforte\n' > team.tsv
for fixture_person in alice bob due tre quattro; do
  printf '%s\t%s@mac\tsviluppatore\t-\tclaude\tsonnet\tmedium\t-\tgit\tbase, forte\n' "dev-$fixture_person" "$fixture_person" >> team.tsv
done
git add specs tasks team.tsv; git commit -qm spec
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
t "worktree senza percorso usa la cartella dedicata" env TASKFLOW_ME=alice/worker@mac bash tools/task.sh worktree T-000-01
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

for cap in 0 101 02 ''; do
  sed -i.bak "s/^MAX_WORKERS=.*/MAX_WORKERS=$cap/" .taskflow && rm -f .taskflow.bak
  t "rifiuta MAX_WORKERS='$cap'" bash -c '
    output="$(bash tools/task.sh check 2>&1)" && exit 1
    printf "%s\n" "$output" | grep -Fq "MAX_WORKERS deve essere un numero da 1 a 100"
  '
done
sed -i.bak 's/^MAX_WORKERS=.*/MAX_WORKERS=100/' .taskflow && rm -f .taskflow.bak
t "accetta MAX_WORKERS=100" bash tools/task.sh check
sed -i.bak 's/^MAX_WORKERS=.*/MAX_WORKERS=1/' .taskflow && rm -f .taskflow.bak
t "accetta MAX_WORKERS=1" bash tools/task.sh check
git add .taskflow; git commit -qm "cap a uno"
t "il cap a uno blocca nuovi claim se gli slot attivi lo superano" bash -c '
  output="$(TASKFLOW_ME=quattro bash tools/task.sh claim T-000-04 2>&1)" && exit 1
  printf "%s\n" "$output" | grep -Fq "Nessuno slot worker libero (2/1)"
'
DELIVERY_LOCAL_WT="$T/worktree consegna locale"
t "deliver locale: worktree del worker" env TASKFLOW_ME=tre bash tools/task.sh worktree T-000-03 "$DELIVERY_LOCAL_WT"
cd "$DELIVERY_LOCAL_WT"
echo pronto > local-deliver.txt
git add local-deliver.txt; git commit -qm "consegna locale"
DELIVERY_LOCAL_SHA="$(git rev-parse HEAD)"
t "deliver locale: submit dal checkout pulito" env TASKFLOW_ME=tre bash tools/task.sh submit T-000-03
cd "$LC"
nt "il modello nel log deve essere su una sola riga" env TASKFLOW_ME=orchestrator bash tools/task.sh deliver T-000-03 "$DELIVERY_LOCAL_SHA" tre "Verificato localmente" --model $'prima\nseconda'
t "deliver locale registra il commit dal Git comune" env TASKFLOW_ME=orchestrator bash tools/task.sh deliver T-000-03 "$DELIVERY_LOCAL_SHA" tre "Verificato localmente" --member worker-fixture --model "modello worker osservato"
t "deliver attribuisce persona, membro e modello al worker" grep -Fq "persona=tre — membro=worker-fixture — modello=modello worker osservato" "$DELIVERY_LOCAL_TASK"
t "lo SHA locale è leggibile e in-review sul ramo base" bash -c '
  bash tools/task.sh list in-review | grep -F "T-000-03" | grep -Fq "[consegna=$1]" &&
  test "$(git show "$1:local-deliver.txt")" = pronto
' _ "$DELIVERY_LOCAL_SHA"
DELIVERY_LOCAL_REGISTERED="$(git rev-parse HEAD)"
t "ripetere deliver locale lascia il registro invariato" env TASKFLOW_ME=orchestrator bash tools/task.sh deliver T-000-03 "$DELIVERY_LOCAL_SHA" tre "Verificato localmente"
t "il retry locale non apre un nuovo giro" test "$(git rev-parse HEAD)" = "$DELIVERY_LOCAL_REGISTERED"
t "l'owner può sospendere anche dopo deliver" env TASKFLOW_ME=tre bash tools/task.sh pause T-000-03 "handoff"
sed -i.bak 's/^MAX_WORKERS=.*/MAX_WORKERS=2/' .taskflow && rm -f .taskflow.bak
git add .taskflow; git commit -qm "slot per riprendere la consegna"
t "il worker riprende la prenotazione locale" env TASKFLOW_ME=tre bash tools/task.sh claim T-000-03
cd "$DELIVERY_LOCAL_WT"
t "il worker riconsegna il commit locale dopo la ripresa" env TASKFLOW_ME=tre bash tools/task.sh submit T-000-03
cd "$LC"
t "deliver locale registra la nuova consegna" env TASKFLOW_ME=orchestrator bash tools/task.sh deliver T-000-03 "$DELIVERY_LOCAL_SHA" tre "Verificato dopo la ripresa"
write_review_report "$REPORT" T-000-03 1 "$DELIVERY_LOCAL_SHA" bea/revisore@dell fallito
t "il task è ancora base prima del verdetto" grep -Fxq 'level: base' "$DELIVERY_LOCAL_TASK"
t "primo rifiuto apre changes-requested" env TASKFLOW_ME=orchestrator bash tools/task.sh review T-000-03 --report "$REPORT" --model "modello revisore osservato"
t "il primo rifiuto alza il livello a forte e registra la risalita" bash -c '
  grep -Fxq "level: forte" "$1" && grep -Fq "risalita livello: base → forte" "$1"
' _ "$DELIVERY_LOCAL_TASK"
t "il log usa il revisore del referto e il membro confermato" grep -Fq "persona=bea — membro=revisore — modello=modello revisore osservato" "$DELIVERY_LOCAL_TASK"
t "la correzione è prenotabile senza pause" bash -c 'bash tools/task.sh available | grep -q "^T-000-03 "'
t "il worker prenota una correzione" env TASKFLOW_ME=tre bash tools/task.sh claim T-000-03
t "il claim della correzione conserva il livello forte" grep -Fxq 'level: forte' "$DELIVERY_LOCAL_TASK"
cd "$DELIVERY_LOCAL_WT"
echo correzione >> local-deliver.txt
git add local-deliver.txt; git commit -qm "prima correzione"
DELIVERY_LOCAL_SHA="$(git rev-parse HEAD)"
t "il worker consegna il nuovo SHA dopo changes-requested" env TASKFLOW_ME=tre bash tools/task.sh submit T-000-03
cd "$LC"
t "la correzione passa di nuovo in-review" env TASKFLOW_ME=orchestrator bash tools/task.sh deliver T-000-03 "$DELIVERY_LOCAL_SHA" tre "Prima correzione"
write_review_report "$REPORT" T-000-03 2 "$DELIVERY_LOCAL_SHA" reviewer "non verificabile"
t "secondo referto negativo esaurisce il budget" env TASKFLOW_ME=orchestrator bash tools/task.sh review T-000-03 --report "$REPORT"
t "il log del verdetto separa i valori sconosciuti" grep -Fq "persona=reviewer — membro=n/d — modello=n/d" "$DELIVERY_LOCAL_TASK"
t "il log della consegna indica n/d in assenza dei dati" grep -Fq "Prima correzione — persona=tre — membro=n/d — modello=n/d" "$DELIVERY_LOCAL_TASK"
t "un secondo rifiuto a livello forte non ripete la risalita" bash -c '
  grep -Fxq "level: forte" "$1" && test "$(grep -cF "risalita livello: base → forte" "$1")" = 1
' _ "$DELIVERY_LOCAL_TASK"
t "escalation nel log e contatore a due" bash -c '
  grep -qx "status: changes-requested" tasks/SPEC-000/T-000-03-*.md &&
  grep -qx "review_round: 2" tasks/SPEC-000/T-000-03-*.md &&
  grep -Fq "escalation: serve una decisione umana" tasks/SPEC-000/T-000-03-*.md
'
nt "il cap di revisione blocca un nuovo claim" env TASKFLOW_ME=tre bash tools/task.sh claim T-000-03
t "una decisione umana autorizza il terzo giro" env TASKFLOW_ME=andrea bash tools/task.sh authorize-review T-000-03 "Verifica manuale autorizzata"
t "il worker riprende dopo l’autorizzazione" env TASKFLOW_ME=tre bash tools/task.sh claim T-000-03
cd "$DELIVERY_LOCAL_WT"
echo verificato >> local-deliver.txt
git add local-deliver.txt; git commit -qm "seconda correzione"
DELIVERY_LOCAL_SHA="$(git rev-parse HEAD)"
t "submit della seconda correzione" env TASKFLOW_ME=tre bash tools/task.sh submit T-000-03
cd "$LC"
t "deliver del giro autorizzato" env TASKFLOW_ME=orchestrator bash tools/task.sh deliver T-000-03 "$DELIVERY_LOCAL_SHA" tre "Seconda correzione"
write_review_report "$REPORT" T-000-03 3 "$DELIVERY_LOCAL_SHA" reviewer passato
t "il revisore locale approva lo SHA consegnato al terzo giro" env TASKFLOW_ME=orchestrator bash tools/task.sh review T-000-03 --report "$REPORT"
cd "$DELIVERY_LOCAL_WT"
echo sopravvenuto >> local-deliver.txt
git add local-deliver.txt; git commit -qm "SHA aggiornato dopo approvazione"
DELIVERY_LOCAL_SHA="$(git rev-parse HEAD)"
cd "$LC"
nt "l’approvazione superata non consente finish" env TASKFLOW_ME=tre bash tools/task.sh finish T-000-03
nt "una nuova prenotazione scala anche se lo SHA superato era approvato" env TASKFLOW_ME=tre bash tools/task.sh claim T-000-03
t "l’escalation dello SHA superato conserva il giro e revoca l’approvazione" bash -c '
  grep -qx "status: changes-requested" tasks/SPEC-000/T-000-03-*.md &&
  grep -qx "review_round: 3" tasks/SPEC-000/T-000-03-*.md &&
  grep -qxE "approved_commit: *" tasks/SPEC-000/T-000-03-*.md
'
t "l’autorizzazione precedente era valida per un solo giro" env TASKFLOW_ME=andrea bash tools/task.sh authorize-review T-000-03 "Autorizzato il quarto giro"
t "nuovo claim dopo escalation" env TASKFLOW_ME=tre bash tools/task.sh claim T-000-03
cd "$DELIVERY_LOCAL_WT"
t "submit dello SHA aggiornato" env TASKFLOW_ME=tre bash tools/task.sh submit T-000-03
cd "$LC"
t "deliver conserva tre giri consumati" env TASKFLOW_ME=orchestrator bash tools/task.sh deliver T-000-03 "$DELIVERY_LOCAL_SHA" tre "SHA aggiornato"
write_review_report "$REPORT" T-000-03 4 "$DELIVERY_LOCAL_SHA" reviewer passato
t "review dello SHA aggiornato autorizzato" env TASKFLOW_ME=orchestrator bash tools/task.sh review T-000-03 --report "$REPORT"
t "l’approvazione conserva il livello forte" grep -Fxq 'level: forte' "$DELIVERY_LOCAL_TASK"
WRONG_DELIVERY_SHA="$(git rev-parse HEAD)"
sed -i.bak "s/^delivered_commit:.*/delivered_commit: $WRONG_DELIVERY_SHA/" "$DELIVERY_LOCAL_TASK" && rm -f "$DELIVERY_LOCAL_TASK.bak"
git add "$DELIVERY_LOCAL_TASK"; git commit --no-verify -qm "fixture: approvazione incoerente con la consegna"
t "finish locale rifiuta l'approvazione che non coincide con la consegna" bash -c '
  output="$(TASKFLOW_ME=tre bash tools/task.sh finish T-000-03 2>&1)" && exit 1
  grep -Fq "lo SHA approvato non coincide con la consegna registrata" <<<"$output"
'
sed -i.bak "s/^delivered_commit:.*/delivered_commit: $DELIVERY_LOCAL_SHA/" "$DELIVERY_LOCAL_TASK" && rm -f "$DELIVERY_LOCAL_TASK.bak"
git add "$DELIVERY_LOCAL_TASK"; git commit -qm "fixture: ripristina la consegna coerente"
printf "Modifica locale da conservare\n" >> "$DELIVERY_LOCAL_WT/local-deliver.txt"
t "finish locale integra lo SHA approvato dopo deliver e verifica il merge" env TASKFLOW_ME=tre bash tools/task.sh finish T-000-03 --verify bash -c '
  grep -qx sopravvenuto local-deliver.txt && test -f feature.txt
'
cp "$T/out" "$T/finish-retained"
t "finish elenca e conserva la worktree con modifiche" bash -c '
  path="$(cd "$1" && pwd -P)" || exit 1
  grep -Fq "Worktree conservata: $path" "$2" &&
  grep -Fxq "Modifica locale da conservare" "$1/local-deliver.txt" &&
  ! grep -Fxq "Modifica locale da conservare" local-deliver.txt
' _ "$DELIVERY_LOCAL_WT" "$T/finish-retained"
t "develop locale conserva lo SHA consegnato e il task in done" bash -c '
  git merge-base --is-ancestor "$1" develop &&
  git show "develop:$2" | grep -qx "status: done"
' _ "$DELIVERY_LOCAL_SHA" "$DELIVERY_LOCAL_TASK"
t "il flusso agentico locale non tenta operazioni di rete" test ! -e "$TASKFLOW_TEST_NETWORK"
export PATH="$PATH_BEFORE_LOCAL_TESTS"
unset TASKFLOW_TEST_GIT TASKFLOW_TEST_NETWORK TASKFLOW_TEST_RACE
cd "$AB"

echo "Preflight: ambiente del task prima di lavorare"
PR="$T/preflight.git"; PX="$T/preflight-x"; PW="$T/preflight worktree"
git init -q --bare "$PR"; git -C "$PR" symbolic-ref HEAD refs/heads/develop
git clone -q "$PR" "$PX" 2>/dev/null
g "$PX" config user.name alice; g "$PX" config user.email alice@x.it
bash "$HERE/install.sh" --agentic --ci none --spec-engine legacy "$PX" >/dev/null
cd "$PX"; export TASKFLOW_ME=bob/claude@mac
mkdir -p tools/probes.local
printf '#!/usr/bin/env bash\n[ "${PF_FAKE:-}" = ok ] && { echo "ok: emulatore finto"; exit 0; }\necho "manca: nessun AVD finto — avdmanager create avd -n test"; exit 1\n' > tools/probes.local/android-emulator.sh
printf '# confermato: alice 2026-12-06\nmembro\tpersona@macchina\truolo\tprofilo\tclient\tmodello\teffort\tskill\tcapacità\tlivelli\nbob@mac\tbob@mac\tsviluppatore\t-\tclaude\tsonnet\tmedium\t-\tgit, jdk17, android-sdk, android-emulator\tbase, forte\ncarla@pc\tcarla@pc\trevisore\t-\tcodex\tdefault\thigh\t-\tandroid-emulator\tforte\ndario@pc\tdario@pc\tsviluppatore\t-\tclaude\tsonnet\tmedium\t-\tnode\tbase\n' > team.tsv
g "$PX" add -A; g "$PX" commit -qm setup; g "$PX" push -q -u origin develop
bash tools/task.sh new-spec "App" >/dev/null
bash tools/task.sh new-task SPEC-000 "Test strumentali" >/dev/null
bash tools/task.sh new-task SPEC-000 "Solo shell" >/dev/null
PT="$(ls tasks/SPEC-000/T-000-01-*.md)"
awk '/^requires:/ { print "requires: android-emulator, git"; next } { print }' "$PT" > "$PT.new" && mv "$PT.new" "$PT"
g "$PX" add specs tasks; g "$PX" commit -qm spec; g "$PX" push -q
bash tools/task.sh freeze SPEC-000 >/dev/null; bash tools/task.sh claim T-000-01 >/dev/null
nt "preflight ko quando manca una capacità" bash tools/task.sh preflight T-000-01
t "preflight elenca cosa manca con il suggerimento" bash -c "bash tools/task.sh preflight T-000-01 2>&1 | grep -q 'manca  android-emulator .*nessun AVD finto — avdmanager create avd'"
t "preflight mostra anche le capacità presenti" bash -c "bash tools/task.sh preflight T-000-01 2>&1 | grep -q 'ok     git '"
t "preflight ko elenca i membri di team.tsv che dichiarano la capacità" bash -c "bash tools/task.sh preflight T-000-01 2>&1 | grep -qx '  android-emulator: bob@mac, carla@pc'"
t "esito ko nel log del task con owner e macchina, pubblicato" bash -c "git fetch -q origin && git show origin/develop:'$PT' | grep -Eq '— bob/claude@mac — preflight ko: manca android-emulator — durata_s=[0-9]+$'"
nt "worktree non apre il checkout se manca una capacità" bash tools/task.sh worktree T-000-01 "$PW"
t "nessun checkout aperto dopo un preflight ko" bash -c "test ! -e '$PW' && ! git worktree list | grep -q 'preflight worktree'"
t "worktree con preflight ko indica chi ha la capacità" bash -c "bash tools/task.sh worktree T-000-01 '$PW' 2>&1 | grep -q 'android-emulator: bob@mac, carla@pc'"
nt "--skip-preflight senza motivo rifiutato" bash tools/task.sh worktree T-000-01 "$PW" --skip-preflight
nt "--skip-preflight con motivo vuoto rifiutato" bash tools/task.sh worktree T-000-01 "$PW" --skip-preflight "  "
t "--skip-preflight con il motivo apre il checkout" bash tools/task.sh worktree T-000-01 "$PW" --skip-preflight "emulatore sul mac di bob, verifico là"
t "il motivo del salto è nel log" grep -q '— bob/claude@mac — preflight saltato: emulatore sul mac di bob, verifico là$' "$PT"
git worktree remove "$PW"
t "con l'ambiente pronto worktree apre il checkout" env PF_FAKE=ok bash tools/task.sh worktree T-000-01 "$PW"
t "esito ok nel log con le capacità verificate" bash -c "test -d '$PW' && grep -q '— bob/claude@mac — preflight ok: android-emulator git$' '$PT'"
git worktree remove "$PW"
t "preflight ok da solo" env PF_FAKE=ok bash tools/task.sh preflight T-000-01
t "task senza requires: bastano git e shell" bash -c "bash tools/task.sh preflight T-000-02 | grep -q 'nessun requires: bastano git e shell'"
t "who-can propone un membro con emulatore e git" bash -c '
  bash tools/task.sh who-can T-000-01 | grep -Eq "^  bob@mac "
'
t "le metriche registrano i KO senza stimare il lavoro evitato" bash -c '
  set -o pipefail
  bash tools/task.sh retro SPEC-000 --metrics | python3 -c "
import csv, sys
rows = list(csv.DictReader(sys.stdin, delimiter=\"\t\"))
work = next(r for r in rows if r[\"task\"] == \"T-000-01\")
assert int(work[\"preflight_falliti\"]) >= 2
assert work[\"preflight_falliti_s\"].isdecimal()
assert work[\"attivo_s\"] == \"n/d\"
"
'
rm -f team.tsv; g "$PX" commit -qam "senza squadra"; g "$PX" push -q
t "senza team.tsv il preflight ko lo dice" bash -c "bash tools/task.sh preflight T-000-01 2>&1 | grep -q 'Nessun team.tsv'"
t "retro riprende i preflight Android falliti e propone una decisione aperta" bash -c '
  bash tools/task.sh retro SPEC-000 >/dev/null &&
    grep -Fq "Sonda · android-emulator" docs/retrospettive/SPEC-000.md &&
    grep -Fq "Stato: aperta." docs/retrospettive/SPEC-000.md
'
unset TASKFLOW_ME; cd "$HERE"

echo "Squadra per tecnologia: team.tsv da confermare e who-can"
QR="$T/team.git"; QX="$T/team-x"
git init -q --bare "$QR"; git -C "$QR" symbolic-ref HEAD refs/heads/develop
git clone -q "$QR" "$QX" 2>/dev/null
g "$QX" config user.name alice; g "$QX" config user.email alice@x.it
t "install agentico con la squadra kmp" bash "$HERE/install.sh" --agentic --team kmp --ci none --spec-engine legacy "$QX"
cd "$QX"; export TASKFLOW_ME=alice/claude@mac
t "team.tsv ha ruolo, profilo, client, modello, effort, skill e capacità" bash -c "grep -q \"\$(printf 'ruolo\tprofilo\tclient\tmodello\teffort\tskill\tcapacità')\" team.tsv"
t "team.tsv è scritto da confermare" grep -qx '# confermato:' team.tsv
t "lo stack kmp include mobile-dev per Claude Code e Codex" bash -c "test -f .claude/agents/mobile-dev.md && test -f .codex/agents/mobile-dev.toml && grep -q 'mobile-dev' team.tsv"
t "mobile-dev: Koin, design system atomico con preview, showcase, Kover" bash -c "for k in Koin Preview showcase Kover atoms molecules; do grep -qi \"\$k\" .claude/agents/mobile-dev.md || exit 1; done"
nt "check fallisce finché team.tsv non è confermato" bash tools/task.sh check
t "check dice cosa fare" bash -c "bash tools/task.sh check 2>&1 | grep -q 'team.tsv non confermato'"
g "$QX" add -A; g "$QX" commit -qm setup --no-verify; g "$QX" push -q -u origin develop
# Da SPEC-030 new-spec e new-task committano passando dall'hook, che con la squadra da confermare rifiuta:
# la squadra è confermata mentre nascono i task, poi torna da confermare per i controlli che seguono.
cp team.tsv "$T/team-da-confermare"
sed -i.bak -e 's/^# confermato:$/# confermato: alice 2026-12-06/' -e 's/tu@macchina/prova@mac/' team.tsv && rm -f team.tsv.bak
g "$QX" commit -qam "squadra provvisoria"; g "$QX" push -q
bash tools/task.sh new-spec "App" >/dev/null
bash tools/task.sh new-task SPEC-000 "Schermata" >/dev/null; bash tools/task.sh new-task SPEC-000 "Solo shell" >/dev/null; bash tools/task.sh new-task SPEC-000 "iOS" >/dev/null
QT1="$(ls tasks/SPEC-000/T-000-01-*.md)"; QT3="$(ls tasks/SPEC-000/T-000-03-*.md)"
awk '/^requires:/ { print "requires: jdk17, android-emulator"; next } { print }' "$QT1" > "$QT1.new" && mv "$QT1.new" "$QT1"
awk '/^requires:/ { print "requires: xcode"; next } { print }' "$QT3" > "$QT3.new" && mv "$QT3.new" "$QT3"
cp "$T/team-da-confermare" team.tsv
g "$QX" add specs tasks team.tsv; g "$QX" commit -qm spec --no-verify; g "$QX" push -q
sed -i.bak 's/^status: draft/status: frozen/; s/^frozen_at:.*/frozen_at: 2026-12-06T09:00Z/' specs/SPEC-000-*.md && rm -f specs/*.bak
g "$QX" commit -qam freeze --no-verify; g "$QX" push -q
nt "la modalità agentica non assegna task con la squadra da confermare" bash tools/task.sh claim T-000-01
t "il rifiuto spiega la conferma" bash -c "bash tools/task.sh claim T-000-01 2>&1 | grep -q 'team.tsv non è confermato'"
t "who-can elenca chi copre requires" bash -c "o=\"\$(bash tools/task.sh who-can T-000-01)\"; printf '%s\n' \"\$o\" | grep -q '^  sviluppatore ' && ! printf '%s\n' \"\$o\" | grep -q 'sviluppatore-ios\|revisore'"
t "who-can con requires vuoto elenca tutta la squadra" bash -c "test \"\$(bash tools/task.sh who-can T-000-02 | grep -c '^  [a-z]')\" = 4"
t "who-can per un task iOS" bash -c "bash tools/task.sh who-can T-000-03 | grep -q '^  sviluppatore-ios .*mobile-dev'"
sed -i.bak 's/^# confermato:$/# confermato: alice 2026-12-06/' team.tsv && rm -f team.tsv.bak
awk -F'\t' -v OFS='\t' '$1 == "sviluppatore" { $2 = "alice@mac" } $2 == "tu@macchina" { $2 = "carla@mac" } { print }' team.tsv > team.new && mv team.new team.tsv
t "confermata la squadra, check passa" bash tools/task.sh check
g "$QX" commit -qam "squadra confermata"; g "$QX" push -q
t "confermata la squadra, la modalità agentica assegna" bash tools/task.sh claim T-000-02
nt "claim di un task forte senza un membro forte della persona" env TASKFLOW_ME=bob/claude@mac bash tools/task.sh claim T-000-01
t "il rifiuto del livello rimanda a who-can" bash -c "TASKFLOW_ME=bob/claude@mac bash tools/task.sh claim T-000-01 2>&1 | grep -q 'task.sh who-can T-000-01'"
nt "claim di un task forte senza le capacità richieste" bash tools/task.sh claim T-000-03
t "il rifiuto per capacità mancanti rimanda a who-can" bash -c "bash tools/task.sh claim T-000-03 2>&1 | grep -q 'task.sh who-can T-000-03'"
t "il claim rifiutato per livello non prenota nulla" bash -c "! grep -q '^owner: .' \"\$(ls tasks/SPEC-000/T-000-01-*.md)\" && ! grep -q '^owner: .' \"\$(ls tasks/SPEC-000/T-000-03-*.md)\""
bash tools/task.sh new-task SPEC-000 "Base" >/dev/null
QT4="$(ls tasks/SPEC-000/T-000-04-*.md)"
awk '/^level:/ { print "level: base"; next } { print }' "$QT4" > "$QT4.new" && mv "$QT4.new" "$QT4"
g "$QX" add tasks; g "$QX" commit -qm "task base" --no-verify; g "$QX" push -q
t "un task base si prenota anche senza un membro forte" env TASKFLOW_ME=bob/claude@mac bash tools/task.sh claim T-000-04
t "team.tsv ha persona@macchina e livelli" bash -c "head -12 team.tsv | grep -q \"\$(printf 'membro\tpersona@macchina\truolo')\" && grep -q \"\$(printf 'capacità\tlivelli')\" team.tsv"
cp team.tsv team.ok
awk -F'\t' -v OFS='\t' '$1 == "revisore" { $10 = "base" } { print }' team.ok > team.tsv
t "analisi e revisione non vanno a un membro solo base" bash -c "bash tools/task.sh check 2>&1 | grep -q 'revisore è revisore ma solo base'"
awk -F'\t' -v OFS='\t' '$1 == "specialista" { $10 = "base" } { print }' team.ok > team.tsv
nt "check rifiuta uno specialista solo base" bash tools/task.sh check
awk -F'\t' -v OFS='\t' '$1 == "sviluppatore" { $10 = "medio" } { print }' team.ok > team.tsv
t "check rifiuta un livello sconosciuto" bash -c "bash tools/task.sh check 2>&1 | grep -q \"sviluppatore ha un livello sconosciuto 'medio'\""
awk -F'\t' -v OFS='\t' '$1 == "sviluppatore" { $10 = "" } { print }' team.ok > team.tsv
t "check rifiuta un membro senza livelli" bash -c "bash tools/task.sh check 2>&1 | grep -q 'sviluppatore non dichiara i livelli'"
awk -F'\t' -v OFS='\t' '$1 == "sviluppatore" { $2 = "senza chiocciola" } { print }' team.ok > team.tsv
t "check rifiuta persona@macchina non valido" bash -c "bash tools/task.sh check 2>&1 | grep -q \"sviluppatore ha persona@macchina non valido 'senza chiocciola'\""
{ cat team.ok; printf 'junior\talice@mac\tworker\t-\tclaude\thaiku\tlow\t-\tgit, jdk17, android-emulator\tbase\n'; } > team.tsv
t "who-can esclude i membri solo base da un task forte" bash -c "bash tools/task.sh check >/dev/null && ! bash tools/task.sh who-can T-000-01 | grep -q '^  junior '"
awk '/^level:/ { print "level: base"; next } { print }' "$QT1" > "$QT1.new" && mv "$QT1.new" "$QT1"
t "who-can include i membri base per un task base" bash -c "bash tools/task.sh who-can T-000-01 | grep -q '^  junior .*alice@mac' && bash tools/task.sh who-can T-000-01 | grep -q '^  sviluppatore '"
git checkout -q -- "$QT1"
awk -F'\t' -v OFS='\t' '$1 == "sviluppatore" || $1 == "junior" { $2 = "alice@mac" } $1 == "revisore" { $2 = "bob@pc" } { print }' team.tsv > team.new && mv team.new team.tsv
t "who-can --mine limita alla squadra della persona corrente" bash -c "o=\"\$(bash tools/task.sh who-can T-000-02 --mine)\"; printf '%s\n' \"\$o\" | grep -q '^  sviluppatore ' && ! printf '%s\n' \"\$o\" | grep -q '^  revisore \|^  specialista '"
t "who-can --mine di un'altra persona" bash -c "TASKFLOW_ME=bob/codex@pc bash tools/task.sh who-can T-000-02 --mine | grep -q '^  revisore ' && ! TASKFLOW_ME=bob/codex@pc bash tools/task.sh who-can T-000-02 --mine | grep -q '^  sviluppatore '"
nt "who-can con un'opzione sconosciuta" bash tools/task.sh who-can T-000-02 --tutti
printf 'tester\ttu@mac\ttester\t-\tclaude\tsonnet\tlow\t-\tgit, kubectl\tbase\n' >> team.tsv
t "check rifiuta una capacità dichiarata senza sonda" bash -c "bash tools/task.sh check 2>&1 | grep -q \"tester dichiara una capacità sconosciuta 'kubectl'\""
cp team.ok team.tsv; printf 'rotto\tsolo due campi\n' >> team.tsv
t "check rifiuta una riga con i campi sbagliati" bash -c "bash tools/task.sh check 2>&1 | grep -q 'campi invece di 10'"
cp team.ok team.tsv; sed -i.bak 's/\teffort//' team.tsv && rm -f team.tsv.bak
t "check rifiuta un'intestazione senza una colonna" bash -c "bash tools/task.sh check 2>&1 | grep -q 'manca la colonna effort'"
cp team.ok team.tsv; awk '{ printf "%s\r\n", $0 }' team.ok > team.tsv
t "team.tsv con fine riga Windows funziona" bash -c "bash tools/task.sh check >/dev/null && bash tools/task.sh who-can T-000-01 | grep -q '^  sviluppatore '"
cp team.ok team.tsv; rm -f team.ok
for preset in generic godot web kmp; do
  PD="$T/team-$preset"; git init -q "$PD"; g "$PD" config user.name p; g "$PD" config user.email p@x.it
  t "preset $preset installato da confermare" bash -c "bash '$HERE/install.sh' --local --team $preset --ci none '$PD' >/dev/null 2>&1; grep -qx '# confermato:' '$PD/team.tsv' && sed -e 's/^# confermato:\$/# confermato: prova/' -e 's/tu@macchina/prova@mac/' '$PD/team.tsv' > '$PD/t' && mv '$PD/t' '$PD/team.tsv' && (cd '$PD' && bash tools/task.sh check >/dev/null)"
done
cat > "$T/check-one-client.sh" <<'CHECKONECLIENT'
#!/usr/bin/env bash
# Squadra con un solo client (SPEC-013 RF-3): $1 è la cartella del progetto.
cd "$1" || exit 1
grep -qx '# confermato:' team.tsv || { echo "team.tsv non da confermare"; exit 1; }
awk -F'\t' '
  /^#/ || $1 == "membro" || NF == 0 { next }
  { rows++
    if (NF != 10) bad = bad " campi:" $1
    if ($5 != "claude") bad = bad " client:" $1
    if ($3 == "specialista" || $3 == "revisore") { if ($6 != "opus") bad = bad " modello:" $1; if ($10 != "forte") bad = bad " livelli:" $1 }
    else if ($3 == "worker" && $6 == "sonnet") { sonnet++; if ($10 != "base, forte") bad = bad " livelli:" $1 }
    else if ($3 == "worker" && $6 == "haiku") { haiku++; if ($10 != "base") bad = bad " livelli:" $1 }
    else bad = bad " ruolo-modello:" $1 }
  END { if (bad != "" || rows < 4 || sonnet < 1 || haiku != 1) { print "KO" bad; exit 1 } }
' team.tsv
CHECKONECLIENT
echo "Squadra su un solo client"
for preset in generic godot web kmp; do
  PC="$T/team-claude-$preset"; git init -q "$PC"; g "$PC" config user.name p; g "$PC" config user.email p@x.it
  t "squadra $preset su claude: specialista e revisore opus, worker sonnet, un worker haiku solo base" bash -c "bash '$HERE/install.sh' --local --team $preset --client claude --ci none '$PC' >/dev/null 2>&1 && bash '$T/check-one-client.sh' '$PC'"
  t "squadra $preset su claude passa il controllo una volta confermata" bash -c "sed -e 's/^# confermato:\$/# confermato: prova/' -e 's/tu@macchina/prova@mac/' '$PC/team.tsv' > '$PC/t' && mv '$PC/t' '$PC/team.tsv' && (cd '$PC' && bash tools/task.sh check >/dev/null)"
  PP="$T/team-plain-$preset"; git init -q "$PP"; g "$PP" config user.name p; g "$PP" config user.email p@x.it
  src="$HERE/scaffold/stacks/$preset/team.tsv"; [ "$preset" != generic ] || src="$HERE/scaffold/common/team.tsv"
  t "senza --client la squadra $preset resta quella del preset" bash -c "bash '$HERE/install.sh' --local --team $preset --ci none '$PP' >/dev/null 2>&1 && cmp '$src' '$PP/team.tsv'"
done
nt "client sconosciuto rifiutato" bash "$HERE/install.sh" --local --team kmp --client boh --ci none "$T/team-claude-generic"
t "il rifiuto del client nomina il valore e i client ammessi" bash -c "bash '$HERE/install.sh' --local --team kmp --client boh --ci none '$T/team-claude-generic' 2>&1 | grep -q \"client sconosciuto 'boh' (supportato: claude)\""
nt "--client senza --team rifiutato" bash "$HERE/install.sh" --local --client claude --ci none "$T/team-claude-generic"
nt "preset sconosciuto rifiutato" bash "$HERE/install.sh" --local --team boh --ci none "$T/team-generic"
t "senza --team nessuna squadra" test ! -e "$L2/team.tsv"
t "la squadra si aggiunge anche dopo, con --update --team" bash -c "bash '$HERE/install.sh' --update --team web '$L2' >/dev/null 2>&1; grep -q 'preset \"web\"' '$L2/team.tsv'"
rm -f "$L2/team.tsv"
if command -v python3 >/dev/null 2>&1; then
  t "il profilo Codex è generato dal Markdown e allineato" bash -c "d=\$(mktemp -d); cp '$HERE/scaffold/common/agents/mobile-dev.md' '$HERE/scaffold/common/agents/build-codex.py' \"\$d/\"; python3 \"\$d/build-codex.py\" >/dev/null && cmp -s \"\$d/codex/mobile-dev.toml\" '$HERE/scaffold/common/agents/codex/mobile-dev.toml'"
fi
unset TASKFLOW_ME; cd "$HERE"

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
HERDR_REVIEW_WT="$T/review per Herdr"
t "launcher: worktree di revisione allo SHA consegnato" git -C "$AB" worktree add --detach "$HERDR_REVIEW_WT" "$SECOND"
nt "launcher richiede un terminale Herdr" env HERDR_ENV=0 bash tools/task-herdr.sh "$HERDR_REVIEW_WT" reviewer codex
t "launcher apre una sessione nuova con identità e prompt espliciti" env "PATH=$H:$PATH" HERDR_ENV=1 "HERDR_TEST_LOG=$T/herdr.log" TASKFLOW_ME=reviewer bash tools/task-herdr.sh "$HERDR_REVIEW_WT" reviewer codex "Verifica commit $SECOND"
t "Herdr apre il checkout con l'identità scelta" grep -Fq "[--cwd][$(cd "$HERDR_REVIEW_WT" && pwd -P)][--label][reviewer][--no-focus][--env][TASKFLOW_ME=reviewer]" "$T/herdr.log"
t "Herdr avvia Codex nel pane restituito" grep -Fxq "[agent][start][reviewer][--kind][codex][--pane][w1:p1]" "$T/herdr.log"
t "Herdr consegna il prompt all'agente" grep -Fxq "[agent][prompt][reviewer][Verifica commit $SECOND]" "$T/herdr.log"
git -C "$AB" worktree remove "$HERDR_REVIEW_WT"

echo "Launcher: membro assegnato e modello per ruolo"
TEAM_LAUNCH="$T/launcher-team"; git init -q "$TEAM_LAUNCH"
TEAM_LAUNCHER="$HERE/scaffold/common/tools/task-herdr.sh"
printf '# confermato: prova\nmodello\tmembro\tclient\r\nsonnet\tworker-android\tclaude\r\ndefault\trevisore\tcodex\r\n' > "$TEAM_LAUNCH/team.tsv"
printf 'Verifica i criteri del task.\n' > "$T/launcher-brief"
cat > "$H/claude" <<'CLIENT'
#!/usr/bin/env bash
printf 'cwd=%s\nclient=%s\n' "$PWD" "$(basename "$0")" > "$CLIENT_TEST_LOG"
printf '[%s]' "$@" >> "$CLIENT_TEST_LOG"
CLIENT
cp "$H/claude" "$H/codex"
chmod +x "$H/claude" "$H/codex"
t "Herdr prende client e modello dalla riga del membro" \
  env "PATH=$H:$PATH" HERDR_ENV=1 "HERDR_TEST_LOG=$T/herdr-member.log" \
  bash "$TEAM_LAUNCHER" "$TEAM_LAUNCH" worker-team --member worker-android --brief "$T/launcher-brief"
t "Herdr passa il modello scelto come argomento del client" \
  grep -Fxq "[agent][start][worker-team][--kind][claude][--pane][w1:p1][--][--model][sonnet]" "$T/herdr-member.log"
t "Herdr invia il brief con membro, client e modello richiesto" bash -c '
  grep -Fq "Membro assegnato: worker-android" "$1" &&
  grep -Fxq "Client scelto: claude" "$1" &&
  grep -Fxq "Modello richiesto: sonnet" "$1" &&
  grep -Fxq "Verifica i criteri del task." "$1"
' _ "$T/herdr-member.log"
t "avvio diretto usa lo stesso modello e checkout" \
  env "PATH=$H:$PATH" HERDR_ENV=0 "CLIENT_TEST_LOG=$T/direct-member.log" \
  bash "$TEAM_LAUNCHER" "$TEAM_LAUNCH" worker-team --member worker-android --brief "$T/launcher-brief" --direct
t "client diretto riceve modello e brief come argomenti distinti" bash -c '
  grep -Fxq "cwd=$(cd "$1" && pwd -P)" "$2" &&
  grep -Fxq "client=claude" "$2" &&
  grep -Fq "[--model][sonnet][--][Membro assegnato: worker-android" "$2" &&
  grep -Fxq "Modello richiesto: sonnet" "$2"
' _ "$TEAM_LAUNCH" "$T/direct-member.log"
t "il revisore conserva il default scelto in team.tsv" \
  env "PATH=$H:$PATH" "CLIENT_TEST_LOG=$T/direct-default.log" \
  bash "$TEAM_LAUNCHER" "$TEAM_LAUNCH" reviewer-default --member revisore --brief "$T/launcher-brief" --direct
t "default non viene inviato come modello esplicito" bash -c '
  grep -Fxq "client=codex" "$1" && grep -Fxq "Modello richiesto: default" "$1" && ! grep -Fq -- "[--model]" "$1"
' _ "$T/direct-default.log"
t "resta valido scegliere esplicitamente client e modello" \
  env "PATH=$H:$PATH" "CLIENT_TEST_LOG=$T/direct-legacy.log" \
  bash "$TEAM_LAUNCHER" "$TEAM_LAUNCH" worker-legacy claude --model opus --direct
t "la scelta manuale passa il modello richiesto" grep -Fxq '[--model][opus]' "$T/direct-legacy.log"
nt "il membro del team non si può combinare con un modello manuale" \
  bash "$TEAM_LAUNCHER" "$TEAM_LAUNCH" worker-team --member worker-android --model opus --direct
nt "il launcher rifiuta un membro sconosciuto" \
  bash "$TEAM_LAUNCHER" "$TEAM_LAUNCH" worker-team --member assente --direct
printf 'opus\tworker-android\tclaude\n' >> "$TEAM_LAUNCH/team.tsv"
nt "il launcher rifiuta un membro ambiguo" \
  bash "$TEAM_LAUNCHER" "$TEAM_LAUNCH" worker-team --member worker-android --direct
sed -i.bak 's/^# confermato: prova/# confermato:/' "$TEAM_LAUNCH/team.tsv"
nt "il launcher rifiuta la squadra da confermare" \
  bash "$TEAM_LAUNCHER" "$TEAM_LAUNCH" reviewer-team --member revisore --direct

echo "Disponibilità, metadati di revisione e ID dei criteri"
V="$T/review-metadata"
git init -q "$V"; g "$V" config user.name validator; g "$V" config user.email validator@x.it
t "installazione per validare i metadati" bash "$HERE/install.sh" --agentic --ci none --spec-engine legacy "$V"
publish_install "$V" develop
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

echo "Postazione: board dallo stato remoto"
BR="$T/board.git"; BX="$T/board-x"; BY="$T/board-y"
git init -q --bare "$BR"; git -C "$BR" symbolic-ref HEAD refs/heads/develop
git clone -q "$BR" "$BX" 2>/dev/null
g "$BX" config user.name xenia; g "$BX" config user.email x@x.it
g "$BX" switch -q -c develop; echo "# board" > "$BX/README.md"; g "$BX" add -A; g "$BX" commit -qm init; g "$BX" push -q -u origin develop 2>/dev/null
bash "$HERE/install.sh" --ci none --spec-engine legacy "$BX" >/dev/null; g "$BX" add -A; g "$BX" commit -qm taskflow; g "$BX" push -q
cd "$BX"
bash tools/task.sh new-spec "Board" >/dev/null
bash tools/task.sh new-task SPEC-000 "Primo" >/dev/null
bash tools/task.sh new-task SPEC-000 "Dipende dal primo" --depends T-000-01 >/dev/null
bash tools/task.sh new-task SPEC-000 "Libero" >/dev/null
g "$BX" add specs tasks; g "$BX" commit -qm spec; g "$BX" push -q
bash tools/task.sh freeze SPEC-000 >/dev/null
bash tools/task.sh new-spec "Ancora in bozza" >/dev/null; g "$BX" add specs tasks; g "$BX" commit -qm bozza; g "$BX" push -q
git clone -q "$BR" "$BY"; g "$BY" config user.name yuri; g "$BY" config user.email y@x.it
bash tools/task.sh claim T-000-01 --no-branch >/dev/null
cd "$BY"
cat > "$T/bj.sh" <<'BJ'
bash tools/task.sh board --json > "$BJ_OUT" && python3 -c "import json; d=json.load(open('$BJ_OUT')); $1"
BJ
export BJ_OUT="$T/board.json"
if command -v python3 >/dev/null; then
  t "board --json è JSON valido con schema e sorgente remota" bash "$T/bj.sh" "assert d['schema']==1 and d['source']['kind']=='remote' and d['offline'] is False and d['fetched_at']"
  t "il clone indietro vede la prenotazione del remoto" bash "$T/bj.sh" "t={x['id']:x for x in d['tasks']}; assert t['T-000-01']['section']=='in_corso' and t['T-000-01']['owner'].split('@')[0]=='xenia'"
  t "il checkout locale è ancora indietro" bash -c "bash tools/task.sh list | grep -q 'T-000-01 *todo'"
  t "lavorabili e bloccati per dipendenza" bash "$T/bj.sh" "s=d['sections']; t={x['id']:x for x in d['tasks']}; assert s['lavorabili']==['T-000-03'] and 'T-000-02' in s['bloccati'] and t['T-000-02']['blocked_by']==['T-000-01']"
  t "spec in bozza tra le decisioni" bash "$T/bj.sh" "assert [x['spec'] for x in d['decisions']]==['SPEC-001']"
  t "corsia corrente e conteggi per spec" bash "$T/bj.sh" "assert d['lanes'][0]['name']=='corrente' and d['specs'][0]['tasks_total']==3"
  cd "$BX"; printf 'AGENTIC=1\nMAX_WORKERS=1\n' >> .taskflow; g "$BX" commit -qam "cap a uno" --no-verify; g "$BX" push -q
  cd "$BY"
  t "slot pieni: niente lavorabili, il motivo è lo slot" bash "$T/bj.sh" "w=d['workers']; t={x['id']:x for x in d['tasks']}; assert w['full'] and w['active']==1 and w['max']==1 and d['sections']['lavorabili']==[] and t['T-000-03']['blocked_by']==['slot']"
  cd "$BX"; sed -i.bak '/^AGENTIC=1$/d;/^MAX_WORKERS=1$/d' .taskflow && rm -f .taskflow.bak; g "$BX" commit -qam "cap tolto" --no-verify; g "$BX" push -q
  cd "$BY"
  t "senza modalità agentica lo slot non blocca" bash "$T/bj.sh" "assert d['sections']['lavorabili']==['T-000-03'] and d['workers']['agentic'] is False"
  cd "$BX"; f="$(ls tasks/SPEC-000/T-000-02-*.md)"
  sed -i.bak -e 's/^status: todo/status: changes-requested/' -e 's/^owner:.*/owner: zeno/' -e 's/^claimed_at:.*/claimed_at: 2026-12-06T00:00Z/' \
    -e 's#^branch:.*#branch: task/T-000-02-dipende-dal-primo#' "$f" && rm -f "$f.bak"
  sed -i.bak -e "s/^delivered_commit:.*/delivered_commit: $(printf '%040d' 7)/" -e 's/^review_round:.*/review_round: 2/' "$f" && rm -f "$f.bak"
  g "$BX" commit -qam "due giri respinti" --no-verify; g "$BX" push -q
  g "$BX" push -q origin "$(git rev-parse HEAD~3):refs/heads/main"
  cd "$BY"
  t "escalation dopo due giri respinti tra le decisioni" bash "$T/bj.sh" "k=[x for x in d['decisions'] if x['kind']=='escalation']; assert k and k[0]['task']=='T-000-02' and k[0]['review_round']==2"
  t "merge su main in attesa tra le decisioni" bash "$T/bj.sh" "k=[x for x in d['decisions'] if x['kind']=='merge_main']; assert k and k[0]['commits']==3"
  cd "$BX"; g "$BX" push -q origin "HEAD:refs/heads/task/T-000-01-primo"
  cd "$BY"
  t "ramo pubblicato sul remoto" bash "$T/bj.sh" "assert {x['id']:x for x in d['tasks']}['T-000-01']['branch_head']['published'] is True"
  g "$BX" push -q origin --delete task/T-000-01-primo
  t "ramo cancellato sul remoto non risulta più pubblicato" bash "$T/bj.sh" "h={x['id']:x for x in d['tasks']}['T-000-01']['branch_head']; assert h is None or h['published'] is False"
  g "$BY" remote set-url origin "$T/non-esiste.git"
  t "senza rete: ultima ref nota e offline" bash "$T/bj.sh" "assert d['offline'] is True and d['fetched_at'] and {x['id']:x for x in d['tasks']}['T-000-01']['section']=='in_corso'"
  g "$BY" remote set-url origin "$BR"
  cd "$BX"; sed -i.bak 's/^status: todo/status: parcheggiato/' tasks/SPEC-000/T-000-03-*.md && rm -f tasks/SPEC-000/*.bak
  g "$BX" commit -qam "stato non previsto" --no-verify; g "$BX" push -q
  cd "$BY"
  t "stato sconosciuto finisce in altro senza errori" bash "$T/bj.sh" "assert d['sections']['altro']==['T-000-03']"
  t "titolo con virgolette resta JSON valido" bash -c "cd '$BX' && sed -i.bak 's/^title: Libero/title: Libero \"subito\" \\\\\\\\ ok/' tasks/SPEC-000/T-000-03-*.md && rm -f tasks/SPEC-000/*.bak && git commit -qam virgolette --no-verify && git push -q && cd '$BY' && bash tools/task.sh board --json | python3 -c 'import json,sys; json.load(sys.stdin)'"
  echo "Postazione: attenzione"
  cd "$BX"; f1="$(ls tasks/SPEC-000/T-000-01-*.md)"; f2="$(ls tasks/SPEC-000/T-000-02-*.md)"
  sed -i.bak -e 's#^branch:.*#branch: task/T-000-01-primo#' -e 's/^claimed_at:.*/claimed_at: 2026-12-01T00:00Z/' "$f1" && rm -f "$f1.bak"
  g "$BX" commit -qam "ramo dichiarato" --no-verify; g "$BX" push -q
  cd "$BY"
  export TASKFLOW_NOW_EPOCH=1796119200   # 2026-12-01T10:00Z: prenotato da 10 ore
  t "soglie di default nel JSON" bash "$T/bj.sh" "assert d['thresholds']=={'claim_hours':4,'publish_hours':8,'idle_hours':24}"
  t "attenzione: prenotazione senza commit" bash "$T/bj.sh" "a=[x for x in d['attention'] if x['rule']=='prenotazione_senza_commit']; assert a and a[0]['task']=='T-000-01' and '10h' in a[0]['reason']"
  t "attenzione: ramo prenotato mai pubblicato" bash "$T/bj.sh" "a=[x for x in d['attention'] if x['rule']=='ramo_non_pubblicato']; assert a and a[0]['task']=='T-000-01' and 'task/T-000-01-primo' in a[0]['reason']"
  t "attenzione nella postazione testuale" bash -c "bash tools/task.sh board | grep -A3 '^attenzione' | grep -q 'T-000-01 .*nessun commit'"
  cd "$BX"; printf 'ATTN_CLAIM_HOURS=12\nATTN_PUBLISH_HOURS=12\n' >> .taskflow; g "$BX" commit -qam soglie --no-verify; g "$BX" push -q
  cd "$BY"
  t "soglie configurabili in .taskflow" bash "$T/bj.sh" "assert d['thresholds']['claim_hours']==12 and not [x for x in d['attention'] if x['task']=='T-000-01']"
  cd "$BX"; sed -i.bak '/^ATTN_CLAIM_HOURS=12$/d;/^ATTN_PUBLISH_HOURS=12$/d' .taskflow && rm -f .taskflow.bak; g "$BX" commit -qam "soglie tolte" --no-verify; g "$BX" push -q
  g "$BX" switch -q -c task/T-000-01-primo; echo lavoro > "$BX/lavoro.txt"; g "$BX" add lavoro.txt
  GIT_COMMITTER_DATE="2026-12-01T02:00:00+01:00" git commit -qm lavoro --no-verify; g "$BX" push -q origin task/T-000-01-primo; g "$BX" switch -q develop
  cd "$BY"
  export TASKFLOW_NOW_EPOCH=1796205600   # 2026-12-02T10:00Z: ultimo commit del ramo 33 ore prima
  t "attenzione: ramo fermo, con il fuso orario del commit" bash "$T/bj.sh" "a=[x for x in d['attention'] if x['rule']=='ramo_fermo']; assert a and a[0]['task']=='T-000-01' and 'fermo da 33h' in a[0]['reason']"
  t "con commit pubblicati niente prenotazione vuota né ramo non pubblicato" bash "$T/bj.sh" "assert not [x for x in d['attention'] if x['task']=='T-000-01' and x['rule'] in ('prenotazione_senza_commit','ramo_non_pubblicato')]"
  echo "Postazione: PR, CI e agenti Herdr locali"
  BOARD_CLIS="$T/board-clis"; BOARD_WT="$T/worktree del task"; mkdir "$BOARD_CLIS"
  g "$BY" worktree add -q -b task/T-000-01-primo "$BOARD_WT" origin/task/T-000-01-primo
  g "$BY" config --add "url.$BR.insteadOf" https://github.com/esempio/progetto.git
  g "$BY" config --add "url.$BR.insteadOf" git@gitlab.com:esempio/sottogruppo/progetto.git
  g "$BY" remote set-url origin https://github.com/esempio/progetto.git
  LAYERS_SHA="$(g "$BY" rev-parse origin/task/T-000-01-primo)"
  cat > "$BOARD_CLIS/gh" <<'GITHUB'
#!/usr/bin/env bash
[ "$BOARD_FIXTURE_SERVICES" = 1 ] || exit 127
[ "$1 $2 $3 $4" = "pr list --repo github.com/esempio/progetto" ] || exit 22
printf '[{"number":7,"headRefName":"task/T-000-01-primo","headRefOid":"%s","isDraft":true,"statusCheckRollup":[{"status":"COMPLETED","conclusion":"SUCCESS"}]},{"number":8,"headRefName":"task/T-000-01-primo","headRefOid":"%s","isCrossRepository":true},{"number":9,"headRefName":"task/T-000-01-primo","headRefOid":"1111111111111111111111111111111111111111"}]\n' "$LAYERS_SHA" "$LAYERS_SHA"
GITHUB
  cat > "$BOARD_CLIS/glab" <<'GITLAB'
#!/usr/bin/env bash
[ "$BOARD_FIXTURE_SERVICES" = 1 ] || exit 127
[ "$1 $2 $3" = "api --hostname gitlab.com" ] || exit 22
case "$4" in
  'projects/esempio%2Fsottogruppo%2Fprogetto/merge_requests?state=opened&scope=all&per_page=100')
    printf '[{"iid":11,"source_branch":"task/T-000-01-primo","source_project_id":3,"target_project_id":3,"sha":"%s"}]\n' "$LAYERS_SHA" ;;
  projects/esempio%2Fsottogruppo%2Fprogetto/merge_requests/11)
    printf '{"head_pipeline":{"status":"failed"}}\n' ;;
  *) exit 22 ;;
esac
GITLAB
  cat > "$BOARD_CLIS/herdr" <<'HERDR'
#!/usr/bin/env bash
[ "$BOARD_FIXTURE_SERVICES" = 1 ] || exit 127
[ "$1 $2" = "agent list" ] || exit 22
python3 - "$BOARD_WT" <<'PY'
import json
import sys
cwd = sys.argv[1]
print(json.dumps({"id": "cli:agent:list", "result": {"agents": [
    {"agent": "<codex>", "agent_status": "blocked", "cwd": cwd, "foreground_cwd": cwd},
    {"agent": "codex-completato", "agent_status": "done", "cwd": cwd, "foreground_cwd": cwd},
    {"agent": "claude", "agent_status": "working", "cwd": "/un/altro/progetto", "foreground_cwd": None},
]}}))
PY
HERDR
  chmod +x "$BOARD_CLIS/"*
  run_layer_board() {
    env "PATH=$BOARD_CLIS:$PATH" "BOARD_FIXTURE_SERVICES=$1" "LAYERS_SHA=$LAYERS_SHA" "BOARD_WT=$BOARD_WT" \
      bash tools/task.sh board "$2"
  }
  export BOARD_CLIS BOARD_WT LAYERS_SHA
  export -f run_layer_board
  t "strati indisponibili: la postazione Git continua a funzionare" bash -c 'run_layer_board 0 --json > "$1"' _ "$T/layer-base.json"
  t "GitHub e Herdr espongono campi aggiuntivi" bash -c 'run_layer_board 1 --json > "$1"' _ "$T/layer-gh.json"
  t "strati locali e remoti non cambiano lo stato Git e ignorano fork e SHA obsoleti" python3 - \
    "$T/layer-base.json" "$T/layer-gh.json" "$HERE/tools/board-view.py" <<'PYLAYER'
import json
import runpy
import sys

with open(sys.argv[1]) as source:
    base = json.load(source)
with open(sys.argv[2]) as source:
    enriched = json.load(source)
assert not base["layers"]["prs"]["available"] and not base["layers"]["herdr"]["available"], base["layers"]
assert enriched["layers"]["prs"] == {"available": True, "provider": "github"}
assert enriched["layers"]["herdr"] == {"available": True, "scope": "locale"}
task = next(t for t in enriched["tasks"] if t["id"] == "T-000-01")
assert task["prs"] == [{"provider": "github", "number": 7, "state": "bozza", "ci": "passata"}], task
assert task["herdr_agents"][0] == {"agent": "<codex>", "state": "bloccato"}, task
render = runpy.run_path(sys.argv[3])["task_line"](task)
assert "PR #7 bozza · CI passata" in render and "&lt;codex&gt; bloccato" in render
for key in ("sections", "workers", "decisions", "attention", "non_collegati"):
    assert enriched[key] == base[key], key
for item in enriched["tasks"]:
    item.pop("prs", None)
    item.pop("herdr_agents", None)
assert enriched["tasks"] == base["tasks"]
PYLAYER
  t "Herdr done compare come fermo nel JSON, in pagina e nel testo" bash -c '
    set -e
    python3 - "$1" "$2" <<'"'"'PYDONE'"'"'
import json
import runpy
import sys
with open(sys.argv[1]) as source:
    board = json.load(source)
task = next(item for item in board["tasks"] if item["id"] == "T-000-01")
assert task["herdr_agents"][1:] == [{"agent": "codex-completato", "state": "fermo"}], task
assert "codex-completato fermo" in runpy.run_path(sys.argv[2])["task_line"](task)
PYDONE
    result="$(run_layer_board 1 "")" &&
      printf "%s\n" "$result" | grep -Fq "Herdr locale codex-completato fermo"
  ' _ "$T/layer-gh.json" "$HERE/tools/board-view.py"
  t "la postazione testuale mostra PR, CI e Herdr locale" bash -c 'run_layer_board 1 "" | grep -q "PR #7 bozza · CI passata · Herdr locale <codex> bloccato"'
  g "$BY" remote set-url origin git@gitlab.com:esempio/sottogruppo/progetto.git
  t "GitLab indica MR e pipeline per il ramo del task" bash -c '
    set -o pipefail
    run_layer_board 1 --json | python3 -c "
import json, sys
d = json.load(sys.stdin)
assert d[\"layers\"][\"prs\"] == {\"available\": True, \"provider\": \"gitlab\"}
t = next(t for t in d[\"tasks\"] if t[\"id\"] == \"T-000-01\")
assert t[\"prs\"] == [{\"provider\": \"gitlab\", \"number\": 11, \"state\": \"aperta\", \"ci\": \"fallita\"}], t"
'
  unset -f run_layer_board
  unset BOARD_CLIS BOARD_WT LAYERS_SHA
  g "$BY" remote set-url origin "$BR"
  g "$BY" worktree remove "$T/worktree del task"
  g "$BY" branch -D task/T-000-01-primo >/dev/null
  cd "$BX"; sed -i.bak "s/^approved_commit:.*/approved_commit: $(printf '%040d' 9)/" "$f1" && rm -f "$f1.bak"
  for f in "$f1" "$f2"; do awk '{ print } /^## File toccati/ { print "- `src/comune.kt`" }' "$f" > "$f.new" && mv "$f.new" "$f"; done
  g "$BX" commit -qam "approvato su uno sha vecchio, file in comune" --no-verify; g "$BX" push -q
  cd "$BY"
  t "attenzione: referto riferito a uno SHA superato" bash "$T/bj.sh" "a=[x for x in d['attention'] if x['rule']=='referto_superato']; assert a and a[0]['task']=='T-000-01' and '0000000' in a[0]['reason']"
  t "attenzione: due task attivi con gli stessi file" bash "$T/bj.sh" "a=[x for x in d['attention'] if x['rule']=='stessi_file']; assert len(a)==1 and a[0]['task']=='T-000-01' and 'T-000-02' in a[0]['reason'] and 'src/comune.kt' in a[0]['reason'] and 'path/del/file' not in a[0]['reason']"
  t "senza rami di corsia nessuna segnalazione di corsia" bash "$T/bj.sh" "assert not [x for x in d['attention'] if x['rule'].startswith('corsia')]"
  cd "$BX"; g "$BX" switch -q -c lane/SPEC-000-futura "$(git rev-list --max-parents=0 HEAD)"; echo "# corsia" > README.md; g "$BX" commit -qam corsia --no-verify
  g "$BX" push -q origin lane/SPEC-000-futura; g "$BX" switch -q develop; echo "# sviluppo" > README.md; g "$BX" commit -qam readme --no-verify; g "$BX" push -q
  BX_HEAD="$(git -C "$BX" rev-parse HEAD)"
  cd "$BY"
  t "attenzione: corsia indietro rispetto al ramo di integrazione" bash "$T/bj.sh" "a=[x for x in d['attention'] if x['rule']=='corsia_indietro']; assert a and a[0]['spec']=='SPEC-000' and a[0]['task'] is None"
  t "attenzione: conflitto previsto con git merge-tree" bash "$T/bj.sh" "a=[x for x in d['attention'] if x['rule']=='corsia_in_conflitto']; assert a and 'lane/SPEC-000-futura' in a[0]['reason']"
  t "il calcolo del conflitto non tocca i checkout" bash -c "test -z \"\$(git -C '$BY' status --porcelain)\" && test \"\$(git -C '$BX' rev-parse HEAD)\" = '$BX_HEAD' && test -z \"\$(git -C '$BX' status --porcelain)\""
  g "$BX" push -q origin "develop:refs/heads/lane/SPEC-000-futura" -f
  t "corsia allineata: nessuna segnalazione" bash "$T/bj.sh" "assert not [x for x in d['attention'] if x['rule'].startswith('corsia')]"
  unset TASKFLOW_NOW_EPOCH
  echo "Postazione: lavoro non collegato e adopt"
  cd "$BX"; sed -i.bak 's/^status: parcheggiato/status: todo/' tasks/SPEC-000/T-000-03-*.md && rm -f tasks/SPEC-000/*.bak
  g "$BX" commit -qam "torna todo" --no-verify; g "$BX" push -q
  g "$BX" push -q origin develop:refs/heads/feature/x
  g "$BX" push -q origin develop:refs/heads/fix/T-000-03-bug
  cd "$BY"
  t "un ramo creato a mano compare tra i non collegati con la proposta" bash "$T/bj.sh" "u={x['branch']:x for x in d['non_collegati']}; assert u['feature/x']['proposal']=='new_task' and u['feature/x']['task'] is None and 'adopt feature/x' in u['feature/x']['command']"
  t "un ramo che nomina un task propone adopt su quel task" bash "$T/bj.sh" "u={x['branch']:x for x in d['non_collegati']}; assert u['fix/T-000-03-bug']['proposal']=='adopt' and u['fix/T-000-03-bug']['task']=='T-000-03' and u['fix/T-000-03-bug']['command']=='task.sh adopt fix/T-000-03-bug T-000-03'"
  t "i rami dei task, develop, main e le corsie non sono non collegati" bash "$T/bj.sh" "b=[x['branch'] for x in d['non_collegati']]; assert sorted(b)==['feature/x','fix/T-000-03-bug']"
  t "non collegati nella postazione testuale" bash -c "bash tools/task.sh board | grep -A3 '^non_collegati' | grep -q 'feature/x'"
  cd "$BX"
  FX_BEFORE="$(git ls-remote "$BR" refs/heads/feature/x | cut -f1)"
  nt "adopt rifiuta un ramo che non è sul remoto" bash tools/task.sh adopt feature/nessuno T-000-03
  nt "adopt rifiuta il ramo di integrazione" bash tools/task.sh adopt develop T-000-03
  t "adopt collega il ramo al task" bash tools/task.sh adopt feature/x T-000-03
  t "adopt registra il ramo nel task" bash -c "grep -q '^branch: feature/x$' tasks/SPEC-000/T-000-03-*.md && grep -q 'adopt feature/x' tasks/SPEC-000/T-000-03-*.md"
  t "adopt non riscrive la storia del ramo" test "$(git ls-remote "$BR" refs/heads/feature/x | cut -f1)" = "$FX_BEFORE"
  nt "adopt rifiutato se il task ha già un ramo diverso" bash tools/task.sh adopt fix/T-000-03-bug T-000-03
  nt "adopt rifiutato se il ramo è già di un altro task" bash tools/task.sh adopt task/T-000-01-primo T-000-03
  cd "$BY"
  t "dopo adopt il ramo sparisce dai non collegati" bash "$T/bj.sh" "b=[x['branch'] for x in d['non_collegati']]; assert b==['fix/T-000-03-bug'] and {x['id']:x for x in d['tasks']}['T-000-03']['branch']=='feature/x'"
  cd "$BX"; bash tools/task.sh new-task SPEC-000 "Adottato" >/dev/null; g "$BX" add tasks; g "$BX" commit -qm adottato --no-verify; g "$BX" push -q
  g "$BX" push -q origin develop:refs/heads/feature/y
  bash tools/task.sh adopt feature/y T-000-04 >/dev/null
  t "claim mantiene il ramo collegato con adopt" bash -c "bash tools/task.sh claim T-000-04 --no-branch >/dev/null && grep -q '^branch: feature/y$' tasks/SPEC-000/T-000-04-*.md"
  cd "$BY"
else
  echo "  (python3 assente: verifica del JSON saltata)"
fi
t "board testuale" bash -c "bash tools/task.sh board | grep -q '^in_corso'"
nt "board con argomento sconosciuto" bash tools/task.sh board --boh
echo "Corsie: target della spec e ramo di corsia al freeze"
CR="$T/lane.git"; CX="$T/lane-x"
git init -q --bare "$CR"; git -C "$CR" symbolic-ref HEAD refs/heads/develop
git clone -q "$CR" "$CX" 2>/dev/null
g "$CX" config user.name xenia; g "$CX" config user.email x@x.it
g "$CX" switch -q -c develop; echo "# corsie" > "$CX/README.md"; g "$CX" add -A; g "$CX" commit -qm init; g "$CX" push -q -u origin develop 2>/dev/null
bash "$HERE/install.sh" --ci none --spec-engine legacy "$CX" >/dev/null; g "$CX" add -A; g "$CX" commit -qm taskflow; g "$CX" push -q
cd "$CX"
bash tools/task.sh new-spec "Vecchia" >/dev/null; bash tools/task.sh new-task SPEC-000 "Vecchio" >/dev/null
sed -i.bak '/^target:/d;/^lane_branch:/d' specs/SPEC-000-*.md && rm -f specs/*.bak
g "$CX" commit -qam "spec scritta prima delle corsie"; g "$CX" push -q
bash tools/task.sh new-spec "Futura" >/dev/null; bash tools/task.sh new-task SPEC-001 "Anticipo" >/dev/null
bash tools/task.sh new-spec "Versione" >/dev/null; bash tools/task.sh new-task SPEC-002 "Per la 2.0" >/dev/null
bash tools/task.sh new-spec "Ancora corrente" >/dev/null; bash tools/task.sh new-task SPEC-003 "Corrente" >/dev/null
t "il template delle spec ha target corrente e lane_branch" bash -c "grep -q '^target: corrente$' specs/SPEC-001-*.md && grep -q '^lane_branch:$' specs/SPEC-001-*.md"
t "una spec senza target si congela come corrente" bash tools/task.sh freeze SPEC-000
t "senza target: nessun ramo di corsia" bash -c "! grep -q '^lane_branch: lane/' specs/SPEC-000-*.md && test -z \"\$(git ls-remote '$CR' 'refs/heads/lane/*')\""
t "senza target il check passa e la postazione la mette nella corrente" bash -c "bash tools/task.sh check >/dev/null && bash tools/task.sh board --json | python3 -c 'import json,sys; d=json.load(sys.stdin); assert [x[\"lane\"] for x in d[\"specs\"] if x[\"id\"]==\"SPEC-000\"]==[\"corrente\"]'"
nt "freeze rifiuta un target sconosciuto" bash tools/task.sh freeze SPEC-001 --target domani
t "il freeze rifiutato lascia la spec in bozza" grep -q '^status: draft$' specs/SPEC-001-futura.md
t "freeze di una spec futura" bash tools/task.sh freeze SPEC-001 --target futura
t "freeze registra target e lane_branch" bash -c "grep -q '^target: futura$' specs/SPEC-001-futura.md && grep -q '^lane_branch: lane/SPEC-001-futura$' specs/SPEC-001-futura.md"
t "il ramo di corsia è pubblicato e parte da develop" test "$(git ls-remote "$CR" refs/heads/lane/SPEC-001-futura | cut -f1)" = "$(git rev-parse HEAD)"
t "freeze con un nome di versione" bash -c "bash tools/task.sh freeze SPEC-002 --target 2.0 >/dev/null && grep -q '^lane_branch: lane/SPEC-002-versione$' specs/SPEC-002-versione.md && git ls-remote --exit-code '$CR' refs/heads/lane/SPEC-002-versione >/dev/null"
t "check accetta le corsie appena congelate" bash tools/task.sh check
t "available di default mostra solo la corsia corrente" bash -c "q=\"\$(bash tools/task.sh available)\" && printf '%s\n' \"\$q\" | grep -q '^T-000-01 ' && ! printf '%s\n' \"\$q\" | grep -q 'T-001-01\|T-002-01'"
t "available --lane futura mostra la spec futura congelata" bash -c "q=\"\$(bash tools/task.sh available --lane futura)\" && test \"\$(printf '%s\n' \"\$q\" | wc -l | tr -d ' ')\" = 1 && printf '%s\n' \"\$q\" | grep -q '^T-001-01 .*\[corsia: futura\]'"
t "available --lane con un nome di versione" bash -c "bash tools/task.sh available --lane 2.0 | grep -q '^T-002-01 '"
t "available --all mostra tutte le corsie" bash -c "test \"\$(bash tools/task.sh available --all | grep -c '^T-00[012]-01 ')\" = 3"
nt "available --lane senza nome" bash tools/task.sh available --lane
nt "available con un'opzione sconosciuta" bash tools/task.sh available --boh
t "list mostra la colonna corsia per spec e task" bash -c "l=\"\$(bash tools/task.sh list)\" && printf '%s\n' \"\$l\" | grep -Eq '^SPEC +STATO +CORSIA ' && printf '%s\n' \"\$l\" | grep -Eq '^SPEC-001 +frozen +futura ' && printf '%s\n' \"\$l\" | grep -Eq '^SPEC-000 +frozen +corrente ' && printf '%s\n' \"\$l\" | grep -Eq '^T-002-01 +todo +2\.0 ' && printf '%s\n' \"\$l\" | grep -Eq '^TASK +STATO +OWNER +CORSIA '"
sed -i.bak 's/^target: corrente$/target: boh!/' specs/SPEC-003-*.md && rm -f specs/*.bak
t "check rifiuta un target sconosciuto" bash -c "bash tools/task.sh check 2>&1 | grep -q \"target sconosciuto 'boh!'\""
nt "check fallisce con un target sconosciuto" bash tools/task.sh check
sed -i.bak 's/^target: boh!$/target: corrente/' specs/SPEC-003-*.md && rm -f specs/*.bak
sed -i.bak 's/^lane_branch: lane\/SPEC-001-futura$/lane_branch:/' specs/SPEC-001-futura.md && rm -f specs/*.bak
t "check rifiuta una corsia senza lane_branch" bash -c "bash tools/task.sh check 2>&1 | grep -q \"target 'futura' senza lane_branch\""
git checkout -q -- specs/SPEC-001-futura.md
f3="$(ls tasks/SPEC-003/T-003-01-*.md)"; f1="$(ls tasks/SPEC-001/T-001-01-*.md)"
sed -i.bak 's/^depends_on:.*/depends_on: T-001-01/' "$f3" && rm -f "$f3.bak"
t "check rifiuta una dipendenza dalla corrente verso la futura" bash -c "bash tools/task.sh check 2>&1 | grep -q 'T-003-01 è nella corrente ma dipende da T-001-01, della corsia futura'"
sed -i.bak 's/^depends_on:.*/depends_on:/' "$f3" && rm -f "$f3.bak"
sed -i.bak 's/^depends_on:.*/depends_on: T-002-01/' "$f1" && rm -f "$f1.bak"
t "check rifiuta una dipendenza tra corsie diverse" bash -c "bash tools/task.sh check 2>&1 | grep -q \"T-001-01 dipende da T-002-01, che è in un'altra corsia\""
sed -i.bak 's/^depends_on:.*/depends_on: T-003-01,T-000-01/' "$f1" && rm -f "$f1.bak"
t "una corsia può dipendere dalla corrente" bash tools/task.sh check
git checkout -q -- tasks
cd "$HERE"
echo "Identità persona/agente@macchina e commit di metadati senza CI"
IR="$T/ident.git"; IX="$T/ident-x"
git init -q --bare "$IR"; git -C "$IR" symbolic-ref HEAD refs/heads/develop
git clone -q "$IR" "$IX" 2>/dev/null
g "$IX" config user.name ada; g "$IX" config user.email ada@x.it
g "$IX" switch -q -c develop; echo "# id" > "$IX/README.md"; g "$IX" add -A; g "$IX" commit -qm init; g "$IX" push -q -u origin develop 2>/dev/null
bash "$HERE/install.sh" --ci github --spec-engine legacy "$IX" >/dev/null; g "$IX" add -A; g "$IX" commit -qm taskflow; g "$IX" push -q
cd "$IX"
bash tools/task.sh new-spec "Identità" >/dev/null
for n in 1 2 3 4 5 6 7 8 9; do bash tools/task.sh new-task SPEC-000 "Task $n" >/dev/null; done
g "$IX" add specs tasks; g "$IX" commit -qm spec; g "$IX" push -q
bash tools/task.sh freeze SPEC-000 >/dev/null
own() { awk '/^---/{n++} n==1 && /^owner:/{sub(/^owner:[ ]*/,""); print; exit}' tasks/SPEC-000/T-000-0$1-*.md; }
t "freeze pushato da solo ha [skip ci]" bash -c "git log -1 --format=%s | grep -qF '[skip ci]'"
TASKFLOW_PERSON=ada TASKFLOW_AGENT=claude TASKFLOW_MACHINE=mac bash tools/task.sh claim T-000-01 --no-branch >/dev/null
t "owner persona/agente@macchina" test "$(own 1)" = "ada/claude@mac"
t "claim pushato da solo ha [skip ci]" bash -c "git log -1 --format=%s | grep -qF 'claim by ada/claude@mac [skip ci]'"
TASKFLOW_PERSON=ada TASKFLOW_MACHINE=Dell bash tools/task.sh claim T-000-02 --no-branch >/dev/null
t "senza agente: persona@macchina, minuscolo" test "$(own 2)" = "ada@dell"
env -u TASKFLOW_MACHINE TASKFLOW_PERSON=ugo bash tools/task.sh claim T-000-03 --no-branch >/dev/null
HOSTN="$(hostname -s 2>/dev/null || hostname)"
t "macchina di default dall'hostname" bash -c "case '$(own 3)' in ugo@?*) exit 0;; ugo) [ -z '$HOSTN' ];; *) exit 1;; esac"
TASKFLOW_ME=persona-intera bash tools/task.sh claim T-000-04 --no-branch >/dev/null
t "TASKFLOW_ME impone l'owner per intero" test "$(own 4)" = "persona-intera"
TASKFLOW_ME=ada bash tools/task.sh claim T-000-05 --no-branch >/dev/null
t "mine riconosce il formato vecchio" bash -c "TASKFLOW_PERSON=ada TASKFLOW_MACHINE=mac bash tools/task.sh mine | grep -q T-000-05"
t "mine riconosce il formato nuovo" bash -c "TASKFLOW_PERSON=ada TASKFLOW_AGENT=claude TASKFLOW_MACHINE=mac bash tools/task.sh mine | grep -q T-000-01"
nt "un'altra persona non sospende il task in formato vecchio" env TASKFLOW_PERSON=bea TASKFLOW_MACHINE=mac bash tools/task.sh release T-000-05 --suspend "prova"
t "la stessa persona sospende il task in formato vecchio" env TASKFLOW_PERSON=ada TASKFLOW_MACHINE=mac bash tools/task.sh release T-000-05 --suspend "ripresa altrove"
echo "locale" >> README.md; g "$IX" commit -qam "commit locale non pushato"
TASKFLOW_PERSON=ada TASKFLOW_MACHINE=mac bash tools/task.sh claim T-000-06 --no-branch >/dev/null
t "nessun [skip ci] se il push porta anche altri commit" bash -c "! git log -1 --format=%s | grep -qF '[skip ci]' && git log -1 --format=%s | grep -q 'claim by'"
t "sospensione dello stesso owner" env TASKFLOW_PERSON=ada TASKFLOW_MACHINE=mac bash tools/task.sh release T-000-06 --suspend "x"
sed -i.bak 's/^SKIP_CI_META=1/SKIP_CI_META=0/' .taskflow && rm -f .taskflow.bak
t "con SKIP_CI_META=0 in .taskflow la prenotazione riesce" env TASKFLOW_ME=zoe bash tools/task.sh claim T-000-06 --no-branch
t "SKIP_CI_META=0 disattiva [skip ci]" bash -c "git log -1 --format=%s | grep -q 'claim by zoe' && ! git log -1 --format=%s | grep -qF '[skip ci]'"
g "$IX" checkout -q -- .taskflow
t "CI GitHub lanciabile a mano" grep -q "workflow_dispatch" .github/workflows/taskflow.yml
t "check accetta gli owner nuovi" bash tools/task.sh check
TASKFLOW_ME=ada@example.invalid bash tools/task.sh claim T-000-07 --no-branch >/dev/null
g "$IX" config user.name "ada@example.invalid"
t "owner storico con @ (git user.name) riconosciuto da mine" bash -c "env -u TASKFLOW_ME TASKFLOW_MACHINE=mac bash tools/task.sh mine | grep -q T-000-07"
g "$IX" config user.name "bea@example.invalid"
nt "un'altra persona non gestisce l'owner storico con @" env -u TASKFLOW_ME TASKFLOW_MACHINE=mac bash tools/task.sh release T-000-07 --suspend "no"
g "$IX" config user.name "ada@example.invalid"
t "la stessa persona gestisce l'owner storico con @" env -u TASKFLOW_ME TASKFLOW_MACHINE=mac bash tools/task.sh release T-000-07 --suspend "ripreso"
g "$IX" config user.name ada
TASKFLOW_ME=ada/codex@mac bash tools/task.sh claim T-000-08 --no-branch >/dev/null
nt "un owner nel formato nuovo non vale come nome storico" env -u TASKFLOW_ME TASKFLOW_MACHINE=dell bash tools/task.sh release T-000-08 --suspend "no"
g "$IX" config user.name "ada@example.invalid"
env -u TASKFLOW_ME TASKFLOW_MACHINE=dell bash tools/task.sh claim T-000-09 --no-branch >/dev/null
t "nome con @: identità completa, senza macchina aggiunta" test "$(own 9)" = "ada@example.invalid"
g "$IX" config user.name ada

echo "Postazione: pagina locale"
if command -v python3 >/dev/null; then
  cat > "$T/bv.py" <<'PY'
import subprocess, sys, time, urllib.request, urllib.error, json, ast, os, re
view, mode, folders = sys.argv[1], sys.argv[2], sys.argv[3:]
if mode == "stdlib":
    allowed = {"__future__","argparse","ast","base64","collections","concurrent.futures","contextlib","dataclasses","datetime","hashlib","html","http","http.server","json","os","pathlib","re","secrets","shlex","shutil","signal","socket","stat","subprocess","sys","tempfile","threading","time","typing","urllib.parse","urllib.request","webbrowser"}
    # Impact Explorer (SPEC-048): board-view importa i moduli impact_*.py che ha accanto; si controllano anche quelli.
    mods, todo, seen = set(), [view], set()
    while todo:
        path = todo.pop()
        if path in seen: continue
        seen.add(path); found = set()
        for n in ast.walk(ast.parse(open(path, encoding="utf-8").read())):
            if isinstance(n, ast.Import): found |= {a.name for a in n.names}
            elif isinstance(n, ast.ImportFrom) and n.module: found.add(n.module)
            elif isinstance(n, ast.ImportFrom): found |= {a.name for a in n.names}
        for name in found:
            local = os.path.join(os.path.dirname(view), name + ".py")
            if name.startswith("impact_") and os.path.isfile(local): todo.append(local)
            else: mods.add(name)
    assert len(seen) > 1 and mods <= allowed, mods - allowed
    sys.exit(0)
extra = ["--every", "5"] if mode == "every" else []
p = subprocess.Popen([sys.executable, view, "--port", "0"] + extra + folders, stdout=subprocess.PIPE, text=True)
try:
    url = p.stdout.readline().strip()
    assert url.startswith("http://127.0.0.1:"), url
    def get(path="/", method="GET", host=None):
        req = urllib.request.Request(url.rstrip("/") + path, method=method)
        if host: req.add_header("Host", host)
        try:
            with urllib.request.urlopen(req, timeout=90) as r: return r.status, r.read().decode()
        except urllib.error.HTTPError as e: return e.code, e.read().decode()
    code, page = get()
    if mode == "basic":
        assert code == 200 and "In corso" in page and "Lavorabili adesso" in page, code
        assert get(method="POST")[0] == 405 and get(method="DELETE")[0] == 405
        assert get(host="evil.example")[0] == 403
        # Niente più meta refresh: la pagina interroga /state-hash ogni --every secondi, tra 3 e 15 (render_page, BOARD_JS).
        assert 'data-poll-ms="15000"' in page
        script = re.search(r'<script src="([^"]+)"', page)
        assert script and "window.setInterval(check, pollMs)" in get(script.group(1))[1], script
        code, state = get("/state-hash")
        assert code == 200 and json.loads(state)["hash"], state
    elif mode == "every":
        assert 'data-poll-ms="5000"' in page
    elif mode == "multi":
        st = json.loads(get("/status.json")[1])
        assert len(st) == len(folders) and "data" in st[0] and "error" in st[-1], st
        # Un titolo per cartella (render_project); gli altri <h3> sono sezioni interne al progetto.
        names = [os.path.basename(f) for f in folders]
        titles = re.findall(r"<h3>(?:<span>)?([^<]*)</", page)
        assert [t for t in titles if t in names] == names, titles
    elif mode == "escape":
        assert "<script>alert(1)</script>" not in page and "&lt;script&gt;alert(1)&lt;/script&gt;" in page
finally:
    p.terminate(); p.wait(5)
PY
  BV="$HERE/scaffold/common/tools/board-view.py"
  cd "$BY"
  t "pagina: solo 127.0.0.1, GET, 405 per gli altri metodi, 403 per altri host, data-poll-ms 15000 con --every predefinito (20, limitato a 15)" python3 "$T/bv.py" "$BV" basic "$BY"
  t "pagina: intervallo di aggiornamento configurabile" python3 "$T/bv.py" "$BV" every "$BY"
  mkdir -p "$T/non-flusso"
  t "pagina: più cartelle, e una senza flusso non rompe la pagina" python3 "$T/bv.py" "$BV" multi "$BY" "$BX" "$T/non-flusso"
  cd "$BX"; sed -i.bak 's/^title: Primo$/title: Primo <script>alert(1)<\/script>/' tasks/SPEC-000/T-000-01-*.md && rm -f tasks/SPEC-000/*.bak
  g "$BX" commit -qam "titolo con markup" --no-verify; g "$BX" push -q
  cd "$BY"
  t "pagina: il testo dei task resta testo" python3 "$T/bv.py" "$BV" escape "$BY"
  t "pagina: solo libreria standard" python3 "$T/bv.py" "$BV" stdlib
  for bad in 2.5 nan inf 0 3601; do
    nt "pagina: --every $bad rifiutato all'avvio" python3 "$BV" --port 0 --every "$bad" "$BY"
  done
  t "installer copia board-view.py" test -f "$A/tools/board-view.py"
else
  echo "  (python3 assente: test della pagina saltati)"
fi

echo
echo "Gate di integrazione: credenziali di prova e referto sul merge effettivo"
GR="$T/gates.git"; GC="$T/gates-control"; GW="$T/gates-worker"; GP="$T/gates-peer"
git init -q --bare "$GR"
git -C "$GR" symbolic-ref HEAD refs/heads/develop
git clone -q "$GR" "$GC" 2>/dev/null
g "$GC" config user.name controllo; g "$GC" config user.email controllo@x.it
cd "$GC"
t "installazione per i gate agentici" bash "$HERE/install.sh" --agentic --ci none --spec-engine legacy "$GC"
printf '\nORCHESTRATOR_ID=orchestratore@fixture\nHUMAN_ID=persona@fixture\n' >> .taskflow
printf 'base iniziale\n' > base.txt
git symbolic-ref HEAD refs/heads/develop
git add -A; git commit -qm setup
git push -qu origin develop
bash tools/task.sh new-spec "Gate integrazione" >/dev/null
bash tools/task.sh new-task SPEC-000 "Lavoro protetto" >/dev/null

# Il banco di prova inietta il ruolo che sul remoto reale deriva dalla credenziale
# autenticata. L'hook ignora TASKFLOW_ME e autore del commit.
cat > "$GR/hooks/pre-receive" <<'GATE'
#!/usr/bin/env bash
while read -r old new ref; do
  case "$ref:${TASKFLOW_TEST_CREDENTIAL:-}" in
    refs/heads/main:persona|refs/heads/develop:persona|refs/heads/task/T-000-01-lavoro-protetto:worker) ;;
    refs/heads/develop:orchestratore)
      # La policy della fixture riconosce il freeze dai contenuti, anche via git push.
      for path in $(git diff --name-only "$old" "$new" -- specs); do
        before="$(git show "$old:$path" 2>/dev/null | sed -n 's/^status: //p' | head -1)"
        after="$(git show "$new:$path" 2>/dev/null | sed -n 's/^status: //p' | head -1)"
        if [ "$before" != frozen ] && [ "$after" = frozen ]; then
          echo "freeze riservato alla credenziale umana" >&2
          exit 1
        fi
      done ;;
    *) echo "credenziale rifiutata per $ref" >&2; exit 1 ;;
  esac
done
GATE
chmod +x "$GR/hooks/pre-receive"
nt "freeze agentico richiede la persona configurata" env TASKFLOW_ME=orchestratore@fixture TASKFLOW_TEST_CREDENTIAL=orchestratore bash tools/task.sh freeze SPEC-000
nt "la policy remota respinge il freeze con credenziale agentica anche con etichetta umana" env TASKFLOW_ME=persona@fixture TASKFLOW_TEST_CREDENTIAL=orchestratore bash tools/task.sh freeze SPEC-000
t "la persona esegue esplicitamente il freeze" env TASKFLOW_ME=persona@fixture TASKFLOW_TEST_CREDENTIAL=persona bash tools/task.sh freeze SPEC-000
t "prenotazione registrata dal checkout di controllo" env TASKFLOW_ME=worker@fixture TASKFLOW_TEST_CREDENTIAL=orchestratore bash tools/task.sh claim T-000-01
t "checkout di controllo crea la worktree e registra il preflight" env TASKFLOW_ME=worker@fixture TASKFLOW_TEST_CREDENTIAL=orchestratore bash tools/task.sh worktree T-000-01 "$GW"
cd "$GW"
printf 'lavoro del worker\n' > feature.txt
git add feature.txt; git commit -qm lavoro
GATE_SHA="$(git rev-parse HEAD)"
nt "il remoto rifiuta al worker un push diretto su develop anche con etichetta orchestratore" env TASKFLOW_ME=orchestratore@fixture TASKFLOW_TEST_CREDENTIAL=worker git push origin HEAD:develop
t "la credenziale del worker pubblica sul suo ramo" env TASKFLOW_ME=worker@fixture TASKFLOW_TEST_CREDENTIAL=worker bash tools/task.sh submit T-000-01

mkdir "$T/gates-review-src" "$T/gates-review-tmp"
git archive "$GATE_SHA" | tar -xf - -C "$T/gates-review-src"
chmod -R a-w "$T/gates-review-src"
if [ "$(id -u)" != 0 ]; then
  nt "il revisore non scrive nel sorgente reso di sola lettura" touch "$T/gates-review-src/nuovo"
else
  t "il sorgente di revisione è privo dei permessi di scrittura" bash -c 'test -z "$(find "$1" -perm -200 -print -quit)"' _ "$T/gates-review-src"
fi
t "il revisore scrive le evidenze nell’area temporanea" touch "$T/gates-review-tmp/evidenza"
chmod -R u+w "$T/gates-review-src"

cd "$GC"
GATE_FORK="$(git merge-base "$GATE_SHA" HEAD)"
printf 'base cambiata\n' > base.txt
git add base.txt; git commit -qm "aggiorna la base prima di deliver"
TASKFLOW_TEST_CREDENTIAL=persona git push -q origin develop
GC="$T/gates-fresh"
git clone -q --no-local --single-branch --branch develop "$GR" "$GC"
cd "$GC"
git config user.name controllo; git config user.email controllo@x.it
bash tools/task.sh install-hooks >/dev/null
nt "il clone di controllo non ha ancora il commit del worker" git cat-file -e "$GATE_SHA^{commit}"
t "l’orchestratore recupera e registra la consegna" env TASKFLOW_ME=orchestratore@fixture TASKFLOW_TEST_CREDENTIAL=orchestratore bash tools/task.sh deliver T-000-01 "$GATE_SHA" worker@fixture "Prova del worker"
t "deliver registra la base comune del commit del worker" grep -Fxq "delivery_base: $GATE_FORK" tasks/SPEC-000/T-000-01-lavoro-protetto.md
write_review_report "$REPORT" T-000-01 1 "$GATE_SHA" reviewer@fixture passato
nt "il revisore restituisce il referto senza registrarlo" env TASKFLOW_ME=reviewer@fixture TASKFLOW_TEST_CREDENTIAL=reviewer bash tools/task.sh review T-000-01 --report "$REPORT"
t "l’orchestratore registra il referto indipendente" env TASKFLOW_ME=orchestratore@fixture TASKFLOW_TEST_CREDENTIAL=orchestratore bash tools/task.sh review T-000-01 --report "$REPORT"
nt "il worker non può eseguire finish" env TASKFLOW_ME=worker@fixture TASKFLOW_TEST_CREDENTIAL=worker bash tools/task.sh finish T-000-01
nt "il revisore non può eseguire finish" env TASKFLOW_ME=reviewer@fixture TASKFLOW_TEST_CREDENTIAL=reviewer bash tools/task.sh finish T-000-01

GATE_REPORT=reviews/T-000-01/round-1.json
write_review_report "$GATE_REPORT" T-000-01 1 "$GATE_SHA" reviewer@fixture fallito
git add "$GATE_REPORT"; git commit -qm "fixture: referto incompatibile"
TASKFLOW_TEST_CREDENTIAL=persona git push -q origin develop
nt "finish rivalida il referto versionato anche se lo SHA è approvato nei metadati" env TASKFLOW_ME=orchestratore@fixture TASKFLOW_TEST_CREDENTIAL=orchestratore bash tools/task.sh finish T-000-01
cp "$REPORT" "$GATE_REPORT"
git add "$GATE_REPORT"; git commit -qm "ripristina referto"
TASKFLOW_TEST_CREDENTIAL=persona git push -q origin develop
t "una base applicativa cambiata prima di deliver richiede --verify dopo approve" env TASKFLOW_ME=orchestratore@fixture TASKFLOW_TEST_CREDENTIAL=orchestratore bash -c '
  output="$(bash tools/task.sh finish T-000-01 2>&1)" && exit 1
  grep -Fq "la base applicativa è cambiata" <<<"$output" &&
  grep -Fq -- "--verify" <<<"$output"
'
GATE_BEFORE="$(git rev-parse HEAD)"
nt "fallimento delle prove mirate annulla il merge" env TASKFLOW_ME=orchestratore@fixture TASKFLOW_TEST_CREDENTIAL=orchestratore bash tools/task.sh finish T-000-01 --verify false
t "una verifica che sporca un file tracciato viene rifiutata" env TASKFLOW_ME=orchestratore@fixture TASKFLOW_TEST_CREDENTIAL=orchestratore bash -c '
  output="$(bash tools/task.sh finish T-000-01 --verify bash -c "echo alterato >> feature.txt" 2>&1)" && exit 1
  grep -Fq "checkout modificato durante la verifica" <<<"$output"
'
t "nessun codice o done entra dopo un fallimento" bash -c '
  [ "$(git rev-parse HEAD)" = "$1" ] && [ -z "$(git status --porcelain)" ] &&
  [ ! -e feature.txt ] && grep -qx "status: in-review" tasks/SPEC-000/T-000-01-*.md
' _ "$GATE_BEFORE"
t "T-010-04 AC-2: finish elenca i file non tracciati lasciati da --verify" env TASKFLOW_ME=orchestratore@fixture TASKFLOW_TEST_CREDENTIAL=orchestratore bash -c '
  output="$(bash tools/task.sh finish T-000-01 --verify bash -c "touch scarto-uno.tmp scarto-due.tmp" 2>&1)" && { rm -f scarto-*.tmp; exit 1; }
  rm -f scarto-*.tmp
  grep -Fq "file non tracciati" <<<"$output" && grep -Fq "scarto-uno.tmp" <<<"$output" && grep -Fq "scarto-due.tmp" <<<"$output" &&
  [ -z "$(git status --porcelain)" ]
'

git clone -q "$GR" "$GP"
g "$GP" config user.name concorrente; g "$GP" config user.email concorrente@x.it
printf 'base concorrente\n' > "$GP/race.txt"
g "$GP" add race.txt; g "$GP" commit -qm concorrenza
GATE_BIN="$T/gates-bin"; mkdir "$GATE_BIN"
export TASKFLOW_GATE_GIT="$(command -v git)" TASKFLOW_GATE_DIR="$T" TASKFLOW_GATE_PEER="$GP"
cat > "$GATE_BIN/git" <<'RACE'
#!/usr/bin/env bash
set -eu
if [ "$1" = push ] && [ ! -e "$TASKFLOW_GATE_DIR/race-started" ]; then
  touch "$TASKFLOW_GATE_DIR/race-started"
  TASKFLOW_TEST_CREDENTIAL=persona "$TASKFLOW_GATE_GIT" -C "$TASKFLOW_GATE_PEER" push -q origin develop
fi
exec "$TASKFLOW_GATE_GIT" "$@"
RACE
chmod +x "$GATE_BIN/git"
t "finish autorizzato ripete il merge e la prova dopo una corsa sul push" env PATH="$GATE_BIN:$PATH" TASKFLOW_ME=orchestratore@fixture TASKFLOW_TEST_CREDENTIAL=orchestratore bash tools/task.sh finish T-000-01 --verify bash -c '
  grep -qx "base cambiata" base.txt && grep -qx "lavoro del worker" feature.txt || exit 1
  if [ -e race.txt ]; then echo combinazione-concorrente; else echo combinazione-iniziale; fi >> "$1"
' _ "$T/gates-evidence"
t "le prove mirate vedono entrambe le combinazioni effettive" bash -c '
  printf "combinazione-iniziale\ncombinazione-concorrente\n" | cmp - "$1"
' _ "$T/gates-evidence"
t "il remoto riceve stato done e codice nello stesso merge" bash -c '
  [ "$(git -C "$1" rev-parse "$(git -C "$1" log --first-parent --merges -1 --format=%H develop)^2")" = "$2" ] &&
  git -C "$1" show develop:feature.txt | grep -qx "lavoro del worker" &&
  git -C "$1" show develop:tasks/SPEC-000/T-000-01-lavoro-protetto.md | grep -qx "status: done"
' _ "$GR" "$GATE_SHA"
for actor in worker reviewer orchestratore; do
  nt "la credenziale $actor non può pubblicare su main" env TASKFLOW_TEST_CREDENTIAL="$actor" git push origin HEAD:main
done
t "solo la persona pubblica su main nella fixture" env TASKFLOW_TEST_CREDENTIAL=persona git push origin HEAD:main

echo "Corsie: integrazione agentica su ramo futuro"
cat > "$T/corsia-futura.sh" <<'LANE_TEST'
#!/usr/bin/env bash
set -euo pipefail
here="$1"; sandbox="$2"; mode="$3"
repo="$sandbox/repo"; bare="$sandbox/remote"; peer="$sandbox/peer"
mkdir "$sandbox"
if [ "$mode" = remoto ]; then
  git init -q --bare "$bare"
  git -C "$bare" symbolic-ref HEAD refs/heads/develop
  git clone -q "$bare" "$repo" 2>/dev/null
  install_args=(--agentic --ci none)
else
  git init -q "$repo"
  git -C "$repo" symbolic-ref HEAD refs/heads/develop
  install_args=(--local --agentic --ci none)
fi
cd "$repo"
git config user.name "Collaudo corsia"
git config user.email corsia@example.invalid
bash "$here/install.sh" "${install_args[@]}" --spec-engine legacy "$repo" >/dev/null
printf '\nORCHESTRATOR_ID=org@fixture\nHUMAN_ID=andrea@fixture\n' >> .taskflow
printf 'base\n' > app.txt
git add .
git commit -qm init
if [ "$mode" = remoto ]; then git push -qu origin develop; fi
worker() { TASKFLOW_ME=worker@fixture bash tools/task.sh "$@"; }
control() { TASKFLOW_ME=org@fixture bash tools/task.sh "$@"; }
human() { TASKFLOW_ME=andrea@fixture bash tools/task.sh "$@"; }
rejects() { if "$@" >"$sandbox/rejected" 2>&1; then echo "Doveva essere rifiutato: $*" >&2; exit 1; fi; }
worker new-spec "Evolutiva" >/dev/null
worker new-task SPEC-000 "Prima parte" >/dev/null
worker new-task SPEC-000 "Seconda parte" --depends T-000-01 >/dev/null
# In remoto new-spec e new-task hanno già committato e pushato (SPEC-030); in locale restano da committare.
if [ "$mode" != remoto ]; then git add specs tasks; git commit -qm spec; fi
human freeze SPEC-000 --target futura >/dev/null
lane=lane/SPEC-000-evolutiva
lane_ref="refs/heads/$lane"
if [ "$mode" = remoto ]; then
  git fetch -q origin "$lane"
  lane_ref="refs/remotes/origin/$lane"
fi
lane_edit() {
  local scratch="$sandbox/edit" ref
  git worktree add --detach -q "$scratch" "$lane_ref"
  printf '%s\n' "$2" > "$scratch/$1"
  git -C "$scratch" add -- "$1"
  git -C "$scratch" commit -qm "Modifica della corsia"
  ref="$(git -C "$scratch" rev-parse HEAD)"
  git worktree remove "$scratch"
  if [ "$mode" = remoto ]; then git push -q origin "$ref:refs/heads/$lane"
  else git update-ref "$lane_ref" "$ref"; fi
}
lane_edit base-di-corsia.txt "solo corsia"
if [ "$mode" = remoto ]; then
  git clone -q "$bare" "$peer"
  git -C "$peer" config user.name "Collaudo corrente"
  git -C "$peer" config user.email corrente@example.invalid
  (
    cd "$peer"
    ordinary="$(bash tools/task.sh available)"
    ! grep -q '^T-000-01 ' <<<"$ordinary" || exit 1
    future="$(bash tools/task.sh available --lane futura)"
    grep -q '^T-000-01 .*\[corsia: futura\]' <<<"$future"
    printf 'corrente\n' > develop-only.txt
    git add -- develop-only.txt
    git commit -qm "Evoluzione corrente dal secondo clone"
    git push -q origin develop
  )
  git pull -q --ff-only origin develop
else
  printf 'corrente\n' > develop-only.txt
  git add -- develop-only.txt
  git commit -qm "Evoluzione corrente"
fi
develop_before="$(git rev-parse HEAD)"
lane_before="$(git rev-parse "$lane_ref")"
worker claim T-000-01 >/dev/null
worker worktree T-000-01 "$sandbox/prima" >/dev/null
[ "$(git -C "$sandbox/prima" rev-parse HEAD)" = "$lane_before" ]
test -f "$sandbox/prima/base-di-corsia.txt"
test ! -e "$sandbox/prima/develop-only.txt"

if [ "$mode" = remoto ]; then
  (
    cd "$peer"
    git pull -q --ff-only origin develop
    printf 'avanzamento concorrente\n' > durante-lavoro.txt
    git add -- durante-lavoro.txt
    git commit -qm "Develop avanza dopo l'apertura della worktree"
    git push -q origin develop
  )
  git pull -q --ff-only origin develop
  develop_before="$(git rev-parse HEAD)"
  test ! -e "$sandbox/prima/durante-lavoro.txt"
fi


ship() {
  local id="$1" alt="$2" filename="$3" sha
  (
    cd "$alt"
    printf 'evolutiva\n' > "$filename"
    git add -- "$filename"
    git commit -qm "$id: modifica in corsia"
    worker submit "$id" >/dev/null
  )
  sha="$(git -C "$alt" rev-parse HEAD)"
  control deliver "$id" "$sha" worker@fixture "Verifica mirata" >/dev/null
  printf '{"task":"%s","round":1,"sha":"%s","reviewer":"reviewer@fixture","verdict":"approve","criteria":[{"id":"AC-1","outcome":"passato","evidence":"codice corretto"},{"id":"AC-2","outcome":"passato","evidence":"prova eseguita"}]}\n' "$id" "$sha" > "$sandbox/report.json"
  control review "$id" --report "$sandbox/report.json" >/dev/null
}
ship T-000-01 "$sandbox/prima" futuro.txt
grep -Fxq "delivery_base: $lane_before" tasks/SPEC-000/T-000-01-prima-parte.md
lane_edit allineamento.txt "nuovi input"
rejects control finish T-000-01
grep -Fq 'base applicativa è cambiata' "$sandbox/rejected"
if [ "$mode" = remoto ]; then
  lane_now="$(git -C "$bare" rev-parse "refs/heads/$lane")"
  base_now="$(git -C "$bare" rev-parse develop)"
  cat > "$bare/hooks/pre-receive" <<'REJECT'
#!/usr/bin/env bash
while read -r old new ref; do
  if [ "${REJECT_CONTROL:-0}:$ref" = "1:refs/heads/develop" ]; then exit 1; fi
done
REJECT
  chmod +x "$bare/hooks/pre-receive"
  REJECT_CONTROL=1 rejects control finish T-000-01 --verify true
  [ "$(git -C "$bare" rev-parse "refs/heads/$lane")" = "$lane_now" ]
  [ "$(git -C "$bare" rev-parse develop)" = "$base_now" ]
fi
control finish T-000-01 --verify bash -c 'test -f futuro.txt && test -f allineamento.txt && test ! -e develop-only.txt' >/dev/null
grep -Fxq 'status: done' tasks/SPEC-000/T-000-01-prima-parte.md
git show "$lane_ref:futuro.txt" | grep -Fxq evolutiva
test ! -e futuro.txt
worker claim T-000-02 >/dev/null
worker worktree T-000-02 "$sandbox/seconda" >/dev/null
[ "$(git -C "$sandbox/seconda" rev-parse HEAD)" = "$(git rev-parse "$lane_ref")" ]
test -f "$sandbox/seconda/futuro.txt"
ship T-000-02 "$sandbox/seconda" altro.txt
second_sha="$(git -C "$sandbox/seconda" rev-parse HEAD)"
control finish T-000-02 >/dev/null
test ! -e "$sandbox/seconda"
grep -Fxq 'status: done' tasks/SPEC-000/T-000-02-seconda-parte.md
grep -Fxq 'status: ready' specs/SPEC-000-evolutiva.md
test -f docs/retrospettive/SPEC-000.md
head -1 docs/retrospettive/SPEC-000.md | grep -Fq 'retrospettiva in bozza'
test "$(grep -cF '[SPEC-000](SPEC-000.md)' docs/retrospettive/README.md)" = 1
git diff --quiet "$develop_before" HEAD -- app.txt develop-only.txt futuro.txt altro.txt allineamento.txt base-di-corsia.txt
git show "$lane_ref:altro.txt" | grep -Fxq evolutiva
! git merge-base --is-ancestor "$second_sha" HEAD
[ -z "$(git status --porcelain)" ]

board_branch() {
  bash tools/task.sh board --json | python3 -c '
import json, sys
doc = json.load(sys.stdin)
lane = next(item for item in doc["lanes"] if item["name"] == "futura")
behind, conflict = int(sys.argv[1]), sys.argv[2] == "true"
assert lane["indietro_di"] == behind and lane["conflitto_previsto"] is conflict, lane
assert lane["branches"] == [{
    "spec": "SPEC-000", "branch": "lane/SPEC-000-evolutiva",
    "indietro_di": behind, "conflitto_previsto": conflict,
}], lane
' "$1" "$2"
}
rejects control lane-sync SPEC-999
previous_lane="$(git rev-parse "$lane_ref")"
source="$(git rev-parse HEAD)"
checkouts="$(git worktree list --porcelain)"
board_branch "$(git rev-list --count "$previous_lane..$source")" false
control lane-sync SPEC-000 >/dev/null
synced="$(git rev-parse "$lane_ref")"
[ "$(git rev-parse "$synced^1")" = "$previous_lane" ]
[ "$(git rev-parse "$synced^2")" = "$source" ]
git show "$synced:develop-only.txt" | grep -Fxq corrente
git show "$synced:altro.txt" | grep -Fxq evolutiva
[ "$(git rev-parse HEAD)" = "$source" ]
[ "$(git worktree list --porcelain)" = "$checkouts" ]
board_branch 0 false
control lane-sync SPEC-000 | grep -Fq 'già allineato'
[ "$(git rev-parse "$lane_ref")" = "$synced" ]

lane_edit app.txt "modifica in corsia"
printf 'modifica corrente\n' > app.txt
git add -- app.txt
git commit -qm "Modifica corrente sovrapposta"
if [ "$mode" = remoto ]; then git push -q; fi
previous_lane="$(git rev-parse "$lane_ref")"
source="$(git rev-parse HEAD)"
checkouts="$(git worktree list --porcelain)"
board_branch 1 true
rejects control lane-sync SPEC-000
grep -Fq 'merge non riuscito' "$sandbox/rejected"
[ "$(git rev-parse "$lane_ref")" = "$previous_lane" ]
[ "$(git rev-parse HEAD)" = "$source" ]
[ "$(git worktree list --porcelain)" = "$checkouts" ]
[ -z "$(git status --porcelain)" ]
if [ "$mode" = remoto ]; then
  [ "$(git -C "$bare" rev-parse "refs/heads/$lane")" = "$previous_lane" ]
  [ "$(git -C "$bare" rev-parse refs/heads/develop)" = "$source" ]
  (
    cd "$peer"
    git pull -q --ff-only origin develop
    grep -Fxq 'status: ready' specs/SPEC-000-evolutiva.md
    grep -Fxq 'status: done' tasks/SPEC-000/T-000-01-prima-parte.md
    grep -Fxq 'status: done' tasks/SPEC-000/T-000-02-seconda-parte.md
    test ! -e futuro.txt && test ! -e altro.txt
  )
  rejects human promote SPEC-000 --into develop
  grep -Fq 'è indietro' "$sandbox/rejected"

  # Risolvi la modifica concorrente sulla corsia e riallinea il suo ramo.
  lane_edit app.txt "modifica corrente"
  control lane-sync SPEC-000 >/dev/null
  promotion_tip="$(git rev-parse "$lane_ref")"
  human promote SPEC-000 --into develop >/dev/null
  promoted="$(git rev-parse HEAD)"
  [ "$(git rev-parse "$promoted^1")" = "$source" ]
  [ "$(git rev-parse "$promoted^2")" = "$promotion_tip" ]
  (
    cd "$peer"
    git pull -q --ff-only origin develop
    [ "$(git rev-parse HEAD)" = "$promoted" ]
    grep -Fxq 'status: done' specs/SPEC-000-evolutiva.md
    grep -Fxq 'target: corrente' specs/SPEC-000-evolutiva.md
    grep -Fxq corrente develop-only.txt
    grep -Fxq 'avanzamento concorrente' durante-lavoro.txt
    grep -Fxq 'modifica corrente' app.txt
    grep -Fxq evolutiva futuro.txt
    grep -Fxq evolutiva altro.txt
  )
fi

LANE_TEST
# Queste fixture eseguono l’intero ciclo Git di più task e cloni.
lane_timeout="$TO"
if [ -n "$TO" ]; then TO="${TO% *} 90"; fi
t "corsia futura remota: integrazione atomica, lane-sync, conflitto e divergenza" \
  bash "$T/corsia-futura.sh" "$HERE" "$T/corsia-remota" remoto
t "corsia futura locale: integrazione dedicata, lane-sync, conflitto e divergenza" \
  bash "$T/corsia-futura.sh" "$HERE" "$T/corsia-locale" locale
TO="$lane_timeout"

echo "Corsie: promozione con gate umano"
cat > "$T/promote.sh" <<'PROMOTE_TEST'
#!/usr/bin/env bash
set -euo pipefail
here="$1"; sandbox="$2"; mode="$3"
repo="$sandbox/repo"; bare="$sandbox/remote"
mkdir "$sandbox"
if [ "$mode" = remoto ]; then
  git init -q --bare "$bare"
  git -C "$bare" symbolic-ref HEAD refs/heads/develop
  git clone -q "$bare" "$repo" 2>/dev/null
  install_args=(--agentic --ci none)
  destination=release/2.0
  prefix=refs/remotes/origin
else
  git init -q "$repo"
  git -C "$repo" symbolic-ref HEAD refs/heads/develop
  install_args=(--local --agentic --ci none)
  destination=develop
  prefix=refs/heads
fi
cd "$repo"
git config user.name "Collaudo promozione"
git config user.email collaudo@example.invalid
bash "$here/install.sh" "${install_args[@]}" --spec-engine legacy "$repo" >/dev/null
printf '\nHUMAN_ID=andrea@fixture\n' >> .taskflow
printf 'base\n' > app.txt
git add .
git commit -qm init
if [ "$mode" = remoto ]; then git push -qu origin develop; fi
human() { TASKFLOW_ME=andrea@fixture bash tools/task.sh "$@"; }
rejects() { if "$@" > "$sandbox/rejected" 2>&1; then echo "Doveva essere rifiutato: $*" >&2; exit 1; fi; }
human new-spec "Promozione" >/dev/null
human new-task SPEC-000 "Lavoro futuro" >/dev/null
# In remoto new-spec e new-task hanno già committato e pushato (SPEC-030); in locale restano da committare.
if [ "$mode" != remoto ]; then git add -- specs tasks; git commit -qm spec; fi
human freeze SPEC-000 --target futura >/dev/null
lane=lane/SPEC-000-promozione
spec=specs/SPEC-000-promozione.md
task=tasks/SPEC-000/T-000-01-lavoro-futuro.md
if [ "$mode" = remoto ]; then
  git push -q origin "HEAD:refs/heads/$destination"
fi
rejects env TASKFLOW_ME=andrea/codex@fixture bash tools/task.sh promote SPEC-000 --into "$destination"
grep -Fq 'persona senza /agente' "$sandbox/rejected"
rejects env TASKFLOW_ME=altra@fixture bash tools/task.sh promote SPEC-000 --into "$destination"
grep -Fq 'riservata al ruolo persona' "$sandbox/rejected"
rejects human promote SPEC-000 --into main
grep -Fq 'Destinazione' "$sandbox/rejected"
rejects human promote SPEC-000 --into "$destination"
grep -Fq 'deve essere done' "$sandbox/rejected"
sed -i.bak 's/^status: todo$/status: done/' "$task"
sed -i.bak 's/^status: frozen$/status: ready/' "$spec"
rm -f "$task.bak" "$spec.bak"
git add -- "$task" "$spec"
git commit -qm 'Task pronto nella fixture'
if [ "$mode" = remoto ]; then git push -q; fi
rejects human promote SPEC-000 --into "$destination"
grep -Fq 'è indietro' "$sandbox/rejected"
human lane-sync SPEC-000 >/dev/null
git worktree add -q --detach "$sandbox/lane" "$prefix/$lane"
printf 'evolutiva\n' > "$sandbox/lane/futura.txt"
git -C "$sandbox/lane" add -- futura.txt
git -C "$sandbox/lane" commit -qm 'Codice della corsia'
lane_tip="$(git -C "$sandbox/lane" rev-parse HEAD)"
git worktree remove "$sandbox/lane"
if [ "$mode" = remoto ]; then
  git push -q origin "$lane_tip:refs/heads/$lane"
  # Il ramo di rilascio parte da una spec ancora frozen e ha lavoro proprio.
  git worktree add -q --detach "$sandbox/release" "$prefix/$destination"
  printf 'rilascio\n' > "$sandbox/release/release.txt"
  git -C "$sandbox/release" add -- release.txt
  git -C "$sandbox/release" commit -qm 'Codice proprio del rilascio'
  git -C "$sandbox/release" push -q origin "HEAD:refs/heads/$destination"
  git worktree remove "$sandbox/release"
else
  git update-ref "$prefix/$lane" "$lane_tip"
fi
develop_before="$(git rev-parse HEAD)"
target_before="$(git rev-parse "$prefix/$destination")"
checkouts="$(git worktree list --porcelain)"
if [ "$mode" = remoto ]; then
  cat > "$bare/hooks/pre-receive" <<'REJECT'
#!/usr/bin/env bash
while read -r old new ref; do
  if [ "${REJECT_RELEASE:-0}:$ref" = "1:refs/heads/release/2.0" ]; then exit 1; fi
done
REJECT
  chmod +x "$bare/hooks/pre-receive"
  REJECT_RELEASE=1 rejects human promote SPEC-000 --into "$destination"
  grep -Fq 'Pubblicazione della promozione rifiutata' "$sandbox/rejected"
  [ "$(git -C "$bare" rev-parse refs/heads/develop)" = "$develop_before" ]
  [ "$(git -C "$bare" rev-parse "refs/heads/$destination")" = "$target_before" ]
fi
human promote SPEC-000 --into "$destination"
result="$(git rev-parse "$prefix/$destination")"
[ "$(git rev-parse "$result^1")" = "$target_before" ]
[ "$(git rev-parse "$result^2")" = "$lane_tip" ]
[ "$(git rev-parse "$prefix/$lane")" = "$lane_tip" ]
git show "$result:futura.txt" | grep -Fxq evolutiva
git show "$result:$spec" | grep -Fxq 'target: corrente'
grep -Fxq 'target: corrente' "$spec"
grep -Fxq 'status: done' "$spec"
grep -Fq "promote $lane verso $destination" "$spec"
if [ "$mode" = remoto ]; then
  test ! -e futura.txt
  git show "$result:release.txt" | grep -Fxq rilascio
  [ "$(git rev-parse HEAD^1)" = "$develop_before" ]
else
  grep -Fxq evolutiva futura.txt
fi
[ "$(git worktree list --porcelain | sed '/^HEAD /d')" = "$(printf '%s\n' "$checkouts" | sed '/^HEAD /d')" ]
[ -z "$(git status --porcelain)" ]
rejects human promote SPEC-000 --into "$destination"
PROMOTE_TEST
t "promote locale integra sul ramo base e conserva la corsia" \
  bash "$T/promote.sh" "$HERE" "$T/promote-locale" locale
t "promote remoto integra su release e pubblica i metadati in modo atomico" \
  bash "$T/promote.sh" "$HERE" "$T/promote-remoto" remoto

echo "Metriche della retrospettiva"
RETRO="$T/retro"
RETRO_FIXTURE="$HERE/tests/fixtures/retro-log"
mkdir "$RETRO"
git -C "$RETRO" init -q
git -C "$RETRO" symbolic-ref HEAD refs/heads/develop
git -C "$RETRO" config user.name Fixture
git -C "$RETRO" config user.email fixture@example.invalid
cp -R "$RETRO_FIXTURE/specs" "$RETRO_FIXTURE/tasks" "$RETRO/"
git -C "$RETRO" add -- specs tasks
GIT_COMMITTER_DATE=2026-01-02T00:00:00Z git -C "$RETRO" commit -qm fixture
cd "$RETRO"
printf '\n- 2026-01-02T00:21Z — qualcuno — deliver non-committato — token=7000\n' >> tasks/SPEC-900/T-900-01-ripresa.md
t "retro legge dal ramo base, senza modificare il checkout" bash -c '
  before="$(git status --porcelain)"
  bash "$1" retro SPEC-900 --metrics > "$2" && test "$before" = "$(git status --porcelain)"
' _ "$HERE/tools/task.sh" "$T/retro.git.tsv"
t "retro separa lavoro, attese e spreco senza ricontare il preflight" python3 - "$T/retro.git.tsv" <<'PYRETROTEST'
import csv
import sys
with open(sys.argv[1]) as source:
    rows = {r["task"]: r for r in csv.DictReader(source, delimiter="\t")}
first = rows["T-900-01"]
expected = {
    "attivo_s": 540, "attesa_s": 540, "totale_s": 1080,
    "attesa_revisione_s": 180, "attesa_umana_s": 240, "rilavorazione_s": 300,
    "preflight_falliti_s": 20, "sessioni_abbandonate_s": 100, "sprecato_s": 420,
    "giri_respinti": 1, "preflight_falliti": 1, "sessioni_abbandonate": 1,
    "token": 40, "token_misure": 3, "token_mancanti": 1,
}
assert {key: int(first[key]) for key in expected} == expected, first
assert rows["T-900-02"]["token"] == "n/d", rows["T-900-02"]
assert rows["TOTALE"]["attesa_umana_s"] == "420", rows["TOTALE"]
assert rows["TOTALE"]["coordinamento_s"] == "n/d", rows["TOTALE"]
PYRETROTEST
t "retro accetta il TSV del pilota" bash -c '
  bash "$1" retro SPEC-900 --metrics --pilot "$2" > "$3"
' _ "$HERE/tools/task.sh" "$RETRO_FIXTURE/pilota.tsv" "$T/retro.pilota.tsv"
t "fixture TSV leggibili, con cause del nuovo esempio legate alle misure corrette" python3 - \
  "$HERE/tests/fixtures/pilota-metriche.tsv" "$RETRO_FIXTURE/pilota.tsv" "$T/retro.pilota.tsv" <<'PYRETROTEST'
import csv
import sys

def read(path, key):
    with open(path) as source:
        reader = csv.DictReader(source, delimiter="\t")
        rows = list(reader)
        assert all(None not in row and None not in row.values() for row in rows), path
        indexed = {row[key]: row for row in rows}
        assert len(rows) == len(indexed) and all(indexed), path
        return reader.fieldnames, indexed

header, old = read(sys.argv[1], "misura_id")
new_header, new = read(sys.argv[2], "misura_id")
assert header == new_header
for fixture in (old, new):
    assert all(r["causa_id"] == "NA" or r["causa_id"] in fixture for r in fixture.values())
for identifier, cause in (("verdetto", "revisore"), ("correzione", "verdetto"), ("riuso", "prova")):
    assert new[identifier]["causa_id"] == cause
    assert new[identifier]["task"] == new[cause]["task"]
assert new["riuso"]["sha"] == new["prova"]["sha"]
_, report = read(sys.argv[3], "task")
first, shared, cycle = (report[key] for key in ("T-900-01", "COORDINAMENTO_CICLO", "TOTALE"))
assert (first["attivo_s"], first["coordinamento_s"], first["token"], first["token_mancanti"]) == ("540", "45", "10", "1")
assert (shared["coordinamento_s"], cycle["coordinamento_s"], cycle["token"]) == ("30", "75", "12")
PYRETROTEST
nt "retro rifiuta una spec inesistente" bash "$HERE/tools/task.sh" retro SPEC-999 --metrics
nt "retro rifiuta un TSV senza le colonne richieste" bash "$HERE/tools/task.sh" retro SPEC-900 --metrics --pilot "$RETRO_FIXTURE/README.md"

echo "Bozza di retrospettiva e problemi ricorrenti"
git restore --source=HEAD -- tasks/SPEC-900/T-900-01-ripresa.md
mkdir -p agents .codex/skills/diagnosi-git docs/retrospettive reviews/T-900-02
printf '# Supporto Git\nSonda git.\n' > agents/git-support.md
printf '# Diagnosi Git\nDiagnosi git ricorrente.\n' > .codex/skills/diagnosi-git/SKILL.md
printf 'membro\truolo\tcapacità\noperatore-git\tworker\tgit\n' > team.tsv
for file in tasks/SPEC-900/T-900-*.md; do
  cat >> "$file" <<'RETRO_DRAFT'
- 2026-01-03T00:02Z — worker — preflight ko: manca git — durata_s=2
- 2026-01-03T00:03Z — worker — nota manuale=conferma-ambiente
RETRO_DRAFT
done
printf '%s\n' '- 2026-01-03T00:04Z — worker — preflight ko: manca node — durata_s=2' \
  '- 2026-01-03T00:05Z — revisore — review changes 1111111111111111111111111111111111111111 — categoria=cache-mancante' \
  >> tasks/SPEC-900/T-900-01-ripresa.md
printf '%s\n' '- 2026-01-03T00:05Z — revisore — review changes 2222222222222222222222222222222222222222 — giro 2 — revisore bea — reviews/T-900-02/round-2.json' \
  >> tasks/SPEC-900/T-900-02-approvato.md
printf '%s\n' '{"criteria":[{"outcome":"fallito","evidence":"categoria=cache-mancante Intervallo non riproducibile"}]}' \
  > reviews/T-900-02/round-2.json
git add -- tasks agents .codex/skills team.tsv reviews
git commit -qm "Evidenze ricorrenti"
printf '%s\n' '- 2026-01-03T00:06Z — revisore — review changes 3333333333333333333333333333333333333333 — giro 3 — revisore bea — reviews/T-900-02/round-3.json' \
  >> tasks/SPEC-900/T-900-02-approvato.md
git add -- tasks/SPEC-900/T-900-02-approvato.md
git commit -qm "Riferimento storico a un referto assente"
printf '# Indice\n\n- Una scheda precedente.\n' > docs/retrospettive/README.md
printf '# Decisioni\n\n- Un tema precedente.\n' > docs/decisioni.md
draft=docs/retrospettive/SPEC-900.md
t "retro produce bozza e aggiorna l'indice" bash "$HERE/tools/task.sh" retro SPEC-900 --pilot "$RETRO_FIXTURE/pilota.tsv"
t "retro ignora in silenzio un referto citato ma assente" bash -c '
  bash "$1" retro SPEC-900 >/dev/null 2>"$2" && test ! -s "$2"
' _ "$HERE/tools/task.sh" "$T/retro-missing-report.stderr"
t "bozza con metriche e tre ricorrenze, citazioni e riuso prima della creazione" python3 - "$draft" <<'PYDRAFT'
from pathlib import Path
import sys
doc = Path(sys.argv[1]).read_text()
assert "# Retrospettiva di SPEC-900 (bozza)" in doc and "| TOTALE |" in doc
assert "### Passo manuale · conferma-ambiente" in doc
assert "### Revisione · cache-mancante" in doc
assert "### Sonda · git" in doc and "### Sonda · node" not in doc
assert "T-900-01, riga" in doc and "T-900-02, giro 2" in doc
assert doc.count("Stato: aperta.") == 3
section = doc.split("### Sonda · git")[1]
assert "agents/git-support.md" in section and "diagnosi-git (skill Codex, progetto)" in section
assert "operatore-git (team.tsv)" in section
assert section.index("Riuso da verificare") < section.index("valuta una nuova skill")
PYDRAFT
t "retro conserva la decisione esistente e aggiunge un solo collegamento all'indice" bash -c '
  bash "$1" retro SPEC-900 >/dev/null &&
  test "$(grep -cF "[SPEC-900](SPEC-900.md)" docs/retrospettive/README.md)" = 1 &&
  grep -Fq "Una scheda precedente" docs/retrospettive/README.md &&
  test "$(cat docs/decisioni.md)" = "$(printf "# Decisioni\n\n- Un tema precedente.")"
' _ "$HERE/tools/task.sh"
printf '\n- Accolta retro:SPEC-900:sonda-git.\n' >> docs/decisioni.md
t "una decisione esplicita compare nella scheda senza essere applicata" bash -c '
  before="$(git rev-parse HEAD)"
  bash "$1" retro SPEC-900 >/dev/null && grep -Fq "Stato: decisione registrata." "$2" &&
    test "$(git rev-parse HEAD)" = "$before"
' _ "$HERE/tools/task.sh" "$draft"
printf '# Scheda curata a mano\n' > "$draft"
nt "retro conserva una scheda curata a mano" bash "$HERE/tools/task.sh" retro SPEC-900
t "la scheda curata a mano conserva il contenuto" grep -Fxq '# Scheda curata a mano' "$draft"

echo "Retrospettiva: misure per livello e modello"
mkdir -p tasks/SPEC-901
cat > specs/SPEC-901-modelli.md <<'MODEL_SPEC'
---
id: SPEC-901
status: done
---
MODEL_SPEC
cat > tasks/SPEC-901/T-901-01-cache.md <<'MODEL_TASK'
---
id: T-901-01
spec: SPEC-901
status: done
level: forte
---

## Log
- 2026-01-03T00:00Z — ada — claim (era todo)
- 2026-01-03T00:02Z — ada — deliver 1111111111111111111111111111111111111111 — token=100 — modello=mini
- 2026-01-03T00:03Z — bea — review changes 1111111111111111111111111111111111111111 — token=10 — modello=revisore
- 2026-01-03T00:03Z — bea — risalita livello: base → forte dopo review changes dello SHA 1111111111111111111111111111111111111111
- 2026-01-03T00:04Z — ada — claim (era changes-requested)
- 2026-01-03T00:05Z — ada — deliver 2222222222222222222222222222222222222222 — token=50 — modello=max
- 2026-01-03T00:06Z — bea — review approve 2222222222222222222222222222222222222222 — prove verdi
- 2026-01-03T00:07Z — ada — done
MODEL_TASK
git add -- specs/SPEC-901-modelli.md tasks/SPEC-901
git commit -qm "Fixture misure per modello"
t "retro separa le misure anche dopo la promozione da base a forte" bash -c '
  bash "$1" retro SPEC-901 --metrics > "$2"
' _ "$HERE/tools/task.sh" "$T/model.tsv"
t "token, tempo e rifiuto sono attribuiti ai modelli osservati" python3 - "$T/model.tsv" <<'PYMODEL'
import csv
import sys
with open(sys.argv[1]) as source:
    groups = {(r["livello"], r["modello"]): r for r in csv.DictReader(source, delimiter="\t")
              if r["task"] == "LIVELLO_MODELLO"}
def fields(level, model):
    row = groups[level, model]
    return tuple(row[key] for key in ("attivo_s", "token", "giri_respinti"))
assert fields("base", "mini") == ("120", "100", "1")
assert fields("base", "revisore") == ("n/d", "10", "0")
assert fields("forte", "max") == ("60", "50", "0")
assert fields("forte", "n/d") == ("n/d", "n/d", "0")
PYMODEL
t "il TSV del pilota aggiorna i token osservati per il modello" bash -c '
  bash "$1" retro SPEC-901 --metrics --pilot "$2" |
    awk -F "\t" '"'"'NR==1 {for(i=1;i<=NF;i++) n[$i]=i}
      $1=="LIVELLO_MODELLO" && $n["livello"]=="base" && $n["modello"]=="mini" {
        ok=($n["token"]==101 && $n["giri_respinti"]==1)
      } END{exit !ok}'"'"'
' _ "$HERE/tools/task.sh" "$RETRO_FIXTURE/modelli.tsv"
t "retro propone una decisione sulla soglia solo da una baseline comparabile" bash -c '
  set -e
  doc=docs/retrospettive/SPEC-901.md
  bash "$1" retro SPEC-901 >/dev/null
  if grep -Fq "Soglia del livello base" "$doc"; then exit 1; fi
  bash "$1" retro SPEC-901 --pilot "$2" >/dev/null
  grep -Fq "300 s attivi contro 180 s della baseline in 1 confronti comparabili" "$doc"
  grep -Fq "Decisione aperta. Valutare una soglia più selettiva" "$doc"
  test "$(git show HEAD:tasks/SPEC-901/T-901-01-cache.md | grep "^level:")" = "level: forte"
' _ "$HERE/tools/task.sh" "$RETRO_FIXTURE/modelli.tsv"

echo "Nome dei rami da BRANCH_TEMPLATE e spec esterne (SPEC-014 RF-2, RF-4)"
TR="$T/tpl.git"; TA="$T/tpl-alice"; TB="$T/tpl-bob"
TW1="$T/tpl wt 1"; TW2="$T/tpl wt 2"; TW3="$T/tpl wt 3"
DAY="$(date -u +%Y%m%d)"
git init -q --bare "$TR"
git -C "$TR" symbolic-ref HEAD refs/heads/develop
git clone -q "$TR" "$TA" 2>/dev/null
g "$TA" config user.name alice; g "$TA" config user.email alice@x.it
t "template rami: install agentico" bash "$HERE/install.sh" --agentic --ci none --spec-engine legacy "$TA"
t "il .taskflow dello scaffold documenta BRANCH_TEMPLATE e i segnaposto" bash -c '
  for k in "{prefix}" "{id}" "{slug}" "{spec}" "{date}"; do grep -Fq "$k" "$1/.taskflow" || exit 1; done
  grep -q "^# BRANCH_TEMPLATE=" "$1/.taskflow"
' _ "$TA"
t "i template installati hanno external_spec ed external_id" bash -c '
  cd "$1" && for f in specs/_TEMPLATE.md tasks/_TEMPLATE.md; do grep -qx "external_spec:" $f && grep -qx "external_id:" $f || exit 1; done
' _ "$TA"
cd "$TA"
g "$TA" add -A; g "$TA" commit -qm setup; g "$TA" push -q -u origin develop
bash tools/task.sh new-spec "Rami" >/dev/null
bash tools/task.sh new-task SPEC-000 "Giro di default" >/dev/null
bash tools/task.sh new-task SPEC-000 "Senza prefisso" >/dev/null
bash tools/task.sh new-task SPEC-000 "Con spec e id" >/dev/null
g "$TA" add specs tasks; g "$TA" commit -qm spec; g "$TA" push -q
t "freeze della spec dei rami" bash tools/task.sh freeze SPEC-000
git clone -q "$TR" "$TB" 2>/dev/null
g "$TB" config user.name bob; g "$TB" config user.email bob@x.it

echo "  Default invariato (AC-1)"
t "senza BRANCH_TEMPLATE check passa" bash tools/task.sh check
t "claim senza template" bash tools/task.sh claim T-000-01
t "il nome resta {prefix}{id}-{slug}: identico a oggi" bash -c '
  tf="$(ls tasks/SPEC-000/T-000-01-*.md)"
  test "$(sed -n "s/^branch: //p" "$tf")" = "task/$(basename "$tf" .md)" &&
  test "$(sed -n "s/^branch: //p" "$tf")" = task/T-000-01-giro-di-default
'
t "worktree sul ramo di default" bash tools/task.sh worktree T-000-01 "$TW1"
echo uno > "$TW1/uno.txt"; g "$TW1" add uno.txt; g "$TW1" commit -qm uno
t "submit senza id: il task si ritrova dal campo branch" bash -c 'cd "$1" && bash tools/task.sh submit' _ "$TW1"
t "pause con il ramo di default" bash tools/task.sh pause T-000-01 "giro di prova"

echo "  Template senza prefisso, giro completo (AC-2)"
sed -i.bak 's/^BRANCH_PREFIX=.*/&\nBRANCH_TEMPLATE='"'"'{date}-{slug}'"'"'/' .taskflow && rm -f .taskflow.bak
g "$TA" add .taskflow; g "$TA" commit -qm "template rami"; g "$TA" push -q
t "check accetta {date}-{slug}" bash tools/task.sh check
t "claim con template senza prefisso" bash tools/task.sh claim T-000-02
t "il ramo si chiama {date}-{slug} e non ha prefisso" bash -c '
  tf="$(ls tasks/SPEC-000/T-000-02-*.md)"
  test "$(sed -n "s/^branch: //p" "$tf")" = "$1-senza-prefisso"
' _ "$DAY"
t "worktree sul ramo senza prefisso" bash tools/task.sh worktree T-000-02 "$TW2"
t "la worktree è sul ramo del campo branch" test "$(g "$TW2" branch --show-current)" = "$DAY-senza-prefisso"
echo due > "$TW2/due.txt"; g "$TW2" add due.txt; g "$TW2" commit -qm due
t "submit senza id dalla worktree con ramo senza prefisso" bash -c 'cd "$1" && bash tools/task.sh submit' _ "$TW2"
TPL_SHA="$(g "$TW2" rev-parse HEAD)"
TPL_OWNER="$(git -C "$TR" show develop:tasks/SPEC-000/T-000-02-senza-prefisso.md | sed -n 's/^owner: //p')"
t "il ramo senza prefisso è pubblicato sul remoto" git -C "$TR" rev-parse --verify "refs/heads/$DAY-senza-prefisso"
t "deliver sul ramo senza prefisso" env TASKFLOW_ME=orchestrator bash tools/task.sh deliver T-000-02 "$TPL_SHA" "$TPL_OWNER" "Prove verdi"
t "board --json: il ramo del task non è lavoro non collegato" bash -c '
  bash tools/task.sh board --json | python3 -c "
import json, sys
d = json.load(sys.stdin)
t = {x[\"id\"]: x for x in d[\"tasks\"]}
assert t[\"T-000-02\"][\"branch\"] == sys.argv[1] + \"-senza-prefisso\", t[\"T-000-02\"]
assert t[\"T-000-02\"][\"section\"] == \"in_revisione\", t[\"T-000-02\"]
assert t[\"T-000-01\"][\"branch\"] == \"task/T-000-01-giro-di-default\"
assert d[\"non_collegati\"] == [], d[\"non_collegati\"]
" "$1"
' _ "$DAY"
t "board a testo elenca il task in revisione" bash -c 'bash tools/task.sh board | grep -q "T-000-02"'
TPL_REPORT="$T/tpl-review.json"
write_review_report "$TPL_REPORT" T-000-02 1 "$TPL_SHA" reviewer passato
t "review del task con ramo senza prefisso" bash -c 'cd "$1" && bash tools/task.sh review T-000-02 --report "$2"' _ "$TB" "$TPL_REPORT"
t "finish del task con ramo senza prefisso" bash tools/task.sh finish T-000-02
t "il task è done sul remoto e il codice è su develop" bash -c '
  git -C "$1" show develop:tasks/SPEC-000/T-000-02-senza-prefisso.md | grep -qx "status: done" &&
  git -C "$1" merge-base --is-ancestor "$2" develop && git -C "$1" show develop:due.txt | grep -qx due
' _ "$TR" "$TPL_SHA"

echo "  Tutti i segnaposto"
sed -i.bak "s#^BRANCH_TEMPLATE=.*#BRANCH_TEMPLATE='feat/{spec}/{date}-{id}-{slug}'#" .taskflow && rm -f .taskflow.bak
g "$TA" add .taskflow; g "$TA" commit -qm "template con tutti i segnaposto"; g "$TA" push -q
t "check accetta un template con {spec}, {date}, {id} e {slug}" bash tools/task.sh check
t "claim con tutti i segnaposto" bash tools/task.sh claim T-000-03
t "il nome contiene prefisso fisso, spec, data, id e slug" bash -c '
  tf="$(ls tasks/SPEC-000/T-000-03-*.md)"
  test "$(sed -n "s/^branch: //p" "$tf")" = "feat/SPEC-000/$1-T-000-03-con-spec-e-id"
' _ "$DAY"
t "worktree sul ramo con segnaposto" bash tools/task.sh worktree T-000-03 "$TW3"
echo tre > "$TW3/tre.txt"; g "$TW3" add tre.txt; g "$TW3" commit -qm tre
t "submit senza id con un ramo a più livelli" bash -c 'cd "$1" && bash tools/task.sh submit' _ "$TW3"
t "pause con un ramo a più livelli" bash tools/task.sh pause T-000-03 "ripreso più tardi"
t "board --json dopo pause: i rami restano collegati ai task" bash -c '
  bash tools/task.sh board --json | python3 -c "
import json, sys
d = json.load(sys.stdin)
t = {x[\"id\"]: x for x in d[\"tasks\"]}
assert t[\"T-000-03\"][\"branch\"] == \"feat/SPEC-000/\" + sys.argv[1] + \"-T-000-03-con-spec-e-id\"
assert t[\"T-000-03\"][\"status\"] == \"suspended\"
assert d[\"non_collegati\"] == [], d[\"non_collegati\"]
" "$1"
' _ "$DAY"
t "riprendere un task sospeso mantiene il ramo registrato" bash -c '
  before="$(sed -n "s/^branch: //p" tasks/SPEC-000/T-000-03-*.md)"
  bash tools/task.sh claim T-000-03 >/dev/null || exit 1
  test "$(sed -n "s/^branch: //p" tasks/SPEC-000/T-000-03-*.md)" = "$before"
'

echo "  check rifiuta i template non validi (AC-3)"
cp .taskflow "$T/taskflow.ok"
set_tpl() { sed "s#^BRANCH_TEMPLATE=.*#BRANCH_TEMPLATE='$1'#" "$T/taskflow.ok" > .taskflow; }
for bad in '{date}' '{prefix}fisso' '{prefix}{date}-{spec}' '{id}-{ignoto}' '{id} {slug}' '{slug}.lock' '{id}..{slug}' 'lane/{id}' '{slug}~x' 'develop'; do
  set_tpl "$bad"
  nt "check rifiuta il template $bad" bash tools/task.sh check
done
set_tpl '{date}'
t "il messaggio dice che servono {id} o {slug}" bash -c 'bash tools/task.sh check 2>&1 | grep -Fq "deve contenere {id} oppure {slug}"'
set_tpl '{id}-{ignoto}'
t "il messaggio nomina il segnaposto sconosciuto" bash -c 'bash tools/task.sh check 2>&1 | grep -Fq "segnaposto sconosciuto"'
set_tpl '{slug}.lock'
t "il messaggio spiega che git rifiuta il nome" bash -c 'bash tools/task.sh check 2>&1 | grep -Fq "non valido per git"'
set_tpl '{id}..{slug}'
g "$TA" add .taskflow; g "$TA" commit -q --no-verify -m "template non valido"
t "claim con un template non valido è rifiutato per il template" bash -c '
  out="$(bash tools/task.sh claim T-000-01 2>&1)" && exit 1
  grep -Fq "non valido per git" <<<"$out"
'
t "il task resta sospeso dopo il claim rifiutato" bash -c 'grep -qx "status: suspended" tasks/SPEC-000/T-000-01-*.md'
g "$TA" reset -q --hard HEAD~1
for good in '{slug}' '{id}' '{prefix}{id}-{slug}' 'wip/{id}' '{date}-{slug}' '{spec}-{id}'; do
  set_tpl "$good"
  t "check accetta il template $good" bash tools/task.sh check
done
cp "$T/taskflow.ok" .taskflow
g "$TA" checkout -q -- .taskflow

echo "  Spec esterne collegate (AC-4, AC-5, AC-6)"
bash tools/task.sh new-spec "Spec esterna" >/dev/null
EXT_SPEC_FILE="$(ls specs/SPEC-001-*.md)"
awk 'BEGIN{n=0} /^---[ \t]*$/{n++; print; if(n==2){exit}; next} {print}' "$EXT_SPEC_FILE" > "$T/ext-head"
sed -e 's#^external_spec:.*#external_spec: .walden/specs/pagamenti.md#' -e 's#^external_id:.*#external_id: WAL-12#' "$T/ext-head" > "$EXT_SPEC_FILE"
cat >> "$EXT_SPEC_FILE" <<'EXTBODY'

# SPEC-001 — Spec esterna

Il resto della specifica vive in `.walden/specs/pagamenti.md`.

## Criteri di accettazione
- [ ] AC-1: il pagamento viene registrato.
- [ ] AC-2: il pagamento fallito si può ripetere.

## 5. Task
| Task | Titolo | Dipende da |
|---|---|---|
| T-001-01 | Registra | — |
| T-001-02 | Ripeti | T-001-01 |
EXTBODY
g "$TA" commit -qam "corpo della spec esterna"; g "$TA" push -q # new-task chiede specs/ e tasks/ committati
bash tools/task.sh new-task SPEC-001 "Registra" >/dev/null
bash tools/task.sh new-task SPEC-001 "Ripeti" --depends T-001-01 >/dev/null
EXT_TASK1="$(ls tasks/SPEC-001/T-001-01-*.md)"
sed -i.bak -e 's#^external_spec:.*#external_spec: https://example.org/ticket/PAY-7#' -e 's#^external_id:.*#external_id: PAY-7#' "$EXT_TASK1" && rm -f "$EXT_TASK1.bak"
t "check accetta campi esterni vuoti e valorizzati, in spec e task" bash tools/task.sh check
t "i campi esterni di un task nuovo sono vuoti e accettati" bash -c 'grep -qx "external_spec:" tasks/SPEC-001/T-001-02-*.md && grep -qx "external_id:" tasks/SPEC-001/T-001-02-*.md'
g "$TA" add specs tasks; g "$TA" commit -qm "spec esterna"; g "$TA" push -q
t "una spec con soli criteri e tabella dei task si congela" bash tools/task.sh freeze SPEC-001
t "check dopo il freeze della spec esterna" bash tools/task.sh check
t "il freeze ha congelato la spec" bash -c 'git -C "$1" show develop:specs/SPEC-001-spec-esterna.md | grep -qx "status: frozen"' _ "$TR"
nt "una spec congelata non cambia il collegamento esterno" bash -c '
  sed -i.bak "s#^external_id:.*#external_id: ALTRO#" specs/SPEC-001-spec-esterna.md && rm -f specs/SPEC-001-spec-esterna.md.bak &&
  git add specs && bash tools/task.sh check --staged
'
g "$TA" reset -q; g "$TA" checkout -q -- specs
t "il brief del worker riporta il collegamento del task e della spec" bash -c '
  out="$(bash tools/task.sh brief T-001-01 worker)" || exit 1
  grep -Fxq "Ruolo: worker" <<<"$out" &&
  grep -Fq "Specifica esterna del task: PAY-7 https://example.org/ticket/PAY-7" <<<"$out" &&
  grep -Fq "Specifica esterna della spec: WAL-12 .walden/specs/pagamenti.md" <<<"$out" &&
  grep -Fq "AC-1" <<<"$out" && grep -Fq "File autorizzati:" <<<"$out"
'
t "il brief del revisore riporta il collegamento" bash -c '
  out="$(bash tools/task.sh brief T-001-01 revisore)" || exit 1
  grep -Fxq "Ruolo: revisore" <<<"$out" &&
  grep -Fq "PAY-7 https://example.org/ticket/PAY-7" <<<"$out" && grep -Fq "WAL-12 .walden/specs/pagamenti.md" <<<"$out"
'
t "il brief di un task senza campi propri mostra quelli della spec" bash -c '
  out="$(bash tools/task.sh brief T-001-02 worker)" || exit 1
  grep -Fq "Specifica esterna della spec: WAL-12" <<<"$out" && ! grep -Fq "del task:" <<<"$out"
'
t "il brief di un task senza alcun collegamento non ne inventa" bash -c '
  out="$(bash tools/task.sh brief T-000-02 worker)" || exit 1
  ! grep -Fq "Specifica esterna" <<<"$out"
'
nt "brief rifiuta un ruolo sconosciuto" bash tools/task.sh brief T-001-01 curioso
t "il formato del brief in AGENTIC.md ha la specifica esterna e il comando brief" bash -c '
  for f in "$1/AGENTIC.md" "$1/scaffold/common/AGENTIC.md"; do
    grep -Fq "Specifica esterna collegata (external_spec / external_id" "$f" &&
    grep -Fq "bash tools/task.sh brief T-NNN-NN [worker|revisore]" "$f" || exit 1
  done
' _ "$HERE"
t "board --json ha external_spec ed external_id di spec e task" bash -c '
  bash tools/task.sh board --json | python3 -c "
import json, sys
d = json.load(sys.stdin)
t = {x[\"id\"]: x for x in d[\"tasks\"]}
s = {x[\"id\"]: x for x in d[\"specs\"]}
assert t[\"T-001-01\"][\"external_spec\"] == \"https://example.org/ticket/PAY-7\", t[\"T-001-01\"]
assert t[\"T-001-01\"][\"external_id\"] == \"PAY-7\"
assert t[\"T-001-02\"][\"external_spec\"] == \"\" and t[\"T-001-02\"][\"external_id\"] == \"\"
assert s[\"SPEC-001\"][\"external_spec\"] == \".walden/specs/pagamenti.md\", s[\"SPEC-001\"]
assert s[\"SPEC-001\"][\"external_id\"] == \"WAL-12\"
assert s[\"SPEC-000\"][\"external_spec\"] == \"\" and s[\"SPEC-000\"][\"external_id\"] == \"\"
"
'
t "la postazione a testo mostra il collegamento del task e quello ereditato dalla spec" bash -c '
  out="$(bash tools/task.sh board)" || exit 1
  grep -F "T-001-01" <<<"$out" | grep -Fq "[spec esterna: PAY-7 https://example.org/ticket/PAY-7]" &&
  grep -F "T-001-02" <<<"$out" | grep -Fq "[spec esterna: WAL-12 .walden/specs/pagamenti.md]" &&
  ! grep -F "T-000-01" <<<"$out" | grep -Fq "spec esterna"
'

echo "  Modalità classica con template (task dal campo branch)"
CR="$T/tplc.git"; CA="$T/tplc-alice"
git init -q --bare "$CR"; git -C "$CR" symbolic-ref HEAD refs/heads/develop
git clone -q "$CR" "$CA" 2>/dev/null
g "$CA" config user.name alice; g "$CA" config user.email alice@x.it
t "classica: install" bash "$HERE/install.sh" --spec-engine legacy "$CA"
cd "$CA"
printf "BRANCH_TEMPLATE='%s'\n" '{date}-{slug}' >> .taskflow
g "$CA" add -A; g "$CA" commit -qm setup; g "$CA" push -q -u origin develop
bash tools/task.sh new-spec "Classica" >/dev/null; bash tools/task.sh new-task SPEC-000 "Rami liberi" >/dev/null
g "$CA" add specs tasks; g "$CA" commit -qm spec; g "$CA" push -q
bash tools/task.sh freeze SPEC-000 >/dev/null
t "classica: claim porta sul ramo del template" bash -c 'bash tools/task.sh claim T-000-01 && test "$(git branch --show-current)" = "$1-rami-liberi"' _ "$DAY"
echo liberi > liberi.txt
t "classica: finish senza id risolve il task dal campo branch" bash tools/task.sh finish
t "classica: task done e codice integrato" bash -c 'grep -qx "status: done" tasks/SPEC-000/T-000-01-*.md && test -f liberi.txt && test "$(git branch --show-current)" = develop'
cd "$HERE"

echo "Ramo di stato separato (STATE_BRANCH)"
state_timeout="$TO"
if [ -n "$TO" ]; then TO="${TO% *} 90"; fi
# Libreria condivisa dai passi: due cloni dello stesso remoto, stato su taskflow/state, codice su develop.
cat > "$T/stato-lib.sh" <<'STATE_LIB'
set -euo pipefail
SB="$STATE_SANDBOX"; R="$SB/remote.git"; C1="$SB/uno"; C2="$SB/due"; ST=taskflow/state
worker() { TASKFLOW_ME=worker@fixture bash tools/task.sh "$@"; }
worker2() { TASKFLOW_ME=altro@fixture bash tools/task.sh "$@"; }
control() { TASKFLOW_ME=org@fixture bash tools/task.sh "$@"; }
human() { TASKFLOW_ME=andrea@fixture bash tools/task.sh "$@"; }
rejects() { if "$@" >"$SB/rejected" 2>&1; then echo "Doveva essere rifiutato: $*" >&2; exit 1; fi; }
# Nessun commit di develop dopo la nascita del ramo di stato tocca spec, task, referti o .taskflow.
develop_clean() {
  local mb; mb="$(git -C "$R" merge-base develop "$ST")"
  [ -z "$(git -C "$R" log --format=%H "$mb..develop" -- specs tasks reviews .taskflow)" ]
}
# Progetto già avviato che passa al ramo di stato: $1 è la cartella del motore, poi le opzioni dell'installer.
adopt_state() {
  local engine="$1"; shift
  bash "$engine/install.sh" --update "$@" --state-branch "$ST" "$PWD" >/dev/null 2>&1
  grep -qx "STATE_BRANCH=$ST" .taskflow
  git add -A; git commit -qm "adotta il ramo di stato" --no-verify; git push -q
}
state_has() { git -C "$R" show "$ST:$1" | grep -Fxq "$2"; }
report() {
  printf '{"task":"%s","round":1,"sha":"%s","reviewer":"reviewer@fixture","verdict":"approve","criteria":[{"id":"AC-1","outcome":"passato","evidence":"codice corretto"},{"id":"AC-2","outcome":"passato","evidence":"prova eseguita"}]}\n' "$1" "$2" > "$SB/report.json"
}
STATE_LIB
export STATE_SANDBOX="$T/stato"
t "stato: installazione, adozione del ramo di stato con --update e progetto di prova" bash -c '
  set -euo pipefail
  mkdir "$STATE_SANDBOX"; . "$1"
  git init -q --bare "$R"; git -C "$R" symbolic-ref HEAD refs/heads/develop
  git clone -q "$R" "$C1" 2>/dev/null; cd "$C1"
  git config user.name uno; git config user.email uno@x.it
  git switch -q -c develop
  bash "$2/install.sh" --agentic --ci none --spec-engine legacy "$C1" >/dev/null
  printf "\nORCHESTRATOR_ID=org@fixture\nHUMAN_ID=andrea@fixture\nMAX_WORKERS=2\n" >> .taskflow
  printf "base\n" > app.txt
  git add -A; git commit -qm init; git push -qu origin develop
  worker new-spec "Stato separato" >/dev/null
  worker new-task SPEC-000 "Primo" >/dev/null
  worker new-task SPEC-000 "Secondo" >/dev/null
  worker new-task SPEC-000 "Terzo" >/dev/null
  # Da SPEC-030 anche new-spec crea il ramo di stato: per provarne la nascita dal base le spec
  # nascono su develop e il ramo di stato si adotta dopo, con un aggiornamento.
  adopt_state "$2" --agentic
' _ "$T/stato-lib.sh" "$HERE"
t "stato: check segnala il ramo di stato mancante" bash -c '
  . "$1"; cd "$C1"
  out="$(bash tools/task.sh check 2>&1)" && exit 1
  grep -Fq "Ramo di stato $ST mancante" <<<"$out"
' _ "$T/stato-lib.sh"
t "stato: available e board leggono develop finché il ramo di stato non esiste" bash -c '
  . "$1"; cd "$C1"
  bash tools/task.sh board --json | python3 -c "import json,sys; d=json.load(sys.stdin); assert d[\"source\"][\"ref\"]==\"origin/develop\", d[\"source\"]"
' _ "$T/stato-lib.sh"
t "stato: il primo uso crea il ramo di stato dal base e ci porta il checkout" bash -c '
  . "$1"; cd "$C1"
  develop_before="$(git -C "$R" rev-parse develop)"
  out="$(human freeze SPEC-000 2>&1)"
  grep -Fq "Creato il ramo di stato $ST" <<<"$out"
  test "$(git branch --show-current)" = "$ST"
  test "$(git -C "$R" rev-parse develop)" = "$develop_before"
  test "$(git -C "$R" rev-parse "$ST~1")" = "$develop_before"
  state_has specs/SPEC-000-stato-separato.md "status: frozen"
  bash tools/task.sh check
' _ "$T/stato-lib.sh"
t "stato: claim committa solo sul ramo di stato" bash -c '
  . "$1"; cd "$C1"
  develop_before="$(git -C "$R" rev-parse develop)"
  worker claim T-000-01 >/dev/null
  test "$(git -C "$R" rev-parse develop)" = "$develop_before"
  state_has tasks/SPEC-000/T-000-01-primo.md "status: in-progress"
  git -C "$R" show "develop:tasks/SPEC-000/T-000-01-primo.md" | grep -Fxq "status: todo"
' _ "$T/stato-lib.sh"
t "stato: fuori dal checkout di stato available legge il ramo di stato" bash -c '
  . "$1"
  git clone -q "$R" "$C2" 2>/dev/null; cd "$C2"
  git config user.name due; git config user.email due@x.it
  test "$(git branch --show-current)" = develop
  out="$(bash tools/task.sh available)"
  ! grep -q "^T-000-01 " <<<"$out"
  grep -q "^T-000-02 " <<<"$out"
  rejects worker2 claim T-000-02
  grep -Fq "Operazione da fare su" "$SB/rejected"
  test "$(git -C "$R" rev-parse develop)" = "$(git rev-parse HEAD)"
  git switch -q "$ST"
' _ "$T/stato-lib.sh"
t "stato: lock tra due cloni, due claim contemporanei dello stesso task" bash -c '
  . "$1"
  (cd "$C1"; if worker claim T-000-02 >"$SB/c1.out" 2>&1; then echo 0; else echo 1; fi > "$SB/c1.rc") &
  (cd "$C2"; if worker2 claim T-000-02 >"$SB/c2.out" 2>&1; then echo 0; else echo 1; fi > "$SB/c2.rc") &
  wait
  test "$(cat "$SB/c1.rc")$(cat "$SB/c2.rc")" = 01 || test "$(cat "$SB/c1.rc")$(cat "$SB/c2.rc")" = 10
  owner="$(git -C "$R" show "$ST:tasks/SPEC-000/T-000-02-secondo.md" | sed -n "s/^owner: //p")"
  if [ "$(cat "$SB/c1.rc")" = 0 ]; then test "$owner" = worker@fixture; else test "$owner" = altro@fixture; fi
  test "$(git -C "$R" log --format=%s "$ST" | grep -c "task(T-000-02): claim")" = 1
  develop_clean
' _ "$T/stato-lib.sh"
t "stato: slot dei worker contati sul ramo di stato da un clone indietro" bash -c '
  . "$1"; cd "$C2"
  git reset -q --hard "$(git -C "$R" rev-parse "$ST~3")"
  rejects worker2 claim T-000-03
  grep -Fq "Nessuno slot worker libero (2/2)" "$SB/rejected"
  test "$(git rev-parse HEAD)" = "$(git -C "$R" rev-parse "$ST")"
  git -C "$R" show "$ST:tasks/SPEC-000/T-000-03-terzo.md" | grep -Fxq "status: todo"
' _ "$T/stato-lib.sh"
t "stato: la worktree parte dal codice di develop e submit funziona dalla worktree" bash -c '
  . "$1"; cd "$C1"; git pull -q
  worker worktree T-000-01 "$SB/wt1" >/dev/null
  test "$(git -C "$SB/wt1" rev-parse HEAD)" = "$(git -C "$R" rev-parse develop)"
  cd "$SB/wt1"
  printf "nuovo\n" > codice.txt; git add codice.txt; git commit -qm "T-000-01: codice"
  out="$(worker submit)"
  grep -Fq "T-000-01 pubblicato: $(git rev-parse HEAD)" <<<"$out"
' _ "$T/stato-lib.sh"
t "stato: deliver e review committano solo sul ramo di stato" bash -c '
  . "$1"; cd "$C1"
  sha="$(git -C "$SB/wt1" rev-parse HEAD)"; develop_before="$(git -C "$R" rev-parse develop)"
  control deliver T-000-01 "$sha" worker@fixture "Prove mirate" >/dev/null
  state_has tasks/SPEC-000/T-000-01-primo.md "status: in-review"
  state_has tasks/SPEC-000/T-000-01-primo.md "delivery_base: $develop_before"
  report T-000-01 "$sha"; control review T-000-01 --report "$SB/report.json" >/dev/null
  state_has tasks/SPEC-000/T-000-01-primo.md "approved_commit: $sha"
  git -C "$R" cat-file -e "$ST:reviews/T-000-01/round-1.json"
  ! git -C "$R" cat-file -e "develop:reviews/T-000-01/round-1.json" 2>/dev/null
  test "$(git -C "$R" rev-parse develop)" = "$develop_before"
' _ "$T/stato-lib.sh"
t "stato: finish integra il codice in develop e chiude il task solo sul ramo di stato" bash -c '
  . "$1"; cd "$C1"
  sha="$(git -C "$SB/wt1" rev-parse HEAD)"; state_before="$(git -C "$R" rev-parse "$ST")"
  control finish T-000-01 >/dev/null
  test "$(git -C "$R" rev-parse "$(git -C "$R" log --first-parent --merges -1 --format=%H develop)^2")" = "$sha"
  git -C "$R" show develop:codice.txt | grep -Fxq nuovo
  state_has tasks/SPEC-000/T-000-01-primo.md "status: done"
  test "$(git -C "$R" rev-parse "$ST~1")" = "$state_before"
  ! git -C "$R" cat-file -e "$ST:codice.txt" 2>/dev/null
  git -C "$R" show "develop:tasks/SPEC-000/T-000-01-primo.md" | grep -Fxq "status: todo"
  test "$(git rev-parse HEAD)" = "$(git -C "$R" rev-parse "$ST")"
  test ! -e "$SB/wt1"
  develop_clean
  bash tools/task.sh check
' _ "$T/stato-lib.sh"
t "stato: pause e sospensione registrate solo sul ramo di stato" bash -c '
  . "$1"; cd "$C1"
  develop_before="$(git -C "$R" rev-parse develop)"
  worker claim T-000-03 >/dev/null
  worker worktree T-000-03 "$SB/wt3" >/dev/null
  test "$(git -C "$SB/wt3" rev-parse HEAD)" = "$develop_before"
  (cd "$SB/wt3" && printf "wip\n" > terzo.txt && git add terzo.txt && git commit -qm "T-000-03: wip" && worker submit >/dev/null)
  worker pause T-000-03 "manca un dato" >/dev/null
  state_has tasks/SPEC-000/T-000-03-terzo.md "status: suspended"
  test "$(git -C "$R" rev-parse develop)" = "$develop_before"
  develop_clean
' _ "$T/stato-lib.sh"
t "stato: board --json, board e postazione leggono il ramo di stato" bash -c '
  . "$1"; cd "$C2"; git switch -q develop; git pull -q --ff-only origin develop
  bash tools/task.sh board --json > "$SB/board.json"
  python3 - "$SB/board.json" "$ST" <<'"'"'PY'"'"'
import json, sys
d = json.load(open(sys.argv[1])); st = sys.argv[2]
assert d["source"]["ref"] == "origin/" + st and d["source"]["base_ref"] == "origin/develop", d["source"]
tasks = {t["id"]: t for t in d["tasks"]}
assert tasks["T-000-01"]["status"] == "done" and tasks["T-000-03"]["status"] == "suspended", tasks
assert st not in [u["branch"] for u in d["non_collegati"]], d["non_collegati"]
PY
  bash tools/task.sh board > "$SB/board.txt"; head -1 "$SB/board.txt" | grep -Fq "Postazione — origin/$ST (remote), codice su origin/develop"
  python3 - "$C2" <<'"'"'PY'"'"'
import importlib.util, sys
spec = importlib.util.spec_from_file_location("bv", sys.argv[1] + "/tools/board-view.py")
bv = importlib.util.module_from_spec(spec); spec.loader.exec_module(bv)
html = bv.render_project(bv.read_board(sys.argv[1]))
assert "stato da <b class=\"mono\">origin/taskflow/state</b>" in html and "codice su <b class=\"mono\">origin/develop</b>" in html, html[:400]
assert "T-000-03" in html
PY
  out="$(bash tools/task.sh available)"
  grep -q "^T-000-03 " <<<"$out"
  ! grep -q "^T-000-01 " <<<"$out"
' _ "$T/stato-lib.sh"
t "stato: check segnala spec o task cambiati su develop e diversi dal ramo di stato" bash -c '
  . "$1"; cd "$C2"; git switch -q develop
  f=tasks/SPEC-000/T-000-02-secondo.md; before="$(git rev-parse HEAD)"
  sed -i.bak "s/^status: todo/status: done/" "$f"; rm -f "$f.bak"
  git commit -qam "stato scritto sul ramo sbagliato"; git push -q origin develop
  out="$(bash tools/task.sh check 2>&1)" && exit 1
  grep -Fq "$f: modificato su develop dopo la nascita di $ST e diverso dal ramo di stato" <<<"$out"
  git reset -q --hard "$before"; git push -q -f origin develop
  bash tools/task.sh check
  develop_clean
  # .taskflow diverso tra develop e ramo di stato: avviso, non errore.
  printf "\nATTN_IDLE_HOURS=48\n" >> .taskflow; git commit -qam "soglia solo su develop"; git push -q origin develop
  out="$(bash tools/task.sh check 2>&1)"
  grep -Fq "Avviso: .taskflow è diverso tra develop e $ST" <<<"$out"
  git reset -q --hard "$before"; git push -q -f origin develop
' _ "$T/stato-lib.sh"
t "stato: --state-branch nell installer, valori non validi rifiutati e --update" bash -c '
  set -euo pipefail; . "$1"
  mk() { git init -q "$SB/$1"; git -C "$SB/$1" symbolic-ref HEAD refs/heads/develop; git -C "$SB/$1" config user.name t; git -C "$SB/$1" config user.email t@x.it; git -C "$SB/$1" commit -q --allow-empty -m init; }
  mk inst; ! bash "$2/install.sh" --ci none --state-branch "bad..name" "$SB/inst" >/dev/null 2>&1
  ! bash "$2/install.sh" --ci none --state-branch main "$SB/inst" >/dev/null 2>&1
  ! bash "$2/install.sh" --ci none --state-branch develop "$SB/inst" >/dev/null 2>&1
  ! bash "$2/install.sh" --ci none --local --state-branch stato "$SB/inst" >/dev/null 2>&1
  bash "$2/install.sh" --ci none "$SB/inst" >/dev/null
  ! grep -q "^STATE_BRANCH=" "$SB/inst/.taskflow"
  bash "$2/install.sh" --update --state-branch flusso/stato "$SB/inst" >/dev/null 2>&1
  grep -qx "STATE_BRANCH=flusso/stato" "$SB/inst/.taskflow"
  bash "$2/install.sh" --update --state-branch flusso/altro "$SB/inst" >/dev/null 2>&1
  test "$(grep -c "^STATE_BRANCH=" "$SB/inst/.taskflow")" = 1 && grep -qx "STATE_BRANCH=flusso/altro" "$SB/inst/.taskflow"
  sed -i.bak "s#^STATE_BRANCH=.*#STATE_BRANCH=lane/x#" "$SB/inst/.taskflow"; rm -f "$SB/inst/.taskflow.bak"
  out="$(cd "$SB/inst" && bash tools/task.sh check 2>&1)" && exit 1
  grep -Fq "STATE_BRANCH '"'"'lane/x'"'"' è un nome riservato" <<<"$out"
  sed -i.bak -e "s#^STATE_BRANCH=.*#STATE_BRANCH=flusso/stato#" -e "s#^BRANCHES=.*#BRANCHES=0#" "$SB/inst/.taskflow"; rm -f "$SB/inst/.taskflow.bak"
  out="$(cd "$SB/inst" && bash tools/task.sh check 2>&1)" && exit 1
  grep -Fq "STATE_BRANCH richiede BRANCHES=1" <<<"$out"
  # Senza STATE_BRANCH la postazione legge stato e codice dallo stesso ramo, come sempre.
  mk base; bash "$2/install.sh" --ci none "$SB/base" >/dev/null
  cd "$SB/base"; git add -A; git commit -qm taskflow
  bash tools/task.sh board --json | python3 -c "import json,sys; s=json.load(sys.stdin)[\"source\"]; assert s[\"ref\"]==s[\"base_ref\"]==\"develop\", s"
' _ "$T/stato-lib.sh" "$HERE"
t "stato: modalità locale (PUSH=0), stato e codice su rami locali distinti" bash -c '
  set -euo pipefail; . "$1"
  L0="$SB/locale"; git init -q "$L0"; git -C "$L0" symbolic-ref HEAD refs/heads/develop; cd "$L0"
  git config user.name l; git config user.email l@x.it
  bash "$2/install.sh" --local --agentic --ci none --spec-engine legacy --state-branch "$ST" "$L0" >/dev/null 2>&1
  printf "\nORCHESTRATOR_ID=org@fixture\nHUMAN_ID=andrea@fixture\n" >> .taskflow
  printf "base\n" > app.txt; git add -A; git commit -qm init
  worker new-spec "Locale" >/dev/null; worker new-task SPEC-000 "Uno" >/dev/null
  git add specs tasks; git commit -qm spec
  dev="$(git rev-parse develop)"
  human freeze SPEC-000 >/dev/null
  test "$(git branch --show-current)" = "$ST"
  worker claim T-000-01 >/dev/null
  test "$(git rev-parse develop)" = "$dev"
  worker worktree T-000-01 "$SB/lwt" >/dev/null
  test "$(git -C "$SB/lwt" rev-parse HEAD)" = "$dev"
  (cd "$SB/lwt" && printf "x\n" > locale.txt && git add locale.txt && git commit -qm "T-000-01: x" && worker submit >/dev/null)
  sha="$(git -C "$SB/lwt" rev-parse HEAD)"
  control deliver T-000-01 "$sha" worker@fixture "Prove" >/dev/null
  report T-000-01 "$sha"; control review T-000-01 --report "$SB/report.json" >/dev/null
  test "$(git rev-parse develop)" = "$dev"
  control finish T-000-01 >/dev/null
  test "$(git rev-parse "$(git log --first-parent --merges -1 --format=%H develop)^2")" = "$sha"
  git show develop:locale.txt | grep -Fxq x
  grep -Fxq "status: done" tasks/SPEC-000/T-000-01-uno.md
  grep -Fxq "status: done" specs/SPEC-000-locale.md
  test ! -e locale.txt
  [ -z "$(git log --format=%H "$(git merge-base develop "$ST")..develop" -- specs tasks reviews)" ]
  [ -z "$(git status --porcelain)" ]
  bash tools/task.sh check
' _ "$T/stato-lib.sh" "$HERE"
t "stato: flusso classico (senza agentica), ramo del task dal codice e chiusura sul ramo di stato" bash -c '
  set -euo pipefail; . "$1"
  CR="$SB/classico.git"; CK="$SB/classico"
  git init -q --bare "$CR"; git -C "$CR" symbolic-ref HEAD refs/heads/develop
  git clone -q "$CR" "$CK" 2>/dev/null; cd "$CK"; git config user.name c; git config user.email c@x.it
  git switch -q -c develop
  bash "$2/install.sh" --ci none --spec-engine legacy "$CK" >/dev/null 2>&1
  printf "base\n" > app.txt; git add -A; git commit -qm init; git push -qu origin develop
  bash tools/task.sh new-spec "Classica" >/dev/null; bash tools/task.sh new-task SPEC-000 "Uno" >/dev/null
  adopt_state "$2"
  bash tools/task.sh freeze SPEC-000 >/dev/null
  dev="$(git -C "$CR" rev-parse develop)"
  bash tools/task.sh claim T-000-01 >/dev/null
  test "$(git rev-parse HEAD)" = "$dev"
  test "$(git -C "$CR" rev-parse develop)" = "$dev"
  printf "c\n" > classico.txt
  # Spunte sul ramo del task (come in WORKFLOW.md): con lo stato separato finish le rifiuta, prima di committare.
  tf=tasks/SPEC-000/T-000-01-uno.md
  sed -i.bak "s/^- \[ \]/- [x]/" "$tf"; rm -f "$tf.bak"
  if bash tools/task.sh finish > "$SB/cl.out" 2>&1; then exit 1; fi
  grep -Fq "modifica spec, task, referti o configurazione: con STATE_BRANCH vanno solo su $ST" "$SB/cl.out"
  test "$(git -C "$CR" rev-parse develop)" = "$dev"
  test "$(git rev-parse HEAD)" = "$dev"
  # Anche se la spunta è già committata sul ramo.
  git add "$tf"; git commit -qm "spunte sul ramo"
  if bash tools/task.sh finish > "$SB/cl.out" 2>&1; then exit 1; fi
  grep -Fq "con STATE_BRANCH vanno solo su $ST" "$SB/cl.out"
  test "$(git -C "$CR" rev-parse develop)" = "$dev"
  git -C "$CR" show "$ST:$tf" | grep -Fxq "status: in-progress"
  git checkout -q "$dev" -- tasks; git commit -qm "spunte tolte dal ramo"
  bash tools/task.sh finish >/dev/null
  test "$(git branch --show-current)" = "$ST"
  git -C "$CR" show develop:classico.txt | grep -Fxq c
  git -C "$CR" show "$ST:tasks/SPEC-000/T-000-01-uno.md" | grep -Fxq "status: done"
  ! git -C "$CR" cat-file -e "$ST:classico.txt" 2>/dev/null
  [ -z "$(git -C "$CR" log --format=%H "$(git -C "$CR" merge-base develop "$ST")..develop" -- specs tasks)" ]
  bash tools/task.sh check
  # Le spunte si mettono sul ramo di stato: check resta verde.
  sed -i.bak "s/^- \[ \]/- [x]/" "$tf"; rm -f "$tf.bak"
  git commit -qam "T-000-01: criteri verificati"; git push -q origin "$ST"
  bash tools/task.sh check
' _ "$T/stato-lib.sh" "$HERE"
t "stato: block-check verifica il codice di develop e registra l esito sul ramo di stato" bash -c '
  set -euo pipefail; . "$1"; cd "$C1"; git pull -q
  worker new-task SPEC-000 "Verifica" --depends T-000-01 >/dev/null
  f=tasks/SPEC-000/T-000-04-verifica.md
  sed -i.bak "/^level:/a\\
block_profile: completo
" "$f"; rm -f "$f.bak"
  git add "$f"; git commit -qm "task di verifica"; git push -q origin "$ST"
  develop_before="$(git -C "$R" rev-parse develop)"
  control block-check T-000-04 --env fixture -- bash -c "test -f codice.txt && test ! -e specs/SPEC-000-stato-separato.md -o -f app.txt" >/dev/null
  state_has "$f" "status: done"
  state_has "$f" "block_check_commit: $develop_before"
  test "$(git -C "$R" rev-parse develop)" = "$develop_before"
  control block-check T-000-04 --status --env fixture -- bash -c "test -f codice.txt && test ! -e specs/SPEC-000-stato-separato.md -o -f app.txt" >/dev/null
  develop_clean
' _ "$T/stato-lib.sh"
t "stato: freeze verso una corsia futura rifiutato senza lasciare modifiche nella spec" bash -c '
  set -euo pipefail; . "$1"; cd "$C1"; git pull -q
  worker new-spec "Futura" >/dev/null; worker new-task SPEC-001 "Dopo" >/dev/null
  rejects human freeze SPEC-001 --target futura
  grep -Fq "corsie future non sono disponibili con STATE_BRANCH" "$SB/rejected"
  [ -z "$(git status --porcelain)" ]
  grep -Fxq "status: draft" specs/SPEC-001-futura.md
  ! grep -q "^target: futura" specs/SPEC-001-futura.md
  test "$(git rev-parse HEAD)" = "$(git -C "$R" rev-parse "$ST")"
' _ "$T/stato-lib.sh"
t "stato: check in un clone superficiale non segnala una falsa divergenza" bash -c '
  set -euo pipefail; . "$1"
  git clone -q --depth 1 --no-single-branch "file://$R" "$SB/superficiale" 2>/dev/null
  cd "$SB/superficiale"
  test "$(git rev-parse --is-shallow-repository)" = true
  out="$(bash tools/task.sh check 2>&1)"
  grep -Fq "Clone superficiale: salto il controllo di divergenza" <<<"$out"
  ! grep -Fq "storia comune" <<<"$out"
' _ "$T/stato-lib.sh"
# Progetto agentico nuovo con ramo di stato: $1 cartella, poi righe extra per .taskflow; spec SPEC-000 con tre task.
cat >> "$T/stato-lib.sh" <<'STATE_LIB2'
state_project() {
  local dir="$1" extra="$2"
  git init -q --bare "$dir.git"; git -C "$dir.git" symbolic-ref HEAD refs/heads/develop
  git clone -q "$dir.git" "$dir" 2>/dev/null; cd "$dir"
  git config user.name p; git config user.email p@x.it; git switch -q -c develop
  bash "$HERE_DIR/install.sh" --agentic --ci none --spec-engine legacy "$dir" >/dev/null 2>&1
  printf '\n%s\n' "$extra" >> .taskflow
  printf "base\n" > app.txt; git add -A; git commit -qm init; git push -qu origin develop
  worker new-spec "Progetto" >/dev/null
  worker new-task SPEC-000 "Primo" >/dev/null; worker new-task SPEC-000 "Secondo" >/dev/null; worker new-task SPEC-000 "Terzo" >/dev/null
  adopt_state "$HERE_DIR" --agentic
}
STATE_LIB2
t "stato: BRANCH_TEMPLATE senza prefisso, il task si ritrova dal campo branch anche dalla worktree" bash -c '
  set -euo pipefail; . "$1"; HERE_DIR="$2"
  P="$SB/template"
  state_project "$P" "ORCHESTRATOR_ID=org@fixture
HUMAN_ID=andrea@fixture
BRANCH_TEMPLATE='"'"'{date}-{slug}'"'"'"
  human freeze SPEC-000 >/dev/null
  test "$(git branch --show-current)" = "$ST"
  worker claim T-000-01 >/dev/null
  br="$(date -u +%Y%m%d)-primo"
  git -C "$P.git" show "$ST:tasks/SPEC-000/T-000-01-primo.md" | grep -Fxq "branch: $br"
  worker worktree T-000-01 "$SB/twt" >/dev/null
  cd "$SB/twt"
  test "$(git branch --show-current)" = "$br"
  test "$(git rev-parse HEAD)" = "$(git -C "$P.git" rev-parse develop)"
  # Sul ramo del codice il task è ancora todo: id, owner e ramo arrivano dal ramo di stato.
  grep -Fxq "status: todo" tasks/SPEC-000/T-000-01-primo.md
  # Niente pipe verso grep -q: con pipefail il SIGPIPE del produttore farebbe fallire il passo.
  worker brief T-000-01 > "$SB/brief.out"; grep -Fxq "Ramo: $br" "$SB/brief.out"
  grep -Fq "(specs/SPEC-000-progetto.md sul ramo $ST)" "$SB/brief.out"
  worker mine > "$SB/mine.out"; grep -Fq "T-000-01" "$SB/mine.out"
  printf "t\n" > template.txt; git add template.txt; git commit -qm "T-000-01: t"
  worker submit > "$SB/submit.out"; grep -Fq "T-000-01 pubblicato: $(git rev-parse HEAD)" "$SB/submit.out"
  sha="$(git rev-parse HEAD)"; cd "$P"
  control deliver T-000-01 "$sha" worker@fixture "Prove" >/dev/null
  report T-000-01 "$sha"; control review T-000-01 --report "$SB/report.json" >/dev/null
  control finish T-000-01 >/dev/null
  test "$(git -C "$P.git" rev-parse "$(git -C "$P.git" log --first-parent --merges -1 --format=%H develop)^2")" = "$sha"
  git -C "$P.git" show "$ST:tasks/SPEC-000/T-000-01-primo.md" | grep -Fxq "status: done"
  mb="$(git -C "$P.git" merge-base develop "$ST")"
  [ -z "$(git -C "$P.git" log --format=%H "$mb..develop" -- specs tasks reviews .taskflow)" ]
  bash tools/task.sh board --json | python3 -c "
import json, sys
d = json.load(sys.stdin); names = [u[\"branch\"] for u in d[\"non_collegati\"]]
assert \"$ST\" not in names and \"develop\" not in names, names"
  bash tools/task.sh check
' _ "$T/stato-lib.sh" "$HERE"
t "stato: claim di un task forte con squadra confermata, controllo del livello sul ramo di stato" bash -c '
  set -euo pipefail; . "$1"; HERE_DIR="$2"
  P="$SB/squadra"
  state_project "$P" ""
  printf "# confermato: andrea 2026-12-09\nmembro\tpersona@macchina\truolo\tprofilo\tclient\tmodello\teffort\tskill\tcapacità\tlivelli\nesperto\tandrea@mac\tworker\t-\tclaude\topus\thigh\t-\tgit\tforte\njunior\tbea@pc\tworker\t-\tclaude\tsonnet\tmedium\t-\tgit\tbase\n" > team.tsv
  sed -i.bak "s/^level:.*/level: base/" tasks/SPEC-000/T-000-03-terzo.md; rm -f tasks/SPEC-000/T-000-03-terzo.md.bak
  git add team.tsv specs tasks; git commit -qm "spec e squadra"; git push -q
  TASKFLOW_ME=andrea bash tools/task.sh freeze SPEC-000 >/dev/null
  test "$(git branch --show-current)" = "$ST"
  dev="$(git -C "$P.git" rev-parse develop)"
  if TASKFLOW_ME=bea/junior@pc bash tools/task.sh claim T-000-02 > "$SB/forte.out" 2>&1; then exit 1; fi
  grep -Fq "T-000-02 è un task forte" "$SB/forte.out"
  git -C "$P.git" show "$ST:tasks/SPEC-000/T-000-02-secondo.md" | grep -Fxq "status: todo"
  TASKFLOW_ME=andrea/esperto@mac bash tools/task.sh claim T-000-01 >/dev/null
  TASKFLOW_ME=bea/junior@pc bash tools/task.sh claim T-000-03 >/dev/null
  git -C "$P.git" show "$ST:tasks/SPEC-000/T-000-01-primo.md" | grep -Fxq "owner: andrea/esperto@mac"
  git -C "$P.git" show "$ST:tasks/SPEC-000/T-000-03-terzo.md" | grep -Fxq "owner: bea/junior@pc"
  test "$(git -C "$P.git" rev-parse develop)" = "$dev"
  # Dal ramo base la stessa prenotazione si rifiuta prima di scrivere: lo stato non finisce su develop.
  git switch -q develop
  if TASKFLOW_ME=andrea/esperto@mac bash tools/task.sh claim T-000-02 > "$SB/base.out" 2>&1; then exit 1; fi
  grep -Fq "Operazione da fare su" "$SB/base.out"
  test "$(git -C "$P.git" rev-parse develop)" = "$dev"
' _ "$T/stato-lib.sh" "$HERE"
TO="$state_timeout"
cd "$HERE"

echo "Finish con pull request (FINISH_MODE=pr)"
pr_timeout="$TO"
if [ -n "$TO" ]; then TO="${TO% *} 90"; fi
# Libreria dei passi: remoto GitHub simulato (insteadOf verso un bare locale), gh simulato, stato su taskflow/state.
cat > "$T/pr-lib.sh" <<'PR_LIB'
set -euo pipefail
SB="$PR_SANDBOX"; R="$SB/remote.git"; P="$SB/progetto"; ST=taskflow/state
GH_URL=https://github.com/esempio/progetto.git; PR_WEB=https://github.com/esempio/progetto
worker() { TASKFLOW_ME=worker@fixture bash tools/task.sh "$@"; }
control() { TASKFLOW_ME=org@fixture bash tools/task.sh "$@"; }
human() { TASKFLOW_ME=andrea@fixture bash tools/task.sh "$@"; }
# gh simulato davanti al PATH; senza CLI: un PATH che non contiene gh né glab, anche se installati.
with_gh() { PATH="$SB/bin:$PATH" "$@"; }
without_cli() { PATH="$SB/nocli" "$@"; }
state_of() { git -C "$R" show "$ST:tasks/SPEC-000/$1" | sed -n 's/^status: //p'; }
field_of() { git -C "$R" show "$ST:tasks/SPEC-000/$1" | sed -n "s/^$2: //p"; }
report() {
  printf '{"task":"%s","round":1,"sha":"%s","reviewer":"reviewer@fixture","verdict":"approve","criteria":[{"id":"AC-1","outcome":"passato","evidence":"codice corretto"},{"id":"AC-2","outcome":"passato","evidence":"prova eseguita"}]}\n' "$1" "$2" > "$SB/report.json"
}
# Claim, worktree, commit, submit, deliver e review favorevole: il task resta in-review con lo SHA approvato.
deliver_approved() {
  local id="$1" file="$2" sha
  worker claim "$id" >/dev/null
  worker worktree "$id" "$SB/wt-$id" >/dev/null
  (cd "$SB/wt-$id" && printf '%s\n' "$id" > "$file" && git add "$file" && git commit -qm "$id: codice" && worker submit >/dev/null)
  sha="$(git -C "$SB/wt-$id" rev-parse HEAD)"
  control deliver "$id" "$sha" worker@fixture "Prove" >/dev/null
  report "$id" "$sha"; control review "$id" --report "$SB/report.json" >/dev/null
}
board_json() { with_gh bash tools/task.sh board --json > "$SB/board.json"; python3 -c "import json,sys; d=json.load(open(sys.argv[1])); $1" "$SB/board.json"; }
render() {
  python3 - "$P" "$1" <<'PY'
import importlib.util, sys
sys.dont_write_bytecode = True
spec = importlib.util.spec_from_file_location("bv", sys.argv[1] + "/tools/board-view.py")
bv = importlib.util.module_from_spec(spec); spec.loader.exec_module(bv)
html = bv.render_project(bv.read_board(sys.argv[1]))
assert sys.argv[2] in html, html
PY
}
PR_LIB
export PR_SANDBOX="$T/pr"
t "pr: progetto con --finish-mode pr, ramo di stato e remoto GitHub simulato" bash -c '
  set -euo pipefail; mkdir "$PR_SANDBOX"; . "$1"
  git init -q --bare "$R"; git -C "$R" symbolic-ref HEAD refs/heads/develop
  git clone -q "$R" "$P" 2>/dev/null; cd "$P"
  git config user.name p; git config user.email p@x.it; git switch -q -c develop
  git config "url.$R.insteadOf" "$GH_URL"; git remote set-url origin "$GH_URL"
  bash "$2/install.sh" --agentic --ci none --spec-engine legacy --state-branch "$ST" --finish-mode pr "$P" >/dev/null 2>&1
  grep -qx "FINISH_MODE=pr" .taskflow
  printf "\nORCHESTRATOR_ID=org@fixture\nHUMAN_ID=andrea@fixture\n" >> .taskflow
  printf "base\n" > app.txt; git add -A; git commit -qm init; git push -qu origin develop
  worker new-spec "Pull request" >/dev/null
  worker new-task SPEC-000 "Primo" >/dev/null; worker new-task SPEC-000 "Secondo" >/dev/null
  worker new-task SPEC-000 "Verifica" --depends T-000-02 >/dev/null
  f=tasks/SPEC-000/T-000-03-verifica.md
  sed -i.bak "/^level:/a\\
block_profile: completo
" "$f"; rm -f "$f.bak"
  git add specs tasks; git commit -qm spec; git push -q
  human freeze SPEC-000 >/dev/null
  test "$(git branch --show-current)" = "$ST"
  # PATH senza gh né glab: collegamenti a tutti gli altri comandi.
  mkdir -p "$SB/nocli" "$SB/bin" "$SB/prs"
  IFS=: read -ra dirs <<<"$PATH"
  for d in "${dirs[@]}"; do
    [ -d "$d" ] || continue
    for f in "$d"/*; do
      n="${f##*/}"
      case "$n" in gh|glab) continue ;; esac
      if [ -x "$f" ] && [ ! -e "$SB/nocli/$n" ]; then ln -s "$f" "$SB/nocli/$n"; fi
    done
  done
  ! PATH="$SB/nocli" command -v gh && ! PATH="$SB/nocli" command -v glab
  cat > "$SB/bin/gh" <<'"'"'GH'"'"'
#!/usr/bin/env bash
# gh simulato: risponde a gh api come GitHub; lo stato della PR N sta in $PR_SANDBOX/prs/N.
set -eu
D="$PR_SANDBOX/prs"
printf "%s\n" "$*" >> "$PR_SANDBOX/gh.log"
[ "$1 $2 $3" = "api --hostname github.com" ] || exit 2
shift 3; method=GET
if [ "$1" = -X ]; then method="$2"; shift 2; fi
endpoint="$1"; shift
api=repos/esempio/progetto/pulls; web=https://github.com/esempio/progetto/pull
num() { echo $((100 + 10#${1##*-})); }
case "$method $endpoint" in
  "GET $api?head=esempio:"*"&base=develop&state=open")
    head="${endpoint#*head=esempio:}"; n="$(num "${head%%&*}")"
    if [ "$(cat "$D/$n" 2>/dev/null)" = open ]; then printf "[{\"number\":%d,\"html_url\":\"%s/%d\"}]\n" "$n" "$web" "$n"; else echo "[]"; fi ;;
  "POST $api")
    head=""; for a in "$@"; do case "$a" in head=*) head="${a#head=}" ;; esac; done
    n="$(num "$head")"; echo open > "$D/$n"
    printf "{\"number\":%d,\"html_url\":\"%s/%d\"}\n" "$n" "$web" "$n" ;;
  "PATCH $api/"*) printf "{\"number\":%s}\n" "${endpoint##*/}" ;;
  "GET $api/"*)
    case "$(cat "$D/${endpoint##*/}" 2>/dev/null)" in
      open) echo "{\"state\":\"open\",\"merged\":false}" ;;
      closed) echo "{\"state\":\"closed\",\"merged\":false}" ;;
      merged) echo "{\"state\":\"closed\",\"merged\":true,\"merged_at\":\"2026-12-10T10:00:00Z\"}" ;;
      *) exit 1 ;;
    esac ;;
  *) exit 2 ;;
esac
GH
  chmod +x "$SB/bin/gh"
' _ "$T/pr-lib.sh" "$HERE"
t "pr: finish ripete --verify sul merge, pubblica integra/T-000-01 e apre la PR senza push su develop" bash -c '
  . "$1"; cd "$P"
  deliver_approved T-000-01 primo.txt
  sha="$(git -C "$SB/wt-T-000-01" rev-parse HEAD)"; dev="$(git -C "$R" rev-parse develop)"
  # Prove mirate fallite sul merge: nessun ramo di integrazione, nessuna PR, task ancora in-review.
  if with_gh control finish T-000-01 --verify false > "$SB/out" 2>&1; then exit 1; fi
  ! git -C "$R" rev-parse -q --verify refs/heads/integra/T-000-01
  test ! -s "$SB/gh.log"
  test "$(state_of T-000-01-primo.md)" = in-review
  with_gh control finish T-000-01 --verify bash -c "test -f primo.txt && test -f app.txt" > "$SB/out"
  test "$(git -C "$R" rev-parse develop)" = "$dev"
  ic="$(git -C "$R" rev-parse integra/T-000-01)"
  test "$(git -C "$R" rev-parse "integra/T-000-01^1")" = "$dev"
  test "$(git -C "$R" rev-parse "integra/T-000-01^2")" = "$sha"
  grep -Fq -- "-X POST repos/esempio/progetto/pulls -f title=T-000-01: Primo -f head=integra/T-000-01 -f base=develop" "$SB/gh.log"
  test "$(state_of T-000-01-primo.md)" = integrating
  test "$(field_of T-000-01-primo.md pr_url)" = "$PR_WEB/pull/101"
  test "$(field_of T-000-01-primo.md integration_commit)" = "$ic"
  grep -Fq "T-000-01 in integrazione: PR $PR_WEB/pull/101 verso develop" "$SB/out"
  # Develop non riceve commit: né codice né stato.
  test "$(git -C "$R" rev-parse develop)" = "$dev"
  test -d "$SB/wt-T-000-01"
  bash tools/task.sh check
' _ "$T/pr-lib.sh"
t "pr: un nuovo finish aggiorna la stessa PR, sync la lascia aperta" bash -c '
  . "$1"; cd "$P"; : > "$SB/gh.log"
  with_gh control finish T-000-01 > "$SB/out"
  grep -Fq -- "-X PATCH repos/esempio/progetto/pulls/101" "$SB/gh.log"
  ! grep -Fq -- "-X POST" "$SB/gh.log"
  test "$(state_of T-000-01-primo.md)" = integrating
  test "$(field_of T-000-01-primo.md integration_commit)" = "$(git -C "$R" rev-parse integra/T-000-01)"
  with_gh control sync > "$SB/out"
  grep -Fq "T-000-01: in attesa del merge in develop ($PR_WEB/pull/101)" "$SB/out"
  test "$(state_of T-000-01-primo.md)" = integrating
' _ "$T/pr-lib.sh"
t "pr: board, board --json e postazione mostrano il task in integrazione con la PR" bash -c '
  . "$1"; cd "$P"
  board_json "t={x[\"id\"]:x for x in d[\"tasks\"]}[\"T-000-01\"]; assert d[\"sections\"][\"in_integrazione\"]==[\"T-000-01\"], d[\"sections\"]; assert t[\"integration\"][\"pr_url\"]==\"$PR_WEB/pull/101\" and t[\"integration\"][\"merged\"] is False, t; assert \"integra/T-000-01\" not in [u[\"branch\"] for u in d[\"non_collegati\"]]"
  with_gh bash tools/task.sh board > "$SB/board.txt"
  grep -Fq "[PR: $PR_WEB/pull/101]" "$SB/board.txt"
  PATH="$SB/bin:$PATH" render "PR $PR_WEB/pull/101"
' _ "$T/pr-lib.sh"
t "pr: PR unita (squash, dall API) → sync porta il task a done solo sul ramo di stato" bash -c '
  . "$1"; cd "$P"; dev="$(git -C "$R" rev-parse develop)"
  echo merged > "$SB/prs/101"
  with_gh control sync > "$SB/out"
  grep -Fq "T-000-01 chiuso" "$SB/out"
  test "$(state_of T-000-01-primo.md)" = done
  test "$(git -C "$R" rev-parse develop)" = "$dev"
  test ! -e "$SB/wt-T-000-01"
  bash tools/task.sh check
' _ "$T/pr-lib.sh"
t "pr: PR chiusa senza merge → in-review con la decisione in postazione" bash -c '
  . "$1"; cd "$P"
  deliver_approved T-000-02 secondo.txt
  sha="$(git -C "$SB/wt-T-000-02" rev-parse HEAD)"
  with_gh control finish T-000-02 >/dev/null
  test "$(state_of T-000-02-secondo.md)" = integrating
  echo closed > "$SB/prs/102"
  with_gh control sync > "$SB/out"
  grep -Fq "T-000-02: PR chiusa senza merge, torna in-review" "$SB/out"
  test "$(state_of T-000-02-secondo.md)" = in-review
  test "$(field_of T-000-02-secondo.md approved_commit)" = "$sha"
  board_json "k=[x for x in d[\"decisions\"] if x[\"kind\"]==\"pr_closed\"]; assert k==[{\"kind\":\"pr_closed\",\"task\":\"T-000-02\",\"title\":\"Secondo\",\"pr_url\":\"$PR_WEB/pull/102\"}], k"
  with_gh bash tools/task.sh board > "$SB/board.txt"
  grep -Fq "decisione: PR chiusa senza merge T-000-02 — $PR_WEB/pull/102" "$SB/board.txt"
  PATH="$SB/bin:$PATH" render "PR chiusa senza merge T-000-02"
  bash tools/task.sh check
' _ "$T/pr-lib.sh"
t "pr: senza gh né glab stampa l indirizzo per aprire la PR e lascia il task integrating" bash -c '
  . "$1"; cd "$P"; dev="$(git -C "$R" rev-parse develop)"; : > "$SB/gh.log"
  without_cli control finish T-000-02 > "$SB/out"
  grep -Fq "gh non disponibile: apri la PR a mano: $PR_WEB/compare/develop...integra/T-000-02?expand=1" "$SB/out"
  test ! -s "$SB/gh.log"
  test "$(state_of T-000-02-secondo.md)" = integrating
  test -z "$(field_of T-000-02-secondo.md pr_url)"
  test "$(field_of T-000-02-secondo.md integration_commit)" = "$(git -C "$R" rev-parse integra/T-000-02)"
  test "$(git -C "$R" rev-parse develop)" = "$dev"
  without_cli control sync > "$SB/out"
  grep -Fq "T-000-02: in attesa del merge in develop." "$SB/out"
  test "$(state_of T-000-02-secondo.md)" = integrating
  bash tools/task.sh check
' _ "$T/pr-lib.sh"
t "pr: PR unita a mano in develop → board la segnala e block-check chiude la dipendenza" bash -c '
  . "$1"; cd "$P"
  git fetch -q origin; git push -q origin "refs/remotes/origin/integra/T-000-02:refs/heads/develop"
  board_json "a=[x for x in d[\"attention\"] if x[\"rule\"]==\"integrazione_unita\"]; assert a and a[0][\"task\"]==\"T-000-02\", d[\"attention\"]"
  without_cli control block-check T-000-03 --env fixture -- bash -c "test -f secondo.txt" > "$SB/out"
  grep -Fq "T-000-02 chiuso" "$SB/out"
  test "$(state_of T-000-02-secondo.md)" = done
  test "$(state_of T-000-03-verifica.md)" = done
  git -C "$R" show "$ST:specs/SPEC-000-pull-request.md" | grep -Fxq "status: done"
  bash tools/task.sh check
' _ "$T/pr-lib.sh"
t "pr: FINISH_MODE=merge esplicito integra come oggi, senza ramo integra/" bash -c '
  set -euo pipefail; . "$1"
  L="$SB/merge"; git init -q "$L"; git -C "$L" symbolic-ref HEAD refs/heads/develop; cd "$L"
  git config user.name m; git config user.email m@x.it
  bash "$2/install.sh" --local --agentic --ci none --spec-engine legacy --finish-mode merge "$L" >/dev/null 2>&1
  grep -qx "FINISH_MODE=merge" .taskflow
  printf "\nORCHESTRATOR_ID=org@fixture\nHUMAN_ID=andrea@fixture\n" >> .taskflow
  printf "base\n" > app.txt; git add -A; git commit -qm init
  worker new-spec "Merge" >/dev/null; worker new-task SPEC-000 "Uno" >/dev/null
  git add specs tasks; git commit -qm spec
  human freeze SPEC-000 >/dev/null; worker claim T-000-01 >/dev/null
  worker worktree T-000-01 "$SB/mwt" >/dev/null
  (cd "$SB/mwt" && printf "m\n" > m.txt && git add m.txt && git commit -qm "T-000-01: m" && worker submit >/dev/null)
  sha="$(git -C "$SB/mwt" rev-parse HEAD)"
  control deliver T-000-01 "$sha" worker@fixture "Prove" >/dev/null
  report T-000-01 "$sha"; control review T-000-01 --report "$SB/report.json" >/dev/null
  control finish T-000-01 >/dev/null
  test "$(git rev-parse "$(git log --first-parent --merges -1 --format=%H develop)^2")" = "$sha"
  grep -Fxq "status: done" tasks/SPEC-000/T-000-01-uno.md
  ! git rev-parse -q --verify refs/heads/integra/T-000-01
' _ "$T/pr-lib.sh" "$HERE"
t "pr: FINISH_MODE non valido, pr senza agentica o in locale rifiutati (installer e motore)" bash -c '
  set -euo pipefail; . "$1"
  I="$SB/inst"; git init -q "$I"; git -C "$I" symbolic-ref HEAD refs/heads/develop
  git -C "$I" config user.name i; git -C "$I" config user.email i@x.it; git -C "$I" commit -q --allow-empty -m init
  ! bash "$2/install.sh" --ci none --finish-mode squash "$I" >/dev/null 2>&1
  ! bash "$2/install.sh" --ci none --finish-mode pr "$I" >/dev/null 2>&1
  ! bash "$2/install.sh" --ci none --local --agentic --finish-mode pr "$I" >/dev/null 2>&1
  bash "$2/install.sh" --ci none "$I" >/dev/null 2>&1
  ! grep -q "^FINISH_MODE=" "$I/.taskflow"
  bash "$2/install.sh" --update --agentic --state-branch taskflow/state --finish-mode pr "$I" >/dev/null 2>&1
  test "$(grep -c "^FINISH_MODE=" "$I/.taskflow")" = 1 && grep -qx "FINISH_MODE=pr" "$I/.taskflow"
  cd "$I"
  sed -i.bak "s/^FINISH_MODE=.*/FINISH_MODE=boh/" .taskflow; rm -f .taskflow.bak
  out="$(bash tools/task.sh check 2>&1)" && exit 1
  grep -Fq "FINISH_MODE deve essere merge o pr" <<<"$out"
  sed -i.bak -e "s/^FINISH_MODE=.*/FINISH_MODE=pr/" -e "s/^AGENTIC=.*/AGENTIC=0/" .taskflow; rm -f .taskflow.bak
  out="$(bash tools/task.sh check 2>&1)" && exit 1
  grep -Fq "FINISH_MODE=pr richiede AGENTIC=1" <<<"$out"
' _ "$T/pr-lib.sh" "$HERE"
t "pr: FINISH_MODE=pr senza STATE_BRANCH separato rifiutato (installer e motore), nessun push sul ramo base" bash -c '
  set -euo pipefail; . "$1"
  J="$SB/senza-stato"; git init -q --bare "$J.git"; git -C "$J.git" symbolic-ref HEAD refs/heads/develop
  git clone -q "$J.git" "$J" 2>/dev/null; cd "$J"
  git config user.name j; git config user.email j@x.it; git switch -q -c develop
  git commit -q --allow-empty -m init; git push -qu origin develop
  base="$(git -C "$J.git" rev-parse develop)"
  out="$(bash "$2/install.sh" --agentic --ci none --finish-mode pr "$J" 2>&1)" && exit 1
  grep -Fq -- "--finish-mode pr richiede --state-branch diverso dal ramo base (develop" <<<"$out"
  ! grep -q "^FINISH_MODE=" .taskflow
  ! grep -q "^STATE_BRANCH=" .taskflow
  out="$(bash "$2/install.sh" --update --agentic --state-branch develop --finish-mode pr "$J" 2>&1)" && exit 1
  grep -Fq -- "--state-branch deve essere diverso dal ramo base (develop)" <<<"$out"
  ! grep -q "^FINISH_MODE=" .taskflow
  msg="FINISH_MODE=pr richiede STATE_BRANCH diverso da BASE_BRANCH (es. taskflow/state) per non pushare sul ramo base"
  printf "\nFINISH_MODE=pr\n" >> .taskflow
  for cmd in check board finish; do
    out="$(bash tools/task.sh $cmd 2>&1)" && exit 1
    grep -Fq "$msg" <<<"$out"
  done
  printf "\nSTATE_BRANCH=develop\n" >> .taskflow
  out="$(bash tools/task.sh finish T-000-01 2>&1)" && exit 1
  grep -Fq "$msg" <<<"$out"
  test "$(git -C "$J.git" rev-parse develop)" = "$base"
' _ "$T/pr-lib.sh" "$HERE"
TO="$pr_timeout"
cd "$HERE"

echo "Hub con repository fratelli (REPOS, repo:)"
# Libreria: hub locale agentico con due fratelli, mobile (percorso relativo) e web (URL file:// da clonare).
# La sonda fratello risponde ok solo dove c'è .fratello, cioè nel checkout dei repo fratelli e mai nell'hub.
cat > "$T/hub-lib.sh" <<'HUB_LIB'
set -euo pipefail
SB="$HUB_SANDBOX"; H="$SB/hub"; M="$SB/app-mobile"
worker() { TASKFLOW_ME=worker@fixture bash tools/task.sh "$@"; }
task_of() { ls "$H"/tasks/SPEC-000/"$1"-*.md; }
set_field() { sed -i.bak "s|^$2:.*|$2: $3|" "$1"; rm -f "$1.bak"; }
add_field() { sed -i.bak "/^id:/a\\
$2: $3
" "$1"; rm -f "$1.bak"; }
# check deve fallire e citare il messaggio $1.
check_rejects() { local out; out="$(bash tools/task.sh check 2>&1)" && return 1; grep -Fq -- "$1" <<<"$out"; }
HUB_LIB
export HUB_SANDBOX="$T/hub"
t "hub: REPOS con due fratelli; check segnala il task senza repo: finché la spec non indica l'hub (repo: hub)" bash -c '
  set -euo pipefail; mkdir "$HUB_SANDBOX"; . "$1"
  git init -q "$M"; git -C "$M" symbolic-ref HEAD refs/heads/main
  printf "mobile\n" > "$M/.fratello"; git -C "$M" add -A; git -C "$M" -c user.name=m -c user.email=m@x.it commit -qm mobile
  git init -q "$SB/web-src"; git -C "$SB/web-src" symbolic-ref HEAD refs/heads/main
  printf "web\n" > "$SB/web-src/.fratello"; git -C "$SB/web-src" add -A
  git -C "$SB/web-src" -c user.name=w -c user.email=w@x.it commit -qm web; git clone -q --bare "$SB/web-src" "$SB/web.git"
  git init -q "$H"; git -C "$H" symbolic-ref HEAD refs/heads/develop; cd "$H"
  git config user.name h; git config user.email h@x.it
  bash "$2/install.sh" --local --agentic --ci none --spec-engine legacy "$H" >/dev/null 2>&1
  printf "\nMAX_WORKERS=5\nREPOS=\"mobile=../app-mobile web=file://%s/web.git\"\nBASE_BRANCH_mobile=main\nBASE_BRANCH_web=main\n" "$SB" >> .taskflow
  mkdir -p tools/probes.local
  printf "%s\n" "if [ -f .fratello ]; then echo \"ok: \$(cat .fratello)\"; exit 0; fi" "echo \"manca: nessun .fratello in \$(pwd -P)\"; exit 1" > tools/probes.local/fratello.sh
  git add -A; git commit -qm init >/dev/null
  worker new-spec "Hub" >/dev/null
  # Con più repo in REPOS new-task richiede --repo <nome|hub> (T-048-26): il repo nasce già sul task.
  worker new-task SPEC-000 "Mobile" --repo mobile >/dev/null
  worker new-task SPEC-000 "Web" --repo web >/dev/null
  worker new-task SPEC-000 "Hub" --repo hub >/dev/null
  for id in T-000-01 T-000-02 T-000-03; do set_field "$(task_of $id)" requires fratello; done
  # Il task dell hub resta senza repo: per provare che check lo segnala finché la spec non indica l hub.
  sed -i.bak "/^repo:/d" "$(task_of T-000-03)"; rm -f "$(task_of T-000-03).bak"
  check_rejects "T-000-03: senza repo: in un hub con REPOS. Indica repo: <nome> (mobile web) oppure repo: hub (sul task o nella spec SPEC-000)"
  sp=specs/SPEC-000-hub.md; add_field "$sp" repo hub
  bash tools/task.sh check >/dev/null
  git add -A; git commit -qm spec >/dev/null
  worker freeze SPEC-000 >/dev/null
' _ "$T/hub-lib.sh" "$HERE"
t "hub: worktree di un task repo: mobile apre il fratello locale sul ramo del task da BASE_BRANCH_mobile; sonde nel fratello" bash -c '
  set -euo pipefail; . "$1"; cd "$H"
  worker claim T-000-01 >/dev/null
  out="$(worker worktree T-000-01 2>&1)"
  grep -Fq "Preflight T-000-01 su worker@fixture nel repo mobile" <<<"$out"
  grep -Eq "ok +fratello +mobile" <<<"$out"
  wt="$SB/hub.worktrees/T-000-01"
  test "$(git -C "$wt" branch --show-current)" = task/T-000-01-mobile
  test "$(cd "$(git -C "$wt" rev-parse --git-common-dir)" && pwd -P)" = "$(cd "$M/.git" && pwd -P)"
  test "$(git -C "$wt" rev-parse HEAD)" = "$(git -C "$M" rev-parse main)"
  ! git rev-parse -q --verify refs/heads/task/T-000-01-mobile
  grep -Fq "preflight ok: fratello" "$(task_of T-000-01)"
  out="$(worker preflight T-000-01 2>&1)"
  grep -Fq "Ambiente pronto per T-000-01" <<<"$out" && grep -Fq "nel repo mobile" <<<"$out"
' _ "$T/hub-lib.sh"
t "hub: worktree di un task repo: web clona l'URL in .worktrees/.repos/web e apre lì il ramo del task" bash -c '
  set -euo pipefail; . "$1"; cd "$H"
  worker claim T-000-02 >/dev/null
  test ! -e "$SB/hub.worktrees/.repos/web"
  worker worktree T-000-02 >/dev/null 2>&1
  clone="$SB/hub.worktrees/.repos/web"; wt="$SB/hub.worktrees/T-000-02"
  test "$(git -C "$clone" config remote.origin.url)" = "file://$SB/web.git"
  test "$(git -C "$wt" branch --show-current)" = task/T-000-02-web
  test "$(git -C "$wt" rev-parse HEAD)" = "$(git -C "$SB/web.git" rev-parse main)"
  test "$(cat "$wt/.fratello")" = web
  grep -Fq "preflight ok: fratello" "$(task_of T-000-02)"
' _ "$T/hub-lib.sh"
t "hub: un task dell'hub (spec con repo: hub) fa girare le sonde nell'hub" bash -c '
  set -euo pipefail; . "$1"; cd "$H"
  worker claim T-000-03 >/dev/null
  out="$(worker worktree T-000-03 2>&1)" && exit 1
  grep -Fq "nessun .fratello in $(pwd -P)" <<<"$out"
  grep -Fq "Checkout non aperto: manca fratello" <<<"$out"
  test ! -e "$SB/hub.worktrees/T-000-03"
' _ "$T/hub-lib.sh"
t "hub: check rifiuta repo: non dichiarato o spec con repo: non valido; senza REPOS tutto come prima" bash -c '
  set -euo pipefail; . "$1"; cd "$H"
  t3="$(task_of T-000-03)"; sp=specs/SPEC-000-hub.md
  add_field "$t3" repo ios
  check_rejects "T-000-03: repo '"'"'ios'"'"' non dichiarato in REPOS (dichiarati: mobile web, oppure hub)"
  git checkout -q -- "$t3"
  set_field "$sp" repo mobile
  check_rejects "repo '"'"'mobile'"'"' non valido nella spec (vuoto oppure hub)"
  # Un task già done senza repo: non si segnala anche se la spec non indica l'"'"'hub.
  set_field "$sp" repo ""; set_field "$t3" status done
  out="$(bash tools/task.sh check 2>&1)" || true
  ! grep -Fq "T-000-03: senza repo:" <<<"$out"
  git checkout -q -- "$t3" "$sp"
  # Senza REPOS: i task senza repo: sono validi, un repo: dichiarato nel task no.
  sed -i.bak "/^REPOS=/d; /^BASE_BRANCH_/d" .taskflow; rm -f .taskflow.bak
  set_field "$sp" repo ""
  check_rejects "T-000-01: repo '"'"'mobile'"'"' non dichiarato in REPOS (dichiarati: nessuno, oppure hub)"
  out="$(bash tools/task.sh check 2>&1)" || true
  ! grep -Fq "T-000-03" <<<"$out"
  git checkout -q -- .taskflow "$sp"
  bash tools/task.sh check >/dev/null
' _ "$T/hub-lib.sh"
t "hub: BASE_BRANCH_<nome>, FINISH_MODE_<nome> e REPOS letti e validati (check li elenca, gli altri comandi si fermano)" bash -c '
  set -euo pipefail; . "$1"; cd "$H"
  cfg() { git checkout -q -- .taskflow; printf "%s\n" "$@" >> .taskflow; }
  cfg "FINISH_MODE_mobile=merge" "BASE_BRANCH_web=release/2026"
  bash tools/task.sh check >/dev/null
  cfg "BASE_BRANCH_mobile=\"a..b\""
  check_rejects "BASE_BRANCH_mobile '"'"'a..b'"'"' non è un nome di ramo valido"
  out="$(bash tools/task.sh list 2>&1)" && exit 1
  grep -Fq "BASE_BRANCH_mobile '"'"'a..b'"'"' non è un nome di ramo valido" <<<"$out"
  cfg "FINISH_MODE_web=squash"
  check_rejects "FINISH_MODE_web deve essere merge o pr (valore: '"'"'squash'"'"')"
  cfg "FINISH_MODE_web=pr"
  # PUSH_CODE separa il push del codice da quello dei metadati; senza valore proprio segue PUSH.
  check_rejects "FINISH_MODE_web=pr richiede PUSH_CODE=1"
  cfg "BASE_BRANCH_mobil=main" "FINISH_MODE_ios=pr"
  check_rejects "BASE_BRANCH_mobil: repo '"'"'mobil'"'"' non dichiarato in REPOS"
  check_rejects "FINISH_MODE_ios: repo '"'"'ios'"'"' non dichiarato in REPOS"
  cfg "REPOS=\"mobile=../app-mobile app-ios=../ios web web=../w mobile=../altro hub=../h\""
  out="$(bash tools/task.sh check 2>&1)" && exit 1
  grep -Fq "REPOS: nome '"'"'app-ios'"'"' non valido" <<<"$out"
  grep -Fq "REPOS: '"'"'web'"'"' deve essere nome=percorso oppure nome=URL" <<<"$out"
  grep -Fq "REPOS: repo '"'"'mobile'"'"' dichiarato due volte" <<<"$out"
  grep -Fq "REPOS: '"'"'hub'"'"' è riservato all'"'"'hub stesso" <<<"$out"
  cfg "AGENTIC=0"
  check_rejects "REPOS richiede AGENTIC=1"
  git checkout -q -- .taskflow
  bash tools/task.sh check >/dev/null
' _ "$T/hub-lib.sh"
cd "$HERE"

echo "Hub: consegna, revisione e finish sui repo fratelli (merge e pr), postazione per repo"
fr_timeout="$TO"
if [ -n "$TO" ]; then TO="${TO% *} 90"; fi
# Libreria: hub con PUSH=1 e due fratelli. mobile (../app-mobile, ramo base develop, FINISH_MODE merge);
# web (../app-web, ramo base trunk, FINISH_MODE_web=pr, remoto GitHub simulato con insteadOf e gh finto).
# Stato (spec, task, referti) solo in hub.git; codice solo in mobile.git e web.git.
cat > "$T/fr-lib.sh" <<'FR_LIB'
set -euo pipefail
SB="$FR_SANDBOX"; H="$SB/hub"; M="$SB/app-mobile"; W="$SB/app-web"
GH_URL=https://github.com/esempio/web.git; PR_WEB=https://github.com/esempio/web
# tools/task.sh dell'hub, anche dalle worktree dei fratelli (che non hanno .taskflow).
worker() { TASKFLOW_ME=worker@fixture bash "$H/tools/task.sh" "$@"; }
control() { TASKFLOW_ME=org@fixture bash "$H/tools/task.sh" "$@"; }
human() { TASKFLOW_ME=andrea@fixture bash "$H/tools/task.sh" "$@"; }
with_gh() { PATH="$SB/bin:$PATH" "$@"; }
# Il comando deve fallire (a differenza di ! cmd, vale anche a metà di un caso con set -e).
refute() { if "$@"; then echo "doveva fallire: $*" >&2; return 1; fi; }
task_path() { (cd "$H" && ls tasks/SPEC-000/"$1"-*.md); }
# Stato e campi del task letti dal remoto dell'hub.
state_of() { git -C "$SB/hub.git" show "develop:$(task_path "$1")" | sed -n 's/^status: //p'; }
field_of() { git -C "$SB/hub.git" show "develop:$(task_path "$1")" | sed -n "s/^$2: //p"; }
report() {
  printf '{"task":"%s","round":1,"sha":"%s","reviewer":"reviewer@fixture","verdict":"approve","criteria":[{"id":"AC-1","outcome":"passato","evidence":"codice corretto"},{"id":"AC-2","outcome":"passato","evidence":"prova eseguita"}]}\n' "$1" "$2" > "$SB/report.json"
}
# Claim, worktree nel fratello, commit, submit dalla worktree, deliver e review favorevole.
deliver_approved() {
  local id="$1" file="$2" wt="$SB/hub.worktrees/$1" sha
  worker claim "$id" >/dev/null
  worker worktree "$id" >/dev/null 2>&1
  (cd "$wt" && printf '%s\n' "$id" > "$file" && git add "$file" && git commit -qm "$id: codice" && worker submit >/dev/null)
  sha="$(git -C "$wt" rev-parse HEAD)"
  control deliver "$id" "$sha" worker@fixture "Prove" >/dev/null
  report "$id" "$sha"; control review "$id" --report "$SB/report.json" >/dev/null
}
board_json() { with_gh bash tools/task.sh board --json > "$SB/board.json"; python3 -c "import json,sys; d=json.load(open(sys.argv[1])); $1" "$SB/board.json"; }
render() {
  python3 - "$H" "$@" <<'PY'
import importlib.util, sys
sys.dont_write_bytecode = True
spec = importlib.util.spec_from_file_location("bv", sys.argv[1] + "/tools/board-view.py")
bv = importlib.util.module_from_spec(spec); spec.loader.exec_module(bv)
html = bv.render_project(bv.read_board(sys.argv[1]))
for text in sys.argv[2:]:
    assert text in html, (text, html)
PY
}
FR_LIB
export FR_SANDBOX="$T/fratelli"
t "fratelli: hub con PUSH=1, mobile (merge su develop) e web (pr su trunk, remoto GitHub simulato)" bash -c '
  set -euo pipefail; mkdir "$FR_SANDBOX"; . "$1"
  sibling() { # nome checkout ramo
    git init -q --bare "$SB/$1.git"; git -C "$SB/$1.git" symbolic-ref HEAD "refs/heads/$3"
    git clone -q "$SB/$1.git" "$2" 2>/dev/null
    git -C "$2" config user.name "$1"; git -C "$2" config user.email "$1@x.it"; git -C "$2" switch -q -c "$3"
    printf "%s\n" "$1" > "$2/app.txt"; git -C "$2" add -A; git -C "$2" commit -qm "$1"; git -C "$2" push -qu origin "$3"
  }
  sibling mobile "$M" develop
  sibling web "$W" trunk
  git -C "$W" config "url.$SB/web.git.insteadOf" "$GH_URL"; git -C "$W" remote set-url origin "$GH_URL"
  git init -q --bare "$SB/hub.git"; git -C "$SB/hub.git" symbolic-ref HEAD refs/heads/develop
  git clone -q "$SB/hub.git" "$H" 2>/dev/null; cd "$H"
  git config user.name h; git config user.email h@x.it; git switch -q -c develop
  bash "$2/install.sh" --agentic --ci none --spec-engine legacy "$H" >/dev/null 2>&1
  printf "\nORCHESTRATOR_ID=org@fixture\nHUMAN_ID=andrea@fixture\nMAX_WORKERS=5\nREPOS=\"mobile=../app-mobile web=../app-web\"\nBASE_BRANCH_web=trunk\nFINISH_MODE_web=pr\n" >> .taskflow
  git add -A; git commit -qm init; git push -qu origin develop
  worker new-spec "Fratelli" >/dev/null
  worker new-task SPEC-000 "Mobile" --repo mobile >/dev/null
  worker new-task SPEC-000 "Web" --depends T-000-01 --repo web >/dev/null
  worker new-task SPEC-000 "Rifinitura" --depends T-000-02 --repo mobile >/dev/null
  bash tools/task.sh check >/dev/null
  # Da SPEC-030 new-spec e new-task con PUSH=1 committano e pubblicano da soli: non resta nulla da committare.
  test -z "$(git status --porcelain)" && test "$(git rev-parse HEAD)" = "$(git -C "$SB/hub.git" rev-parse develop)"
  human freeze SPEC-000 >/dev/null
  mkdir -p "$SB/bin" "$SB/prs"
  cat > "$SB/bin/gh" <<'"'"'GH'"'"'
#!/usr/bin/env bash
# gh simulato per esempio/web: gh api come GitHub e gh pr list per la postazione; stato della PR N in prs/N.
set -eu
D="$FR_SANDBOX/prs"
printf "%s\n" "$*" >> "$FR_SANDBOX/gh.log"
num() { echo $((100 + 10#${1##*-})); }
if [ "$1 $2" = "pr list" ]; then
  [ "$4" = github.com/esempio/web ] || exit 2
  out=""
  for f in "$D"/*; do
    [ -f "$f" ] && [ "$(cat "$f")" = open ] || continue
    n="${f##*/}"; head="integra/T-000-0$((n - 100))"; sha="$(git -C "$FR_SANDBOX/web.git" rev-parse "$head")"
    out="$out${out:+,}{\"number\":$n,\"headRefName\":\"$head\",\"headRefOid\":\"$sha\",\"isCrossRepository\":false,\"isDraft\":false,\"statusCheckRollup\":[{\"conclusion\":\"SUCCESS\"}]}"
  done
  echo "[$out]"; exit 0
fi
[ "$1 $2 $3" = "api --hostname github.com" ] || exit 2
shift 3; method=GET
if [ "$1" = -X ]; then method="$2"; shift 2; fi
endpoint="$1"; shift
api=repos/esempio/web/pulls; web=https://github.com/esempio/web/pull
case "$method $endpoint" in
  "GET $api?head=esempio:"*"&base=trunk&state=open")
    head="${endpoint#*head=esempio:}"; n="$(num "${head%%&*}")"
    if [ "$(cat "$D/$n" 2>/dev/null)" = open ]; then printf "[{\"number\":%d,\"html_url\":\"%s/%d\"}]\n" "$n" "$web" "$n"; else echo "[]"; fi ;;
  "POST $api")
    head=""; for a in "$@"; do case "$a" in head=*) head="${a#head=}" ;; esac; done
    n="$(num "$head")"; echo open > "$D/$n"
    printf "{\"number\":%d,\"html_url\":\"%s/%d\"}\n" "$n" "$web" "$n" ;;
  "PATCH $api/"*) printf "{\"number\":%s}\n" "${endpoint##*/}" ;;
  "GET $api/"*)
    case "$(cat "$D/${endpoint##*/}" 2>/dev/null)" in
      open) echo "{\"state\":\"open\",\"merged\":false}" ;;
      closed) echo "{\"state\":\"closed\",\"merged\":false}" ;;
      merged) echo "{\"state\":\"closed\",\"merged\":true,\"merged_at\":\"2026-12-10T10:00:00Z\"}" ;;
      *) exit 1 ;;
    esac ;;
  *) exit 2 ;;
esac
GH
  chmod +x "$SB/bin/gh"
' _ "$T/fr-lib.sh" "$HERE"
t "fratelli: una dipendenza tra repo diversi blocca come oggi (available, claim, board)" bash -c '
  . "$1"; cd "$H"
  out="$(worker available)"; grep -Fq T-000-01 <<<"$out"; refute grep -Fq T-000-02 <<<"$out"
  out="$(worker claim T-000-02 2>&1)" && exit 1
  grep -Fq "Dipendenza T-000-01 non completata" <<<"$out"
  test "$(state_of T-000-02)" = todo
  board_json "t={x[\"id\"]:x for x in d[\"tasks\"]}; assert t[\"T-000-02\"][\"blocked_by\"]==[\"T-000-01\"] and t[\"T-000-02\"][\"section\"]==\"bloccati\", t; assert t[\"T-000-01\"][\"repo\"]==\"mobile\" and t[\"T-000-02\"][\"repo\"]==\"web\", t"
' _ "$T/fr-lib.sh"
t "fratelli: submit dalla worktree di mobile, deliver e review --report verificano SHA e ramo nel repo mobile" bash -c '
  . "$1"; cd "$H"
  worker claim T-000-01 >/dev/null
  worker worktree T-000-01 >/dev/null 2>&1
  wt="$SB/hub.worktrees/T-000-01"; br=task/T-000-01-mobile
  (cd "$wt" && printf "uno\n" > uno.txt && git add uno.txt && git commit -qm "T-000-01: uno")
  sha="$(git -C "$wt" rev-parse HEAD)"
  # Prima di submit lo SHA non è nel remoto di mobile: deliver lo rifiuta.
  out="$(control deliver T-000-01 "$sha" worker@fixture "Prove" 2>&1)" && exit 1
  grep -Fq "non coincide con la punta disponibile di $br" <<<"$out"
  out="$(cd "$wt" && worker submit)"
  grep -Fq "T-000-01 pubblicato nel repo mobile: $sha" <<<"$out"
  test "$(git -C "$SB/mobile.git" rev-parse "$br")" = "$sha"
  refute git -C "$SB/hub.git" rev-parse -q --verify "refs/heads/$br"
  control deliver T-000-01 "$sha" worker@fixture "Prove" >/dev/null
  test "$(state_of T-000-01)" = in-review
  test "$(field_of T-000-01 delivery_base)" = "$(git -C "$SB/mobile.git" rev-parse develop)"
  report T-000-01 "$sha"; control review T-000-01 --report "$SB/report.json" >/dev/null
  test "$(field_of T-000-01 approved_commit)" = "$sha"
  git -C "$SB/hub.git" cat-file -e develop:reviews/T-000-01/round-1.json
' _ "$T/fr-lib.sh"
t "fratelli merge: finish integra lo SHA approvato nel develop di mobile; il commit di stato resta nell'hub" bash -c '
  . "$1"; cd "$H"
  sha="$(field_of T-000-01 approved_commit)"; dev="$(git -C "$SB/mobile.git" rev-parse develop)"
  # Prove mirate fallite sul merge: niente push nel repo mobile, task ancora in-review.
  if control finish T-000-01 --verify false >/dev/null 2>&1; then exit 1; fi
  test "$(git -C "$SB/mobile.git" rev-parse develop)" = "$dev"
  test "$(state_of T-000-01)" = in-review
  out="$(control finish T-000-01 --verify bash -c "test -f uno.txt && test -f app.txt")"
  grep -Fq "T-000-01 chiuso: integrato il commit approvato $sha nel repo mobile" <<<"$out"
  test "$(git -C "$SB/mobile.git" rev-parse "develop^1")" = "$dev"
  test "$(git -C "$SB/mobile.git" rev-parse "develop^2")" = "$sha"
  test "$(state_of T-000-01)" = done
  git -C "$SB/hub.git" log -1 --format=%s develop | grep -Fq "task(T-000-01): done, integrato $sha nel repo mobile"
  refute git -C "$SB/hub.git" cat-file -e develop:uno.txt 2>/dev/null
  test -z "$(git -C "$SB/mobile.git" ls-tree --name-only develop -- tasks specs reviews)"
  test ! -e "$SB/hub.worktrees/T-000-01"
  bash tools/task.sh check >/dev/null
' _ "$T/fr-lib.sh"
t "fratelli pr: sbloccato T-000-02, finish pubblica integra/T-000-02 e apre la PR verso trunk nel repo web" bash -c '
  . "$1"; cd "$H"
  worker available | grep -Fq T-000-02
  deliver_approved T-000-02 due.txt
  sha="$(field_of T-000-02 approved_commit)"; trunk="$(git -C "$SB/web.git" rev-parse trunk)"; hub="$(git -C "$SB/hub.git" rev-parse develop)"
  with_gh control finish T-000-02 --verify test -f due.txt > "$SB/out"
  ic="$(git -C "$SB/web.git" rev-parse integra/T-000-02)"
  test "$(git -C "$SB/web.git" rev-parse "integra/T-000-02^1")" = "$trunk"
  test "$(git -C "$SB/web.git" rev-parse "integra/T-000-02^2")" = "$sha"
  test "$(git -C "$SB/web.git" rev-parse trunk)" = "$trunk"
  grep -Fq -- "-X POST repos/esempio/web/pulls -f title=T-000-02: Web -f head=integra/T-000-02 -f base=trunk" "$SB/gh.log"
  grep -Fq "T-000-02 in integrazione: PR $PR_WEB/pull/102 verso trunk" "$SB/out"
  test "$(state_of T-000-02)" = integrating
  test "$(field_of T-000-02 pr_url)" = "$PR_WEB/pull/102"
  test "$(field_of T-000-02 integration_commit)" = "$ic"
  refute git -C "$SB/hub.git" rev-parse -q --verify refs/heads/integra/T-000-02
  refute git -C "$SB/hub.git" cat-file -e develop:due.txt 2>/dev/null
  # PR aperta: T-000-03 (repo mobile) aspetta ancora T-000-02.
  out="$(worker available)"; refute grep -Fq T-000-03 <<<"$out"
  with_gh control sync > "$SB/out"
  grep -Fq "T-000-02: in attesa del merge in trunk del repo web ($PR_WEB/pull/102)" "$SB/out"
  test "$(state_of T-000-02)" = integrating
' _ "$T/fr-lib.sh"
t "fratelli: list, board, board --json e postazione mostrano il repo di ogni task e PR/CI del repo web" bash -c '
  . "$1"; cd "$H"
  l="$(bash tools/task.sh list)"
  grep -Eq "^TASK +STATO +OWNER +CORSIA +LIVELLO +REPO +TITOLO" <<<"$l"
  grep -Eq "^T-000-01 +done .* forte +mobile +Mobile" <<<"$l"
  grep -Eq "^T-000-02 +integrating .* forte +web +Web" <<<"$l"
  board_json "t={x[\"id\"]:x for x in d[\"tasks\"]}; r={x[\"name\"]:x for x in d[\"repos\"]}
assert t[\"T-000-02\"][\"repo\"]==\"web\" and t[\"T-000-03\"][\"repo\"]==\"mobile\", t
assert t[\"T-000-02\"][\"prs\"]==[{\"provider\":\"github\",\"number\":102,\"state\":\"aperta\",\"ci\":\"passata\"}], t[\"T-000-02\"]
assert r[\"web\"]=={\"name\":\"web\",\"base_branch\":\"trunk\",\"finish_mode\":\"pr\",\"prs\":{\"available\":True,\"provider\":\"github\"}}, r
assert r[\"mobile\"]=={\"name\":\"mobile\",\"base_branch\":\"develop\",\"finish_mode\":\"merge\",\"prs\":{\"available\":False,\"provider\":None}}, r"
  with_gh bash tools/task.sh board > "$SB/board.txt"
  grep -Fq "Repo fratelli: mobile (develop, merge, PR/CI non disponibile) · web (trunk, pr, PR/CI github)" "$SB/board.txt"
  grep -F "T-000-02" "$SB/board.txt" | grep -F "[repo: web]" | grep -Fq "PR #102 aperta · CI passata"
  grep -F "T-000-01" "$SB/board.txt" | grep -Fq "[repo: mobile]"
  PATH="$SB/bin:$PATH" render "repo web" "repo mobile" "PR #102 aperta · CI passata" "Repo fratelli"
' _ "$T/fr-lib.sh"
t "fratelli pr: PR unita → sync chiude T-000-02 nell'hub e sblocca T-000-03 (repo mobile)" bash -c '
  . "$1"; cd "$H"; trunk="$(git -C "$SB/web.git" rev-parse trunk)"
  echo merged > "$SB/prs/102"
  with_gh control sync > "$SB/out"
  grep -Fq "T-000-02 chiuso: integrazione unita in trunk del repo web" "$SB/out"
  test "$(state_of T-000-02)" = done
  test "$(git -C "$SB/web.git" rev-parse trunk)" = "$trunk"
  test ! -e "$SB/hub.worktrees/T-000-02"
  worker available | grep -Fq T-000-03
  worker claim T-000-03 >/dev/null
  test "$(state_of T-000-03)" = in-progress
  bash tools/task.sh check >/dev/null
' _ "$T/fr-lib.sh"
t "fratelli in locale (PUSH=0): finish aggiorna il ramo base del fratello e il suo checkout; lo stato resta nell'hub" bash -c '
  set -euo pipefail; . "$1"
  L="$SB/locale"; LM="$SB/locale-mobile"
  git init -q "$LM"; git -C "$LM" symbolic-ref HEAD refs/heads/develop
  git -C "$LM" config user.name lm; git -C "$LM" config user.email lm@x.it
  printf "base\n" > "$LM/app.txt"; git -C "$LM" add -A; git -C "$LM" commit -qm init
  git init -q "$L"; git -C "$L" symbolic-ref HEAD refs/heads/develop; cd "$L"
  git config user.name l; git config user.email l@x.it
  bash "$2/install.sh" --local --agentic --ci none --spec-engine legacy "$L" >/dev/null 2>&1
  printf "\nORCHESTRATOR_ID=org@fixture\nHUMAN_ID=andrea@fixture\nREPOS=\"mobile=../locale-mobile\"\n" >> .taskflow
  git add -A; git commit -qm init
  lw() { TASKFLOW_ME=worker@fixture bash "$L/tools/task.sh" "$@"; }
  lc() { TASKFLOW_ME=org@fixture bash "$L/tools/task.sh" "$@"; }
  lw new-spec "Locale" >/dev/null; lw new-task SPEC-000 "Uno" >/dev/null
  f=tasks/SPEC-000/T-000-01-uno.md; sed -i.bak "/^id:/a\\
repo: mobile
" "$f"; rm -f "$f.bak"
  git add specs tasks; git commit -qm spec
  TASKFLOW_ME=andrea@fixture bash tools/task.sh freeze SPEC-000 >/dev/null
  lw claim T-000-01 >/dev/null; lw worktree T-000-01 "$SB/locale-wt" >/dev/null 2>&1
  (cd "$SB/locale-wt" && printf "uno\n" > uno.txt && git add uno.txt && git commit -qm "T-000-01: uno" && lw submit >/dev/null)
  sha="$(git -C "$SB/locale-wt" rev-parse HEAD)"; dev="$(git -C "$LM" rev-parse develop)"
  lc deliver T-000-01 "$sha" worker@fixture "Prove" >/dev/null
  report T-000-01 "$sha"; lc review T-000-01 --report "$SB/report.json" >/dev/null
  lc finish T-000-01 >/dev/null
  test "$(git -C "$LM" rev-parse develop^1)" = "$dev"
  test "$(git -C "$LM" rev-parse develop^2)" = "$sha"
  test "$(cat "$LM/uno.txt")" = uno && test -z "$(git -C "$LM" status --porcelain)"
  grep -Fxq "status: done" "$f"
  refute git cat-file -e develop:uno.txt 2>/dev/null
  test ! -e "$SB/locale-wt"
' _ "$T/fr-lib.sh" "$HERE"
TO="$fr_timeout"
cd "$HERE"

echo "Allineamento delle copie e suite collegate"
t "motore, launcher, board, sonde e guida sono identici allo scaffold" bash -c '
  cd "$1" || exit 1
  for file in tools/task.sh tools/task-herdr.sh tools/board-view.py AGENTIC.md; do
    cmp "scaffold/common/$file" "$file" || exit 1
  done
  diff -qr scaffold/common/tools/probes tools/probes
' _ "$HERE"
suite_timeout="$TO"
TO=""
t "contratto del launcher Herdr" bash "$HERE/tests/test-herdr.sh"
t "prove di blocco e riuso delle evidenze" bash "$HERE/tests/test-block-checks.sh"
t "hook post-worktree locale e facoltativo" bash "$HERE/tests/test-post-worktree.sh"
TO="$suite_timeout"

echo "Installer: hook, ramo di release, AGENTS.md e CLAUDE.md"
mkrepo() { git init -q "$1"; g "$1" config user.name t; g "$1" config user.email t@x.it; }
commit_on() { g "$1" symbolic-ref HEAD "refs/heads/$2"; g "$1" commit -q --allow-empty -m init; }

# AC-1 · core.hooksPath
HK="$T/hooks-altrove"; mkrepo "$HK"; g "$HK" config core.hooksPath .githooks
t "hooks altrove: l'installer non li sovrascrive e stampa la riga" bash -c '
  bash "$1/install.sh" --ci none "$2" >"$3" 2>&1 || exit 1
  test "$(git -C "$2" config --get core.hooksPath)" = .githooks || exit 1
  grep -Fq "bash tools/hooks/pre-commit" "$3" && grep -Fq -- "--hooks-path tools/hooks" "$3"
' _ "$HERE" "$HK" "$T/hooks-out"
t "--hooks-path tools/hooks forza il cambio" bash -c '
  bash "$1/install.sh" --ci none --hooks-path tools/hooks "$2" >/dev/null 2>&1 || exit 1
  test "$(git -C "$2" config --get core.hooksPath)" = tools/hooks
' _ "$HERE" "$HK"
HV="$T/hooks-vuoto"; mkrepo "$HV"
t "hooks non impostati: come oggi (tools/hooks, nessun avviso)" bash -c '
  out="$(bash "$1/install.sh" --ci none "$2" 2>&1)" || exit 1
  test "$(git -C "$2" config --get core.hooksPath)" = tools/hooks || exit 1
  ! grep -Fq "non lo cambio" <<<"$out"
' _ "$HERE" "$HV"
t "hooks già tools/hooks: reinstallazione senza avvisi" bash -c '
  out="$(bash "$1/install.sh" --ci none "$2" 2>&1)" || exit 1
  test "$(git -C "$2" config --get core.hooksPath)" = tools/hooks || exit 1
  ! grep -Fq "non lo cambio" <<<"$out"
' _ "$HERE" "$HV"

# T-016-01 AC-3 · install-hooks rispetta un core.hooksPath impostato altrove
t "install-hooks: hooksPath altrove non viene sovrascritto, avviso con riga da aggiungere" bash -c '
  cd "$1" || exit 1
  git config core.hooksPath .githooks
  out="$(bash tools/task.sh install-hooks 2>&1)" || exit 1
  test "$(git config --get core.hooksPath)" = .githooks || exit 1
  grep -Fq "bash tools/hooks/pre-commit || exit" <<<"$out" && grep -Fq "install-hooks --force" <<<"$out"
' _ "$HK"
t "install-hooks --force forza tools/hooks" bash -c '
  cd "$1" && bash tools/task.sh install-hooks --force >/dev/null 2>&1 || exit 1
  test "$(git config --get core.hooksPath)" = tools/hooks
' _ "$HK"
HX="$T/hooks-install-vuoto"; mkrepo "$HX"; cp -R "$HV/tools" "$HX/"
t "install-hooks senza hooksPath: imposta tools/hooks senza avvisi" bash -c '
  cd "$1" || exit 1
  out="$(bash tools/task.sh install-hooks 2>&1)" || exit 1
  test "$(git config --get core.hooksPath)" = tools/hooks || exit 1
  ! grep -Fq "non lo cambio" <<<"$out"
' _ "$HX"
t "install-hooks con hooksPath già tools/hooks: nessun avviso" bash -c '
  cd "$1" || exit 1
  out="$(bash tools/task.sh install-hooks 2>&1)" || exit 1
  ! grep -Fq "non lo cambio" <<<"$out"
' _ "$HX"

# AC-2 · ramo di release nella CI installata
RM="$T/release-master"; mkrepo "$RM"; commit_on "$RM" master
t "ramo master rilevato: la CI installata non contiene main" bash -c '
  bash "$1/install.sh" --ci github "$2" >/dev/null 2>&1 || exit 1
  W="$2/.github/workflows/taskflow.yml"
  grep -Fq "branches: [develop, master]" "$W" && ! grep -q main "$W"
' _ "$HERE" "$RM"
RF="$T/release-flag"; mkrepo "$RF"; commit_on "$RF" master
t "--release-branch vince sul rilevamento" bash -c '
  bash "$1/install.sh" --ci github --release-branch trunk "$2" >/dev/null 2>&1 || exit 1
  grep -Fq "branches: [develop, trunk]" "$2/.github/workflows/taskflow.yml"
' _ "$HERE" "$RF"
nt "--release-branch con nome non valido rifiutato" bash -c 'bash "$1/install.sh" --ci github --release-branch "bad..name" "$2"' _ "$HERE" "$RF"
RO="$T/origin-trunk.git"; git init -q --bare "$RO"; git -C "$RO" symbolic-ref HEAD refs/heads/trunk
RT="$T/origin-trunk"; mkrepo "$RT"; g "$RT" remote add origin "$RO"; commit_on "$RT" trunk
g "$RT" push -q origin trunk; g "$RT" remote set-head origin -a >/dev/null 2>&1
t "origin/HEAD rilevato prima di main e master" bash -c '
  bash "$1/install.sh" --ci github "$2" >/dev/null 2>&1 || exit 1
  grep -Fq "branches: [develop, trunk]" "$2/.github/workflows/taskflow.yml"
' _ "$HERE" "$RT"
RD="$T/release-default"; mkrepo "$RD"; commit_on "$RD" develop
t "nessun ramo di release rilevato: resta main, come oggi" bash -c '
  bash "$1/install.sh" --ci github "$2" >/dev/null 2>&1 || exit 1
  grep -Fq "branches: [develop, main]" "$2/.github/workflows/taskflow.yml"
' _ "$HERE" "$RD"

# AC-3 · AGENTS.md e CLAUDE.md
AE="$T/agents-esistente"; mkrepo "$AE"; commit_on "$AE" develop
printf '# Regole del progetto\n\nRispondi in italiano.\n' > "$AE/AGENTS.md"
t "AGENTS.md esistente: sezione aggiunta una sola volta, anche alla reinstallazione" bash -c '
  bash "$1/install.sh" --ci none "$2" >/dev/null 2>&1 || exit 1
  bash "$1/install.sh" --ci none "$2" >/dev/null 2>&1 || exit 1
  F="$2/AGENTS.md"
  test "$(grep -c "<!-- taskflow -->" "$F")" = 1 || exit 1
  grep -Fq "Rispondi in italiano." "$F" && grep -Fq "tools/task.sh" "$F"
' _ "$HERE" "$AE"
t "CLAUDE.md creato di default anche senza squadra claude (SPEC-016 RF-1)" bash -c 'test -f "$1/CLAUDE.md"' _ "$AE"
AN="$T/agents-nuovo"; mkrepo "$AN"; commit_on "$AN" develop
t "AGENTS.md nuovo: copia dello scaffold, invariata alla reinstallazione" bash -c '
  bash "$1/install.sh" --ci none "$2" >/dev/null 2>&1 || exit 1
  bash "$1/install.sh" --ci none "$2" >/dev/null 2>&1 || exit 1
  cmp "$2/AGENTS.md" "$1/scaffold/common/AGENTS.md"
' _ "$HERE" "$AN"
CE="$T/claude-esistente"; mkrepo "$CE"; commit_on "$CE" develop
printf '# CLAUDE del progetto\n' > "$CE/CLAUDE.md"
t "CLAUDE.md esistente: sezione aggiunta una sola volta, anche alla reinstallazione" bash -c '
  bash "$1/install.sh" --ci none "$2" >/dev/null 2>&1 || exit 1
  bash "$1/install.sh" --ci none "$2" >/dev/null 2>&1 || exit 1
  test "$(grep -c "<!-- taskflow -->" "$2/CLAUDE.md")" = 1 && grep -Fq "CLAUDE del progetto" "$2/CLAUDE.md"
' _ "$HERE" "$CE"
CF="$T/claude-flag"; mkrepo "$CF"; commit_on "$CF" develop
t "--claude-md crea CLAUDE.md con la sezione" bash -c '
  bash "$1/install.sh" --ci none --claude-md "$2" >/dev/null 2>&1 || exit 1
  test "$(grep -c "<!-- taskflow -->" "$2/CLAUDE.md")" = 1
' _ "$HERE" "$CF"
CT="$T/claude-squadra"; mkrepo "$CT"; commit_on "$CT" develop
t "squadra che usa il client claude: CLAUDE.md creato" bash -c '
  bash "$1/install.sh" --ci none --team generic "$2" >/dev/null 2>&1 || exit 1
  test -f "$2/CLAUDE.md"
' _ "$HERE" "$CT"

# T-016-01 AC-1 · CLAUDE.md di default, con o senza squadra, senza duplicare la sezione
CD="$T/claude-default"; mkrepo "$CD"; commit_on "$CD" develop
t "installazione senza opzioni: CLAUDE.md creato con la sezione una sola volta, anche reinstallando" bash -c '
  bash "$1/install.sh" --ci none "$2" >/dev/null 2>&1 || exit 1
  bash "$1/install.sh" --ci none "$2" >/dev/null 2>&1 || exit 1
  test -f "$2/CLAUDE.md" && test "$(grep -c "<!-- taskflow -->" "$2/CLAUDE.md")" = 1
' _ "$HERE" "$CD"
CG="$T/claude-default-team"; mkrepo "$CG"; commit_on "$CG" develop
t "installazione con --team generic: CLAUDE.md creato di default" bash -c '
  bash "$1/install.sh" --ci none --team generic "$2" >/dev/null 2>&1 || exit 1
  test "$(grep -c "<!-- taskflow -->" "$2/CLAUDE.md")" = 1
' _ "$HERE" "$CG"

# T-016-01 AC-2 · --no-claude-md
NA="$T/no-claude-agents"; mkrepo "$NA"; commit_on "$NA" develop
printf '# Regole del progetto\n\nRispondi in italiano.\n' > "$NA/AGENTS.md"
t "--no-claude-md: niente CLAUDE.md, AGENTS.md riceve la sezione una sola volta (anche reinstallando)" bash -c '
  bash "$1/install.sh" --ci none --no-claude-md "$2" >/dev/null 2>&1 || exit 1
  bash "$1/install.sh" --ci none --no-claude-md "$2" >/dev/null 2>&1 || exit 1
  test ! -e "$2/CLAUDE.md" || exit 1
  test "$(grep -c "<!-- taskflow -->" "$2/AGENTS.md")" = 1 && grep -Fq "Rispondi in italiano." "$2/AGENTS.md"
' _ "$HERE" "$NA"
NE="$T/no-claude-esistente"; mkrepo "$NE"; commit_on "$NE" develop
printf '# CLAUDE del progetto\n' > "$NE/CLAUDE.md"
t "--no-claude-md non modifica un CLAUDE.md esistente" bash -c '
  bash "$1/install.sh" --ci none --no-claude-md "$2" >/dev/null 2>&1 || exit 1
  test "$(cat "$2/CLAUDE.md")" = "# CLAUDE del progetto" && test "$(grep -c "<!-- taskflow -->" "$2/CLAUDE.md")" = 0
' _ "$HERE" "$NE"

# AC-4 · prompt guidato del README. Da SPEC-021 (T-021-02) il prompt passa dal wizard: chiede preset e squadra
# e mostra team.tsv in anteprima, invece di elencare i flag --stack e --team.
t "README: il prompt guidato propone il preset della squadra e l'anteprima del wizard" bash -c '
  prompt="$(awk "/^\`\`\`text\$/{p=1;next} p&&/^\`\`\`\$/{exit} p" "$1/README.md")"
  grep -Fq "Quale preset (generic, godot, kmp, web) e quali persone/macchine formano la squadra?" <<<"$prompt" &&
  grep -Fq "install.sh --wizard <progetto> --dry-run" <<<"$prompt" && grep -Fq "Fammi vedere .taskflow, team.tsv" <<<"$prompt" &&
  grep -Fq -- "--team kmp|godot|web|generic" "$1/README.md"
' _ "$HERE"

# SPEC-014 RF-3 · mappa dei client (AC-2, AC-3, AC-6)
t "installer copia la mappa dei client, identica allo scaffold" bash -c '
  cmp "$1/scaffold/common/tools/clients.sh" "$2/tools/clients.sh" && cmp "$1/scaffold/common/tools/clients.sh" "$1/tools/clients.sh"
' _ "$HERE" "$AE"
t "le copie in radice di clients, task.sh e task-herdr.sh coincidono con lo scaffold" bash -c '
  cd "$1" || exit 1
  for file in tools/clients.sh tools/task.sh tools/task-herdr.sh; do cmp "scaffold/common/$file" "$file" || exit 1; done
' _ "$HERE"
t "--update non tocca tools/clients.local.sh del progetto" bash -c '
  CL="$2/clients-locali"; mkdir -p "$CL"; git init -q "$CL"; git -C "$CL" config user.name c; git -C "$CL" config user.email c@x.it
  git -C "$CL" symbolic-ref HEAD refs/heads/develop; git -C "$CL" commit -q --allow-empty -m init
  bash "$1/install.sh" --ci none "$CL" >/dev/null 2>&1 || exit 1
  printf "%s\n" "client_define aider aider-cli --model arg" > "$CL/tools/clients.local.sh"
  before="$(cksum < "$CL/tools/clients.local.sh")"
  bash "$1/install.sh" --update "$CL" >/dev/null 2>&1 || exit 1
  test "$before" = "$(cksum < "$CL/tools/clients.local.sh")" && test -f "$CL/tools/clients.sh"
' _ "$HERE" "$T"
CK="$T/squadra-client"; mkrepo "$CK"; commit_on "$CK" develop
bash "$HERE/install.sh" --ci none --team generic "$CK" >/dev/null 2>&1
awk -F'\t' 'BEGIN{OFS="\t"} /^# confermato:/{print "# confermato: test"; next} /^#/{print; next} $1=="specialista"{$5="aider"} $2=="tu@macchina"{$2="ana@mac"} {print}' "$CK/team.tsv" > "$CK/team.new" && mv "$CK/team.new" "$CK/team.tsv"
t "check rifiuta in team.tsv un client assente dalla mappa, indicando dove aggiungerlo" bash -c '
  cd "$1" && ! bash tools/task.sh check > "$2" 2>&1 && grep -Fq "'aider'" "$2" && grep -Fq "tools/clients.local.sh" "$2"
' _ "$CK" "$T/check-client"
printf '%s\n' '# Client del progetto' 'client_define aider aider-cli --model arg' > "$CK/tools/clients.local.sh"
t "check accetta il client aggiunto in tools/clients.local.sh" bash -c 'cd "$1" && bash tools/task.sh check >/dev/null 2>&1' _ "$CK"
awk -F'\t' 'BEGIN{OFS="\t"} $1=="specialista"{$5="-"} {print}' "$CK/team.tsv" > "$CK/team.trattino"
t "check accetta un membro senza client (trattino)" bash -c '
  cd "$1" && cp team.tsv team.aider.bak && cp team.trattino team.tsv && rc=0; bash tools/task.sh check >/dev/null 2>&1 || rc=$?; cp team.aider.bak team.tsv; exit $rc
' _ "$CK"

# SPEC-014 AC-4 · guida all'adozione (esempi verificati a mano sul progetto di prova)
t "guida: la sezione copre hook, rami, client aggiuntivi, spec esterne e CLAUDE.md" bash -c '
  f="$1/scaffold/common/AGENTIC.md"
  for h in "## Adottare il flusso in un progetto esistente" "### Hook già configurati" "### Convenzioni dei rami" "### Client aggiuntivi" "### Spec esterne collegate" "### CLAUDE.md"; do grep -Fxq "$h" "$f" || exit 1; done
  grep -Fq "BRANCH_TEMPLATE='"'"'feat/{id}-{slug}'"'"'" "$f" && grep -Fq "client_define aider aider-cli --model arg" "$f" && grep -Fq "bash tools/task.sh brief T-000-01 worker" "$f"
' _ "$HERE"

t "guida: le frasi corrette su spec esterne, percorso dell'installer e hook ci sono, quelle sbagliate no" bash -c '
  f="$1/scaffold/common/AGENTIC.md"
  grep -Fq "Li scrivi nella spec del flusso e nel task del flusso, non nella fonte esterna" "$f" || exit 1
  ! grep -Fq "Nella spec della fonte esterna:" "$f" || exit 1
  grep -Fq "bash /percorso/agentic-dev-workflow/install.sh" "$f" || exit 1
  ! grep -Fq "bash install.sh" "$f" || exit 1
  grep -Fq "Oppure rilancia con --hooks-path tools/hooks per forzare il cambio." "$f"
' _ "$HERE"
t "README: i client aggiuntivi sono citati accanto al launcher" bash -c 'grep -Fq "tools/clients.local.sh" "$1/README.md"' _ "$HERE"

# SPEC-010 RF-5 / T-010-04 AC-1 · progetto nuovo: ogni percorso citato esiste o la guida dice cosa fare
t "T-010-04 AC-1: in un progetto nuovo i percorsi citati da AGENTIC.md esistono o hanno una regola per il caso assente" bash -c '
  P="$2/nuovo-guida"; mkdir -p "$P"; git init -q "$P"; git -C "$P" config user.name c; git -C "$P" config user.email c@x.it
  git -C "$P" symbolic-ref HEAD refs/heads/develop; git -C "$P" commit -q --allow-empty -m init
  bash "$1/install.sh" --ci none --agentic "$P" >/dev/null 2>&1 || exit 1
  cd "$P" || exit 1
  # percorsi che la guida stessa spiega: sorgente della skill, esempi, ramo, opzioni, file creati a runtime
  # (new-spec e new-task creano manifest, requirements, design e task; .walden/ nasce solo con SPEC_ENGINE=walden;
  # /agente è il suffisso dell identità, non un percorso)
  grep -Fq "\`new-spec\` crea il manifest \`specs/SPEC-NNN-<slug>.md\`" AGENTIC.md && grep -Fq "\`new-spec\` collega \`.walden/specs/<slug>/\`" AGENTIC.md || exit 1
  ok_missing="|.walden/|.walden/specs/<slug>/|/agente|specs/SPEC-NNN-<slug>.md|specs/SPEC-NNN/design.md|specs/SPEC-NNN/requirements.md|tasks/SPEC-NNN/T-NNN-NN-*.md|.claude/agents/|.codex/agents/|/percorso/agentic-dev-workflow/install.sh|agents/reviewer.md|feat/T-000-01-checkout-carta|install.sh|origin/HEAD|docs/retrospettive/SPEC-NNN.md|integra/<ID>|reviews/<task>/|scaffold/common/review-report.schema.json|scaffold/common/tools/task-herdr.sh|taskflow/state|team.tsv|tools/clients.local.sh|"
  bad=0
  while IFS= read -r p; do
    [ -e "${p%%[<\[]*}" ] && continue
    case "$ok_missing" in *"|$p|"*) continue ;; esac
    case "$p" in docs/decisioni.md|docs/retrospettive/|docs/retrospettive/README.md) continue ;; esac
    echo "percorso senza regola: $p"; bad=1
  done < <(grep -o "\`[^\` ]*\`" AGENTIC.md | tr -d "\`" | grep -E "/|\.(md|sh|py|tsv|json)$" | sort -u)
  [ "$bad" = 0 ] || exit 1
  [ ! -e docs/decisioni.md ] && [ ! -e docs/retrospettive ] || exit 1
  grep -Fq "non ha \`docs/decisioni.md\` né \`docs/retrospettive/\`" AGENTIC.md &&
  grep -Fq "se mancano, saltali" AGENTIC.md &&
  grep -Fq "se il file manca, crealo" AGENTIC.md
' _ "$HERE" "$T"

# T-010-03 — input sicuri nel log, glob in requires, segnaposto in team.tsv
echo "Input sicuri: log, requires e segnaposto"
cat > "$T/ac1.sh" <<'AC1'
now() { echo T; }; me() { echo luca; }
eval "$(sed -n '/^log_line()/p' "$1")"
log_line "$2" "$(printf 'motivo\n---\nstatus: done')"
test "$(wc -l < "$2" | tr -d ' ')" = 1 && grep -Fq -- '- T — luca — motivo --- status: done' "$2"
AC1
t "AC-1 motivo con a capo resta una riga nel log, senza toccare il front matter" bash "$T/ac1.sh" "$HERE/tools/task.sh" "$T/ac1.log"
AC_DIR="$T/ac-input"; rm -rf "$AC_DIR"; mkdir -p "$AC_DIR"
git init -q "$AC_DIR"; g "$AC_DIR" config user.name luca; g "$AC_DIR" config user.email luca@x.it
t "AC-2 e AC-3: installazione per i test di input" bash "$HERE/install.sh" --ci none --spec-engine legacy "$AC_DIR"
publish_install "$AC_DIR" develop
cd "$AC_DIR"
bash tools/task.sh new-spec "Input" >/dev/null 2>&1 && bash tools/task.sh new-task SPEC-000 "Glob" >/dev/null 2>&1
AC_TASK="$(ls tasks/SPEC-000/T-000-01-*.md)"
awk '/^depends_on:/ { print; print "requires: *"; next } { print }' "$AC_TASK" > "$AC_TASK.new" && mv "$AC_TASK.new" "$AC_TASK"
t "AC-2 requires con * è rifiutato come capacità, senza espansione dei nomi di file" bash -c "bash tools/task.sh check 2>&1 | grep -Fq \"capacità sconosciuta '*' in requires\" && ! bash tools/task.sh check 2>&1 | grep -q 'capacità sconosciuta .AGENTIC.md.'"
cp "$HERE/scaffold/common/team.tsv" team.tsv && sed -i.bak 's/^# confermato:$/# confermato: test 2026-12-09/' team.tsv && rm -f team.tsv.bak
t "AC-3 squadra confermata con tu@macchina: check indica il membro" bash -c "bash tools/task.sh check 2>&1 | grep -Fq 'specialista ha ancora il segnaposto tu@macchina'"
cd "$HERE"

echo "Risultato: $PASS ok, $FAILN falliti"; [ "$FAILN" = 0 ]
