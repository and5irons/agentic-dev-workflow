---
name: agentic-dev-workflow
description: Imposta o usa il flusso Spec → Freeze → Task con prenotazione via Git. Supporta team remoti, orchestrazione di agenti con worktree, passaggi di consegne e revisione indipendente del commit.
---

# Agentic Dev Workflow

Regola: nessuno sviluppa senza **spec congelata** e **task prenotato da sé**. Il lock è un commit pushato
sul ramo di integrazione: se due colleghi prenotano insieme, il secondo push è rifiutato e lo script si ferma.
Gira su macOS (bash 3.2), Linux, Windows (Git Bash). Il motore è `scaffold/common/tools/task.sh` in questa skill;
la documentazione per gli umani è nel `README.md` e, una volta installata, in `WORKFLOW.md` del progetto.

## Modalità A — Inizializzare un progetto

1. Ispeziona il repo: `git remote -v`, `git branch -a`. Ramo di integrazione = `develop` se esiste, altrimenti
   chiedi (o `main`). Hosting GitHub → `--ci github`, GitLab → `--ci gitlab`.
2. Esegui l'installer **dalla cartella di questa skill**, sul progetto:
   `bash <cartella-skill>/install.sh --agentic --stack godot|generic --base <ramo> --ci github|gitlab|none <progetto>`
   (`--local` se più agenti lavorano nella stessa cartella dello stesso PC: niente push automatici né rami)
   (`--agentic` per worktree separate e revisione del commit prima di integrare)
   (stack `godot`: `.gdignore`, `.godot/` in `.gitignore`, template e regole Godot; `generic` per il resto).
   Se la skill non ha i file su disco (es. sull'account Claude), crea **identici** i file della sezione
   "File da creare" qui sotto, `chmod +x tools/task.sh tools/task-herdr.sh tools/hooks/pre-commit`, e per Godot aggiungi
   `.gdignore` vuoto in `specs/`, `tasks/`, `tools/` e `.godot/` nel `.gitignore`. Poi `bash tools/task.sh install-hooks`.
3. Adatta: nei template e in `CLAUDE.md` sostituisci gli esempi con i moduli/path e le piattaforme del progetto
   (per Android/KMP: moduli Gradle invece di scene/nodi).
4. Crea `SPEC-000` di bootstrap con i task reali del setup (build/export, CI, branding) usando
   `new-spec` / `new-task`, poi compila i contenuti.
5. Verifica: `bash tools/task.sh check` → `list`. Collauda, se puoi, con un remoto bare e due cloni.
6. Non committare né pushare senza che l'utente lo chieda. Se `.github/workflows/` non è scrivibile, metti il
   file in `tools/ci/` e di' all'utente di spostarlo. Aggiornare un progetto già installato: `install.sh --update`.

## Modalità B — Lavorare nel flusso

Per progetti con `AGENTIC=1` in `.taskflow`, usa la modalità C per prenotazione, consegna e chiusura.

- **Spec**: `tools/task.sh new-spec "Titolo"` → compila Requisito funzionale (RF-n osservabili), Struttura,
  Impatto sul codice (tabella file + rischi di conflitto), Fuori scopo. Prima del freeze committa e pusha.
- **Task**: `new-task SPEC-NNN "Titolo" [--depends T-..,T-..]`. Atomici: 1 task = 1 ramo = 1 PR, ≤ 1 giorno,
  "File toccati" precisi, criteri verificabili. Due task sullo stesso file → dipendenza esplicita o accorpali.
- **Freeze**: `freeze SPEC-NNN`. Dopo, la spec non si tocca (hook + CI): cambio requisiti = nuova spec `amends:`.
- **Prenotare**: `available` → `claim T-NNN-NN` (solo su conferma dell'utente; da `develop`).
- **Chiudere**: `finish` dal ramo del task — commit, push, merge su develop, push, task `done`. Un solo comando.
- **Sospendere**: `pause "motivo"` — salva e pusha il ramo, libera il task; chi lo riprende con `claim` lo ritrova.
- `finish`/`pause` su un task non tuo si fermano prima di toccare develop; `--force` solo se l'utente dice che è concordato.
- **Modalità locale** (`.taskflow` con `PUSH=0 BRANCHES=0`, installer `--local`): più agenti nella stessa cartella.
  Lock = commit locale serializzato da `.git/taskflow.lock`, niente push né rami; usa sempre il tuo
  `TASKFLOW_ME=<nome-agente>`; chiudi con `finish T-NNN-NN -- <solo i tuoi file>`; mai `git add -A`/`stash`/`reset --hard`;
  non pushare (lo fa l'utente quando vuole). Su zsh elenca i file per esteso: `F="a b"; git add $F` non si spezza.
- Mai modificare a mano `status/owner/claimed_at/branch` o il blocco `## Log`.
- Prima di `finish`: spunta nel file del task solo i criteri davvero verificati, gli altri restano aperti con una nota.

## Modalità C — Orchestrare agenti e collaboratori remoti

Riprendi il ruolo assegnato usando la guida [AGENTIC.md](scaffold/common/AGENTIC.md),
installata anche nella radice del progetto. Contiene le fonti versionate per ricostruire
il contesto e il brief portabile con criteri, checkout, SHA, prove del task, prove
di blocco e scelta di client e modello. Per un’evolutiva lo specialista parte
dall’indice delle retrospettive e collega le lezioni pertinenti al nuovo lavoro.

Il worker pubblica con `submit` dalla worktree. L’orchestratore registra con
`deliver` lo SHA consegnato, prepara una sessione nuova per il revisore e importa
il referto per criterio. Per il revisore usa anche il profilo [reviewer](agents/reviewer.md).
Quando lo SHA è approvato l’orchestratore integra sul ramo base con `finish <id>`.
Herdr è facoltativo. Usa `tools/task-herdr.sh` quando serve avviare un client in
un checkout separato.

## Problemi comuni

| Errore | Causa e rimedio |
|---|---|
| `Push rifiutato … (n/3)` | Normale: qualcuno ha pushato prima. Lo script riallinea da solo; se fallisce 3 volte, `git pull --rebase` su develop e riprova. |
| `Conflitto nel merge con develop` (in `finish`) | Sul ramo del task: `git merge develop`, risolvi, committa, rilancia `finish`. |
| `Operazione da fare su 'develop'` | `claim`/`freeze`/`release` vanno lanciati da develop: committa sul ramo, `git switch develop`. |
| `File nuovi non committati in specs/ o tasks/` | Committa e pusha spec e task in draft prima di `freeze` o `claim`. |
| `X: unbound variable` su macOS | Bash 3.2: una variabile seguita da un carattere non ASCII (es. `$br…`). Usa sempre `${br}`. |
| `.lock` sotto `.git` dopo un errore | Un git interrotto: se nessun git è in corso, togli il file `.lock` indicato. |
| Hook non scatta | Ogni clone: `bash tools/task.sh install-hooks`. |
| `Un'altra operazione task.sh è in corso` | Modalità locale: l'altro agente sta prenotando/chiudendo. Riprova; se è rimasto appeso, `rmdir .git/taskflow.lock`. |

Test della skill: `bash tests/test.sh` (remoto locale, due colleghi, corsa sul claim).

## File da creare

Versione 0.2.0. Copia esatta della cartella `scaffold/`: non modificare questa sezione a mano, rigenerala con `tools/build-single.py`.

### `.taskflow`
```bash
# Configurazione del flusso spec/task (letta da tools/task.sh)
BASE_BRANCH=develop
REMOTE=origin
BRANCH_PREFIX=task/
# PUSH=0 mantiene i commit locali. In modalità locale classica usa anche BRANCHES=0.
PUSH=1
BRANCHES=1
# Modalità agentica: BRANCHES=1, worktree separate e revisione prima del merge.
AGENTIC=0
# Massimo di worker attivi in modalità agentica (da 1 a 3).
MAX_WORKERS=2
# Commit di soli metadati (claim, freeze, review, sospensioni) con [skip ci] quando vengono pushati da soli. 0 per disattivare.
SKIP_CI_META=1
# Postazione (task.sh board): soglie di attenzione in ore.
# Prenotazione senza commit sul ramo, ramo prenotato mai pubblicato, ramo fermo.
ATTN_CLAIM_HOURS=4
ATTN_PUBLISH_HOURS=8
ATTN_IDLE_HOURS=24
# Identità operative del pilota. Compila entrambe per separare orchestratore e persona.
# Vuote mantengono compatibilità con le installazioni a identità unica.
ORCHESTRATOR_ID=""
HUMAN_ID=""
# Sul remoto assegna credenziali distinte e proteggi le ref: Taskflow non autentica
# TASKFLOW_ME. Dai al worker scrittura sul proprio ramo e al revisore accesso in lettura.
# Limita il ramo di integrazione a orchestratore e persona. Solo la persona integra main.
# Per il freeze usa un gate umano sulla transizione draft -> frozen nel remoto o nel
# checkout di controllo. Configura tali protezioni prima di affidarti a ruoli separati.
# In locale usa checkout e sandbox distinti. Una worktree da sola condivide il Git comune.
```

### `tools/task.sh`
```bash
#!/usr/bin/env bash
# task.sh — flusso Spec → Freeze → Task con prenotazione via git.
# Funziona su macOS, Linux e Windows (Git Bash). Nessuna dipendenza oltre git/awk/sed.
#
# Il "lock" di un task è un commit pushato sul ramo di integrazione (BASE_BRANCH):
# se due persone prenotano lo stesso task, il secondo push viene rifiutato
# (non fast-forward), lo script riallinea, vede il task già preso e si ferma.
#
# Con PUSH=0 i commit su BASE_BRANCH restano locali e sono serializzati da un mutex nel Git comune.
# BRANCHES=0 usa un checkout condiviso. AGENTIC=1 BRANCHES=1 usa rami e worktree separati.
# Owner nel formato persona/agente@macchina: vedi me() e TASKFLOW_ME/PERSON/AGENT/MACHINE.
set -euo pipefail

CALLER_DIR="$PWD"
ROOT="$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "✗ Non sei in un repository git" >&2; exit 1; }
cd "$ROOT"

BASE_BRANCH=develop; REMOTE=origin; BRANCH_PREFIX=task/; PUSH=1; BRANCHES=1; AGENTIC=0; MAX_WORKERS=2
ORCHESTRATOR_ID=""; HUMAN_ID=""
[ -f .taskflow ] && . ./.taskflow
FINISH_AS_ORCHESTRATOR=0
SPECS_DIR=specs; TASKS_DIR=tasks
SPEC_STATUSES="draft frozen ready done"
TASK_STATUSES="todo in-progress in-review changes-requested suspended done"

# ---------- utilità ----------
die()  { echo "✗ $*" >&2; exit 1; }
info() { echo "→ $*"; }
ok()   { echo "✓ $*"; }
now()  { date -u +%Y-%m-%dT%H:%MZ; }
# Identità: persona/agente@macchina (es. andrea/claude@mac; andrea@dell per il lavoro a mano).
# TASKFLOW_ME la impone per intero; altrimenti TASKFLOW_PERSON (default git user.name),
# TASKFLOW_AGENT (default vuoto) e TASKFLOW_MACHINE (default hostname breve).
me_person() {
  if [ -n "${TASKFLOW_ME:-}" ]; then printf '%s\n' "${TASKFLOW_ME%%[/@]*}"; return; fi
  if [ -n "${TASKFLOW_PERSON:-}" ]; then printf '%s\n' "$TASKFLOW_PERSON"; return; fi
  local n; n="$(git config user.name || true)"; [ -n "$n" ] || n="$(git config user.email || true)"
  [ -n "$n" ] || die "Configura git user.name (o TASKFLOW_PERSON)"; printf '%s\n' "$n"
}
me() {
  if [ -n "${TASKFLOW_ME:-}" ]; then printf '%s\n' "$TASKFLOW_ME"; return; fi
  local p a m; p="$(me_person)"; a="${TASKFLOW_AGENT:-}"
  # Una persona che contiene già @ o / (es. una mail come git user.name) è un'identità completa.
  case "$p" in */*|*@*) printf '%s\n' "$p"; return ;; esac
  m="${TASKFLOW_MACHINE-}"; [ -n "${TASKFLOW_MACHINE+x}" ] || m="$(hostname -s 2>/dev/null || hostname 2>/dev/null || true)"
  m="$(printf '%s' "$m" | LC_ALL=C tr '[:upper:]' '[:lower:]' | LC_ALL=C sed 's/[^a-z0-9._-]/-/g')"
  printf '%s%s%s\n' "$p" "${a:+/$a}" "${m:+@$m}"
}
# Un task è mio se l'owner coincide con me(), o con il solo nome semplice (formato vecchio).
owner_is_me() {
  local o="$1"; [ -n "$o" ] || return 1
  [ "$o" = "$(me)" ] && return 0
  # Formato vecchio: l'owner era il solo nome (senza @ né /, che me() già restituisce per intero).
  case "$o" in */*|*@*) return 1 ;; esac
  [ "$o" = "$(me_person)" ]
}
slug() { echo "$1" | LC_ALL=C tr '[:upper:]' '[:lower:]' | LC_ALL=C sed 's/[^a-z0-9]/-/g; s/--*/-/g; s/^-//; s/-$//' | cut -c1-40; }
esc() { printf '%s' "$1" | sed 's/[\/&|]/\\&/g'; }
in_list() { local x="$1"; shift; for i in $*; do [ "$i" = "$x" ] && return 0; done; return 1; }

# front matter: blocco tra le prime due righe '---'
fm_get() { [ -f "${1:-}" ] || return 0; awk -v k="$2" '/^---[[:space:]]*$/{n++; if(n==2) exit; next} n==1 && index($0,k":")==1 {sub("^"k":[ ]*",""); sub(/[ \r]+$/,""); print; exit}' "$1"; }
fm_set() {
  [ -f "${1:-}" ] || return 1
  local tmp; tmp="$(mktemp)"
  awk -v k="$2" -v v="$3" '
    /^---[[:space:]]*$/ { if (++n == 2 && !found) print k": "v }
    n==1 && index($0,k":")==1 { print k": "v; found=1; next }
    {print}
  ' "$1" > "$tmp"
  cat "$tmp" > "$1"; rm -f "$tmp"
}
log_line() { printf -- '- %s — %s — %s\n' "$(now)" "$(me)" "$2" >> "$1"; }

spec_file() { local f; f="$(find "$SPECS_DIR" -maxdepth 1 \( -name "$1-*.md" -o -name "$1.md" \) 2>/dev/null | head -1)"; [ -n "$f" ] || die "Spec $1 non trovata"; echo "$f"; }
task_file() { local f; f="$(find "$TASKS_DIR" -mindepth 2 -maxdepth 2 \( -name "$1-*.md" -o -name "$1.md" \) 2>/dev/null | head -1)"; [ -n "$f" ] || die "Task $1 non trovato"; echo "$f"; }
all_specs() { find "$SPECS_DIR" -maxdepth 1 -name 'SPEC-*.md' 2>/dev/null | sort; }
all_tasks() { find "$TASKS_DIR" -mindepth 2 -maxdepth 2 -name 'T-*.md' 2>/dev/null | sort; }

require_base() {
  local cur; cur="$(git rev-parse --abbrev-ref HEAD)"
  [ "$cur" = "$BASE_BRANCH" ] || die "Operazione da fare su '$BASE_BRANCH' (sei su '$cur').
  Committa/pusha il lavoro sul tuo ramo, poi: git switch $BASE_BRANCH"
  git diff --cached --quiet || die "Hai modifiche in stage: committale o toglile prima."
  # Modalità locale classica: un task file modificato da un altro agente (es. spunte) non deve
  # bloccare tutti. Ogni operazione committa solo i propri file (pathspec), quindi basta l'assenza di stage.
  [ "$PUSH:$AGENTIC" = 0:0 ] && return 0
  if [ "$AGENTIC" = 1 ]; then
    git ls-files --error-unmatch .taskflow >/dev/null 2>&1 && git diff --quiet -- .taskflow ||
      die "Committa .taskflow sul ramo $BASE_BRANCH prima di proseguire."
  fi
  git diff --quiet -- "$SPECS_DIR" "$TASKS_DIR" || die "Modifiche non committate in $SPECS_DIR/ o $TASKS_DIR/: sistemale prima."
  [ -z "$(git ls-files --others --exclude-standard -- "$SPECS_DIR" "$TASKS_DIR")" ] || die "File nuovi non committati in $SPECS_DIR/ o $TASKS_DIR/: committali prima."
}
sync_base() { [ "$PUSH" = 0 ] && return 0; git pull -q --rebase --autostash "$REMOTE" "$BASE_BRANCH" || die "Pull fallito: risolvi e riprova."; }

# Mutex di cartella: due task.sh nella stessa cartella non modificano spec/task insieme.
# I checkout collegati condividono il mutex con il clone principale.
LOCKDIR="$(git rev-parse --git-common-dir)/taskflow.lock"
LOCK_HELD=0
lock() {
  [ "$LOCK_HELD" = 0 ] || return 0
  local i
  for i in $(seq 1 50); do
    if mkdir "$LOCKDIR" 2>/dev/null; then
      LOCK_HELD=1
      # Il mutex resta alla shell principale anche quando l'operazione usa sostituzioni di comando.
      trap '[ "$BASH_SUBSHELL" -ne 0 ] || [ "$LOCK_HELD" != 1 ] || rmdir "$LOCKDIR" 2>/dev/null || true' EXIT
      return 0
    fi
    sleep 0.2
  done
  die "Un'altra operazione task.sh è in corso ($LOCKDIR). Se è rimasta appesa: rmdir $LOCKDIR"
}

commit_transition() {
  local msg="$1"; shift
  if git add -- "$@" && git commit -q -m "$msg" -- "$@"; then return 0; fi
  if [ "$AGENTIC" = 1 ]; then
    git restore --source=HEAD --staged --worktree -- "$@" ||
      die "Commit fallito e ripristino dei metadati non riuscito."
  fi
  die "Commit dei metadati fallito."
}

# Esegue: sync → $apply (valida+modifica, stampa i file toccati) → commit → push. Ritenta se il push è rifiutato.
# Con PUSH=0: solo $apply → commit locale (il lock è il commit, serializzato dal mutex).
transact() {
  local msg="$1" apply="$2" try files
  TRANSACTION_CHANGED=0
  lock
  if [ "$PUSH" = 0 ]; then
    files="$($apply)" || exit 1
    [ -n "$files" ] || return 0
    # shellcheck disable=SC2086
    commit_transition "$msg" $files
    TRANSACTION_CHANGED=1
    return 0
  fi
  for try in 1 2 3; do
    sync_base
    files="$($apply)" || exit 1
    [ -n "$files" ] || return 0
    # shellcheck disable=SC2086
    # Evita la CI soltanto se il push contiene il solo commit di metadati.
    if [ "${SKIP_CI_META:-1}" = 1 ] && [ "$(git rev-list --count "$REMOTE/$BASE_BRANCH..HEAD" 2>/dev/null || echo 1)" = 0 ]; then
      commit_transition "$msg [skip ci]" $files
    else
      commit_transition "$msg" $files
    fi
    if git push -q "$REMOTE" "HEAD:$BASE_BRANCH" 2>/dev/null; then
      TRANSACTION_CHANGED=1
      return 0
    fi
    info "Push rifiutato (qualcuno ha pushato prima di te): riallineo e ricontrollo… ($try/3)"
    git reset -q --keep HEAD~1
  done
  die "Impossibile pushare dopo 3 tentativi."
}

# La prenotazione e l'esito sono commit di metadati. La build gira fuori dal
# mutex e su uno snapshot immutabile, così altri task possono avanzare.
block_check_inputs() {
  git -c core.quotePath=true ls-tree -r --full-tree "$1" |
    awk -F '\t' '$2 !~ /^(specs|tasks|reviews)\//' | git hash-object --stdin
}

block_check_context() {
  local dep deps spec_state lane
  BLOCK_TASK="$(task_file "$ID")" || return 1
  BLOCK_SPEC="$(spec_file "$(fm_get "$BLOCK_TASK" spec)")" || return 1
  BLOCK_PROFILE="$(fm_get "$BLOCK_TASK" block_profile)"
  [[ "$BLOCK_PROFILE" =~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ ]] ||
    { echo "✗ $ID: manca un block_profile valido." >&2; return 1; }
  spec_state="$(fm_get "$BLOCK_SPEC" status)"
  in_list "$spec_state" "frozen ready done" ||
    { echo "✗ $ID: la spec deve essere congelata." >&2; return 1; }
  deps="$(fm_get "$BLOCK_TASK" depends_on | tr ',' ' ')"
  [ -n "$deps" ] || { echo "✗ $ID: indica le dipendenze del blocco." >&2; return 1; }
  for dep in $deps; do
    [ "$(fm_get "$(task_file "$dep")" status)" = done ] ||
      { echo "✗ $ID: dipendenza $dep non ancora integrata." >&2; return 1; }
  done
  lane="$(fm_get "$BLOCK_SPEC" lane_branch)"
  if is_lane_target "$(spec_target "$BLOCK_SPEC")"; then
    [ -n "$lane" ] && git check-ref-format --branch "$lane" >/dev/null ||
      { echo "✗ $ID: corsia di integrazione mancante." >&2; return 1; }
    if [ "$PUSH" = 1 ]; then lane="refs/remotes/$REMOTE/$lane"; else lane="refs/heads/$lane"; fi
  else
    lane=HEAD
  fi
  BLOCK_COMMIT="$(git rev-parse --verify "$lane^{commit}")" || return 1
  BLOCK_INPUT="$(block_check_inputs "$BLOCK_COMMIT")" || return 1
  BLOCK_KEY="$(printf '%s\0' "$BLOCK_PROFILE" "$BLOCK_ENV" "$BLOCK_COMMAND" "$BLOCK_INPUT" | git hash-object --stdin)" || return 1
}

block_check_ready() {
  [ "$(fm_get "$BLOCK_TASK" block_check_status)" = passed ] &&
    [ "$(fm_get "$BLOCK_TASK" block_check_key)" = "$BLOCK_KEY" ]
}

_block_check_reserve() {
  require_operator orchestratore
  local state
  block_check_context || return 1
  if block_check_ready || [ "$(fm_get "$BLOCK_TASK" block_check_status)" = running ]; then return 0; fi
  state="$(fm_get "$BLOCK_TASK" status)"
  in_list "$state" "todo done" ||
    { echo "✗ $ID: stato incompatibile con una verifica di blocco ($state)." >&2; return 1; }
  [ "$state" != todo ] || fm_set "$BLOCK_TASK" status in-progress
  fm_set "$BLOCK_TASK" owner "$(me)"
  fm_set "$BLOCK_TASK" claimed_at "$(now)"
  fm_set "$BLOCK_TASK" block_check_status running
  fm_set "$BLOCK_TASK" block_check_run "$BLOCK_RUN"
  fm_set "$BLOCK_TASK" block_check_key "$BLOCK_KEY"
  fm_set "$BLOCK_TASK" block_check_commit "$BLOCK_COMMIT"
  fm_set "$BLOCK_TASK" block_check_input "$BLOCK_INPUT"
  fm_set "$BLOCK_TASK" block_check_command "$BLOCK_COMMAND"
  fm_set "$BLOCK_TASK" block_check_environment "$BLOCK_ENV"
  fm_set "$BLOCK_TASK" block_check_exit ""
  log_line "$BLOCK_TASK" "block-check avvio $BLOCK_RUN — $BLOCK_COMMIT — $BLOCK_PROFILE — $BLOCK_ENV — input $BLOCK_INPUT — $BLOCK_COMMAND_TEXT"
  echo "$BLOCK_TASK"
}

_block_check_record() {
  require_operator orchestratore
  local tf sf all=1 sibling result=failed
  tf="$(task_file "$ID")" || return 1
  [ "$(fm_get "$tf" block_check_run)" = "$BLOCK_RUN" ] &&
    [ "$(fm_get "$tf" block_check_status)" = running ] ||
    { echo "✗ $ID: la prenotazione della prova è cambiata." >&2; return 1; }
  if [ "$BLOCK_EXIT" = 0 ]; then
    result=passed
    fm_set "$tf" status done
  elif [ "$(fm_get "$tf" status)" = in-progress ]; then
    fm_set "$tf" status todo
  fi
  fm_set "$tf" block_check_status "$result"
  fm_set "$tf" block_check_exit "$BLOCK_EXIT"
  log_line "$tf" "block-check $result $BLOCK_RUN — $(fm_get "$tf" block_check_commit) — exit $BLOCK_EXIT"
  echo "$tf"
  if [ "$result" = passed ]; then
    sf="$(spec_file "$(fm_get "$tf" spec)")" || return 1
    for sibling in $(find "$TASKS_DIR/$(fm_get "$tf" spec)" -name 'T-*.md'); do
      [ "$(fm_get "$sibling" status)" = done ] || all=0
    done
    if [ "$all" = 1 ]; then
      if is_lane_target "$(spec_target "$sf")"; then fm_set "$sf" status ready; else fm_set "$sf" status done; fi
      echo "$sf"
    fi
  fi
  return 0
}

block_check_sync() {
  if [ "$PUSH" = 1 ]; then
    git fetch -q --prune "$REMOTE" "+refs/heads/*:refs/remotes/$REMOTE/*" ||
      die "Remoto non raggiungibile: non si può confermare la prova di blocco."
    [ "$1" != status ] || [ "$(git rev-parse HEAD)" = "$(git rev-parse "$REMOTE/$BASE_BRANCH")" ] ||
      die "Aggiorna il checkout del ramo base prima di verificare il blocco."
  fi
}

cmd_block_check() {
  require_agentic
  local ID="" mode=run BLOCK_ENV="" BLOCK_RUN BLOCK_EXIT BLOCK_COMMAND BLOCK_COMMAND_TEXT
  local BLOCK_TASK BLOCK_SPEC BLOCK_PROFILE BLOCK_COMMIT BLOCK_INPUT BLOCK_KEY build result executed
  if [ "$#" -gt 0 ]; then ID="$1"; shift; fi
  [[ "$ID" =~ ^T-[0-9]+-[0-9]+$ ]] || die "Indica il task di verifica T-NNN-NN."
  require_base; require_clean
  case "${1:-}" in
    --abandon)
      [ "$#" = 2 ] && is_commit_id "$2" || die "Uso: task.sh block-check T-NNN-NN --abandon <ID esecuzione>"
      BLOCK_RUN="$2"; BLOCK_EXIT=130
      transact "task($ID): abbandona prova di blocco" _block_check_record
      ok "$ID verifica interrotta. È possibile riprovare."
      return ;;
    --status) mode=status; shift ;;
  esac
  [ "$#" -ge 4 ] && [ "$1" = --env ] &&
    [[ "$2" =~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ ]] && [ "$3" = -- ] ||
    die "Uso: task.sh block-check T-NNN-NN [--status] --env <ambiente> -- <comando> [argomenti]"
  BLOCK_ENV="$2"; shift 3
  BLOCK_COMMAND="$(printf '%s\0' "$@" | git hash-object --stdin)"
  BLOCK_COMMAND_TEXT="$(printf '%q ' "$@")"
  block_check_sync "$mode"
  if [ "$mode" = status ]; then
    block_check_context || return 1
    if block_check_ready; then
      ok "$ID prova valida: $(fm_get "$BLOCK_TASK" block_check_commit) — $BLOCK_PROFILE — $BLOCK_ENV — input $BLOCK_INPUT"
      return 0
    fi
    result="$(fm_get "$BLOCK_TASK" block_check_status)"
    if [ "$result" = passed ]; then result="superata: input, comando o ambiente cambiati"; fi
    die "$ID blocco non pronto (${result:-prova mancante})."
  fi
  require_operator orchestratore
  BLOCK_RUN="$(printf '%s\0' "$(me)" "$(date +%s)" "$$" "$RANDOM" "$RANDOM" | git hash-object --stdin)"
  transact "task($ID): prenota verifica di blocco" _block_check_reserve
  BLOCK_TASK="$(task_file "$ID")"
  if [ "$TRANSACTION_CHANGED" = 0 ]; then
    if [ "$(fm_get "$BLOCK_TASK" block_check_status)" = running ]; then
      info "$ID verifica già in corso."
    else
      ok "$ID riuso prova di $(fm_get "$BLOCK_TASK" block_check_commit)."
    fi
    return 0
  fi
  executed="$(fm_get "$BLOCK_TASK" block_check_commit)"
  LOCK_HELD=0; rmdir "$LOCKDIR" || die "Impossibile rilasciare il mutex prima della prova."
  BLOCK_EXIT=125
  if build="$(mktemp -d "${TMPDIR:-/tmp}/taskflow-block.XXXXXXXX")"; then
    if git worktree add -q --detach "$build/source" "$executed"; then
      if (cd "$build/source" && "$@"); then BLOCK_EXIT=0; else BLOCK_EXIT=$?; fi
      git worktree remove --force "$build/source" || info "Worktree di verifica da ripulire: $build/source"
    fi
    rmdir "$build" 2>/dev/null || true
  fi
  lock; require_clean
  transact "task($ID): registra prova di blocco" _block_check_record
  [ "$BLOCK_EXIT" = 0 ] || die "$ID verifica fallita (exit $BLOCK_EXIT)."
  block_check_sync status
  block_check_context && block_check_ready ||
    die "$ID prova passata, ma il blocco corrente richiede una nuova verifica."
  ok "$ID prova passata sullo SHA $executed."
}

# ---------- comandi ----------
cmd_new_spec() {
  local title="${1:-}"; [ -n "$title" ] || die "Uso: task.sh new-spec \"Titolo\""
  local n last; last="$(all_specs | sed -n 's/.*SPEC-\([0-9]*\).*/\1/p' | sort -n | tail -1)"
  if [ -z "$last" ]; then n=000; else n="$(printf '%03d' $((10#$last + 1)))"; fi
  local f="$SPECS_DIR/SPEC-$n-$(slug "$title").md"
  sed -e "s/{{ID}}/SPEC-$n/g" -e "s/{{TITLE}}/$(esc "$title")/g" -e "s/{{AUTHOR}}/$(esc "$(me)")/g" -e "s/{{DATE}}/$(now)/g" "$SPECS_DIR/_TEMPLATE.md" > "$f"
  mkdir -p "$TASKS_DIR/SPEC-$n"
  ok "Creata $f — compilala, poi aggiungi i task con: task.sh new-task SPEC-$n \"Titolo\""
}

cmd_new_task() {
  local spec="${1:-}" title="${2:-}" deps=""; shift 2 2>/dev/null || die "Uso: task.sh new-task SPEC-NNN \"Titolo\" [--depends T-..,T-..]"
  [ "${1:-}" = "--depends" ] && deps="${2:-}"
  local sf; sf="$(spec_file "$spec")"
  local d; for d in $(echo "$deps" | tr ',' ' '); do task_file "$d" >/dev/null; done
  local st; st="$(fm_get "$sf" status)"
  [ "$st" = "done" ] && die "$spec è chiusa: apri una nuova spec (amends: $spec)."
  [ "$st" = "frozen" ] && info "Attenzione: $spec è congelata. Aggiungi solo task che non cambiano i requisiti."
  local num="${spec#SPEC-}" dir="$TASKS_DIR/$spec" last n
  mkdir -p "$dir"
  last="$(find "$dir" -name "T-$num-*.md" | sed -n "s/.*T-$num-\([0-9][0-9]*\).*/\1/p" | sort -n | tail -1)"
  n="$(printf '%02d' $((10#${last:-0} + 1)))"
  local id="T-$num-$n" f="$dir/T-$num-$n-$(slug "$title").md"
  sed -e "s/{{ID}}/$id/g" -e "s/{{SPEC}}/$spec/g" -e "s/{{TITLE}}/$(esc "$title")/g" -e "s/{{DEPS}}/$deps/g" -e "s/{{DATE}}/$(now)/g" "$TASKS_DIR/_TEMPLATE.md" > "$f"
  ok "Creato $f"
}

# Ambiente richiesto (SPEC-003): capacità che un task può dichiarare in requires:.
# Catalogo di base, più le sonde del progetto in tools/probes/ e tools/probes.local/ (<nome>.sh).
CAPABILITIES="git python3 node android-sdk android-emulator adb-device xcode ios-simulator godot4 gh glab herdr"
known_capability() {
  local c="$1" base
  in_list "$c" "$CAPABILITIES" && return 0
  case "$c" in
    network:*) printf '%s' "${c#network:}" | grep -Eq '^[A-Za-z0-9]([A-Za-z0-9.-]*[A-Za-z0-9])?(:[0-9]+)?$' && return 0 ;;
    jdk*) printf '%s' "${c#jdk}" | grep -Eq '^[0-9]+$' && return 0 ;;
  esac
  base="${c%%:*}"
  printf '%s' "$base" | grep -Eq '^[A-Za-z0-9][A-Za-z0-9._-]*$' || return 1
  [ -f "tools/probes/$base.sh" ] || [ -f "tools/probes.local/$base.sh" ]
}

# Corsie (SPEC-002): target di una spec. Vuoto = corrente (spec scritte prima delle corsie).
valid_target() { case "$1" in ""|corrente|futura) return 0 ;; esac; printf '%s' "$1" | grep -Eq '^v?[0-9][0-9A-Za-z._-]*$'; }
is_lane_target() { [ -n "$1" ] && [ "$1" != corrente ]; }
spec_target() { local t; t="$(fm_get "$1" target)"; echo "${t:-corrente}"; }

spec_lane() {
  local lane
  if ! is_lane_target "$(spec_target "$1")"; then return 0; fi
  lane="$(fm_get "$1" lane_branch)"
  case "$lane" in lane/?*) ;; *) die "$(fm_get "$1" id): ramo di corsia non valido." ;; esac
  git check-ref-format --branch "$lane" >/dev/null || die "Ramo di corsia non valido: $lane"
  printf '%s\n' "$lane"
}

task_lane() {
  local spec
  spec="$(spec_file "$(fm_get "$1" spec)")" || return 1
  spec_lane "$spec"
}

integration_tip() {
  local lane="$1"
  if [ -z "$lane" ]; then git rev-parse HEAD; return; fi
  if [ "$PUSH" = 1 ]; then
    git fetch -q "$REMOTE" "refs/heads/$lane:refs/remotes/$REMOTE/$lane" ||
      die "Il ramo di corsia non è disponibile sul remoto: $lane"
    git rev-parse --verify "refs/remotes/$REMOTE/$lane^{commit}"
  else
    git rev-parse --verify "refs/heads/$lane^{commit}"
  fi
}

# La policy Git e il sandbox applicano i permessi reali, oltre al controllo operativo.
operator_identity() (
  if [ -f .taskflow ]; then . ./.taskflow; fi
  [ "$AGENTIC" = 1 ] || return 0
  case "$1" in
    orchestratore) printf '%s\n' "$ORCHESTRATOR_ID" ;;
    persona) printf '%s\n' "$HUMAN_ID" ;;
  esac
)
require_operator() {
  local expected
  expected="$(operator_identity "$1")" || return 1
  [ -z "$expected" ] || [ "$(me)" = "$expected" ] ||
    die "Operazione riservata al ruolo $1 ($expected)."
}

_freeze_apply() {
  require_operator persona || return 1
  local sf tg; sf="$(spec_file "$ID")" || return 1
  [ "$(fm_get "$sf" status)" = "draft" ] || { echo "✗ $ID non è in draft (stato: $(fm_get "$sf" status))" >&2; return 1; }
  [ -n "$(find "$TASKS_DIR/$ID" -name 'T-*.md' 2>/dev/null)" ] || { echo "✗ $ID non ha task: scomponila prima di congelarla" >&2; return 1; }
  tg="${FREEZE_TARGET:-$(fm_get "$sf" target)}"
  valid_target "$tg" || { echo "✗ target '$tg' sconosciuto: corrente, futura o un nome di versione (es. 2.0)" >&2; return 1; }
  [ -z "$FREEZE_TARGET" ] || fm_set "$sf" target "$FREEZE_TARGET"
  # Il target si decide al freeze: una spec non corrente ha un ramo di integrazione proprio.
  if is_lane_target "$tg"; then fm_set "$sf" lane_branch "lane/$(basename "$sf" .md)"; fi
  fm_set "$sf" status frozen; fm_set "$sf" frozen_at "$(now)"
  echo "$sf"
}
cmd_freeze() {
  ID="${1:-}"; FREEZE_TARGET=""
  [ -n "$ID" ] || die "Uso: task.sh freeze SPEC-NNN [--target corrente|futura|<versione>]"
  case "${2:-}" in --target) FREEZE_TARGET="${3:-}"; [ -n "$FREEZE_TARGET" ] || die "Indica il target dopo --target." ;; "") ;; *) die "Uso: task.sh freeze SPEC-NNN [--target …]" ;; esac
  valid_target "$FREEZE_TARGET" || die "target '$FREEZE_TARGET' sconosciuto: corrente, futura o un nome di versione (es. 2.0)"
  require_base; transact "spec($ID): freeze" _freeze_apply
  local sf lb; sf="$(spec_file "$ID")"; lb="$(fm_get "$sf" lane_branch)"
  if [ -n "$lb" ]; then
    # Il ramo di corsia parte da develop (che ora contiene il freeze); se c'è già, si riusa.
    if [ "$PUSH" = 1 ]; then
      if git ls-remote --exit-code --heads "$REMOTE" "$lb" >/dev/null 2>&1; then info "Il ramo di corsia $lb esiste già su $REMOTE: lo riuso."
      else git push -q "$REMOTE" "HEAD:refs/heads/$lb" || die "$ID è congelata ma il ramo $lb non è stato pubblicato. Riprova: git push $REMOTE HEAD:refs/heads/$lb"
      fi
    else
      git rev-parse -q --verify "refs/heads/$lb" >/dev/null || git branch "$lb" HEAD
    fi
    ok "$ID congelata per la corsia $(spec_target "$sf"): il codice dei suoi task andrà in $lb, non in $BASE_BRANCH."
  else
    ok "$ID congelata: i task sono prenotabili."
  fi
}

validate_worker_cap() {
  case "$MAX_WORKERS" in
    1|2|3) ;;
    *) die "MAX_WORKERS deve essere 1, 2 o 3 (valore: '$MAX_WORKERS')." ;;
  esac
}

require_worker_slot() (
  local f active=0
  # In remoto sync_base può aver aggiornato il cap prima di questo tentativo.
  MAX_WORKERS=2
  if [ -f .taskflow ]; then . ./.taskflow; fi
  validate_worker_cap
  for f in $(all_tasks); do
    if [ "$(fm_get "$f" status)" = in-progress ]; then
      active=$((active + 1))
    fi
  done
  [ "$active" -lt "$MAX_WORKERS" ] ||
    die "Nessuno slot worker libero ($active/$MAX_WORKERS)."
)

review_round_count() {
  local round
  round="$(fm_get "$1" review_round)"
  [[ "${round:-0}" =~ ^[0-9]{1,9}$ ]] || die "Contatore di revisione non valido."
  printf '%s\n' "$((10#${round:-0}))"
}

review_budget_allows() {
  local round
  round="$(review_round_count "$1")" || return 1
  [ "$round" -lt 2 ] || [ "$(fm_get "$1" authorized_review_round)" = "$((round + 1))" ]
}

review_delivery_is_stale() {
  local branch tip
  branch="$(fm_get "$1" branch)"
  [ -n "$branch" ] || return 1
  tip="$(published_commit "$branch")" || return 1
  [ -n "$tip" ] && [ "$tip" != "$(fm_get "$1" delivered_commit)" ]
}

_claim_apply() {
  local tf sf st owner dep; tf="$(task_file "$ID")" || return 1; sf="$(spec_file "$(fm_get "$tf" spec)")" || return 1
  [ "$(fm_get "$sf" status)" = "frozen" ] || { echo "✗ La spec $(fm_get "$tf" spec) non è congelata: niente sviluppo." >&2; return 1; }
  if [ -n "$(fm_get "$tf" block_profile)" ]; then
    echo "✗ $ID è un task di verifica: usa block-check dal ramo base." >&2; return 1
  fi
  st="$(fm_get "$tf" status)"; owner="$(fm_get "$tf" owner)"
  case "$st" in
    todo|suspended) ;;
    changes-requested)
      [ "$AGENTIC" = 1 ] || return 1
      ;;
    in-review)
      if [ "$AGENTIC" != 1 ] || ! review_delivery_is_stale "$tf"; then
        echo "✗ $ID ha una consegna in revisione ancora corrente." >&2; return 1
      fi
      if ! review_budget_allows "$tf"; then
        fm_set "$tf" status changes-requested
        fm_set "$tf" approved_commit ""
        log_line "$tf" "escalation: consegna superata e budget di revisione esaurito"
        echo "$tf"
        return 0
      fi
      ;;
    in-progress) echo "✗ $ID è già prenotato da: $owner (dal $(fm_get "$tf" claimed_at))" >&2; return 1 ;;
    *) echo "✗ $ID è in stato '$st'" >&2; return 1 ;;
  esac
  local lane
  lane="$(spec_lane "$sf")" || return 1
  if [ -n "$lane" ]; then
    [ "$AGENTIC" = 1 ] || { echo "✗ Le corsie future richiedono la modalità agentica." >&2; return 1; }
    integration_tip "$lane" >/dev/null || return 1
  fi
  for dep in $(fm_get "$tf" depends_on | tr ',' ' '); do
    [ "$(fm_get "$(task_file "$dep")" status)" = "done" ] || { echo "✗ Dipendenza $dep non completata" >&2; return 1; }
  done
  if [ "$AGENTIC" = 1 ]; then
    review_budget_allows "$tf" || { echo "✗ $ID: budget esaurito, serve authorize-review." >&2; return 1; }
    require_worker_slot || return 1
  fi
  fm_set "$tf" status in-progress; fm_set "$tf" owner "$(me)"; fm_set "$tf" claimed_at "$(now)"
  # Un ramo collegato con adopt resta quello del task.
  [ -n "$(fm_get "$tf" branch)" ] || fm_set "$tf" branch "$BRANCH_PREFIX$(basename "$tf" .md)"
  if [ "$AGENTIC" = 1 ]; then
    fm_set "$tf" approved_commit ""
    if [ -n "$(fm_get "$tf" delivered_commit)" ]; then fm_set "$tf" delivered_commit ""; fi
  fi
  log_line "$tf" "claim${st:+ (era $st)}"
  echo "$tf"
}
cmd_claim() {
  ID="${1:-}"; [ -n "$ID" ] || die "Uso: task.sh claim T-NNN-NN [--no-branch]"
  # Anche il controllo dell'indice va serializzato con il commit del collega.
  lock
  # La modalità agentica non assegna task finché la squadra proposta non è confermata da una persona.
  if [ "$AGENTIC" = 1 ] && [ -f team.tsv ] && ! team_confirmed; then
    die "team.tsv non è confermato: rivedi la squadra e scrivi chi e quando dopo '# confermato:'. Fino ad allora niente assegnazioni."
  fi
  require_base; transact "task($ID): claim by $(me)" _claim_apply
  local tf br; tf="$(task_file "$ID")"; br="$(fm_get "$tf" branch)"
  [ "$(fm_get "$tf" status)" = in-progress ] ||
    die "$ID: escalation registrata, serve authorize-review prima di prenotare."
  ok "$ID prenotato da $(me)."
  if [ "$BRANCHES" = 1 ] && [ "$AGENTIC" != 1 ] && [ "${2:-}" != "--no-branch" ]; then
    if git ls-remote --exit-code --heads "$REMOTE" "$br" >/dev/null 2>&1; then
      git fetch -q "$REMOTE" "$br" && git switch -q -c "$br" --track "$REMOTE/$br" 2>/dev/null || git switch -q "$br"
      ok "Ripreso il ramo esistente $br (task sospeso in precedenza)."
    else
      git switch -q -c "$br"; ok "Sei sul ramo $br — buon lavoro."
    fi
  fi
}

_release_apply() {
  local tf owner sf all state; tf="$(task_file "$ID")" || return 1; owner="$(fm_get "$tf" owner)"
  state="$(fm_get "$tf" status)"
  if [ "$state" != in-progress ] && [ "$AGENTIC:$state" != 1:in-review ]; then
    echo "✗ $ID non può essere rilasciato dallo stato $state." >&2
    return 1
  fi
  if [ "$FINISH_AS_ORCHESTRATOR:$AGENTIC:$MODE" != 1:1:done ]; then
    owner_is_me "$owner" || [ "${FORCE:-0}" = 1 ] ||
      { echo "✗ $ID è di $owner. Usa --force solo se concordato." >&2; return 1; }
  fi
  if [ "$MODE" = done ]; then
    fm_set "$tf" status done; log_line "$tf" "done"
  else
    fm_set "$tf" status suspended; log_line "$tf" "suspended: $REASON"
  fi
  echo "$tf"
  sf="$(spec_file "$(fm_get "$tf" spec)")" || return 1; all=1
  for t in $(find "$TASKS_DIR/$(fm_get "$tf" spec)" -name 'T-*.md'); do [ "$(fm_get "$t" status)" = done ] || all=0; done
  if [ "$all" = 1 ]; then
    if is_lane_target "$(spec_target "$sf")"; then fm_set "$sf" status ready; else fm_set "$sf" status done; fi
    echo "$sf"
  fi
}
cmd_release() {
  ID="${1:-}"; MODE=""; REASON=""; FORCE=0; shift || true
  while [ $# -gt 0 ]; do case "$1" in
    --done) MODE=done ;; --suspend) MODE=suspend; REASON="${2:-}"; shift ;; --force) FORCE=1 ;; esac; shift; done
  [ -n "$ID" ] && [ -n "$MODE" ] || die "Uso: task.sh release T-NNN-NN --done | --suspend \"motivo\" [--force]"
  [ "$AGENTIC" != 1 ] || die "In modalità agentica usa finish o pause dal checkout del ramo base."
  [ "$MODE" = suspend ] && [ -z "$REASON" ] && die "Indica il motivo della sospensione."
  if [ "$MODE" = suspend ] && [ "$BRANCHES" = 1 ] && [ "$PUSH" = 1 ]; then
    local tf0 br; tf0="$(task_file "$ID")"; br="$(fm_get "$tf0" branch)"
    git ls-remote --exit-code --heads "$REMOTE" "$br" >/dev/null 2>&1 || info "Attenzione: il ramo $br non è su $REMOTE. Pushalo, così chi riprende il task trova il lavoro."
  fi
  require_base; transact "task($ID): $MODE" _release_apply
  ok "$ID rilasciato ($MODE)."
}

cmd_list() {
  local filter="${1:-}" f st delivered approval round sp lane lvl profile check_state
  printf '%-10s %-8s %-10s %s\n' SPEC STATO CORSIA TITOLO
  for f in $(all_specs); do printf '%-10s %-8s %-10s %s\n' "$(fm_get "$f" id)" "$(fm_get "$f" status)" "$(spec_target "$f")" "$(fm_get "$f" title)"; done
  echo
  printf '%-10s %-12s %-18s %-10s %-8s %s\n' TASK STATO OWNER CORSIA LIVELLO TITOLO
  for f in $(all_tasks); do
    st="$(fm_get "$f" status)"
    [ -z "$filter" ] || [ "$filter" = "$st" ] || continue
    delivered="$(fm_get "$f" delivered_commit)"
    approval="$(fm_get "$f" approved_commit)"
    round="$(fm_get "$f" review_round)"
    sp="$(find "$SPECS_DIR" -maxdepth 1 -name "$(fm_get "$f" spec)-*.md" 2>/dev/null | head -1)"
    if [ -n "$sp" ]; then lane="$(spec_target "$sp")"; else lane="?"; fi
    lvl="$(fm_get "$f" level)"
    printf '%-10s %-12s %-18s %-10s %-8s %s' "$(fm_get "$f" id)" "$st" "$(fm_get "$f" owner)" "$lane" "${lvl:-forte}" "$(fm_get "$f" title)"
    if [ -n "$delivered" ]; then printf ' [consegna=%s]' "$delivered"; fi
    if [ -n "$approval" ]; then printf ' [approvazione=%s]' "$approval"; fi
    if [ -n "$round" ]; then printf ' [giro=%s]' "$round"; fi
    profile="$(fm_get "$f" block_profile)"
    if [ -n "$profile" ]; then
      check_state="$(fm_get "$f" block_check_status)"
      printf ' [verifica=%s/%s]' "$profile" "${check_state:-mancante}"
    fi
    printf '\n'
  done
}
cmd_available() {
  # Di default solo la corsia corrente (RF-4 di SPEC-002): le evolutive per versioni future non intralciano la coda.
  local f st spec spec_path dep dep_path ready lane want=corrente profile
  case "${1:-}" in
    "") ;; --all) want="" ;;
    --lane) want="${2:-}"; [ -n "$want" ] || die "Uso: task.sh available [--lane corrente|futura|<versione> | --all]" ;;
    *) die "Uso: task.sh available [--lane corrente|futura|<versione> | --all]" ;;
  esac
  for f in $(all_tasks); do
    st="$(fm_get "$f" status)"
    if [ "$AGENTIC" = 1 ] && [ "$st" = changes-requested ]; then
      review_budget_allows "$f" || continue
    else
      in_list "$st" "todo suspended" || continue
    fi
    spec="$(fm_get "$f" spec)"
    spec_path="$(spec_file "$spec")" || return 1
    [ "$(fm_get "$spec_path" status)" = frozen ] || continue
    lane="$(spec_target "$spec_path")"
    [ -z "$want" ] || [ "$lane" = "$want" ] || continue
    ready=1
    for dep in $(fm_get "$f" depends_on | tr ',' ' '); do
      dep_path="$(task_file "$dep")" || return 1
      if [ "$(fm_get "$dep_path" status)" != done ]; then ready=0; fi
    done
    [ "$ready" = 1 ] || continue
    printf '%-10s %-10s %s' "$(fm_get "$f" id)" "$st" "$(fm_get "$f" title)"
    profile="$(fm_get "$f" block_profile)"
    if [ -n "$profile" ]; then printf '  [verifica di blocco: %s]' "$profile"; fi
    if [ "$lane" != corrente ]; then printf '  [corsia: %s]' "$lane"; fi
    printf '\n'
  done
}
cmd_mine() { local f; for f in $(all_tasks); do owner_is_me "$(fm_get "$f" owner)" && [ "$(fm_get "$f" status)" = in-progress ] && echo "$(fm_get "$f" id)  $(fm_get "$f" title)  [$(fm_get "$f" branch)]"; done; return 0; }

# Corpo della spec senza la riga 'status:' e 'frozen_at:' (che possono cambiare dopo il freeze)
spec_frozen_part() { awk '/^---[[:space:]]*$/{n++} n==1 && (/^status:/ || /^frozen_at:/) {next} {sub(/\r$/,""); print}'; }

is_commit_id() { [[ "$1" =~ ^([[:xdigit:]]{40}|[[:xdigit:]]{64})$ ]]; }

check_review_metadata() {
  local f="$1" id="$2" st="$3" delivered approval round branch
  delivered="$(fm_get "$f" delivered_commit)"
  approval="$(fm_get "$f" approved_commit)"
  round="$(fm_get "$f" review_round)"

  case "$st" in
    in-progress|in-review|changes-requested)
      [ -n "$(fm_get "$f" owner)" ] && [ -n "$(fm_get "$f" claimed_at)" ] ||
        e "$id $st senza owner/claimed_at"
      ;;
  esac

  if [ -n "$delivered" ] && ! is_commit_id "$delivered"; then
    e "$id: delivered_commit deve essere uno SHA completo"
  fi
  if [ -n "$approval" ] && ! is_commit_id "$approval"; then
    e "$id: approved_commit deve essere uno SHA completo"
  fi
  if [ -n "$round" ] && ! [[ "$round" =~ ^[0-9]+$ ]]; then
    e "$id: review_round deve essere un intero non negativo"
  fi
  # Il flusso 0.1.0 registra le approvazioni senza il campo delivered_commit.
  if [ -n "$delivered" ] && [ -n "$approval" ] && [ "$delivered" != "$approval" ]; then
    e "$id: approved_commit non coincide con delivered_commit"
  fi

  case "$st" in
    todo)
      if [ -n "$delivered" ] || [ -n "$approval" ] || [[ "$round" =~ [1-9] ]]; then
        e "$id: todo con metadati di revisione"
      fi
      ;;
    in-review|changes-requested)
      branch="$(fm_get "$f" branch)"
      [ -n "$branch" ] && [ -n "$delivered" ] || e "$id $st senza branch/delivered_commit"
      if [ "$st" = changes-requested ]; then
        [[ "$round" =~ [1-9] ]] || e "$id: changes-requested richiede almeno un giro di revisione"
        [ -z "$approval" ] || e "$id: changes-requested con approved_commit"
      elif [ -n "$approval" ] && ! [[ "$round" =~ [1-9] ]]; then
        e "$id: l'approvazione richiede almeno un giro di revisione"
      fi
      ;;
    done)
      [ -z "$delivered" ] || [ -n "$approval" ] || e "$id: consegna chiusa senza approved_commit"
      ;;
  esac
}

check_criteria_ids() {
  local f="$1" id="$2" format
  format="$(fm_get "$f" criteria_format)"
  awk -v id="$id" -v format="$format" '
    function error(message) { print "✗ " id ": " message; failed=1 }
    { sub(/\r$/, "") }
    /^##[[:space:]]+Criteri di accettazione[[:space:]]*$/ { in_criteria=1; next }
    /^##[[:space:]]/ { in_criteria=0 }
    in_criteria && /^[[:space:]]*[-*+][[:space:]]+\[[ xX]\]/ {
      count++
      criterion=$0
      sub(/^[[:space:]]*[-*+][[:space:]]+\[[ xX]\][[:space:]]*/, "", criterion)
      split(criterion, parts, /[[:space:]:]+/)
      key=parts[1]
      if (key ~ /^AC-[0-9]+$/) {
        if (++seen[key] > 1) error("criterio duplicato " key)
      } else if (format == "ids") error("criterio senza ID AC-N")
    }
    END {
      if (format == "ids" && !count) error("mancano criteri di accettazione con ID")
      exit failed
    }
  ' "$f" >&2
}

cmd_check() {
  local err=0 f mode="${1:-}" ref="${2:-}"
  e() { echo "✗ $*" >&2; err=1; }
  local ids=""
  for f in $(all_specs); do
    local id st; id="$(fm_get "$f" id)"; st="$(fm_get "$f" status)"
    case "$(basename "$f")" in "$id"-*|"$id".md) ;; *) e "$f: id '$id' non coerente col nome file";; esac
    in_list "$st" "$SPEC_STATUSES" || e "$f: stato spec non valido '$st'"
    [ "$st" = draft ] || [ -n "$(fm_get "$f" frozen_at)" ] || e "$f: manca frozen_at"
    local tg lb; tg="$(fm_get "$f" target)"; lb="$(fm_get "$f" lane_branch)"
    valid_target "$tg" || e "$f: target sconosciuto '$tg' (corrente, futura o un nome di versione)"
    if [ "$st" != draft ] && is_lane_target "$tg" && [ -z "$lb" ]; then e "$f: target '$tg' senza lane_branch"; fi
    case "$lb" in ""|lane/*) ;; *) e "$f: lane_branch '$lb' deve iniziare con lane/";; esac
  done
  for f in $(all_tasks); do
    local id st sp; id="$(fm_get "$f" id)"; st="$(fm_get "$f" status)"; sp="$(fm_get "$f" spec)"
    case "$(basename "$f")" in "$id"-*|"$id".md) ;; *) e "$f: id '$id' non coerente col nome file";; esac
    case " $ids " in *" $id "*) e "ID duplicato: $id";; esac; ids="$ids $id"
    in_list "$st" "$TASK_STATUSES" || { e "$f: stato task non valido '$st'"; continue; }
    local spf; spf="$(find "$SPECS_DIR" -maxdepth 1 -name "$sp-*.md" | head -1)"
    [ -n "$spf" ] || { e "$f: spec '$sp' inesistente"; continue; }
    [ "$st" = todo ] || [ "$(fm_get "$spf" status)" != draft ] || e "$id è '$st' ma $sp è ancora draft"
    # Livello del modello (SPEC-006): base o forte; senza level: vale forte.
    case "$(fm_get "$f" level)" in ""|base|forte) ;; *) e "$id: level '$(fm_get "$f" level)' non valido (base o forte)" ;; esac
    # Ambiente richiesto: ogni capacità deve avere una sonda. Senza requires: solo git e shell.
    local cap
    for cap in $(fm_get "$f" requires | tr ',' ' '); do
      known_capability "$cap" || e "$id: capacità sconosciuta '$cap' in requires (catalogo: $CAPABILITIES, network:<host>, jdk<N>, oppure tools/probes.local/${cap%%:*}.sh)"
    done
    # Corsie: un task dipende solo dalla corrente o dalla propria corsia, mai da un'altra corsia.
    local dep df dsp dspf
    for dep in $(fm_get "$f" depends_on | tr ',' ' '); do
      df="$(find "$TASKS_DIR" -mindepth 2 -maxdepth 2 -name "$dep-*.md" 2>/dev/null | head -1)"; [ -n "$df" ] || continue
      dsp="$(fm_get "$df" spec)"; [ "$dsp" = "$sp" ] && continue
      dspf="$(find "$SPECS_DIR" -maxdepth 1 -name "$dsp-*.md" | head -1)"; [ -n "$dspf" ] || continue
      if is_lane_target "$(fm_get "$dspf" target)"; then
        if is_lane_target "$(fm_get "$spf" target)"; then e "$id dipende da $dep, che è in un'altra corsia ($dsp)"
        else e "$id è nella corrente ma dipende da $dep, della corsia $(fm_get "$dspf" target) ($dsp)"; fi
      fi
    done
    check_review_metadata "$f" "$id" "$st"
    if [ "$AGENTIC" = 1 ]; then check_criteria_ids "$f" "$id" || err=1; fi
  done
  # Spec congelate: il contenuto non deve cambiare (staged vs HEAD, oppure working tree vs ref)
  if [ "$mode" = --staged ] || [ "$mode" = --against ]; then
    local base="HEAD"; [ "$mode" = --against ] && base="${ref:?Uso: check --against <ref>}"
    local files
    if [ "$mode" = --staged ]; then files="$(git diff --cached --name-only --diff-filter=M -- "$SPECS_DIR")"
    else files="$(git diff --name-only --diff-filter=M "$base"...HEAD -- "$SPECS_DIR")"; fi
    for f in $files; do
      local old new oldst
      old="$(git show "$base:$f" 2>/dev/null)" || continue
      oldst="$(printf '%s\n' "$old" | awk '/^---/{n++;next} n==1&&/^status:/{print $2;exit}')"
      [ "$oldst" = draft ] && continue
      if [ "$mode" = --staged ]; then new="$(git show ":$f")"; else new="$(cat "$f")"; fi
      [ "$(printf '%s\n' "$old" | spec_frozen_part)" = "$(printf '%s\n' "$new" | spec_frozen_part)" ] \
        || e "$f è congelata ($oldst): non si modifica. Crea una nuova spec con 'amends: $(basename "$f" .md | cut -c1-8)'."
    done
  fi
  # Squadra: se c'è team.tsv deve essere confermato da una persona e coerente con il catalogo delle sonde.
  if [ -f team.tsv ]; then
    team_confirmed || e "team.tsv non confermato: rivedilo e scrivi chi e quando dopo '# confermato:' (es. # confermato: andrea 2026-12-06)"
    local trow tcap tlv
    set -f
    while IFS= read -r trow; do
      case "$trow" in
        ERR"	"*) e "team.tsv: ${trow#ERR	}" ;;
        *) for tcap in $(printf '%s' "$trow" | cut -f6); do
             known_capability "$tcap" || e "team.tsv: ${trow%%	*} dichiara una capacità sconosciuta '$tcap'"
           done
           printf '%s' "$trow" | cut -f7 | grep -Eq '^[A-Za-z0-9._-]+@[A-Za-z0-9._-]+$' ||
             e "team.tsv: ${trow%%	*} ha persona@macchina non valido '$(printf '%s' "$trow" | cut -f7)' (es. andrea@mac)"
           tlv="$(printf '%s' "$trow" | cut -f8)"
           [ -n "$tlv" ] || e "team.tsv: ${trow%%	*} non dichiara i livelli (base, forte o entrambi)"
           for tcap in $tlv; do case "$tcap" in base|forte) ;; *) e "team.tsv: ${trow%%	*} ha un livello sconosciuto '$tcap' (base o forte)" ;; esac; done
           # Analisi e revisione richiedono sempre un membro forte (SPEC-006 RF-2).
           case "$(printf '%s' "$trow" | cut -f2)" in
             specialista|revisore|orchestratore)
               case " $tlv " in *" forte "*) ;; *) e "team.tsv: ${trow%%	*} è $(printf '%s' "$trow" | cut -f2) ma solo base: analisi e revisione richiedono forte" ;; esac ;;
           esac ;;
      esac
    done <<EOF
$(team_rows)
EOF
    set +f
  fi
  [ $err = 0 ] && ok "Controlli superati." || exit 1
}

# ---------- board: la postazione, in sola lettura ----------
# Legge spec e task dalla ref remota del ramo di integrazione (non dal checkout, che può essere
# indietro o su un altro ramo). Senza rete usa l'ultima ref nota e lo dichiara.
BOARD_SCHEMA=1
_BOARD_FM_AWK='
{ sub(/\r$/, "") }
/^---[[:space:]]*$/ { n++; next }
n == 1 { i = index($0, ":"); if (i) { k = substr($0, 1, i - 1); v = substr($0, i + 1)
         sub(/^[ \t]+/, "", v); sub(/[ \t]+$/, "", v); gsub(/\t/, " ", v); if (!(k in f)) f[k] = v }; next }
n >= 2 && /^##[[:space:]]/ { infiles = ($0 ~ /^##[[:space:]]+File toccati/); next }
n >= 2 && infiles && /^- `/ { s = $0; sub(/^- `/, "", s); sub(/`.*$/, "", s); files = files (files == "" ? "" : ",") s }
END { printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s", kind, f["id"], f["spec"], f["title"], f["status"],
      f["owner"], f["branch"], f["claimed_at"], f["depends_on"], f["delivered_commit"], f["approved_commit"],
      f["review_round"], f["target"], files "\t" f["level"] }'

# Una riga per spec (S) e per task (T); i task hanno in coda sha, ora e pubblicazione del ramo
# e i commit propri del ramo rispetto al ramo di integrazione. Poi una riga per corsia (L).
_board_rows() {
  local ref="$1" path row br head pub own lref level
  git ls-tree -r --name-only "$ref" -- "$SPECS_DIR" "$TASKS_DIR" 2>/dev/null | while IFS= read -r path; do
    case "$path" in
      "$SPECS_DIR"/SPEC-*.md) git show "$ref:$path" | awk -v kind=S "$_BOARD_FM_AWK"; printf '\t\t\t\t\n' ;;
      "$TASKS_DIR"/SPEC-*/T-*.md)
        row="$(git show "$ref:$path" | awk -v kind=T "$_BOARD_FM_AWK")"
        level="${row##*	}"; row="${row%	*}"
        br="$(printf '%s' "$row" | cut -f7)"; head=""; pub=""; own=""; lref=""
        if [ -n "$br" ]; then
          if git rev-parse -q --verify "refs/remotes/$REMOTE/$br" >/dev/null; then lref="refs/remotes/$REMOTE/$br"; pub=1
          elif git rev-parse -q --verify "refs/heads/$br" >/dev/null; then lref="refs/heads/$br"; pub=0
          fi
        fi
        if [ -n "$lref" ]; then
          head="$(git log -1 --format='%H%x09%cI' "$lref")"
          own="$(git rev-list --count "$ref..$lref" 2>/dev/null || true)"
        fi
        [ -n "$head" ] || head="$(printf '\t')"
        printf '%s\t%s\t%s\t%s\t%s\n' "$row" "$head" "$pub" "$own" "$level" ;;
    esac
  done
  _board_lanes "$ref"
  _board_branches "$ref"
}

# Rami candidati al "lavoro non collegato" (RF-5): tutti tranne integrazione, main/master e corsie.
# Chi è collegato a un task lo decide l'awk, che conosce il campo branch dei task.
_board_branches() {
  local ref="$1" pfx r name
  case "$ref" in "$REMOTE"/*) pfx="refs/remotes/$REMOTE/" ;; *) pfx="refs/heads/" ;; esac
  git for-each-ref --format='%(refname)%09%(objectname)%09%(committerdate:iso-strict)' "$pfx" 2>/dev/null |
    while IFS="$(printf '\t')" read -r r sha t; do
      name="${r#"$pfx"}"
      case "$name" in HEAD|"$BASE_BRANCH"|main|master|lane/*) continue ;; esac
      printf 'B\t%s\t%s\t%s\n' "$name" "$sha" "$t"
    done
}

# Conflitto previsto tra due commit, senza toccare checkout né indice: 1 sì, 0 no.
_merge_conflict() {
  local rc=0
  git merge-tree --write-tree --name-only "$1" "$2" >/dev/null 2>&1 || rc=$?
  case "$rc" in
    0) echo 0 ;; 1) echo 1 ;;
    *) # git < 2.38: formato storico, i conflitti compaiono come marcatori nel diff
       if git merge-tree "$(git merge-base "$1" "$2")" "$1" "$2" 2>/dev/null | grep -q '^+<<<<<<<'; then echo 1; else echo 0; fi ;;
  esac
}

# Rami di corsia (SPEC-002): quanto sono indietro rispetto al ramo di integrazione e se andrebbero in conflitto.
_board_lanes() {
  local ref="$1" pfx l name
  case "$ref" in "$REMOTE"/*) pfx="refs/remotes/$REMOTE/lane/" ;; *) pfx="refs/heads/lane/" ;; esac
  git for-each-ref --format='%(refname)' "$pfx" 2>/dev/null | while IFS= read -r l; do
    name="lane/${l#"$pfx"}"
    printf 'L\t%s\t%s\t%s\t%s\n' "$(printf '%s' "$name" | sed -n 's#^lane/\(SPEC-[0-9]*\).*#\1#p')" "$name" \
      "$(git rev-list --count "$l..$ref" 2>/dev/null || echo 0)" "$(_merge_conflict "$ref" "$l")"
  done
}

# Il nucleo della postazione continua a funzionare anche senza Python o CLI facoltative.
_board_layers() {
  local view="$ROOT/tools/board-view.py" remote=""
  [ -f "$view" ] && command -v python3 >/dev/null 2>&1 || return 0
  if [ "$PUSH:$1" = 1:false ]; then remote="$(git config --get "remote.$REMOTE.url" || true)"; fi
  python3 "$view" --layer-rows "$remote" 2>/dev/null || true
}

_BOARD_OUT_AWK='
BEGIN { FS = "\t" }
function esc(s) { gsub(/\\/, "\\\\", s); gsub(/"/, "\\\"", s); return "\"" s "\"" }
# secondi dal 1970 di un orario ISO 8601 (2026-12-06T10:00Z, ...:00+01:00); -1 se illeggibile
function epoch(s,   y, m, d, r, sec, off, sg) {
  if (s !~ /^[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]/) return -1
  y = substr(s, 1, 4) + 0; m = substr(s, 6, 2) + 0; d = substr(s, 9, 2) + 0; r = substr(s, 17); sec = 0
  if (r ~ /^:[0-9][0-9]/) { sec = substr(r, 2, 2) + 0; r = substr(r, 4) }
  sub(/^\.[0-9]+/, "", r); off = 0
  if (r ~ /^[+-][0-9][0-9]:?[0-9][0-9]$/) { sg = (substr(r, 1, 1) == "-" ? -1 : 1); gsub(/:/, "", r)
    off = sg * (substr(r, 2, 2) * 3600 + substr(r, 4, 2) * 60) }
  if (m <= 2) { y--; m += 12 }
  return (365 * y + int(y / 4) - int(y / 100) + int(y / 400) + int((153 * (m - 3) + 2) / 5) + d - 719469) * 86400 \
    + substr(s, 12, 2) * 3600 + substr(s, 15, 2) * 60 + sec - off
}
function hours(t,   e) { e = epoch(t); return (e < 0 ? -1 : int((nowe - e) / 3600)) }
function attn(rule, task, spec, reason) { na++; A_rule[na] = rule; A_task[na] = task; A_spec[na] = spec; A_why[na] = reason }
function list(csv,   a, n, i, o) { o = ""; n = split(csv, a, /[ ,]+/)
  for (i = 1; i <= n; i++) if (a[i] != "") o = o (o == "" ? "" : ",") esc(a[i]); return "[" o "]" }
$1 == "S" { ns++; S_id[ns] = $2; S_title[ns] = $4; S_st[ns] = $5; S_tg[ns] = ($13 == "" ? "corrente" : $13)
            spec_st[$2] = $5; spec_tg[$2] = S_tg[ns]; next }
$1 == "T" { nt++; for (i = 2; i <= 19; i++) T[nt, i] = $i; task_st[$2] = $5; next }
$1 == "B" { nb++; B_name[nb] = $2; B_sha[nb] = $3; B_time[nb] = $4; next }
$1 == "L" { nlb++; L_spec[nlb] = $2; L_br[nlb] = $3; L_behind[nlb] = $4 + 0; L_conf[nlb] = $5 + 0; next }
$1 == "X" { layer[$2] = $3; next }
$1 == "P" {
  pr_count[$2,$3]++; p = pr_count[$2,$3]
  pr_num[$2,$3,p] = $4 + 0; pr_state[$2,$3,p] = $5; pr_ci[$2,$3,p] = $6; next
}
$1 == "H" {
  agent_count[$2]++; a = agent_count[$2]
  agent_name[$2,a] = $3; agent_state[$2,a] = $4; next
}
END {
  split("lavorabili in_corso in_revisione da_correggere bloccati fatti altro", SEC, " ")
  active = 0; for (k = 1; k <= nt; k++) if (T[k, 5] == "in-progress") active++
  full = (agentic == 1 && active >= maxw)
  for (k = 1; k <= nt; k++) {
    st = T[k, 5]; sp = T[k, 3]; why = ""
    if (st == "done") sec = "fatti"
    else if (st == "in-progress") sec = "in_corso"
    else if (st == "in-review") sec = "in_revisione"
    else if (st == "changes-requested") sec = "da_correggere"
    else if (st == "todo" || st == "suspended") {
      if (spec_st[sp] != "frozen") why = sp
      n = split(T[k, 9], d, /[ ,]+/)
      for (i = 1; i <= n; i++) if (d[i] != "" && task_st[d[i]] != "done") why = why (why == "" ? "" : ",") d[i]
      if (why == "" && full) why = "slot"
      sec = (why == "" ? "lavorabili" : "bloccati")
    } else sec = "altro"
    T_sec[k] = sec; T_why[k] = why; ids[sec] = ids[sec] (ids[sec] == "" ? "" : ",") T[k, 2]
    tot[sp]++; if (st == "done") fatti[sp]++
  }
  # attenzione (RF-4): segnalazioni calcolate, ognuna con il task e il motivo
  for (k = 1; k <= nt; k++) {
    st = T[k, 5]; br = T[k, 7]; age = hours(T[k, 8])
    if (st == "in-progress" && br != "") {
      if (age >= claimh && T[k, 18] + 0 == 0)
        attn("prenotazione_senza_commit", T[k, 2], T[k, 3], sprintf("prenotato da %dh, nessun commit sul ramo %s", age, br))
      if (age >= pubh && T[k, 17] != "1")
        attn("ramo_non_pubblicato", T[k, 2], T[k, 3], sprintf("ramo %s mai pubblicato, prenotato da %dh", br, age))
      idle = hours(T[k, 16])
      if (T[k, 18] + 0 > 0 && idle >= idleh)
        attn("ramo_fermo", T[k, 2], T[k, 3], sprintf("ramo %s fermo da %dh", br, idle))
    }
    if (st != "done" && T[k, 15] != "" && T[k, 17] == "1") {
      if (T[k, 11] != "" && T[k, 11] != T[k, 15])
        attn("referto_superato", T[k, 2], T[k, 3], sprintf("approvato %s, ma il ramo è a %s", substr(T[k, 11], 1, 7), substr(T[k, 15], 1, 7)))
      else if (st == "in-review" && T[k, 10] != "" && T[k, 10] != T[k, 15])
        attn("referto_superato", T[k, 2], T[k, 3], sprintf("in revisione %s, ma il ramo è a %s", substr(T[k, 10], 1, 7), substr(T[k, 15], 1, 7)))
    }
  }
  for (k = 1; k <= nt; k++) {
    if (T[k, 5] != "in-progress" && T[k, 5] != "in-review" && T[k, 5] != "changes-requested") continue
    nf = split(T[k, 14], fk, ",")
    for (j = k + 1; j <= nt; j++) {
      if (T[j, 5] != "in-progress" && T[j, 5] != "in-review" && T[j, 5] != "changes-requested") continue
      common = ""; nfj = split(T[j, 14], fj, ","); split("", inj)
      for (i = 1; i <= nfj; i++) if (fj[i] != "") inj[fj[i]] = 1
      for (i = 1; i <= nf; i++) if (fk[i] in inj && fk[i] != "path/del/file") common = common (common == "" ? "" : ", ") fk[i]
      if (common != "") attn("stessi_file", T[k, 2], T[k, 3], sprintf("stessi file di %s: %s", T[j, 2], common))
    }
  }
  for (i = 1; i <= nlb; i++) {
    if (L_behind[i] > 0) attn("corsia_indietro", "", L_spec[i], sprintf("%s indietro di %d commit rispetto a %s", L_br[i], L_behind[i], ref))
    if (L_conf[i]) attn("corsia_in_conflitto", "", L_spec[i], sprintf("%s andrebbe in conflitto con %s", L_br[i], ref))
  }
  # lavoro non collegato (RF-5): rami che nessun task dichiara, con la proposta di collegamento
  for (k = 1; k <= nt; k++) { if (T[k, 7] != "") linked[T[k, 7]] = 1; tidx[T[k, 2]] = k }
  for (i = 1; i <= nb; i++) {
    if (B_name[i] in linked) continue
    nu++; U_br[nu] = B_name[i]; U_sha[nu] = B_sha[i]; U_time[nu] = B_time[i]; U_task[nu] = ""
    if (match(B_name[i], /T-[0-9]+-[0-9]+/)) { id = substr(B_name[i], RSTART, RLENGTH)
      if ((id in tidx) && T[tidx[id], 5] != "done" && T[tidx[id], 7] == "") U_task[nu] = id }
    if (U_task[nu] != "") U_cmd[nu] = "task.sh adopt " B_name[i] " " U_task[nu]
    else U_cmd[nu] = "task.sh new-task SPEC-NNN \"Titolo\", poi task.sh adopt " B_name[i] " T-NNN-NN"
  }
  if (mode == "text") {
    printf "Postazione — %s (%s)%s\n", ref, kind, (offline == "true" ? ", OFFLINE: ultima ref nota" : "")
    printf "Aggiornato: %s\n", (fetched == "" ? "mai" : fetched)
    printf "Strati: PR/CI %s · Herdr locale %s\n", (layer["prs"] == "" ? "non disponibile" : layer["prs"]),
      (layer["herdr"] == "" ? "non disponibile" : "disponibile")
    if (agentic == 1) printf "Worker attivi: %d su %d%s\n", active, maxw, (full ? " (nessuno slot libero)" : "")
    for (i = 1; i <= ns; i++) if (S_st[i] == "draft") printf "  decisione: congelare %s — %s\n", S_id[i], S_title[i]
    for (i = 1; i <= ns; i++) if (S_st[i] == "ready") printf "  decisione: promuovere %s — %s\n", S_id[i], S_title[i]
    for (k = 1; k <= nt; k++) if (T[k, 5] == "changes-requested" && T[k, 12] + 0 >= budget) printf "  decisione: escalation %s — %d giri respinti\n", T[k, 2], T[k, 12]
    if (ahead > 0) printf "  decisione: merge su main — %d commit in attesa\n", ahead
    if (nu > 0) { printf "\nnon_collegati\n"; for (i = 1; i <= nu; i++) printf "  %-30s → %s\n", U_br[i], U_cmd[i] }
    if (na > 0) { printf "\nattenzione\n"; for (i = 1; i <= na; i++) printf "  %-10s %s\n", (A_task[i] != "" ? A_task[i] : A_spec[i]), A_why[i] }
    for (s = 1; s <= 7; s++) {
      name = SEC[s]; if (ids[name] == "" && name == "altro") continue
      printf "\n%s\n", name
      for (k = 1; k <= nt; k++) if (T_sec[k] == name) {
        printf "  %-10s %-18s %s", T[k, 2], T[k, 6], T[k, 4]
        if (T_why[k] != "") printf "  (aspetta %s)", T_why[k]
        br = T[k, 7]; sha = T[k, 15]
        for (i = 1; i <= pr_count[br,sha]; i++)
          printf " · %s #%d %s · CI %s", (layer["prs"] == "gitlab" ? "MR" : "PR"),
            pr_num[br,sha,i], pr_state[br,sha,i], pr_ci[br,sha,i]
        for (i = 1; i <= agent_count[br]; i++)
          printf " · Herdr locale %s %s", agent_name[br,i], agent_state[br,i]
        printf "\n"
      }
    }
    exit
  }
  printf "{\"schema\":%d,\"source\":{\"ref\":%s,\"kind\":%s,\"commit\":%s,\"commit_time\":%s},", schema, esc(ref), esc(kind), esc(commit), esc(ctime)
  printf "\"fetched_at\":%s,\"offline\":%s,", (fetched == "" ? "null" : esc(fetched)), offline
  printf "\"layers\":{\"prs\":{\"available\":%s,\"provider\":%s},\"herdr\":{\"available\":%s,\"scope\":\"locale\"}},",
    (layer["prs"] == "" ? "false" : "true"), (layer["prs"] == "" ? "null" : esc(layer["prs"])),
    (layer["herdr"] == "" ? "false" : "true")
  printf "\"workers\":{\"agentic\":%s,\"active\":%d,\"max\":%d,\"full\":%s},", (agentic == 1 ? "true" : "false"), active, maxw, (full ? "true" : "false")
  # corsie: una per target (SPEC-002); senza target tutte nella corrente
  printf "\"lanes\":["; nl = 0
  for (i = 1; i <= ns; i++) if (!(S_tg[i] in seen_lane)) { seen_lane[S_tg[i]] = 1; lanes[++nl] = S_tg[i] }
  if (nl == 0) lanes[++nl] = "corrente"
  for (l = 1; l <= nl; l++) { o = ""; for (i = 1; i <= ns; i++) if (S_tg[i] == lanes[l]) o = o (o == "" ? "" : ",") S_id[i]
    printf "%s{\"name\":%s,\"specs\":%s}", (l > 1 ? "," : ""), esc(lanes[l]), list(o) }
  printf "],\"specs\":["
  for (i = 1; i <= ns; i++) printf "%s{\"id\":%s,\"title\":%s,\"status\":%s,\"lane\":%s,\"tasks_total\":%d,\"tasks_done\":%d}",
    (i > 1 ? "," : ""), esc(S_id[i]), esc(S_title[i]), esc(S_st[i]), esc(S_tg[i]), tot[S_id[i]], fatti[S_id[i]]
  printf "],\"tasks\":["
  for (k = 1; k <= nt; k++) {
    printf "%s{\"id\":%s,\"spec\":%s,\"title\":%s,\"status\":%s,\"section\":%s,\"lane\":%s,\"owner\":%s,\"branch\":%s,\"claimed_at\":%s,",
      (k > 1 ? "," : ""), esc(T[k, 2]), esc(T[k, 3]), esc(T[k, 4]), esc(T[k, 5]), esc(T_sec[k]),
      esc(spec_tg[T[k, 3]] == "" ? "corrente" : spec_tg[T[k, 3]]), esc(T[k, 6]), esc(T[k, 7]), esc(T[k, 8])
    printf "\"depends_on\":%s,\"blocked_by\":%s,\"delivered_commit\":%s,\"approved_commit\":%s,\"review_round\":%s,\"files\":%s,\"level\":%s,",
      list(T[k, 9]), list(T_why[k]), esc(T[k, 10]), esc(T[k, 11]), esc(T[k, 12]), list(T[k, 14]), esc((T[k, 19] == "" ? "forte" : T[k, 19]))
    if (T[k, 15] == "") printf "\"branch_head\":null"
    else printf "\"branch_head\":{\"sha\":%s,\"time\":%s,\"published\":%s}", esc(T[k, 15]), esc(T[k, 16]), (T[k, 17] == "1" ? "true" : "false")
    br = T[k, 7]; sha = T[k, 15]
    if (pr_count[br,sha] > 0) {
      printf ",\"prs\":["
      for (i = 1; i <= pr_count[br,sha]; i++)
        printf "%s{\"provider\":%s,\"number\":%d,\"state\":%s,\"ci\":%s}", (i > 1 ? "," : ""), esc(layer["prs"]),
          pr_num[br,sha,i], esc(pr_state[br,sha,i]), esc(pr_ci[br,sha,i])
      printf "]"
    }
    if (agent_count[br] > 0) {
      printf ",\"herdr_agents\":["
      for (i = 1; i <= agent_count[br]; i++)
        printf "%s{\"agent\":%s,\"state\":%s}", (i > 1 ? "," : ""), esc(agent_name[br,i]), esc(agent_state[br,i])
      printf "]"
    }
    printf "}"
  }
  printf "],\"sections\":{"
  for (s = 1; s <= 7; s++) printf "%s%s:%s", (s > 1 ? "," : ""), esc(SEC[s]), list(ids[SEC[s]])
  printf "},\"decisions\":["; c = 0
  for (i = 1; i <= ns; i++) if (S_st[i] == "draft") printf "%s{\"kind\":\"freeze\",\"spec\":%s,\"title\":%s}", (c++ ? "," : ""), esc(S_id[i]), esc(S_title[i])
  for (i = 1; i <= ns; i++) if (S_st[i] == "ready") printf "%s{\"kind\":\"promote\",\"spec\":%s,\"title\":%s}", (c++ ? "," : ""), esc(S_id[i]), esc(S_title[i])
  for (k = 1; k <= nt; k++) if (T[k, 5] == "changes-requested" && T[k, 12] + 0 >= budget)
    printf "%s{\"kind\":\"escalation\",\"task\":%s,\"title\":%s,\"review_round\":%d}", (c++ ? "," : ""), esc(T[k, 2]), esc(T[k, 4]), T[k, 12]
  if (ahead > 0) printf "%s{\"kind\":\"merge_main\",\"commits\":%d}", (c++ ? "," : ""), ahead
  printf "],\"thresholds\":{\"claim_hours\":%d,\"publish_hours\":%d,\"idle_hours\":%d},\"attention\":[", claimh, pubh, idleh
  for (i = 1; i <= na; i++) printf "%s{\"rule\":%s,\"task\":%s,\"spec\":%s,\"reason\":%s}", (i > 1 ? "," : ""),
    esc(A_rule[i]), (A_task[i] == "" ? "null" : esc(A_task[i])), esc(A_spec[i]), esc(A_why[i])
  printf "],\"non_collegati\":["
  for (i = 1; i <= nu; i++) printf "%s{\"branch\":%s,\"sha\":%s,\"time\":%s,\"proposal\":%s,\"task\":%s,\"command\":%s}", (i > 1 ? "," : ""),
    esc(U_br[i]), esc(U_sha[i]), esc(U_time[i]), (U_task[i] != "" ? "\"adopt\"" : "\"new_task\""),
    (U_task[i] == "" ? "null" : esc(U_task[i])), esc(U_cmd[i])
  printf "]}\n"
}'

cmd_board() {
  local mode=text offline=false fetched="" ref kind stamp
  case "${1:-}" in --json) mode=json ;; "") ;; *) die "Uso: task.sh board [--json]" ;; esac
  stamp="$(cd "$(git rev-parse --git-common-dir)" && pwd)/taskflow-board-fetch"
  if [ "$PUSH" = 1 ]; then
    # Tutti i rami: servono anche quelli non collegati a nessun task (RF-5).
    if git fetch -q --prune "$REMOTE" "+refs/heads/*:refs/remotes/$REMOTE/*" 2>/dev/null; then
      fetched="$(now)"; printf '%s\n' "$fetched" > "$stamp" 2>/dev/null || true
    else
      offline=true; fetched="$(cat "$stamp" 2>/dev/null || true)"
    fi
  fi
  if [ "$PUSH" = 1 ] && git rev-parse -q --verify "refs/remotes/$REMOTE/$BASE_BRANCH" >/dev/null; then
    ref="$REMOTE/$BASE_BRANCH"; kind=remote
  else
    ref="$BASE_BRANCH"; kind=local
  fi
  git rev-parse -q --verify "$ref^{commit}" >/dev/null || die "Ramo $ref inesistente: niente da mostrare."
  # La configurazione che conta è quella pubblicata sul ramo di integrazione, non quella locale.
  local cfg agentic maxw main ahead=0
  cfg="$(git show "$ref:.taskflow" 2>/dev/null || true)"
  agentic="$(printf '%s\n' "$cfg" | awk -F= '/^AGENTIC=/{v=$2} END{print v+0}')"
  maxw="$(printf '%s\n' "$cfg" | awk -F= '/^MAX_WORKERS=/{v=$2} END{print (v=="" ? 2 : v+0)}')"
  # Soglie di attenzione in ore (default 4, 8, 24).
  local claimh pubh idleh
  claimh="$(printf '%s\n' "$cfg" | awk -F= '/^ATTN_CLAIM_HOURS=/{v=$2} END{print (v=="" ? 4 : v+0)}')"
  pubh="$(printf '%s\n' "$cfg" | awk -F= '/^ATTN_PUBLISH_HOURS=/{v=$2} END{print (v=="" ? 8 : v+0)}')"
  idleh="$(printf '%s\n' "$cfg" | awk -F= '/^ATTN_IDLE_HOURS=/{v=$2} END{print (v=="" ? 24 : v+0)}')"
  if [ "$kind" = remote ]; then main="refs/remotes/$REMOTE/main"; else main="refs/heads/main"; fi
  if [ "$BASE_BRANCH" != main ] && git rev-parse -q --verify "$main" >/dev/null; then
    ahead="$(git rev-list --count "$main..$ref" 2>/dev/null || echo 0)"
  fi
  { _board_rows "$ref"; _board_layers "$offline"; } | awk -v mode="$mode" -v schema="$BOARD_SCHEMA" -v ref="$ref" -v kind="$kind" \
    -v commit="$(git rev-parse "$ref")" -v ctime="$(git log -1 --format=%cI "$ref")" \
    -v fetched="$fetched" -v offline="$offline" -v agentic="$agentic" -v maxw="$maxw" \
    -v ahead="$ahead" -v budget=2 -v claimh="$claimh" -v pubh="$pubh" -v idleh="$idleh" \
    -v nowe="${TASKFLOW_NOW_EPOCH:-$(date +%s)}" "$_BOARD_OUT_AWK"
}

cmd_install_hooks() { git config core.hooksPath tools/hooks; chmod +x tools/hooks/* tools/task.sh 2>/dev/null || true; ok "Hook attivi (core.hooksPath=tools/hooks)."; }

# Id del task dal ramo corrente (task/T-001-03-slug) oppure dal primo argomento.
_cur_task_id() {
  local id="${1:-}"
  [ -n "$id" ] || id="$(git rev-parse --abbrev-ref HEAD | sed -n "s#^${BRANCH_PREFIX}\(T-[0-9]*-[0-9]*\).*#\1#p")"
  if [ -z "$id" ] && [ "$(cmd_mine | wc -l | tr -d ' ')" = 1 ]; then id="$(cmd_mine | cut -d' ' -f1)"; fi
  [ -n "$id" ] || die "Non sono su un ramo task e non hai un solo task in corso: indica l'id (es. T-001-03)."
  echo "$id"
}
# Prima di toccare rami e develop: il task dev'essere in-progress e mio (o --force).
# Il ramo di integrazione è autorevole: sul ramo task il file può essere vecchio.
_assert_mine() {
  local tf="$1" id="$2" expected_branch="${3:-}" allow_review="${4:-0}" st owner br tmp
  tmp="$(mktemp)"
  if [ "$PUSH:$AGENTIC" = 0:1 ]; then
    if ! git show "refs/heads/$BASE_BRANCH:$tf" > "$tmp"; then
      rm -f "$tmp"
      die "$id non è registrato su $BASE_BRANCH."
    fi
  elif [ "$PUSH" = 0 ]; then cat "$tf" > "$tmp"; else
    git fetch -q "$REMOTE" "$BASE_BRANCH" 2>/dev/null || true
    git show "$REMOTE/$BASE_BRANCH:$tf" > "$tmp" 2>/dev/null || cat "$tf" > "$tmp"
  fi
  st="$(fm_get "$tmp" status)"; owner="$(fm_get "$tmp" owner)"; br="$(fm_get "$tmp" branch)"; rm -f "$tmp"
  if [ "$st" != in-progress ] && [ "$allow_review:$st" != 1:in-review ]; then
    die "$id non è in-progress (stato: $st)."
  fi
  owner_is_me "$owner" || [ "${FORCE:-0}" = 1 ] || die "$id è di $owner, non tuo. Usa --force solo se concordato."
  [ -z "$expected_branch" ] || [ "$expected_branch" = "$br" ] || die "Consegna dalla worktree del ramo $br."
}
# Committa tutto il lavoro in corso sul ramo task e lo pusha.
_save_branch() {
  local br="$1" msg="$2"
  [ "$(git rev-parse --abbrev-ref HEAD)" = "$br" ] || git switch -q "$br"
  git add -A
  git diff --cached --quiet || git commit -q -m "$msg" || die "Commit fallito (controlla l'output sopra)."
  git push -q -u "$REMOTE" "$br" || die "Push del ramo $br fallito."
}
# Senza rami (BRANCHES=0): committa SOLO i file indicati dopo `--` più il file del task se l'hai modificato
# (spunte dei criteri). Mai `git add -A`: la cartella può essere condivisa con altri agenti.
_commit_own() {
  local msg="$1" tf="$2"; shift 2
  local files=("$@")
  git diff --quiet -- "$tf" || files+=("$tf")
  [ ${#files[@]} -gt 0 ] || return 0
  git add -- "${files[@]}"
  git diff --cached --quiet -- "${files[@]}" || git commit -q -m "$msg" -- "${files[@]}" || die "Commit fallito (controlla l'output sopra)."
}
_finish_local() {
  local id="$1" tf title; shift
  tf="$(task_file "$id")"; title="$(fm_get "$tf" title)"
  [ "$(git rev-parse --abbrev-ref HEAD)" = "$BASE_BRANCH" ] || die "Senza rami si lavora su '$BASE_BRANCH'."
  _assert_mine "$tf" "$id"
  _commit_own "$id: $title" "$tf" "$@"
  ID="$id"; MODE=done; REASON=""
  require_base; transact "task($id): done" _release_apply
  ok "$id chiuso${*:+ (committati: $*)}.$([ "$PUSH" = 0 ] && echo ' Pusha quando vuoi.')"
}
_pause_local() {
  local id="$1" reason="$2" tf; shift 2
  tf="$(task_file "$id")"
  [ "$(git rev-parse --abbrev-ref HEAD)" = "$BASE_BRANCH" ] || die "Senza rami si lavora su '$BASE_BRANCH'."
  _assert_mine "$tf" "$id"
  _commit_own "$id: WIP ($reason)" "$tf" "$@"
  ID="$id"; MODE=suspend; REASON="$reason"
  require_base; transact "task($id): suspend" _release_apply
  ok "$id sospeso${*:+ (committati: $*)}."
}

# Modalità agentica: il checkout del ramo base gestisce i metadati.
# Worktree e cloni possono pubblicare e verificare lo stesso commit via Git.
require_agentic() { [ "$AGENTIC" = 1 ] || die "Abilita AGENTIC=1 in .taskflow."; }
require_clean() { [ -z "$(git status --porcelain)" ] || die "Serve un checkout pulito: salva prima le modifiche."; }
published_commit() {
  if [ "$PUSH" = 0 ]; then
    git rev-parse --verify --quiet "refs/heads/$1^{commit}" || true
  else
    git ls-remote --heads "$REMOTE" "refs/heads/$1" | awk 'NR==1 {print $1}'
  fi
}
# ---------- preflight (SPEC-003 RF-3): l'ambiente offre ciò che il task richiede? ----------
# Esegue le sonde di requires: con tools/probes/run.sh. PF_OK e PF_MISSING raccolgono l'esito.
_preflight_run() {
  local tf="$1" runner="tools/probes/run.sh" reqs cap out rc
  PF_OK=""; PF_MISSING=""
  reqs="$(fm_get "$tf" requires | tr ',' ' ')"
  set -f
  # shellcheck disable=SC2086
  set -- $reqs
  set +f
  if [ "$#" = 0 ]; then echo "  ok     nessun requires: bastano git e shell"; return 0; fi
  [ -f "$runner" ] || die "Manca $runner: aggiorna gli strumenti con install.sh --update."
  for cap in "$@"; do
    rc=0; out="$(bash "$runner" "$cap" 2>/dev/null)" || rc=$?
    if [ "$rc" = 0 ]; then PF_OK="$PF_OK $cap"; printf '  ok     %-18s %s\n' "$cap" "${out#ok: }"
    else PF_MISSING="$PF_MISSING $cap"; printf '  manca  %-18s %s\n' "$cap" "${out#manca: }"; fi
  done
  PF_OK="${PF_OK# }"; PF_MISSING="${PF_MISSING# }"
  [ -z "$PF_MISSING" ]
}
# ---------- squadra (SPEC-003 RF-4): team.tsv ----------
# Colonne lette per intestazione (TAB): membro, ruolo, profilo, client, modello, effort, skill, capacità.
TEAM_COLUMNS="membro persona@macchina ruolo profilo client modello effort skill capacità livelli"
team_confirmed() { [ -f team.tsv ] && grep -Eq '^#[[:space:]]*confermato:[[:space:]]*[^[:space:]]' team.tsv; }
# Una riga per membro: membro, ruolo, profilo, client, modello, capacità, persona@macchina, livelli
# (capacità e livelli separati da spazi).
# Righe "ERR\t<messaggio>" per intestazione o righe malformate.
team_rows() {
  [ -f team.tsv ] || return 0
  awk -F'\t' -v want="$TEAM_COLUMNS" '
    { sub(/\r$/, "") }
    /^#/ || /^[[:space:]]*$/ { next }
    !h { h = 1; nh = NF
      for (i = 1; i <= NF; i++) { c = tolower($i); gsub(/^[[:space:]]+|[[:space:]]+$/, "", c); if (c == "capacita") c = "capacità"; col[c] = i }
      nw = split(want, w, " ")
      for (i = 1; i <= nw; i++) if (!(w[i] in col)) printf "ERR\tmanca la colonna %s nell'"'"'intestazione\n", w[i]
      next }
    { if (NF != nh) { printf "ERR\triga %d: %d campi invece di %d (separatore TAB)\n", NR, NF, nh; next }
      m = $(col["membro"]); if (m == "") { printf "ERR\triga %d: membro vuoto\n", NR; next }
      if (m in seen) printf "ERR\tmembro ripetuto: %s\n", m; seen[m] = 1
      caps = $(col["capacità"]); gsub(/[ ,]+/, " ", caps); gsub(/^ | $/, "", caps)
      lv = $(col["livelli"]); gsub(/[ ,]+/, " ", lv); gsub(/^ | $/, "", lv)
      printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n", m, $(col["ruolo"]), $(col["profilo"]), $(col["client"]), $(col["modello"]), caps, $(col["persona@macchina"]), lv }
  ' team.tsv
}
# Membri le cui capacità coprono tutte quelle indicate (argomenti).
# TEAM_LEVEL=forte esclude i membri senza il livello forte; TEAM_PERSON=<persona> tiene solo la sua squadra.
team_cover() {
  team_rows | awk -F'\t' -v need="$*" -v level="${TEAM_LEVEL:-}" -v person="${TEAM_PERSON:-}" '
    $1 == "ERR" { next }
    { n = split($6, have, " "); delete got; for (i = 1; i <= n; i++) got[have[i]] = 1
      k = split(need, nd, " "); ok = 1; for (i = 1; i <= k; i++) if (!(nd[i] in got)) ok = 0
      if (level == "forte" && (" " $8 " ") !~ / forte /) ok = 0
      p = $7; sub(/@.*/, "", p); if (person != "" && tolower(p) != tolower(person)) ok = 0
      if (ok) print }'
}
# Membri di team.tsv che dichiarano le capacità mancanti.
_preflight_who() {
  local cap who
  [ -f team.tsv ] || { echo "  Nessun team.tsv: nessun membro dichiara capacità."; return 0; }
  for cap in $PF_MISSING; do
    who="$(team_cover "$cap" | cut -f1 | paste -sd, - | sed 's/,/, /g')"
    if [ -n "$who" ]; then echo "  $cap: $who"; else echo "  $cap: nessun membro di team.tsv la dichiara"; fi
  done
}
cmd_who_can() {
  local id="${1:-}" tf reqs lvl mine=""
  [ -n "$id" ] || die "Uso: task.sh who-can T-NNN-NN [--mine]"
  case "${2:-}" in "") ;; --mine) mine="$(me_person)"; mine="${mine%%[/@]*}" ;; *) die "Uso: task.sh who-can T-NNN-NN [--mine]" ;; esac
  tf="$(task_file "$id")"; lvl="$(fm_get "$tf" level)"; lvl="${lvl:-forte}"
  [ -f team.tsv ] || die "Nessun team.tsv: la squadra si sceglie con install.sh --team kmp|godot|web|generic."
  team_confirmed || info "team.tsv non è ancora confermato: è una proposta."
  set -f; reqs="$(fm_get "$tf" requires | tr ',' ' ')"; set +f
  # shellcheck disable=SC2086
  reqs="$(echo $reqs)"
  echo "Chi può fare $id (level: $lvl; requires: ${reqs:-nessuno, bastano git e shell}${mine:+; squadra di $mine}):"
  # Un task forte non va a un membro solo base (SPEC-006 RF-2).
  # shellcheck disable=SC2086
  TEAM_LEVEL="$lvl" TEAM_PERSON="$mine" team_cover $reqs | awk -F'\t' '{ printf "  %-18s %-16s %-12s %-12s %s/%s  [%s]\n", $1, $7, $2, ($3 == "" ? "-" : $3), $4, $5, $8; n++ }
    END { if (!n) print "  nessun membro dichiara tutte le capacità richieste" }'
  echo "La dichiarazione è un'indicazione: la prova è task.sh preflight $id sulla macchina di chi lavora."
}

_preflight_log_apply() { local tf; tf="$(task_file "$ID")" || return 1; log_line "$tf" "$PF_LOG"; echo "$tf"; }
# Registra l'esito nel log del task (con chi e dove: me() è persona/agente@macchina).
_preflight_record() { ID="$1"; PF_LOG="$2"; transact "task($1): $3" _preflight_log_apply; }

cmd_preflight() {
  local id="${1:-}" tf started
  [ -n "$id" ] || die "Uso: task.sh preflight T-NNN-NN"
  lock; require_base; require_clean; sync_base
  tf="$(task_file "$id")"
  echo "Preflight $id su $(me):"
  started="$SECONDS"
  if _preflight_run "$tf"; then
    _preflight_record "$id" "preflight ok${PF_OK:+: $PF_OK}" "preflight ok"
    ok "Ambiente pronto per $id."
  else
    _preflight_record "$id" "preflight ko: manca $PF_MISSING — durata_s=$((SECONDS - started))" "preflight ko"
    echo "Chi dichiara le capacità mancanti:"; _preflight_who
    die "Ambiente incompleto per $id: manca $PF_MISSING."
  fi
}

cmd_worktree() {
  require_agentic
  local id="${1:-}" path="${2:-}" tf br published="" skip="" lane base started
  [ -n "$id" ] && [ -n "$path" ] || die "Uso: task.sh worktree T-NNN-NN <percorso> [--skip-preflight \"motivo\"]"
  case "${3:-}" in
    "") ;;
    --skip-preflight) skip="${4:-}"; [ -n "$(printf '%s' "$skip" | tr -d '[:space:]')" ] || die "--skip-preflight richiede il motivo, che va nel log del task." ;;
    *) die "Uso: task.sh worktree T-NNN-NN <percorso> [--skip-preflight \"motivo\"]" ;;
  esac
  lock; require_base; require_clean; sync_base
  tf="$(task_file "$id")"; _assert_mine "$tf" "$id"
  lane="$(task_lane "$tf")" || return 1
  # Prima di aprire il checkout: l'ambiente deve offrire ciò che il task richiede.
  if [ -n "$skip" ]; then
    _preflight_record "$id" "preflight saltato: $skip" "preflight saltato"
    info "Preflight saltato per $id: $skip"
  else
    echo "Preflight $id su $(me):"
    started="$SECONDS"
    if _preflight_run "$tf"; then
      _preflight_record "$id" "preflight ok${PF_OK:+: $PF_OK}" "preflight ok"
    else
      _preflight_record "$id" "preflight ko: manca $PF_MISSING — durata_s=$((SECONDS - started))" "preflight ko"
      echo "Chi dichiara le capacità mancanti:"; _preflight_who
      die "Checkout non aperto: manca $PF_MISSING. Procurati le capacità, passa il task (pause) o usa --skip-preflight \"motivo\"."
    fi
  fi
  br="$(fm_get "$tf" branch)"
  if [ "$PUSH" = 1 ]; then
    published="$(published_commit "$br")" || die "Non riesco a leggere il ramo remoto $br."
  fi
  if [ -n "$published" ]; then
    git fetch -q "$REMOTE" "refs/heads/$br:refs/remotes/$REMOTE/$br"
    if git show-ref --verify --quiet "refs/heads/$br"; then
      git merge-base --is-ancestor "$br" "$REMOTE/$br" || die "Il ramo locale diverge o ha commit non pubblicati: controlla $br."
      git branch -f "$br" "$REMOTE/$br" >/dev/null
    fi
  fi
  if git show-ref --verify --quiet "refs/heads/$br"; then
    git worktree add "$path" "$br"
  elif [ -n "$published" ]; then
    git worktree add --track -b "$br" "$path" "$REMOTE/$br"
  else
    base="$(integration_tip "$lane")" || return 1
    git worktree add -b "$br" "$path" "$base"
  fi
}
cmd_submit() {
  require_agentic
  local id tf br
  lock
  id="$(_cur_task_id "${1:-}")"; tf="$(task_file "$id")"
  br="$(git symbolic-ref --short HEAD)" || die "Consegna dal ramo del task."
  _assert_mine "$tf" "$id" "$br"; require_clean
  if [ "$PUSH" = 1 ]; then
    git push -q -u "$REMOTE" "$br"
    ok "$id pubblicato: $(git rev-parse HEAD)"
  else
    ok "$id disponibile nel Git locale: $(git rev-parse HEAD)"
  fi
}
# Il modello registrato è quello comunicato dal client.
parse_actor_metadata() {
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --member|--model)
        [ -n "${2:-}" ] && [[ "$2" != --* ]] || die "Manca il valore per $1."
        case "$2" in *$'\r'*|*$'\n'*|*$'\t'*) die "Il valore di $1 deve stare su una riga." ;; esac
        if [ "$1" = --member ]; then
          [ -z "$ACTOR_MEMBER" ] || die "Specifica un solo membro."
          ACTOR_MEMBER="$2"
        else
          [ -z "$ACTOR_MODEL" ] || die "Specifica un solo modello."
          ACTOR_MODEL="$2"
        fi
        shift 2 ;;
      *) die "Opzione sconosciuta: $1." ;;
    esac
  done
}
actor_log_context() {
  local identity="$1" person="$1" member="$ACTOR_MEMBER" suffix machine
  case "$identity" in
    */*@*)
      person="${identity%%/*}"
      if [ -z "$member" ] && team_confirmed; then
        suffix="${identity#*/}"; machine="${suffix##*@}"
        member="$(team_rows | TASKFLOW_ACTOR="$person@$machine" TASKFLOW_MEMBER="${suffix%@*}" awk -F '\t' '
          $1 != "ERR" && $7 == ENVIRON["TASKFLOW_ACTOR"] && $1 == ENVIRON["TASKFLOW_MEMBER"] { print $1 }
        ')"
      fi
      ;;
    *@*) person="${identity%@*}" ;;
  esac
  printf 'persona=%s — membro=%s — modello=%s' "${person:-n/d}" "${member:-n/d}" "${ACTOR_MODEL:-n/d}"
}
# L'orchestratore registra lo SHA già pubblicato da submit. Nessun aggiornamento
# ai metadati avviene prima della convalida sullo stato corrente.
_deliver_apply() {
  require_operator orchestratore || return 1
  local tf owner state branch published base lane tip
  tf="$(task_file "$ID")" || return 1
  owner="$(fm_get "$tf" owner)"
  [ -n "$owner" ] && [ "$owner" = "$DELIVER_OWNER" ] ||
    { echo "✗ $ID: l'owner della consegna non coincide con quello della prenotazione." >&2; return 1; }
  state="$(fm_get "$tf" status)"
  case "$state" in
    in-progress) ;;
    in-review)
      [ "$(fm_get "$tf" delivered_commit)" = "$DELIVER_SHA" ] ||
        { echo "✗ $ID è già in-review per un altro SHA." >&2; return 1; }
      ;;
    *) echo "✗ $ID non è in-progress (stato: $state)." >&2; return 1 ;;
  esac
  branch="$(fm_get "$tf" branch)"
  [ -n "$branch" ] || { echo "✗ $ID non ha un ramo registrato." >&2; return 1; }
  published="$(published_commit "$branch")" || return 1
  [ "$published" = "$DELIVER_SHA" ] ||
    { echo "✗ Lo SHA della consegna non coincide con la punta disponibile di $branch." >&2; return 1; }
  # Un retry non modifica nota, approvazione o contatore del giro.
  [ "$state" != in-review ] || return 0
  review_budget_allows "$tf" || { echo "✗ $ID: budget esaurito, serve authorize-review." >&2; return 1; }
  # Il checkout di controllo può avere soltanto il ramo base e una base più recente.
  if [ "$PUSH" = 1 ] && ! git cat-file -e "$DELIVER_SHA^{commit}" 2>/dev/null; then
    git fetch -q "$REMOTE" "refs/heads/$branch" || return 1
  fi
  lane="$(task_lane "$tf")" || return 1
  tip="$(integration_tip "$lane")" || return 1
  base="$(git merge-base "$DELIVER_SHA" "$tip")" ||
    { echo "✗ $ID: nessuna base comune tra la consegna e il ramo di integrazione." >&2; return 1; }
  fm_set "$tf" review_mode report
  fm_set "$tf" status in-review
  fm_set "$tf" delivered_commit "$DELIVER_SHA"
  fm_set "$tf" delivery_base "$base"
  fm_set "$tf" approved_commit ""
  log_line "$tf" "deliver $DELIVER_SHA — owner $DELIVER_OWNER — $DELIVER_NOTE — $(actor_log_context "$DELIVER_OWNER")"
  echo "$tf"
}
cmd_deliver() {
  require_agentic
  local ID="${1:-}" DELIVER_SHA="${2:-}" DELIVER_OWNER="${3:-}" DELIVER_NOTE="${4:-}"
  local ACTOR_MEMBER="" ACTOR_MODEL=""
  [ "$#" -ge 4 ] && [ -n "$ID" ] && is_commit_id "$DELIVER_SHA" &&
    [ -n "$DELIVER_OWNER" ] && [ -n "$DELIVER_NOTE" ] ||
    die 'Uso: task.sh deliver T-NNN-NN <SHA completo> <owner> "nota" [--member <membro>] [--model <modello>]'
  shift 4
  parse_actor_metadata "$@"
  case "$DELIVER_OWNER$DELIVER_NOTE" in *$'\n'*|*$'\r'*) die "Owner e nota devono stare su una riga." ;; esac
  lock; require_base; require_clean
  transact "task($ID): deliver $DELIVER_SHA" _deliver_apply
  if [ "$TRANSACTION_CHANGED" = 1 ]; then
    ok "$ID: consegna registrata in-review per $DELIVER_SHA."
  else
    ok "$ID: nessuna modifica, consegna $DELIVER_SHA già registrata."
  fi
}
# Il referto viene letto una volta. Si rivalidano contenuto, giro e punta a ogni retry.
validate_review_report() {
  python3 -c '
import json
import re
import sys
from pathlib import Path

task_path, task_id, expected_round, owner, criteria_format = sys.argv[1:]

def unique_object(pairs):
    result = {}
    for key, value in pairs:
        if key in result:
            raise ValueError(f"chiave duplicata: {key}")
        result[key] = value
    return result

def require(condition, message):
    if not condition:
        raise ValueError(message)

try:
    report = json.load(sys.stdin, object_pairs_hook=unique_object)
    require(isinstance(report, dict) and set(report) == {
        "task", "round", "sha", "reviewer", "criteria", "verdict"
    }, "campi del referto non validi")
    require(report["task"] == task_id, "referto di un altro task")
    require(type(report["round"]) is int and report["round"] == int(expected_round),
            f"giro non valido: atteso {expected_round}")
    sha, reviewer = report["sha"], report["reviewer"]
    require(isinstance(sha, str) and re.fullmatch(r"[a-f0-9]{40}|[a-f0-9]{64}", sha),
            "serve uno SHA completo")
    require(isinstance(reviewer, str) and reviewer.strip() == reviewer and reviewer and
            not any(ord(ch) < 32 or ord(ch) == 127 for ch in reviewer), "revisore non valido")
    require(reviewer != owner and ("/" in owner or "@" in owner or
            re.split(r"[/@]", reviewer, maxsplit=1)[0] != owner),
            "serve un revisore con identità diversa dall\x27owner")

    expected = []
    in_criteria = False
    for line in Path(task_path).read_text(encoding="utf-8").splitlines():
        if re.match(r"^##\s", line):
            in_criteria = line.strip() == "## Criteri di accettazione"
        match = re.match(r"^\s*[-*+]\s+\[[ xX]\]\s*(.*)", line) if in_criteria else None
        if match:
            criterion_id = re.match(r"^(AC-[0-9]+)(?=[:\s]|$)", match[1])
            require(criterion_id or criteria_format != "ids", "criterio senza ID")
            # Per task storici congelati senza ID si usa l\x27ordine delle spunte.
            expected.append(criterion_id[1] if criterion_id else f"AC-{len(expected) + 1}")
    require(expected and len(set(expected)) == len(expected), "criteri assenti o ambigui")

    criteria = report["criteria"]
    require(isinstance(criteria, list), "criteri del referto non validi")
    seen, passed = set(), True
    for item in criteria:
        require(isinstance(item, dict) and set(item) == {"id", "outcome", "evidence"},
                "un criterio richiede ID, esito ed evidenza")
        criterion_id = item["id"]
        require(isinstance(criterion_id, str) and criterion_id in expected and criterion_id not in seen,
                "criterio estraneo o duplicato")
        require(item["outcome"] in ("passato", "fallito", "non verificabile"), "esito non valido")
        require(isinstance(item["evidence"], str) and item["evidence"].strip(), "evidenza mancante")
        seen.add(criterion_id)
        passed = passed and item["outcome"] == "passato"
    require(seen == set(expected), "referto incompleto")
    verdict = "approve" if passed else "changes"
    require(report["verdict"] == verdict, "verdetto incoerente con gli esiti")
    print(f"{sha}\t{verdict}\t{reviewer}")
except (ValueError, OSError) as exc:
    sys.exit(f"✗ Referto: {exc}")
' "$@" <<< "$REPORT_JSON"
}

_review_apply() {
  require_operator orchestratore || return 1
  local tf br published state owner round sha verdict reviewer details directory report
  tf="$(task_file "$ID")" || return 1
  state="$(fm_get "$tf" status)"
  owner="$(fm_get "$tf" owner)"

  if [ -z "$REPORT_JSON" ]; then
    [ -z "$(operator_identity orchestratore)" ] || { echo "✗ Serve un referto registrato dopo deliver." >&2; return 1; }
    # Compatibilità per task mai consegnati con deliver.
    [ "$state" = in-progress ] && [ -z "$(fm_get "$tf" review_mode)" ] &&
      [ -z "$(fm_get "$tf" delivered_commit)" ] && [ "$(review_round_count "$tf")" = 0 ] ||
      { echo "✗ Per questo task usa review T-NNN-NN --report <file JSON> dopo deliver." >&2; return 1; }
    owner_is_me "$owner" &&
      { echo "✗ Serve un revisore con identità diversa dal responsabile del task." >&2; return 1; }
    sha="$CANDIDATE"; verdict="$VERDICT"; reviewer="$(me)"
  else
    [ "$state" = in-review ] || { echo "✗ $ID non è in-review." >&2; return 1; }
    review_budget_allows "$tf" || { echo "✗ $ID: budget esaurito, serve authorize-review." >&2; return 1; }
    round="$(review_round_count "$tf")" || return 1
    round=$((round + 1))
    details="$(validate_review_report "$tf" "$ID" "$round" "$owner" "$(fm_get "$tf" criteria_format)")" || return 1
    IFS=$'\t' read -r sha verdict reviewer <<< "$details"
    [ "$(fm_get "$tf" delivered_commit)" = "$sha" ] ||
      { echo "✗ Lo SHA della revisione non coincide con la consegna registrata." >&2; return 1; }
    [ -z "$(fm_get "$tf" approved_commit)" ] ||
      { echo "✗ La consegna ha già un referto favorevole." >&2; return 1; }
  fi

  br="$(fm_get "$tf" branch)"
  published="$(published_commit "$br")" || return 1
  [ -n "$published" ] && [ "$published" = "$sha" ] ||
    { echo "✗ Lo SHA non corrisponde al ramo pubblicato." >&2; return 1; }
  if [ -n "$REPORT_JSON" ]; then
    directory="reviews/$ID"
    report="$directory/round-$round.json"
    if [ -L reviews ] || [ -L "$directory" ] || [ -e "$report" ] || [ -L "$report" ]; then
      echo "✗ Percorso del referto non disponibile: $report." >&2; return 1
    fi
    mkdir -p -- "$directory" && printf '%s\n' "$REPORT_JSON" > "$report" || return 1
    fm_set "$tf" review_mode report
    fm_set "$tf" review_round "$round"
    fm_set "$tf" review_report "$report"
    if [ -n "$(fm_get "$tf" authorized_review_round)" ]; then fm_set "$tf" authorized_review_round ""; fi
    if [ "$verdict" = changes ]; then fm_set "$tf" status changes-requested; fi
    log_line "$tf" "review $verdict $sha — giro $round — revisore $reviewer — $report — $(actor_log_context "$reviewer")"
    if [ "$verdict" = changes ] && [ "$round" -ge 2 ]; then
      log_line "$tf" "escalation: serve una decisione umana per un nuovo giro"
    fi
    echo "$report"
  else
    log_line "$tf" "review $verdict $sha — $REASON — $(actor_log_context "$reviewer")"
  fi
  fm_set "$tf" approved_commit ""
  if [ "$verdict" = approve ]; then
    fm_set "$tf" approved_commit "$sha"
  elif [ "$(fm_get "$tf" level)" = base ]; then
    fm_set "$tf" level forte
    log_line "$tf" "risalita livello: base → forte dopo review changes dello SHA $sha"
  fi
  echo "$tf"
}
cmd_review() {
  require_agentic
  local ID="${1:-}" CANDIDATE="" VERDICT="" REASON="" REPORT_JSON="" ACTOR_MEMBER="" ACTOR_MODEL=""
  [[ "$ID" =~ ^T-[0-9]+-[0-9]+$ ]] || die "Indica un task valido."
  if [ "${2:-}" = --report ]; then
    [ "$#" -ge 3 ] && [ -f "$3" ] || die "Uso: task.sh review T-NNN-NN --report <file JSON> [--member <membro>] [--model <modello>]"
    REPORT_JSON="$(cat -- "$3")" && [ -n "$REPORT_JSON" ] || die "Referto mancante o vuoto."
    shift 3
  else
    [ "$#" -ge 4 ] && is_commit_id "$2" && [ -n "$4" ] ||
      die 'Uso: task.sh review T-NNN-NN <SHA completo> approve|changes "prove"'
    CANDIDATE="$2"; VERDICT="$3"; REASON="$4"; shift 4
    case "$VERDICT" in approve|changes) ;; *) die "Verdetto: approve oppure changes." ;; esac
    case "$REASON" in *$'\n'*|*$'\r'*) die "Riassumi le verifiche o i rilievi su una riga." ;; esac
  fi
  parse_actor_metadata "$@"
  lock; require_base; require_clean
  transact "task($ID): review ${VERDICT:-report}" _review_apply
  ok "$ID: revisione ${VERDICT:+$VERDICT }registrata."
}

_authorize_review_apply() {
  require_operator persona || return 1
  local tf state round
  tf="$(task_file "$ID")" || return 1
  round="$(review_round_count "$tf")" || return 1
  [ "$round" -ge 2 ] || { echo "✗ Il budget automatico non è esaurito." >&2; return 1; }
  [ "$(fm_get "$tf" authorized_review_round)" != "$((round + 1))" ] || return 0
  state="$(fm_get "$tf" status)"
  case "$state" in
    changes-requested|suspended) ;;
    in-review)
      review_delivery_is_stale "$tf" || { echo "✗ La consegna in-review è ancora corrente." >&2; return 1; }
      fm_set "$tf" status changes-requested
      fm_set "$tf" approved_commit ""
      ;;
    *) echo "✗ Impossibile autorizzare un nuovo giro dallo stato $state." >&2; return 1 ;;
  esac
  fm_set "$tf" authorized_review_round "$((round + 1))"
  log_line "$tf" "decisione umana: autorizzato giro $((round + 1)) — $REASON"
  echo "$tf"
}
cmd_authorize_review() {
  require_agentic
  local ID="${1:-}" REASON="${2:-}"
  [ "$#" = 2 ] && [[ "$ID" =~ ^T-[0-9]+-[0-9]+$ ]] && [ -n "$REASON" ] ||
    die 'Uso: task.sh authorize-review T-NNN-NN "decisione umana"'
  case "$REASON" in *$'\n'*|*$'\r'*) die "La decisione deve stare su una riga." ;; esac
  lock; require_base; require_clean
  transact "task($ID): authorize-review" _authorize_review_apply
  ok "$ID: autorizzazione al prossimo giro registrata."
}
verify_approved_report() {
  local tf="$1" id="$2" approved="$3" round report details sha verdict REPORT_JSON
  round="$(review_round_count "$tf")" || return 1
  report="$(fm_get "$tf" review_report)"
  [ "$round" -gt 0 ] && [ "$report" = "reviews/$id/round-$round.json" ] ||
    die "$id: riferimento al referto approvato non valido."
  REPORT_JSON="$(git show "HEAD:$report")" || die "$id: referto approvato assente su Git."
  details="$(validate_review_report "$tf" "$id" "$round" "$(fm_get "$tf" owner)" "$(fm_get "$tf" criteria_format)")" || return 1
  IFS=$'\t' read -r sha verdict _ <<< "$details"
  [ "$sha:$verdict" = "$approved:approve" ] || die "$id: il referto non approva lo SHA consegnato."
}

# Prepara il merge sul checkout d’integrazione effettivo e ripete le prove richieste.
_finish_prepare_merge() {
  local approved="$1" tree
  shift
  if ! git merge -q --no-ff --no-commit "$approved"; then
    git merge --abort
    echo "✗ Conflitto: aggiorna il ramo del task e fai rivedere il nuovo commit." >&2
    return 1
  fi
  if [ "$#" -gt 0 ]; then
    tree="$(git write-tree)" || return 1
    if ! "$@" || [ "$tree" != "$(git write-tree)" ] ||
        ! git diff --quiet || [ -n "$(git ls-files --others --exclude-standard)" ]; then
      # Il merge è partito da un checkout pulito. Annulla eventuali modifiche
      # del verificatore ai file tracciati prima di ripristinare il ramo base.
      git restore --source="$tree" --staged --worktree -- . ||
        { echo "✗ $ID: ripristino dei file tracciati dopo la verifica non riuscito." >&2; return 1; }
      if git rev-parse -q --verify MERGE_HEAD >/dev/null; then git merge --abort; fi
      echo "✗ $ID: prove mirate fallite o checkout modificato durante la verifica." >&2
      return 1
    fi
  fi
  return 0
}

# Prepara due commit separati e pubblica entrambi i riferimenti in un solo
# aggiornamento. Il checkout di develop si sposta solo dopo la pubblicazione.
_finish_lane() {
  local lane="$1" lane_start="$2" base_start="$3" approved="$4" branch="$5"
  shift 5
  local stage lane_commit base_commit tip
  if [ "$PUSH" = 0 ] && git worktree list --porcelain | grep -Fxq "branch refs/heads/$lane"; then
    echo "✗ Libera il checkout della corsia prima di aggiornare $lane." >&2
    return 1
  fi
  stage="$(mktemp -d "${TMPDIR:-/tmp}/taskflow-lane.XXXXXXXX")" || return 1
  if git worktree add -q --detach "$stage/code" "$lane_start" &&
     (
       cd "$stage/code" &&
         _finish_prepare_merge "$approved" "$@" &&
         { ! git rev-parse -q --verify MERGE_HEAD >/dev/null ||
           git commit -qm "task($ID): integra $approved in $lane"; }
     ); then
    lane_commit="$(git -C "$stage/code" rev-parse HEAD)"
  fi
  if [ -d "$stage/code" ]; then git worktree remove --force "$stage/code" || return 1; fi
  if [ -z "${lane_commit:-}" ]; then rmdir "$stage"; return 1; fi

  if git worktree add -q --detach "$stage/control" "$base_start" &&
     (
       cd "$stage/control" || exit 1
       MODE=done; REASON=""
       local paths
       paths="$(_release_apply)" &&
         git add -- $paths &&
         git commit -qm "task($ID): done su $lane a $lane_commit"
     ); then
    base_commit="$(git -C "$stage/control" rev-parse HEAD)"
  fi
  if [ -d "$stage/control" ]; then git worktree remove --force "$stage/control" || return 1; fi
  rmdir "$stage" || return 1
  [ -n "${base_commit:-}" ] || return 1

  if ! tip="$(published_commit "$branch")" || [ "$tip" != "$approved" ]; then
    echo "✗ $ID: il ramo della consegna è cambiato durante l’integrazione." >&2
    return 1
  fi
  if [ "$PUSH" = 1 ]; then
    git push -q --atomic "$REMOTE" "$lane_commit:refs/heads/$lane" "$base_commit:refs/heads/$BASE_BRANCH" || return 2
    git merge -q --ff-only "$base_commit" ||
      die "Il remoto è aggiornato. Riallinea il checkout locale di $BASE_BRANCH."
  else
    printf 'update refs/heads/%s %s %s\nupdate refs/heads/%s %s %s\n' \
      "$lane" "$lane_commit" "$lane_start" "$BASE_BRANCH" "$base_commit" "$base_start" |
      git update-ref --stdin || return 2
    git read-tree -u -m "$base_start" "$base_commit" ||
      die "I riferimenti locali sono aggiornati. Riallinea indice e checkout di $BASE_BRANCH."
  fi
  ok "$ID chiuso: integrato il commit approvato $approved in $lane."
}

_finish_agentic() {
  local lane integration rc
  local tf sf br approved start tip paths try state delivery_base tree
  local FINISH_AS_ORCHESTRATOR=0 ID="${1:-}"
  [[ "$ID" =~ ^T-[0-9]+-[0-9]+$ ]] ||
    die "Uso: task.sh finish T-NNN-NN [--verify comando argomenti...]"
  shift
  if [ "$#" -gt 0 ]; then
    [ "$1" = --verify ] && [ "$#" -gt 1 ] ||
      die "Uso: task.sh finish T-NNN-NN [--verify comando argomenti...]"
    shift
  fi
  [ "$BASE_BRANCH" != main ] || die "L'integrazione verso main spetta a una persona tramite il gate del remoto."
  require_operator orchestratore
  lock; require_base; require_clean
  for try in 1 2 3; do
    sync_base
    require_operator orchestratore
    tf="$(task_file "$ID")"
    state="$(fm_get "$tf" status)"
    start="$(git rev-parse HEAD)"
    if [ -n "$(operator_identity orchestratore)" ]; then
      [ "$state" = in-review ] || die "$ID non è in-review."
      FINISH_AS_ORCHESTRATOR=1
      if [ "$PUSH" = 1 ]; then
        [ "$start" = "$(git rev-parse "$REMOTE/$BASE_BRANCH")" ] ||
          die "Il ramo base contiene commit non pubblicati."
      fi
    else
      _assert_mine "$tf" "$ID" "" 1
    fi
    approved="$(fm_get "$tf" approved_commit)"
    [ -n "$approved" ] || die "$ID è in attesa di revisione positiva."
    if [ "$(fm_get "$tf" status)" = in-review ]; then
      [ "$approved" = "$(fm_get "$tf" delivered_commit)" ] ||
        die "$ID: lo SHA approvato non coincide con la consegna registrata."
      verify_approved_report "$tf" "$ID" "$approved" || exit 1
    fi
    br="$(fm_get "$tf" branch)"
    if [ "$PUSH" = 0 ]; then
      tip="$(published_commit "$br")"
    else
      git fetch -q "$REMOTE" "refs/heads/$br:refs/remotes/$REMOTE/$br"
      tip="$(git rev-parse "refs/remotes/$REMOTE/$br")"
    fi
    [ "$tip" = "$approved" ] || die "$ID: il commit pubblicato è cambiato. Serve una nuova revisione."
    lane="$(task_lane "$tf")" || return 1
    integration="$(integration_tip "$lane")" || return 1
    git diff --quiet "$integration...$approved" -- "$SPECS_DIR" "$TASKS_DIR" reviews .taskflow ||
      die "Il ramo modifica spec, task, referti o configurazione: gestisci questi file dal ramo base."
    delivery_base="$(fm_get "$tf" delivery_base)"
    if [ -n "$delivery_base" ]; then
      is_commit_id "$delivery_base" && git merge-base --is-ancestor "$delivery_base" "$integration" ||
        die "$ID: base registrata della consegna non valida."
      if ! git diff --quiet "$delivery_base" "$integration" -- . ":(exclude)$SPECS_DIR" ":(exclude)$TASKS_DIR" ':(exclude)reviews'; then
        [ "$#" -gt 0 ] || die "$ID: la base applicativa è cambiata. Usa finish $ID --verify con le prove mirate."
      fi
    elif [ "$FINISH_AS_ORCHESTRATOR" = 1 ]; then
      [ "$#" -gt 0 ] || die "$ID: base della consegna assente. Usa finish $ID --verify con le prove mirate."
    fi
    if [ -n "$lane" ]; then
      rc=0
      _finish_lane "$lane" "$integration" "$start" "$approved" "$br" "$@" || rc=$?
      case "$rc" in
        0) return 0 ;;
        2) info "Pubblicazione atomica rifiutata, ricontrollo la corsia ($try/3)."; continue ;;
        *) die "$ID: integrazione di corsia interrotta." ;;
      esac
    fi
    _finish_prepare_merge "$approved" "$@" || exit 1
    if ! tip="$(published_commit "$br")" || [ "$tip" != "$approved" ]; then
      git merge --abort
      die "$ID: il ramo della consegna è cambiato durante l'integrazione."
    fi
    sf="$(spec_file "$(fm_get "$tf" spec)")"
    MODE=done; REASON=""
    # Il codice e lo stato done entrano in develop con lo stesso push.
    # shellcheck disable=SC2086
    if ! paths="$(_release_apply)" || ! git add -- $paths || ! git commit -q -m "task($ID): integra $approved"; then
      if git rev-parse -q --verify MERGE_HEAD >/dev/null; then git merge --abort
      else git restore --source="$start" --staged --worktree -- "$tf" "$sf"; fi
      die "Integrazione interrotta."
    fi
    if [ "$PUSH" = 0 ] || git push -q "$REMOTE" "HEAD:$BASE_BRANCH"; then
      ok "$ID chiuso: integrato il commit approvato $approved."
      return
    fi
    git reset -q --keep "$start"
    info "Push rifiutato, riallineo e ricontrollo la revisione ($try/3)."
  done
  die "Push su $BASE_BRANCH non riuscito."
}
_pause_agentic_apply() {
  local tf published
  tf="$(task_file "$ID")" || return 1
  published="$(published_commit "$(fm_get "$tf" branch)")" || return 1
  [ -n "$published" ] || { echo "✗ Salva il lavoro sul ramo del task e usa submit prima di sospendere." >&2; return 1; }
  _release_apply
}
_pause_agentic() {
  ID="${1:-}"; REASON="${2:-}"
  [ -n "$ID" ] && [ -n "$REASON" ] && [ "$#" = 2 ] || die "Uso: task.sh pause T-NNN-NN \"motivo\" (dal ramo base, dopo submit)"
  lock; require_base; require_clean
  MODE=suspend
  transact "task($ID): suspend" _pause_agentic_apply
  ok "$ID sospeso. Il prossimo responsabile riparte dal ramo salvato."
}

# UN SOLO COMANDO per chiudere: commit + push ramo + merge su develop + push + task done.
# Senza rami: finish [T-NNN-NN] [--force] [-- file…]  → commit dei file indicati + task done.
cmd_finish() {
  if [ "$AGENTIC" = 1 ]; then _finish_agentic "$@"; return; fi
  local id="" tf br title try a; FORCE=0
  local files=() rest=0
  for a in "$@"; do
    if [ "$rest" = 1 ]; then files+=("$a"); continue; fi
    case "$a" in --) rest=1 ;; --force) FORCE=1 ;; *) id="$a" ;; esac
  done
  if [ "$BRANCHES" = 0 ]; then id="$(_cur_task_id "$id")"; _finish_local "$id" ${files[@]+"${files[@]}"}; return; fi
  id="$(_cur_task_id "$id")"; tf="$(task_file "$id")"; br="$(fm_get "$tf" branch)"
  local lane
  lane="$(task_lane "$tf")" || return 1
  [ -z "$lane" ] || die "Le corsie future richiedono la modalità agentica."
  _assert_mine "$tf" "$id"
  [ -n "$br" ] || die "$id non ha un ramo registrato."
  title="$(fm_get "$tf" title)"
  info "Salvo e pusho ${br}..."; _save_branch "$br" "$id: $title"
  git fetch -q "$REMOTE" "$BASE_BRANCH"
  git switch -q "$BASE_BRANCH"; sync_base
  for try in 1 2 3; do
    git merge -q --no-ff -m "Merge $id: $title" "$br" || { git merge --abort 2>/dev/null; git switch -q "$br"; die "Conflitto nel merge con $BASE_BRANCH: sul ramo $br esegui 'git merge $BASE_BRANCH', risolvi, poi rilancia finish."; }
    git push -q "$REMOTE" "$BASE_BRANCH" 2>/dev/null && break
    [ "$try" = 3 ] && die "Push su $BASE_BRANCH non riuscito."
    info "Push rifiutato: riallineo… ($try/3)"; git reset -q --hard "$REMOTE/$BASE_BRANCH"; sync_base
  done
  ID="$id"; MODE=done; REASON=""
  transact "task($id): done" _release_apply
  git push -q "$REMOTE" --delete "$br" 2>/dev/null || true; git branch -q -D "$br" 2>/dev/null || true
  ok "$id chiuso: mergiato su $BASE_BRANCH e pushato. Sei su $BASE_BRANCH."
  info "Prossimo: task.sh available  →  task.sh claim T-NNN-NN"
}
# Sospende: salva+pusha il ramo e libera il task.
cmd_pause() {
  if [ "$AGENTIC" = 1 ]; then _pause_agentic "$@"; return; fi
  local id="" reason="" br tf a; FORCE=0
  local files=() rest=0
  for a in "$@"; do
    if [ "$rest" = 1 ]; then files+=("$a"); continue; fi
    case "$a" in --) rest=1 ;; --force) FORCE=1 ;; T-[0-9]*-[0-9]*) [ -z "$id" ] && id="$a" || reason="$a" ;; *) reason="$a" ;; esac
  done
  [ -n "$reason" ] || die "Uso: task.sh pause [T-NNN-NN] \"motivo\" [--force] [-- file…]"
  if [ "$BRANCHES" = 0 ]; then id="$(_cur_task_id "$id")"; _pause_local "$id" "$reason" ${files[@]+"${files[@]}"}; return; fi
  id="$(_cur_task_id "$id")"; tf="$(task_file "$id")"; br="$(fm_get "$tf" branch)"
  _assert_mine "$tf" "$id"
  [ -n "$br" ] || die "$id non ha un ramo registrato."
  _save_branch "$br" "$id: WIP ($reason)"
  git switch -q "$BASE_BRANCH"; sync_base
  ID="$id"; MODE=suspend; REASON="$reason"
  transact "task($id): suspend" _release_apply
  ok "$id sospeso, ramo $br salvato. Sei su $BASE_BRANCH."
}

# adopt: collega a un task un ramo nato fuori dal flusso (RF-5). Registra solo il nome nel task:
# il ramo non viene toccato, nessuna storia riscritta.
_adopt_apply() {
  local tf st cur t; tf="$(task_file "$ID")" || return 1; st="$(fm_get "$tf" status)"; cur="$(fm_get "$tf" branch)"
  [ "$st" != done ] || { echo "✗ $ID è chiuso: crea un task nuovo per questo ramo." >&2; return 1; }
  if [ -n "$cur" ] && [ "$cur" != "$ADOPT_BR" ]; then echo "✗ $ID ha già il ramo $cur." >&2; return 1; fi
  for t in $(all_tasks); do
    [ "$t" = "$tf" ] && continue
    [ "$(fm_get "$t" branch)" = "$ADOPT_BR" ] && { echo "✗ Il ramo $ADOPT_BR è già di $(fm_get "$t" id)." >&2; return 1; }
  done
  [ "$cur" = "$ADOPT_BR" ] && { echo "✗ $ID ha già il ramo $ADOPT_BR: niente da fare." >&2; return 1; }
  fm_set "$tf" branch "$ADOPT_BR"; log_line "$tf" "adopt $ADOPT_BR"
  echo "$tf"
}
cmd_adopt() {
  ADOPT_BR="${1:-}"; ID="${2:-}"
  [ -n "$ADOPT_BR" ] && [ -n "$ID" ] || die "Uso: task.sh adopt <ramo> T-NNN-NN"
  case "$ADOPT_BR" in "$BASE_BRANCH"|main|master|lane/*) die "$ADOPT_BR non è un ramo di task." ;; esac
  if [ "$PUSH" = 1 ]; then
    git ls-remote --exit-code --heads "$REMOTE" "$ADOPT_BR" >/dev/null 2>&1 || die "Il ramo $ADOPT_BR non è su $REMOTE: pubblicalo prima, così i colleghi lo vedono."
  else
    git rev-parse -q --verify "refs/heads/$ADOPT_BR" >/dev/null || die "Il ramo $ADOPT_BR non esiste."
  fi
  require_base; transact "task($ID): adopt $ADOPT_BR" _adopt_apply
  ok "$ADOPT_BR collegato a $ID (il ramo non è stato modificato)."
}

# Il report usa il ramo base locale. Il TSV facoltativo aggiunge misure
# comunicate dal client e coordinamento, che Git non può misurare.
cmd_retro() {
  local id="" pilot="" snapshot
  if [ "$#" -gt 0 ]; then id="$1"; shift; fi
  [[ "$id" =~ ^SPEC-[0-9]+$ ]] && [ "$#" -ge 1 ] && [ "$1" = --metrics ] ||
    die "Uso: task.sh retro SPEC-NNN --metrics [--pilot <file TSV>]"
  shift
  if [ "$#" -ne 0 ]; then
    [ "$#" = 2 ] && [ "$1" = --pilot ] || die "Indica un file TSV dopo --pilot."
    case "$2" in /*) pilot="$2" ;; *) pilot="$CALLER_DIR/$2" ;; esac
    [ -f "$pilot" ] || die "File TSV non trovato: $pilot."
  fi
  snapshot="$(git rev-parse --verify "refs/heads/$BASE_BRANCH")" || die "Il ramo locale $BASE_BRANCH non esiste."
  command -v python3 >/dev/null 2>&1 || die "retro --metrics richiede python3."
  python3 - "$snapshot" "$id" "$pilot" "$SPECS_DIR" "$TASKS_DIR" <<'PYRETRO'
import csv
from collections import defaultdict
from datetime import datetime
import re
import subprocess
import sys

snapshot, spec_id, pilot_path, specs_dir, tasks_dir = sys.argv[1:]
UNKNOWN = "n/d"
TIMES = (
    "attivo_s", "attesa_s", "totale_s", "attesa_revisione_s", "attesa_umana_s",
    "rilavorazione_s", "preflight_falliti_s", "sessioni_abbandonate_s",
    "sprecato_s", "coordinamento_s",
)
COUNTS = ("giri_respinti", "preflight_falliti", "sessioni_abbandonate")
FIELDS = TIMES + COUNTS
LOG = re.compile(r"^- (\S+) — .*? — (.*)$")


def git(*args):
    return subprocess.check_output(["git", *args], text=True)


def elapsed(start, end):
    return end - start if start is not None and end is not None and end >= start else None


def timestamp(value):
    return int(datetime.fromisoformat(value.replace("Z", "+00:00")).timestamp())


def measure(value):
    if value in ("ND", "NA", UNKNOWN):
        return None
    if not re.fullmatch(r"[0-9]+", value):
        raise ValueError(f"misura non valida nel TSV o nel log: {value}")
    return int(value)


def total(values):
    return None if None in values else sum(values)


def excluding_preflight(work, preflight):
    if work is None or total(preflight) is None:
        return None
    return max(0, work - sum(preflight))


def task_metrics(path):
    body = git("show", f"{snapshot}:{path}")
    _, _, log = body.partition("\n## Log\n")
    metrics = defaultdict(list)
    first = start = delivered = delivered_work = approved = done = escalation = None
    failed_preflight = []
    for line in log.splitlines():
        match = LOG.fullmatch(line)
        if not match:
            continue
        stamp, event = match.groups()
        when = timestamp(stamp)
        words = event.split()
        if not words:
            continue
        verb = words[0].rstrip(":")
        data = dict(re.findall(r"(?:^|[ —])(token|durata_s)=([0-9]+|ND|n/d)(?=$|[ —])", event))
        if verb == "claim":
            if start is not None:
                metrics["attivo_s"].append(None)
            first = when if first is None else first
            start, failed_preflight = when, []
            if delivered is not None:
                metrics["attesa_revisione_s"].append(elapsed(delivered, when))
            delivered = delivered_work = None
            if approved is not None:
                metrics["attesa_umana_s"].append(elapsed(approved, when))
            approved = None
        elif event.startswith("preflight ko:"):
            spent = measure(data.get("durata_s", UNKNOWN))
            metrics["preflight_falliti"].append(1)
            metrics["preflight_falliti_s"].append(spent)
            metrics["sprecato_s"].append(spent)
            if start is not None:
                failed_preflight.append(spent)
        elif verb in ("deliver", "review"):
            metrics["token"].append(measure(data.get("token", UNKNOWN)))
            if verb == "deliver":
                if start is not None or delivered is None:
                    delivered_work = elapsed(start, when)
                    metrics["attivo_s"].append(delivered_work)
                delivered, start, approved = when, None, None
            elif len(words) >= 2 and words[1] in ("changes", "approve"):
                metrics["attesa_revisione_s"].append(elapsed(delivered, when))
                if words[1] == "changes":
                    metrics["giri_respinti"].append(1)
                    metrics["rilavorazione_s"].append(delivered_work)
                    metrics["sprecato_s"].append(excluding_preflight(delivered_work, failed_preflight))
                else:
                    approved = when
                delivered = delivered_work = None
        elif verb in ("suspended", "done"):
            if start is not None:
                if verb == "suspended":
                    work = elapsed(start, when)
                    abandoned = excluding_preflight(work, failed_preflight)
                    metrics["attivo_s"].append(work)
                    metrics["sessioni_abbandonate"].append(1)
                    metrics["sessioni_abbandonate_s"].append(abandoned)
                    metrics["sprecato_s"].append(abandoned)
                else:
                    metrics["attivo_s"].append(None)
            if delivered is not None:
                metrics["attesa_revisione_s"].append(elapsed(delivered, when))
            if approved is not None:
                metrics["attesa_umana_s"].append(elapsed(approved, when))
            if verb == "done":
                done = when
            start = delivered = approved = None
        elif verb == "escalation" and escalation is None:
            escalation = when
        elif event.startswith("decisione umana: autorizzato giro") and escalation is not None:
            metrics["attesa_umana_s"].append(elapsed(escalation, when))
            escalation = None

    if start is not None or first is None:
        metrics["attivo_s"].append(None)
    if delivered is not None:
        metrics["attesa_revisione_s"].append(None)
    if approved is not None or escalation is not None:
        metrics["attesa_umana_s"].append(None)
    wall = elapsed(first, done)
    metrics["totale_s"].append(wall)
    metrics["attesa_s"].append(elapsed(total(metrics["attivo_s"]), wall))
    return metrics


def pilot_metrics(tasks):
    results = defaultdict(lambda: defaultdict(list))
    if not pilot_path:
        return results
    with open(pilot_path, encoding="utf-8", newline="") as source:
        rows = csv.DictReader(source, delimiter="\t")
        required = {"misura_id", "flusso", "task", "record", "attivo_s", "token"}
        if not required.issubset(rows.fieldnames or ()):
            raise ValueError("intestazione TSV del pilota incompleta")
        seen = set()
        for row in rows:
            key, task, record = row["misura_id"], row["task"], row["record"]
            if not key or key in seen or None in row or None in row.values():
                raise ValueError(f"riga TSV del pilota non valida: {key}")
            seen.add(key)
            if row["flusso"] != "fattoria":
                continue
            if task not in tasks and (task != "NA" or record != "overhead"):
                continue
            if record == "overhead":
                results[task]["coordinamento_s"].append(measure(row["attivo_s"]))
            if record in ("sessione", "overhead") and row["token"] != "NA":
                results[task]["token"].append(measure(row["token"]))
    return results


def row(writer, key, values):
    durations = [total(values[field]) for field in FIELDS]
    tokens = values["token"]
    observed = [value for value in tokens if value is not None]
    writer.writerow([key, *(UNKNOWN if value is None else value for value in durations),
                     sum(observed) if observed else UNKNOWN, len(observed), len(tokens) - len(observed)])


def report():
    files = git("ls-tree", "-r", "--name-only", snapshot, "--", specs_dir, tasks_dir).splitlines()
    spec = next((path for path in files if path.startswith(f"{specs_dir}/{spec_id}-") and path.endswith(".md")), None)
    if spec is None:
        raise ValueError(f"spec non trovata: {spec_id}")
    tasks = {}
    for path in files:
        if path.startswith(f"{tasks_dir}/{spec_id}/"):
            match = re.fullmatch(r"(T-[0-9]+-[0-9]+)-.+\.md", path.rsplit("/", 1)[-1])
            if match:
                tasks[match[1]] = task_metrics(path)
    pilot = pilot_metrics(tasks)
    writer = csv.writer(sys.stdout, delimiter="\t", lineterminator="\n")
    writer.writerow(["task", *FIELDS, "token", "token_misure", "token_mancanti"])
    cycle = defaultdict(list)
    for task, metrics in sorted(tasks.items()):
        metrics.update(pilot[task])
        if not metrics["coordinamento_s"]:
            metrics["coordinamento_s"].append(None)
        row(writer, task, metrics)
        for field in FIELDS + ("token",):
            if field != "coordinamento_s":
                cycle[field].extend(metrics[field])
    front_matter = git("show", f"{snapshot}:{spec}").split("---", 2)[1]
    frozen = re.search(r"^frozen_at: (\S+)", front_matter, re.MULTILINE)
    added = git("log", "--first-parent", "--diff-filter=A", "-1", "--format=%ct", snapshot, "--", spec).strip()
    if frozen or "status: draft" in front_matter:
        created = int(added) // 60 * 60 if added else None
        cycle["attesa_umana_s"].append(elapsed(created, timestamp(frozen[1]) if frozen else None))
    cycle_overhead = pilot["NA"]
    if cycle_overhead["coordinamento_s"]:
        shared = defaultdict(list, {field: [None] for field in TIMES})
        shared.update(cycle_overhead)
        row(writer, "COORDINAMENTO_CICLO", shared)
    cycle["coordinamento_s"] = [value for values in pilot.values() for value in values["coordinamento_s"]] or [None]
    cycle["token"].extend(cycle_overhead["token"])
    row(writer, "TOTALE", cycle)


try:
    report()
except (ValueError, OSError, subprocess.CalledProcessError) as error:
    sys.exit(f"retro: {error}")
PYRETRO
}

usage() { cat <<EOF
Uso: tools/task.sh <comando>

  new-spec "Titolo"                     crea specs/SPEC-NNN-*.md (draft)
  new-task SPEC-NNN "Titolo" [--depends T-..,T-..]
  freeze SPEC-NNN [--target T]          congela la spec (commit su $BASE_BRANCH; push se PUSH=1);
                                        target futura o una versione: crea il ramo di corsia lane/SPEC-NNN-…
  available [--lane L | --all]          task prenotabili adesso (di default solo la corsia corrente)
  claim T-NNN-NN [--no-branch]          prenota (commit = lock; push e ramo ${BRANCH_PREFIX}… se PUSH/BRANCHES=1)
  finish [T-NNN-NN] [--force]           CHIUDI TUTTO: commit+push, merge su $BASE_BRANCH, push, task done
  finish [T-NNN-NN] -- file…            (BRANCHES=0) committa solo quei file + spunte del task, task done
  pause [T-NNN-NN] "motivo" [--force]   sospendi: salva+pusha il ramo e libera il task
  pause [T-NNN-NN] "motivo" -- file…    (BRANCHES=0) committa quei file come WIP e libera il task
  release T-NNN-NN --done               (basso livello) chiude il task (dopo il merge su $BASE_BRANCH)
  release T-NNN-NN --suspend "motivo"   libera il task, il ramo resta per chi riprende
  list [stato]  |  mine                 panoramica / i miei task
  board [--json]                        postazione: stato letto dal remoto (sola lettura)
  retro SPEC-NNN --metrics [--pilot <TSV>]  tempi per task e per ciclo dal ramo base locale
  adopt <ramo> T-NNN-NN                 collega a un task un ramo nato fuori dal flusso
  check [--staged | --against <ref>]    validazioni (hook e CI)
  install-hooks                         attiva il pre-commit del repo

Modalità agentica (AGENTIC=1):
  worktree T-NNN-NN <percorso>          apre il task prenotato in un checkout separato (prima esegue il preflight;
                                        --skip-preflight "motivo" lo salta e registra il motivo)
  who-can T-NNN-NN [--mine]             membri di team.tsv che coprono requires: e level: del task (--mine: la tua squadra)
  preflight T-NNN-NN                    verifica che l'ambiente offra le capacità di requires: (esito nel log)
  submit [T-NNN-NN]                     pubblica il commit dalla worktree (push se PUSH=1)
  deliver T-NNN-NN <SHA> <owner> "nota"  registra il commit per la revisione dal ramo base
  review T-NNN-NN --report <file JSON>  registra referto e verdetto dal ramo base
  review T-NNN-NN <SHA> approve|changes "prove"   compatibilità prima di deliver
  block-check T-NNN-NN [--status] --env <ambiente> -- <comando>  esegue o verifica la prova condivisa
  block-check T-NNN-NN --abandon <ID esecuzione>                 chiude una prova interrotta
  deliver e review accettano --member <membro> e --model <modello effettivo>
  authorize-review T-NNN-NN "decisione"          registra la decisione umana per un giro ulteriore
  pause T-NNN-NN "motivo"               dal ramo base, dopo submit
  finish T-NNN-NN [--verify comando argomenti...]  integra lo SHA approvato sul ramo base; ripete le prove mirate sul merge

Modalità (.taskflow): PUSH=$PUSH BRANCHES=$BRANCHES AGENTIC=$AGENTIC MAX_WORKERS=$MAX_WORKERS
Owner: \$TASKFLOW_ME oppure persona/agente@macchina (TASKFLOW_PERSON, TASKFLOW_AGENT, TASKFLOW_MACHINE)
EOF
}

cmd="${1:-help}"; shift || true
validate_worker_cap
if [ "$AGENTIC" = 1 ]; then
  [ "$BRANCHES" = 1 ] || die "AGENTIC=1 richiede BRANCHES=1."
  case "$PUSH" in 0|1) ;; *) die "AGENTIC=1 richiede PUSH=0 o PUSH=1." ;; esac
fi
case "$cmd" in
  block-check) cmd_block_check "$@";;
  new-spec) cmd_new_spec "$@";; new-task) cmd_new_task "$@";; freeze) cmd_freeze "$@";;
  claim) cmd_claim "$@";; finish) cmd_finish "$@";; pause) cmd_pause "$@";; release) cmd_release "$@";; list) cmd_list "$@";; available) cmd_available "$@";;
  worktree) cmd_worktree "$@";; preflight) cmd_preflight "$@";; submit) cmd_submit "$@";; deliver) cmd_deliver "$@";; review) cmd_review "$@";; authorize-review) cmd_authorize_review "$@";;
  retro) cmd_retro "$@";;
  board) cmd_board "$@";; who-can) cmd_who_can "$@";; adopt) cmd_adopt "$@";; mine) cmd_mine;; check) cmd_check "$@";; install-hooks) cmd_install_hooks;; *) usage;;
esac
```

### `review-report.schema.json`
```json
{
  "$schema": "https://json-schema.org/draft/2020-12/schema",
  "title": "Referto di revisione Taskflow",
  "type": "object",
  "additionalProperties": false,
  "required": ["task", "round", "sha", "reviewer", "criteria", "verdict"],
  "properties": {
    "task": { "type": "string", "pattern": "^T-[0-9]+-[0-9]+$" },
    "round": { "type": "integer", "minimum": 1 },
    "sha": { "type": "string", "pattern": "^([a-f0-9]{40}|[a-f0-9]{64})$" },
    "reviewer": { "type": "string", "minLength": 1 },
    "criteria": {
      "type": "array",
      "minItems": 1,
      "items": {
        "type": "object",
        "additionalProperties": false,
        "required": ["id", "outcome", "evidence"],
        "properties": {
          "id": { "type": "string", "pattern": "^AC-[0-9]+$" },
          "outcome": { "enum": ["passato", "fallito", "non verificabile"] },
          "evidence": { "type": "string", "pattern": "\\S" }
        }
      }
    },
    "verdict": { "enum": ["approve", "changes"] }
  },
  "if": { "properties": { "verdict": { "const": "approve" } } },
  "then": {
    "properties": { "criteria": { "items": { "properties": { "outcome": { "const": "passato" } } } } }
  },
  "else": {
    "properties": { "criteria": { "contains": { "properties": { "outcome": { "enum": ["fallito", "non verificabile"] } } } } }
  }
}
```

### `tools/task-herdr.sh`
```bash
#!/usr/bin/env bash
# Avvia una nuova sessione in un checkout già preparato da Taskflow o Git.
set -euo pipefail

die() { printf '✗ %s\n' "$*" >&2; exit 1; }
usage() {
  printf '%s\n' 'Uso: task-herdr.sh <checkout> <nome-sessione> {codex|claude|cursor|grok [--model <modello>] | --member <membro>} [prompt | --brief <file>] [--direct]'
}
if [ "${1:-}" = --help ]; then usage; exit 0; fi
if [ "$#" -lt 3 ]; then usage >&2; exit 1; fi

CHECKOUT="$(cd -- "$1" && pwd -P)" || die "Checkout non disponibile: $1"
NAME="$2"; KIND=""; shift 2
if [[ "$1" != --* ]]; then KIND="$1"; shift; fi
[[ "$NAME" =~ ^[a-z][a-z0-9_-]{0,31}$ ]] || die 'Usa un nome minuscolo di 1–32 caratteri, iniziando con una lettera.'
[ "$(git -C "$CHECKOUT" rev-parse --is-inside-work-tree 2>/dev/null)" = true ] || die "Serve un checkout Git: $CHECKOUT"

member_settings() {
  local team="$1"
  [ -r "$team" ] || return 1
  TASKFLOW_MEMBER="$MEMBER" awk -F'\t' '
    { sub(/\r$/, "") }
    /^#[[:space:]]*confermato:[[:space:]]*[^[:space:]]/ { confirmed = 1 }
    /^#/ || /^[[:space:]]*$/ { next }
    !header {
      header = NF
      for (i = 1; i <= NF; i++) {
        key = tolower($i); gsub(/^[[:space:]]+|[[:space:]]+$/, "", key)
        col[key] = i
      }
      if (!col["membro"] || !col["client"] || !col["modello"]) exit 1
      next
    }
    NF == header && $(col["membro"]) == ENVIRON["TASKFLOW_MEMBER"] {
      client = $(col["client"]); model = $(col["modello"]); matches++
    }
    END {
      if (!confirmed || matches != 1 || client == "" || model !~ /^[^[:space:]-][^[:cntrl:]]*$/) exit 1
      printf "%s\t%s\n", client, model
    }
  ' "$team"
}

MODE=herdr; MODEL=""; MEMBER=""; PROMPT=""; PROMPT_SET=0
while [ "$#" -gt 0 ]; do
  case "$1" in
    --direct) MODE=direct; shift ;;
    --member)
      [ "$#" -ge 2 ] && [ -n "$2" ] && [[ "$2" != --* ]] || die 'Indica un membro dopo --member.'
      [ -z "$MEMBER" ] || die 'Indica un solo membro.'
      MEMBER="$2"; shift 2 ;;
    --model)
      [ -n "${2:-}" ] && [[ "$2" != --* ]] || die 'Indica un modello dopo --model.'
      [ -z "$MODEL" ] || die 'Indica un solo modello.'
      MODEL="$2"; shift 2 ;;
    --brief)
      [ "$PROMPT_SET" = 0 ] || die 'Indica un solo brief o prompt.'
      [ -f "${2:-}" ] && [ -r "$2" ] || die "Brief non leggibile: ${2:-}"
      # Il suffisso temporaneo conserva anche le righe finali del brief.
      PROMPT="$(cat -- "$2" && printf .)" || die "Impossibile leggere il brief: $2"
      PROMPT="${PROMPT%.}"; PROMPT_SET=1; shift 2 ;;
    --*) die "Opzione sconosciuta: $1" ;;
    *)
      [ "$PROMPT_SET" = 0 ] || die 'Indica un solo brief o prompt.'
      PROMPT="$1"; PROMPT_SET=1; shift ;;
  esac
done

if [ -n "$MEMBER" ]; then
  [ -z "$KIND$MODEL" ] || die 'Con --member, client e modello vengono da team.tsv.'
  TEAM_ROOT="$(git -C "$CHECKOUT" rev-parse --show-toplevel)"
  SETTINGS="$(member_settings "$TEAM_ROOT/team.tsv")" ||
    die "Membro '$MEMBER' assente o ambiguo, team.tsv da confermare oppure client o modello non valido."
  IFS=$'\t' read -r KIND MODEL <<< "$SETTINGS"
  if [ "$PROMPT_SET" = 1 ]; then
    HEADER="$(printf 'Membro assegnato: %s\nClient scelto: %s\nModello richiesto: %s\n\n.' "$MEMBER" "$KIND" "$MODEL")"
    PROMPT="${HEADER%.}$PROMPT"
  fi
  if [ "$MODEL" = default ]; then MODEL=""; fi
fi
case "$KIND" in
  codex|claude) CLIENT="$KIND"; MODEL_FLAG=--model ;;
  cursor) CLIENT=cursor-agent; MODEL_FLAG=--model ;;
  grok) CLIENT=grok; MODEL_FLAG=-m ;;
  *) die "Agente sconosciuto o mancante: $KIND" ;;
esac

MODEL_ARGS=()
if [ -n "$MODEL" ]; then MODEL_ARGS=("$MODEL_FLAG" "$MODEL"); fi

if [ "$MODE" = direct ]; then
  if [ "$KIND" = cursor ] && ! command -v "$CLIENT" >/dev/null; then CLIENT=agent; fi
  command -v "$CLIENT" >/dev/null || die "Il client $CLIENT non è disponibile nel PATH."
  cd -- "$CHECKOUT"
  if [ -n "$PROMPT" ]; then MODEL_ARGS+=(-- "$PROMPT"); fi
  exec "$CLIENT" ${MODEL_ARGS[@]+"${MODEL_ARGS[@]}"}
fi

[ "${HERDR_ENV:-}" = 1 ] || die 'Esegui il launcher in un terminale gestito da Herdr, oppure usa --direct.'
command -v herdr >/dev/null || die 'Herdr non è disponibile nel PATH.'
command -v jq >/dev/null || die 'Il launcher Herdr richiede jq.'

ENV_ARGS=()
if [ -n "${TASKFLOW_ME:-}" ]; then ENV_ARGS=(--env "TASKFLOW_ME=$TASKFLOW_ME"); fi
WORKSPACE="$(herdr workspace create --cwd "$CHECKOUT" --label "$NAME" --no-focus ${ENV_ARGS[@]+"${ENV_ARGS[@]}"})"
PANE="$(printf '%s\n' "$WORKSPACE" | jq -er '.result.root_pane.pane_id | select(type == "string" and length > 0)')" ||
  die 'Herdr ha risposto senza ID del pane. Controlla il workspace creato.'
START_ARGS=(--kind "$KIND" --pane "$PANE")
if [ -n "$MODEL" ]; then START_ARGS+=(-- "${MODEL_ARGS[@]}"); fi
if ! herdr agent start "$NAME" "${START_ARGS[@]}"; then
  die "Avvio di $KIND fallito${MODEL:+ con il modello $MODEL}. Leggi il pane con: herdr pane read $PANE. Correggi la scelta prima di riprovare."
fi
if [ -n "$PROMPT" ]; then
  PROMPT_ARGS=()
  if [[ "$PROMPT" = -* ]]; then PROMPT_ARGS=(--); fi
  if ! herdr agent prompt "$NAME" ${PROMPT_ARGS[@]+"${PROMPT_ARGS[@]}"} "$PROMPT"; then
    die "Brief non inviato alla sessione $NAME. Controlla il pane $PANE prima di riprovare."
  fi
fi
```

### `tools/hooks/pre-commit`
```bash
#!/usr/bin/env bash
# Blocca commit che modificano spec congelate o lasciano spec/task incoerenti.
exec bash "$(git rev-parse --show-toplevel)/tools/task.sh" check --staged
```

### `specs/_TEMPLATE.md (generico)`
```markdown
---
id: {{ID}}
title: {{TITLE}}
status: draft
author: {{AUTHOR}}
created_at: {{DATE}}
frozen_at:
amends:
target: corrente
lane_branch:
---

# {{ID}} — {{TITLE}}

## 1. Requisito funzionale
Cosa deve poter fare l'utente / il sistema. Comportamenti osservabili, casi limite.

- RF-1:
- RF-2:

## 2. Struttura
Moduli, file, API, dati e dipendenze coinvolti. Schema o elenco.

## 3. Impatto sul codice
| Area / file | Nuovo / Modifica | Note |
|---|---|---|
| `path/del/file` | | |

Rischi, conflitti probabili con altri lavori, impatto su piattaforme, performance, compatibilità.

## 4. Fuori scopo
Cosa NON fa questa spec.

## 5. Task
Generati con `tools/task.sh new-task {{ID}} "Titolo"` → `tasks/{{ID}}/`.
Atomici: un task = un ramo = una PR, chiudibile in ≤ 1 giorno, con criteri di accettazione verificabili.
```

### `tasks/_TEMPLATE.md (generico)`
```markdown
---
id: {{ID}}
spec: {{SPEC}}
title: {{TITLE}}
status: todo
owner:
claimed_at:
branch:
delivered_commit:
approved_commit:
review_round:
criteria_format: ids
depends_on: {{DEPS}}
level: forte
requires:
created_at: {{DATE}}
---

# {{ID}} — {{TITLE}}

## Obiettivo
Una frase: cosa esiste/funziona alla fine di questo task.

## File toccati
- `path/del/file`

## Ambiente richiesto
Senza `requires:` il task chiede solo git e shell. Altrimenti una riga per capacità, con il motivo:
- `android-emulator`: es. i test strumentali girano su un AVD.

## Livello del modello
- `forte`: perché serve un modello forte (es. area nuova, scelte di progetto). Scrivi `level: base` se il lavoro è
  meccanico e i criteri bastano a guidarlo: costa meno token.

## Criteri di accettazione
- [ ] AC-1: Comportamento osservabile da verificare.
- [ ] AC-2: Build e test passano, nessuna regressione.

## Note

## Log
```

### `specs/_TEMPLATE.md (Godot)`
```markdown
---
id: {{ID}}
title: {{TITLE}}
status: draft
author: {{AUTHOR}}
created_at: {{DATE}}
frozen_at:
amends:
---

# {{ID}} — {{TITLE}}

## 1. Requisito funzionale
Cosa deve poter fare il giocatore / il sistema. Comportamenti osservabili, casi limite.

- RF-1:
- RF-2:

## 2. Struttura
Scene, nodi, script, risorse, segnali, autoload coinvolti. Schema o elenco.

## 3. Impatto sul codice
| Area / file | Nuovo / Modifica | Note |
|---|---|---|
| `res://game/...` | | |

Rischi, conflitti probabili con altri lavori, impatto su web/mobile (performance, input touch).

## 4. Fuori scopo
Cosa NON fa questa spec.

## 5. Task
Generati con `tools/task.sh new-task {{ID}} "Titolo"` → `tasks/{{ID}}/`.
Atomici: un task = un ramo = una PR, chiudibile in ≤ 1 giorno, con criteri di accettazione verificabili.
```

### `tasks/_TEMPLATE.md (Godot)`
```markdown
---
id: {{ID}}
spec: {{SPEC}}
title: {{TITLE}}
status: todo
owner:
claimed_at:
branch:
delivered_commit:
approved_commit:
review_round:
criteria_format: ids
depends_on: {{DEPS}}
level: forte
requires: godot4
created_at: {{DATE}}
---

# {{ID}} — {{TITLE}}

## Obiettivo
Una frase: cosa esiste/funziona alla fine di questo task.

## File toccati
- `res://game/...`

## Ambiente richiesto
- `godot4`: il task si verifica avviando il progetto e l'export Web con Godot 4.

## Livello del modello
- `forte`: perché serve un modello forte (es. area nuova, scelte di progetto). Scrivi `level: base` se il lavoro è
  meccanico e i criteri bastano a guidarlo: costa meno token.

## Criteri di accettazione
- [ ] AC-1: Comportamento osservabile da verificare.
- [ ] AC-2: Gira su desktop e su export Web senza errori in console.

## Note

## Log
```

### `CI GitHub — .github/workflows/taskflow.yml`
```yaml
name: taskflow
on:
  workflow_dispatch:   # i commit di metadati hanno [skip ci]: la verifica resta lanciabile a mano
  pull_request:
  push:
    branches: [develop, main]
# Richiedi il check nella protezione dei rami. Configura sul remoto chi può scrivere
# su develop e limita merge/push su main alla persona abilitata. La CI verifica, non concede accessi.
permissions:
  contents: read
jobs:
  check:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
        with:
          fetch-depth: 0
          persist-credentials: false
      - name: Spec e task coerenti
        run: bash tools/task.sh check
      - name: Spec congelate non modificate nella PR
        if: github.event_name == 'pull_request'
        run: bash tools/task.sh check --against origin/${{ github.base_ref }}
```

### `CI GitLab — .gitlab-ci.yml`
```yaml
# Configura i rami protetti in GitLab. Limita develop a orchestratore e persona,
# riserva main alla persona e disabilita i push con CI_JOB_TOKEN.
# La pipeline esegue controlli Git in lettura.
# I commit di soli metadati hanno [skip ci]: la pipeline resta lanciabile a mano da CI/CD › Pipelines › Run pipeline.
taskflow:
  image:
    name: alpine/git
    entrypoint: [""]   # l'immagine ha "git" come entrypoint: senza questo lo script non gira
  before_script:
    - apk add --no-cache bash
    - git config --global --add safe.directory "$CI_PROJECT_DIR"
  script:
    - bash tools/task.sh check
    - '[ -z "$CI_MERGE_REQUEST_TARGET_BRANCH_NAME" ] || (git fetch origin $CI_MERGE_REQUEST_TARGET_BRANCH_NAME && bash tools/task.sh check --against origin/$CI_MERGE_REQUEST_TARGET_BRANCH_NAME)'
```

### `WORKFLOW.md`
~~~~markdown
# Flusso di lavoro: Spec → Freeze → Task

Regola d'oro: **nessuno sviluppa senza una spec congelata e un task prenotato da sé.**
Tutto passa da `tools/task.sh` (su Windows: Git Bash).

Con `AGENTIC=1`, segui [il flusso agentico](AGENTIC.md) per prenotazione, worktree, consegna, revisione e chiusura.

## Rami
- `main` — release stabili.
- `develop` — integrazione. Qui vivono anche le prenotazioni dei task (commit di metadati).
- `task/T-NNN-NN-slug` — un ramo per task, PR verso `develop`.

### Modalità locale (più agenti nella stessa cartella)
Se `.taskflow` ha `PUSH=0` e `BRANCHES=0` (installazione con `--local`):
- `freeze`, `claim`, `finish`, `pause`, `release` fanno **solo commit locali** su `develop`: niente push automatici,
  niente pipeline a ogni prenotazione. Due operazioni contemporanee sono serializzate da `.git/taskflow.lock`:
  se due agenti prenotano lo stesso task, il secondo si ferma. **Si pusha quando si vuole.**
- Niente rami: si lavora tutti su `develop`. Il lock sui file sono i "File toccati" del task + le dipendenze.
- Ogni agente usa un suo nome owner: `export TASKFLOW_ME=claude-code` (o `codex`, `andrea`…).
- Chiudere: `task.sh finish T-NNN-NN -- file1 file2` → committa **solo** quei file (+ le spunte nel file del task) e chiude.
  Sospendere: `task.sh pause T-NNN-NN "motivo" -- file…`.
- Mai `git add -A`, `git add .`, `git commit -a`, `git stash`, `git checkout -- .`, `git reset --hard`: tocchi il lavoro dell'altro agente.

## Ciclo

```
 1. SPEC (draft)        task.sh new-spec "Titolo"           → specs/SPEC-NNN-*.md
    compila: requisito funzionale · struttura · impatto sul codice · fuori scopo
 2. TASK                task.sh new-task SPEC-NNN "Titolo" [--depends T-..]
    atomici: 1 task = 1 ramo = 1 PR, ≤ 1 giorno, criteri di accettazione verificabili
    → commit + push della spec in draft, revisione dei colleghi
 3. FREEZE              task.sh freeze SPEC-NNN             (push su develop)
    da qui la spec NON si modifica: hook e CI lo bloccano.
    Cambiano i requisiti? → nuova spec con `amends: SPEC-NNN`.
 4. PRENOTA             task.sh available ; task.sh claim T-NNN-NN
    push immediato su develop = lock. Se un collega l'ha preso un attimo prima,
    il push viene rifiutato e lo script si ferma: scegline un altro.
    Crea e ti sposta sul ramo task/…
 5. SVILUPPA            commit sul ramo quando vuoi
 6. RILASCIA            un solo comando, da qualunque punto del ramo task:
    a) finito:   task.sh finish            (commit + push + merge su develop + push + task done)
    b) ti fermi: task.sh pause "motivo"    (salva+pusha il ramo, libera il task)
       il task torna prenotabile; chi lo riprende con `claim` ritrova il tuo ramo.
    Quando tutti i task sono done la spec passa da sola a `done`.
```

## Stati
| Spec | significato | Task | significato |
|---|---|---|---|
| `draft` | in scrittura, modificabile | `todo` | libero |
| `frozen` | congelata, task prenotabili | `in-progress` | prenotato (owner, branch, claimed_at) |
| `done` | tutti i task chiusi | `suspended` | lasciato a metà, libero, il ramo esiste |
| | | `done` | chiuso |

Il blocco `## Log` di ogni task tiene la storia di claim / sospensioni / chiusure.

## Comandi utili
```bash
tools/task.sh install-hooks     # una volta per clone: attiva il pre-commit
tools/task.sh list [stato]      # panoramica
tools/task.sh mine              # i miei task in corso
tools/task.sh check             # validazioni (le fa anche la CI)
```

## Regole
- Non modificare a mano `status/owner/claimed_at/branch`: usa lo script.
- Non lavorare su un task che `list` mostra in-progress di un altro. `--force` solo se concordato (es. collega assente).
- Un task tocca solo i file elencati in "File toccati"; se serve altro, parlane o apri un task nuovo.
- Ogni commit sul ramo: `T-NNN-NN: descrizione`.
~~~~

### `AGENTIC.md`
~~~~markdown
# Flusso agentico con collaboratori remoti

Per una nuova installazione, usa `install.sh --agentic`. Per un progetto già configurato,
usa `install.sh --update --agentic`. Commit e push dell'aggiornamento sul ramo di integrazione
lo rendono disponibile agli altri cloni. La modalità richiede `PUSH=1`, `BRANCHES=1` e
l'accesso Git in scrittura al ramo di integrazione per chi prenota, registra i verdetti o integra.

## Riprendere da Git

Apri il repository al ramo di integrazione e allinea il clone quando lavori con un
remoto. Il file del task sul ramo di integrazione registra owner, ramo, stato,
`delivered_commit`, `approved_commit`, `review_round`, referto e log.
`TASKFLOW_ME` identifica l’operatore. I permessi si assegnano nel remoto Git
o tramite la separazione fra checkout di controllo e checkout di lavoro.

| Ruolo | Da leggere all’avvio | Risultato da lasciare |
|---|---|---|
| Specialista | `AGENTS.md`, `.taskflow`, spec pertinenti in `specs/`, `docs/decisioni.md` e, per un’evolutiva, `docs/retrospettive/README.md` e le schede collegate | Spec e task versionati, criteri osservabili e ripartizione delle prove. Prima del freeze collega ogni lezione pertinente a un criterio, al piano di test o a una decisione, citando la scheda e la sua evidenza. |
| Orchestratore | `bash tools/task.sh available`, `list` e `list in-review`, file dei task sotto `tasks/`, referti sotto `reviews/<task>/` e decisioni versionate | Ricostruisci dipendenze, prenotazioni, consegne e giri consumati. Prepara il brief, registra consegna e referto sul ramo base e integra lo SHA approvato. |
| Worker | Brief, spec congelata, file del task e worktree assegnata | Commit sul ramo del task, SHA completo pubblicato, esito delle prove mirate e verifiche rinviate al blocco. |
| Revisore | Brief, spec congelata, file del task, diff e worktree separata allo SHA consegnato | Referto JSON per criterio con evidenze indipendenti. Il profilo `agents/reviewer.md` nel sorgente della skill descrive la sequenza di verifica. |

Se un progetto nuovo è ancora privo di retrospettive, registralo nel brief
dell’evolutiva. Il freeze, la decisione su un giro oltre il budget e il merge su
`main` spettano a una persona abilitata. Un profilo di ruolo descrive
responsabilità e contesto tecnico. L’autorità deriva dai permessi operativi.

## Brief portabile fra client

Usa questo formato in testo semplice. Nel passaggio tra client, copia lo stesso
brief e apri il checkout indicato. I percorsi nella tabella dei ruoli e nel brief
sono relativi alla radice del progetto, quindi ogni macchina può risolverli dal
proprio clone. Quando cambia lo SHA, lo stato o il prossimo passo, ricostruisci
il brief leggendo il repository e il registro del task.

```text
Ruolo e profilo:
Repository e ramo d’integrazione:
Identità TASKFLOW_ME:
Membro assegnato da team.tsv (se usato):
Client scelto:
Modello richiesto (se esplicito):
Spec congelata e decisioni rilevanti:
Task, dipendenze e file autorizzati:
Ramo e checkout assegnato (percorso nel clone o della worktree):
SHA completo di partenza per il worker:
SHA completo della base per il diff e SHA consegnato per il revisore:
Giro atteso e referti precedenti (per una revisione):
Criteri (ID, comportamento atteso, evidenza richiesta):
Verifiche del task (criterio, comando, ambiente, risultato atteso):
Verifiche di blocco (ID del task dedicato, comando o pipeline, stato):
Retrospettive pertinenti (scheda e criterio, prova o decisione aggiornata):
Esito del passaggio e prossimo passo:
```

Per prove di blocco non assegnate scrivi «nessuna verifica di blocco assegnata».
Se la spec indica una prova di blocco senza un task identificato, chiedi
all’orchestratore di indicarne l’ID prima di considerare la prova delegata.
Il worker esegue le prove mirate, il revisore le replica e l’orchestratore
accoda le prove ampie sul blocco integrato. Un check obbligatorio di blocco
fallito o mancante resta aperto per il gate verso `main`.

Scegli client e modello separatamente per ogni ruolo. Per esempio, apri Codex
o Claude Code nella stessa worktree assegnata e incolla lo stesso brief,
senza importare le chat. Se ometti il modello, usa il default del client.
Se il modello esplicito manca, chiedi una scelta prima dell’avvio. Nel report
del ruolo indica il modello effettivo quando il client lo comunica. Per il
worker va nella nota di consegna, per il revisore in `evidence` di un criterio
del referto. Quando il dato manca, scrivi «modello effettivo non disponibile».

## Eseguire una verifica condivisa

Lo specialista assegna un task di verifica con `block_profile:` e le dipendenze
del blocco. Quando `task.sh available` lo mostra come lavorabile, l’orchestratore
esegue `task.sh block-check T-NNN-NN --env <ambiente> -- <comando>` dal ramo base.
Il comando registra l’esito sul task e può riusare una prova valida con gli
stessi input. Prima del merge umano verso `main`, esegui lo stesso comando
con `--status` per ogni verifica di blocco obbligatoria.

## Un task dall’apertura alla revisione

1. Dal checkout pulito del ramo base, l’orchestratore usa l’identità del writer
   per `bash tools/task.sh claim <task>` e
   `bash tools/task.sh worktree <task> <percorso>`. Fornisce al worker il brief
   con SHA di partenza e file autorizzati. Per ogni task apre una sessione nuova.
2. Nella worktree, il worker esegue le prove assegnate, committa i file autorizzati
   e pubblica con `bash tools/task.sh submit <task>` da un checkout pulito.
   Restituisce SHA completo e nota. I metadati in `specs/`, `tasks/` e
   `.taskflow` si gestiscono dal ramo di integrazione.
3. Dal ramo base l’orchestratore registra la consegna e libera lo slot del worker.

   ```bash
   bash tools/task.sh deliver <task> <SHA> <owner> "Comandi eseguiti ed esiti"
   ```

4. L’orchestratore prepara una nuova sessione di revisione in un checkout separato
   allo SHA esatto e dà al revisore un’identità distinta dall’owner. Il revisore
   consulta spec, criteri e diff dalla base indicata. Riesegue le prove pertinenti
   in uno spazio di verifica temporaneo con il sorgente in sola lettura.
   Restituisce il referto, indicando per ogni criterio `passato`, `fallito` o
   `non verificabile`, con comando ed esito, evidenza osservata o motivo del blocco.
   Usa gli ID esistenti, oppure `AC-1`, `AC-2` e così via nell’ordine dei criteri
   per i task storici privi di ID. Usa lo schema `review-report.schema.json`
   nel progetto installato oppure `scaffold/common/review-report.schema.json`
   nel repository della skill. Il referto contiene `task`, `round`, `sha`, `reviewer`,
   `criteria` (con `id`, `outcome`, `evidence`) e `verdict`.
   Usa `approve` solo se tutti i criteri sono passati.
5. L’orchestratore importa il referto dal ramo base con
   `bash tools/task.sh review <task> --report <file-json>`.
   Se il task è `changes-requested`, una correzione richiede un nuovo `claim`
   e una nuova consegna. A budget esaurito, serve una decisione umana da
   registrare con `authorize-review <task> "decisione"`.
6. L’orchestratore integra sul ramo base con `bash tools/task.sh finish <task>`,
   con l’identità dell’owner richiesta dal comando. Se la punta del ramo è
   cambiata dopo l’approvazione, prepara una nuova consegna e revisione.
   Le prove di blocco si eseguono sul codice integrato secondo gli ID del brief.

## Passaggio di consegne

Il worker si ferma dopo aver fatto commit e `submit` dalla worktree. L'owner esegue
`bash tools/task.sh pause T-000-01 "verificato X, resta Y"` dal ramo base. Il collega
esegue `claim` e `worktree` dal suo clone e riparte dal ramo pubblicato. Il nuovo claim
azzera il verdetto precedente. Lavorare contemporaneamente è previsto su task indipendenti,
con una sola sessione che scrive per ramo.

## Avvio diretto e Herdr

Salva il brief portabile in un file di testo. Usa il checkout assegnato e la
stessa identità operativa su entrambi i percorsi. Dal ramo base usa
`task.sh who-can T-NNN-NN --mine` per scegliere un membro compatibile.
Il worker o revisore usa la propria identità e indica il nome della riga
nel `team.tsv` confermato del checkout.

```bash
TASKFLOW_ME=andrea/codex@mac bash tools/task-herdr.sh \
  /percorso/assoluto/T-000-01 worker-t00001 --member sviluppatore \
  --brief /percorso/brief.txt --direct
```

Nel repository che distribuisce la skill, usa il launcher in `scaffold/common/tools/task-herdr.sh`.
Nei progetti installati è disponibile il percorso dell’esempio.

Da un terminale gestito da Herdr usa lo stesso comando senza `--direct`.
Il launcher legge client e modello dal membro scelto e li scrive in testa al
brief insieme al nome del membro. Il valore `default` conserva il default del
client. Herdr crea un workspace nel checkout e inoltra lo stesso brief dopo
il rilevamento dell’agente. Herdr e `jq` servono solo in questa modalità.

In un IDE apri lo stesso checkout, incolla il brief e imposta client e
modello dalla stessa riga della squadra. Senza `team.tsv` puoi passare il client
in posizione dopo il nome della sessione e usare `--model` per sceglierlo.
Il launcher supporta `codex`, `claude`, `cursor` e `grok`.
Se avvio o invio falliscono in Herdr, usa il riferimento al pane mostrato
dall’errore per leggere l’output nativo del client. Un modello esplicito
rifiutato richiede una nuova scelta. Controlla se il client è ancora attivo
prima di riprovare, e riusa checkout e brief dalla prenotazione corrente.

L’avvio usa un checkout esistente. `blocked` e `done` in Herdr indicano lo stato
del client. Usa `bash tools/task.sh list` e il file del task sul ramo
d’integrazione per ricostruire prenotazione, consegna e verdetto. Un retry
dell’avvio continua dalla prenotazione esistente.

Per verificare i parametri senza credenziali usa `bash tests/test-herdr.sh`
dal repository della skill. Nel pilota con un terminale Herdr registra
`herdr --version`, i client disponibili nel `PATH` e l’esito di
`herdr agent list` e `herdr agent get <nome>` dopo ciascun avvio. Se il
rilevamento differisce fra client, registra lo stato e l’evidenza del pane.
La [guida ai comandi](https://herdr.dev/tui/docs/cli-reference/) descrive
avvio, rilevamento ed errori del socket.

Un progetto con ramo base protetto che accetta solo PR richiede un adattamento. Questa modalità
scrive sul ramo di integrazione per prenotazioni, verdetti e chiusure.
~~~~

### `AGENTS.md`
```markdown
# Flusso di sviluppo

Leggi [WORKFLOW.md](WORKFLOW.md) e la configurazione in `.taskflow`. Se `AGENTIC=1`,
usa il [flusso agentico](AGENTIC.md) e applica il ruolo assegnato dall'orchestratore.
Prima di modificare codice, verifica task, spec congelata e worktree. Registra
consegne e verdetti con gli strumenti del repository.


Per riprendere una fase agentica, usa la sezione del tuo ruolo e il brief
portabile in [AGENTIC.md](AGENTIC.md). Verifica task, checkout, SHA e prove
assegnate dai file versionati e dal registro Git. Quando prepari un’evolutiva,
parti dall’indice in `docs/retrospettive/README.md` e collega le lezioni
pertinenti a criteri, test o decisioni.
```

### `CLAUDE.md (generico)`
```markdown
# Istruzioni per agenti AI (Claude Code, ecc.)

Il flusso di lavoro è in `WORKFLOW.md` ed è vincolante anche per te.
Con `AGENTIC=1` in `.taskflow`, segui le istruzioni di `AGENTIC.md` per il tuo ruolo.

Prima di scrivere codice:
1. `bash tools/task.sh mine` — lavora solo su un task in-progress dell'utente corrente.
   Se non ce n'è, proponi `available` e chiedi quale prenotare; prenota con `claim` solo su conferma.
2. Leggi il task e la sua spec. La spec congelata è il contratto: non modificarla.
   Se un requisito non torna, fermati e proponi una nuova spec `amends:`.
3. Tocca solo i file in "File toccati". Spunta i criteri di accettazione nel file del task sul ramo.
4. Finito: `bash tools/task.sh finish` (commit + push + merge + task done). Ti fermi: `bash tools/task.sh pause "motivo"`.

Mai a mano: campi `status/owner/claimed_at/branch` e il blocco `## Log`. Usa `tools/task.sh`.
Scrivere spec/task: `new-spec` / `new-task`, compilare tutte le sezioni, task atomici (≤ 1 giorno).
```

### `CLAUDE.md (Godot)`
```markdown
# Istruzioni per agenti AI (Claude Code, ecc.)

Progetto Godot 4, GDScript, renderer `gl_compatibility`, target Web + Android + iOS.
Il flusso è in `WORKFLOW.md` ed è vincolante anche per te.
Con `AGENTIC=1` in `.taskflow`, segui le istruzioni di `AGENTIC.md` per il tuo ruolo.

Prima di scrivere codice:
1. `bash tools/task.sh mine` — lavora solo su un task in-progress dell'utente corrente.
   Se non ce n'è, proponi `available` e chiedi quale prenotare; prenota con `claim` solo su conferma.
2. Leggi il task e la sua spec. La spec congelata è il contratto: non modificarla.
   Se un requisito non torna, fermati e proponi una nuova spec `amends:`.
3. Tocca solo i file in "File toccati". Spunta i criteri di accettazione nel file del task sul ramo.
4. Finito: `bash tools/task.sh finish` (commit + push + merge + task done). Ti fermi: `bash tools/task.sh pause "motivo"`.

Mai a mano: campi `status/owner/claimed_at/branch` e il blocco `## Log`. Usa `tools/task.sh`.
Scrivere spec/task: `new-spec` / `new-task`, compilare tutte le sezioni, task atomici (≤ 1 giorno).

Codice: GDScript tipizzato, una scena = uno script omonimo, niente feature che non vadano su Web
(thread, filesystem arbitrario); input sempre sia tastiera/mouse che touch.
```
