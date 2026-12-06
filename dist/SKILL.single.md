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

Leggi [AGENTIC.md](scaffold/common/AGENTIC.md), installato anche nella radice del progetto. Lo specialista
mantiene il contesto tecnico del progetto e prepara spec e task. L'orchestratore ricostruisce assegnazioni,
dipendenze e revisioni dai file del progetto e da Git. Usa sessioni nuove per ogni worker e per ogni revisione.
Il worker consegna via `submit` dalla worktree. Il revisore registra il verdetto sullo SHA esatto. L'owner
integra dal checkout del ramo base con `finish <id>`. Per cambiare owner usa `submit → pause → claim → worktree`.
Herdr è facoltativo. Usa `tools/task-herdr.sh` per avviare una sessione nuova in un checkout e la skill di Herdr
per gestire i pane. Scegli il client per ogni ruolo e chiudi la sessione dopo la consegna o il verdetto.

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

Versione 0.1.0. Copia esatta della cartella `scaffold/`: non modificare questa sezione a mano, rigenerala con `tools/build-single.py`.

### `.taskflow`
```bash
# Configurazione del flusso spec/task (letta da tools/task.sh)
BASE_BRANCH=develop
REMOTE=origin
BRANCH_PREFIX=task/
# Modalità locale — più agenti nella stessa cartella: PUSH=0 (lock = commit locale, niente push automatici)
# e BRANCHES=0 (niente rami task, si lavora tutti su BASE_BRANCH). Default: 1 e 1.
PUSH=1
BRANCHES=1
# Modalità agentica: worktree separate, consegna e revisione del commit prima del merge.
AGENTIC=0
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
# Modalità locale (.taskflow: PUSH=0 BRANCHES=0) — più agenti/persone nella STESSA cartella:
# il lock è un commit locale su BASE_BRANCH, serializzato da un mutex (.git/taskflow.lock);
# niente pull/push automatici (si pusha quando si vuole), niente rami task.
# TASKFLOW_ME=<nome> distingue gli owner quando condividono la stessa identità git.
set -euo pipefail

ROOT="$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "✗ Non sei in un repository git" >&2; exit 1; }
cd "$ROOT"

BASE_BRANCH=develop; REMOTE=origin; BRANCH_PREFIX=task/; PUSH=1; BRANCHES=1; AGENTIC=0
[ -f .taskflow ] && . ./.taskflow
SPECS_DIR=specs; TASKS_DIR=tasks
SPEC_STATUSES="draft frozen done"
TASK_STATUSES="todo in-progress in-review changes-requested suspended done"

# ---------- utilità ----------
die()  { echo "✗ $*" >&2; exit 1; }
info() { echo "→ $*"; }
ok()   { echo "✓ $*"; }
now()  { date -u +%Y-%m-%dT%H:%MZ; }
me()   { [ -n "${TASKFLOW_ME:-}" ] && { echo "$TASKFLOW_ME"; return; }; local n; n="$(git config user.name || true)"; [ -n "$n" ] || n="$(git config user.email || true)"; [ -n "$n" ] || die "Configura git user.name"; echo "$n"; }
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
  # Modalità locale: la cartella è condivisa, un task file modificato da un altro agente (es. spunte) non deve
  # bloccare tutti. Ogni operazione committa solo i propri file (pathspec), quindi basta l'assenza di stage.
  [ "$PUSH" = 0 ] && return 0
  git diff --quiet -- "$SPECS_DIR" "$TASKS_DIR" || die "Modifiche non committate in $SPECS_DIR/ o $TASKS_DIR/: sistemale prima."
  [ -z "$(git ls-files --others --exclude-standard -- "$SPECS_DIR" "$TASKS_DIR")" ] || die "File nuovi non committati in $SPECS_DIR/ o $TASKS_DIR/: committali e pushali prima (i colleghi devono vederli)."
}
sync_base() { [ "$PUSH" = 0 ] && return 0; git pull -q --rebase --autostash "$REMOTE" "$BASE_BRANCH" || die "Pull fallito: risolvi e riprova."; }

# Mutex di cartella: due task.sh nella stessa cartella non modificano spec/task insieme.
# I checkout collegati condividono il mutex con il clone principale.
LOCKDIR="$(git rev-parse --git-common-dir)/taskflow.lock"
lock() {
  local i
  for i in $(seq 1 50); do
    if mkdir "$LOCKDIR" 2>/dev/null; then trap 'rmdir "$LOCKDIR" 2>/dev/null || true' EXIT; return 0; fi
    sleep 0.2
  done
  die "Un'altra operazione task.sh è in corso ($LOCKDIR). Se è rimasta appesa: rmdir $LOCKDIR"
}

# Esegue: sync → $apply (valida+modifica, stampa i file toccati) → commit → push. Ritenta se il push è rifiutato.
# Con PUSH=0: solo $apply → commit locale (il lock è il commit, serializzato dal mutex).
transact() {
  local msg="$1" apply="$2" try files
  lock
  if [ "$PUSH" = 0 ]; then
    files="$($apply)" || exit 1
    # shellcheck disable=SC2086
    git add -- $files
    git commit -q -m "$msg" -- $files
    return 0
  fi
  for try in 1 2 3; do
    sync_base
    files="$($apply)" || exit 1
    # shellcheck disable=SC2086
    git add -- $files
    git commit -q -m "$msg" -- $files
    if git push -q "$REMOTE" "HEAD:$BASE_BRANCH" 2>/dev/null; then return 0; fi
    info "Push rifiutato (qualcuno ha pushato prima di te): riallineo e ricontrollo… ($try/3)"
    git reset -q --keep HEAD~1
  done
  die "Impossibile pushare dopo 3 tentativi."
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

_freeze_apply() {
  local sf; sf="$(spec_file "$ID")" || return 1
  [ "$(fm_get "$sf" status)" = "draft" ] || { echo "✗ $ID non è in draft (stato: $(fm_get "$sf" status))" >&2; return 1; }
  [ -n "$(find "$TASKS_DIR/$ID" -name 'T-*.md' 2>/dev/null)" ] || { echo "✗ $ID non ha task: scomponila prima di congelarla" >&2; return 1; }
  fm_set "$sf" status frozen; fm_set "$sf" frozen_at "$(now)"
  echo "$sf"
}
cmd_freeze() { ID="${1:-}"; [ -n "$ID" ] || die "Uso: task.sh freeze SPEC-NNN"; require_base; transact "spec($ID): freeze" _freeze_apply; ok "$ID congelata: i task sono prenotabili."; }

_claim_apply() {
  local tf sf st owner dep; tf="$(task_file "$ID")" || return 1; sf="$(spec_file "$(fm_get "$tf" spec)")" || return 1
  [ "$(fm_get "$sf" status)" = "frozen" ] || { echo "✗ La spec $(fm_get "$tf" spec) non è congelata: niente sviluppo." >&2; return 1; }
  st="$(fm_get "$tf" status)"; owner="$(fm_get "$tf" owner)"
  case "$st" in
    todo|suspended) ;;
    in-progress) echo "✗ $ID è già prenotato da: $owner (dal $(fm_get "$tf" claimed_at))" >&2; return 1 ;;
    *) echo "✗ $ID è in stato '$st'" >&2; return 1 ;;
  esac
  for dep in $(fm_get "$tf" depends_on | tr ',' ' '); do
    [ "$(fm_get "$(task_file "$dep")" status)" = "done" ] || { echo "✗ Dipendenza $dep non completata" >&2; return 1; }
  done
  fm_set "$tf" status in-progress; fm_set "$tf" owner "$(me)"; fm_set "$tf" claimed_at "$(now)"
  fm_set "$tf" branch "$BRANCH_PREFIX$(basename "$tf" .md)"
  if [ "$AGENTIC" = 1 ]; then fm_set "$tf" approved_commit ""; fi
  log_line "$tf" "claim${st:+ (era $st)}"
  echo "$tf"
}
cmd_claim() {
  ID="${1:-}"; [ -n "$ID" ] || die "Uso: task.sh claim T-NNN-NN [--no-branch]"
  require_base; transact "task($ID): claim by $(me)" _claim_apply
  local tf br; tf="$(task_file "$ID")"; br="$(fm_get "$tf" branch)"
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
  local tf owner sf all; tf="$(task_file "$ID")" || return 1; owner="$(fm_get "$tf" owner)"
  [ "$(fm_get "$tf" status)" = "in-progress" ] || { echo "✗ $ID non è in-progress" >&2; return 1; }
  [ "$owner" = "$(me)" ] || [ "$FORCE" = 1 ] || { echo "✗ $ID è di $owner. Usa --force solo se concordato." >&2; return 1; }
  if [ "$MODE" = done ]; then
    fm_set "$tf" status done; log_line "$tf" "done"
  else
    fm_set "$tf" status suspended; log_line "$tf" "suspended: $REASON"
  fi
  echo "$tf"
  sf="$(spec_file "$(fm_get "$tf" spec)")" || return 1; all=1
  for t in $(find "$TASKS_DIR/$(fm_get "$tf" spec)" -name 'T-*.md'); do [ "$(fm_get "$t" status)" = done ] || all=0; done
  if [ "$all" = 1 ]; then fm_set "$sf" status done; echo "$sf"; fi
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
  local filter="${1:-}" f st delivered approval round
  printf '%-10s %-8s %s\n' SPEC STATO TITOLO
  for f in $(all_specs); do printf '%-10s %-8s %s\n' "$(fm_get "$f" id)" "$(fm_get "$f" status)" "$(fm_get "$f" title)"; done
  echo
  printf '%-10s %-12s %-18s %s\n' TASK STATO OWNER TITOLO
  for f in $(all_tasks); do
    st="$(fm_get "$f" status)"
    [ -z "$filter" ] || [ "$filter" = "$st" ] || continue
    delivered="$(fm_get "$f" delivered_commit)"
    approval="$(fm_get "$f" approved_commit)"
    round="$(fm_get "$f" review_round)"
    printf '%-10s %-12s %-18s %s' "$(fm_get "$f" id)" "$st" "$(fm_get "$f" owner)" "$(fm_get "$f" title)"
    if [ -n "$delivered" ]; then printf ' [consegna=%s]' "$delivered"; fi
    if [ -n "$approval" ]; then printf ' [approvazione=%s]' "$approval"; fi
    if [ -n "$round" ]; then printf ' [giro=%s]' "$round"; fi
    printf '\n'
  done
}
cmd_available() {
  local f st spec spec_path dep dep_path ready
  for f in $(all_tasks); do
    st="$(fm_get "$f" status)"
    in_list "$st" "todo suspended" || continue
    spec="$(fm_get "$f" spec)"
    spec_path="$(spec_file "$spec")" || return 1
    [ "$(fm_get "$spec_path" status)" = frozen ] || continue
    ready=1
    for dep in $(fm_get "$f" depends_on | tr ',' ' '); do
      dep_path="$(task_file "$dep")" || return 1
      if [ "$(fm_get "$dep_path" status)" != done ]; then ready=0; fi
    done
    [ "$ready" = 1 ] || continue
    printf '%-10s %-10s %s\n' "$(fm_get "$f" id)" "$st" "$(fm_get "$f" title)"
  done
}
cmd_mine() { local f m; m="$(me)"; for f in $(all_tasks); do [ "$(fm_get "$f" owner)" = "$m" ] && [ "$(fm_get "$f" status)" = in-progress ] && echo "$(fm_get "$f" id)  $(fm_get "$f" title)  [$(fm_get "$f" branch)]"; done; return 0; }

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
  done
  for f in $(all_tasks); do
    local id st sp; id="$(fm_get "$f" id)"; st="$(fm_get "$f" status)"; sp="$(fm_get "$f" spec)"
    case "$(basename "$f")" in "$id"-*|"$id".md) ;; *) e "$f: id '$id' non coerente col nome file";; esac
    case " $ids " in *" $id "*) e "ID duplicato: $id";; esac; ids="$ids $id"
    in_list "$st" "$TASK_STATUSES" || { e "$f: stato task non valido '$st'"; continue; }
    local spf; spf="$(find "$SPECS_DIR" -maxdepth 1 -name "$sp-*.md" | head -1)"
    [ -n "$spf" ] || { e "$f: spec '$sp' inesistente"; continue; }
    [ "$st" = todo ] || [ "$(fm_get "$spf" status)" != draft ] || e "$id è '$st' ma $sp è ancora draft"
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
      f["review_round"], f["target"], files }'

# Una riga per spec (S) e per task (T); i task hanno in coda sha, ora e pubblicazione del ramo.
_board_rows() {
  local ref="$1" path row br head pub
  git ls-tree -r --name-only "$ref" -- "$SPECS_DIR" "$TASKS_DIR" 2>/dev/null | while IFS= read -r path; do
    case "$path" in
      "$SPECS_DIR"/SPEC-*.md) git show "$ref:$path" | awk -v kind=S "$_BOARD_FM_AWK"; printf '\t\t\t\n' ;;
      "$TASKS_DIR"/SPEC-*/T-*.md)
        row="$(git show "$ref:$path" | awk -v kind=T "$_BOARD_FM_AWK")"
        br="$(printf '%s' "$row" | cut -f7)"; head=""; pub=""
        if [ -n "$br" ]; then
          if git rev-parse -q --verify "refs/remotes/$REMOTE/$br" >/dev/null; then
            head="$(git log -1 --format='%H%x09%cI' "refs/remotes/$REMOTE/$br")"; pub=1
          elif git rev-parse -q --verify "refs/heads/$br" >/dev/null; then
            head="$(git log -1 --format='%H%x09%cI' "refs/heads/$br")"; pub=0
          fi
        fi
        [ -n "$head" ] || head="$(printf '\t')"
        printf '%s\t%s\t%s\n' "$row" "$head" "$pub" ;;
    esac
  done
}

_BOARD_OUT_AWK='
BEGIN { FS = "\t" }
function esc(s) { gsub(/\\/, "\\\\", s); gsub(/"/, "\\\"", s); return "\"" s "\"" }
function list(csv,   a, n, i, o) { o = ""; n = split(csv, a, /[ ,]+/)
  for (i = 1; i <= n; i++) if (a[i] != "") o = o (o == "" ? "" : ",") esc(a[i]); return "[" o "]" }
$1 == "S" { ns++; S_id[ns] = $2; S_title[ns] = $4; S_st[ns] = $5; S_tg[ns] = ($13 == "" ? "corrente" : $13)
            spec_st[$2] = $5; spec_tg[$2] = S_tg[ns]; next }
$1 == "T" { nt++; for (i = 2; i <= 17; i++) T[nt, i] = $i; task_st[$2] = $5; next }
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
  if (mode == "text") {
    printf "Postazione — %s (%s)%s\n", ref, kind, (offline == "true" ? ", OFFLINE: ultima ref nota" : "")
    printf "Aggiornato: %s\n", (fetched == "" ? "mai" : fetched)
    if (agentic == 1) printf "Worker attivi: %d su %d%s\n", active, maxw, (full ? " (nessuno slot libero)" : "")
    for (i = 1; i <= ns; i++) if (S_st[i] == "draft") printf "  decisione: congelare %s — %s\n", S_id[i], S_title[i]
    for (i = 1; i <= ns; i++) if (S_st[i] == "ready") printf "  decisione: promuovere %s — %s\n", S_id[i], S_title[i]
    for (k = 1; k <= nt; k++) if (T[k, 5] == "changes-requested" && T[k, 12] + 0 >= budget) printf "  decisione: escalation %s — %d giri respinti\n", T[k, 2], T[k, 12]
    if (ahead > 0) printf "  decisione: merge su main — %d commit in attesa\n", ahead
    for (s = 1; s <= 7; s++) {
      name = SEC[s]; if (ids[name] == "" && name == "altro") continue
      printf "\n%s\n", name
      for (k = 1; k <= nt; k++) if (T_sec[k] == name) {
        printf "  %-10s %-18s %s", T[k, 2], T[k, 6], T[k, 4]
        if (T_why[k] != "") printf "  (aspetta %s)", T_why[k]
        printf "\n"
      }
    }
    exit
  }
  printf "{\"schema\":%d,\"source\":{\"ref\":%s,\"kind\":%s,\"commit\":%s,\"commit_time\":%s},", schema, esc(ref), esc(kind), esc(commit), esc(ctime)
  printf "\"fetched_at\":%s,\"offline\":%s,", (fetched == "" ? "null" : esc(fetched)), offline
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
    printf "\"depends_on\":%s,\"blocked_by\":%s,\"delivered_commit\":%s,\"approved_commit\":%s,\"review_round\":%s,\"files\":%s,",
      list(T[k, 9]), list(T_why[k]), esc(T[k, 10]), esc(T[k, 11]), esc(T[k, 12]), list(T[k, 14])
    if (T[k, 15] == "") printf "\"branch_head\":null}"
    else printf "\"branch_head\":{\"sha\":%s,\"time\":%s,\"published\":%s}}", esc(T[k, 15]), esc(T[k, 16]), (T[k, 17] == "1" ? "true" : "false")
  }
  printf "],\"sections\":{"
  for (s = 1; s <= 7; s++) printf "%s%s:%s", (s > 1 ? "," : ""), esc(SEC[s]), list(ids[SEC[s]])
  printf "},\"decisions\":["; c = 0
  for (i = 1; i <= ns; i++) if (S_st[i] == "draft") printf "%s{\"kind\":\"freeze\",\"spec\":%s,\"title\":%s}", (c++ ? "," : ""), esc(S_id[i]), esc(S_title[i])
  for (i = 1; i <= ns; i++) if (S_st[i] == "ready") printf "%s{\"kind\":\"promote\",\"spec\":%s,\"title\":%s}", (c++ ? "," : ""), esc(S_id[i]), esc(S_title[i])
  for (k = 1; k <= nt; k++) if (T[k, 5] == "changes-requested" && T[k, 12] + 0 >= budget)
    printf "%s{\"kind\":\"escalation\",\"task\":%s,\"title\":%s,\"review_round\":%d}", (c++ ? "," : ""), esc(T[k, 2]), esc(T[k, 4]), T[k, 12]
  if (ahead > 0) printf "%s{\"kind\":\"merge_main\",\"commits\":%d}", (c++ ? "," : ""), ahead
  printf "]}\n"
}'

cmd_board() {
  local mode=text offline=false fetched="" ref kind stamp
  case "${1:-}" in --json) mode=json ;; "") ;; *) die "Uso: task.sh board [--json]" ;; esac
  stamp="$(cd "$(git rev-parse --git-common-dir)" && pwd)/taskflow-board-fetch"
  if [ "$PUSH" = 1 ]; then
    if git fetch -q --prune "$REMOTE" "+refs/heads/$BASE_BRANCH:refs/remotes/$REMOTE/$BASE_BRANCH" \
         "+refs/heads/${BRANCH_PREFIX}*:refs/remotes/$REMOTE/${BRANCH_PREFIX}*" \
         "+refs/heads/main*:refs/remotes/$REMOTE/main*" 2>/dev/null; then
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
  if [ "$kind" = remote ]; then main="refs/remotes/$REMOTE/main"; else main="refs/heads/main"; fi
  if [ "$BASE_BRANCH" != main ] && git rev-parse -q --verify "$main" >/dev/null; then
    ahead="$(git rev-list --count "$main..$ref" 2>/dev/null || echo 0)"
  fi
  _board_rows "$ref" | awk -v mode="$mode" -v schema="$BOARD_SCHEMA" -v ref="$ref" -v kind="$kind" \
    -v commit="$(git rev-parse "$ref")" -v ctime="$(git log -1 --format=%cI "$ref")" \
    -v fetched="$fetched" -v offline="$offline" -v agentic="$agentic" -v maxw="$maxw" \
    -v ahead="$ahead" -v budget=2 "$_BOARD_OUT_AWK"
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
# Lo stato valido è quello su $BASE_BRANCH remoto: sul ramo task il file può essere vecchio.
_assert_mine() {
  local tf="$1" id="$2" st owner tmp; tmp="$(mktemp)"
  if [ "$PUSH" = 0 ]; then cat "$tf" > "$tmp"; else
    git fetch -q "$REMOTE" "$BASE_BRANCH" 2>/dev/null || true
    git show "$REMOTE/$BASE_BRANCH:$tf" > "$tmp" 2>/dev/null || cat "$tf" > "$tmp"
  fi
  st="$(fm_get "$tmp" status)"; owner="$(fm_get "$tmp" owner)"; rm -f "$tmp"
  [ "$st" = in-progress ] || die "$id non è in-progress (stato: $st): niente da chiudere o sospendere."
  [ "$owner" = "$(me)" ] || [ "${FORCE:-0}" = 1 ] || die "$id è di $owner, non tuo. Usa --force solo se concordato."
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
  git ls-remote --heads "$REMOTE" "refs/heads/$1" | awk 'NR==1 {print $1}'
}
cmd_worktree() {
  require_agentic
  local id="${1:-}" path="${2:-}" tf br published
  [ -n "$id" ] && [ -n "$path" ] || die "Uso: task.sh worktree T-NNN-NN <percorso>"
  require_base; require_clean; lock; sync_base
  tf="$(task_file "$id")"; _assert_mine "$tf" "$id"; br="$(fm_get "$tf" branch)"
  published="$(published_commit "$br")" || die "Non riesco a leggere il ramo remoto $br."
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
    git worktree add -b "$br" "$path" HEAD
  fi
}
cmd_submit() {
  require_agentic
  local id tf br
  id="$(_cur_task_id "${1:-}")"; tf="$(task_file "$id")"; br="$(fm_get "$tf" branch)"
  _assert_mine "$tf" "$id"; require_clean
  [ "$(git symbolic-ref --short HEAD)" = "$br" ] || die "Pubblica dalla worktree del ramo $br."
  git push -q -u "$REMOTE" "$br"
  ok "$id pubblicato: $(git rev-parse HEAD)"
}
_review_apply() {
  local tf br published
  tf="$(task_file "$ID")" || return 1
  [ "$(fm_get "$tf" status)" = in-progress ] || { echo "✗ $ID non è in-progress" >&2; return 1; }
  [ "$(fm_get "$tf" owner)" != "$(me)" ] || { echo "✗ Serve un revisore con identità diversa dal responsabile del task." >&2; return 1; }
  br="$(fm_get "$tf" branch)"
  published="$(published_commit "$br")" || return 1
  [ -n "$published" ] && [ "$published" = "$CANDIDATE" ] || { echo "✗ Lo SHA non corrisponde al ramo pubblicato." >&2; return 1; }
  fm_set "$tf" approved_commit ""
  if [ "$VERDICT" = approve ]; then fm_set "$tf" approved_commit "$CANDIDATE"; fi
  log_line "$tf" "review $VERDICT $CANDIDATE — $REASON"
  echo "$tf"
}
cmd_review() {
  require_agentic
  ID="${1:-}"; CANDIDATE="${2:-}"; VERDICT="${3:-}"; REASON="${4:-}"
  [ "$#" = 4 ] && [ -n "$ID" ] && [ -n "$CANDIDATE" ] && [ -n "$REASON" ] ||
    die "Uso: task.sh review T-NNN-NN <SHA completo> approve|changes \"verifiche o rilievi\""
  case "$VERDICT" in approve|changes) ;; *) die "Verdetto: approve oppure changes." ;; esac
  case "$REASON" in *$'\n'*|*$'\r'*) die "Riassumi le verifiche o i rilievi su una riga." ;; esac
  require_base; require_clean
  transact "task($ID): review $VERDICT" _review_apply
  ok "$ID: revisione $VERDICT registrata."
}
_finish_agentic() {
  local tf sf br approved start tip paths try
  ID="${1:-}"; [ -n "$ID" ] && [ "$#" = 1 ] || die "Uso: task.sh finish T-NNN-NN (dal ramo base)"
  require_base; require_clean; lock
  for try in 1 2 3; do
    sync_base
    tf="$(task_file "$ID")"; _assert_mine "$tf" "$ID"
    approved="$(fm_get "$tf" approved_commit)"
    [ -n "$approved" ] || die "$ID è in attesa di revisione positiva."
    br="$(fm_get "$tf" branch)"
    git fetch -q "$REMOTE" "refs/heads/$br:refs/remotes/$REMOTE/$br"
    tip="$(git rev-parse "refs/remotes/$REMOTE/$br")"
    [ "$tip" = "$approved" ] || die "$ID: il commit pubblicato è cambiato. Serve una nuova revisione."
    git diff --quiet "HEAD...${approved}" -- "$SPECS_DIR" "$TASKS_DIR" .taskflow ||
      die "Il ramo modifica spec, task o configurazione: gestisci questi file dal ramo base."
    start="$(git rev-parse HEAD)"
    if ! git merge -q --no-ff --no-commit "$approved"; then
      git merge --abort
      die "Conflitto: aggiorna il ramo del task e fai rivedere il nuovo commit."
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
    if git push -q "$REMOTE" "HEAD:$BASE_BRANCH"; then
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
  [ -n "$published" ] || { echo "✗ Salva e pubblica il lavoro con submit prima di sospendere." >&2; return 1; }
  _release_apply
}
_pause_agentic() {
  ID="${1:-}"; REASON="${2:-}"
  [ -n "$ID" ] && [ -n "$REASON" ] && [ "$#" = 2 ] || die "Uso: task.sh pause T-NNN-NN \"motivo\" (dal ramo base, dopo submit)"
  require_base; require_clean
  MODE=suspend
  transact "task($ID): suspend" _pause_agentic_apply
  ok "$ID sospeso. Il prossimo responsabile riparte dal ramo pubblicato."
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

usage() { cat <<EOF
Uso: tools/task.sh <comando>

  new-spec "Titolo"                     crea specs/SPEC-NNN-*.md (draft)
  new-task SPEC-NNN "Titolo" [--depends T-..,T-..]
  freeze SPEC-NNN                       congela la spec (commit su $BASE_BRANCH; push se PUSH=1)
  available                             task prenotabili adesso
  claim T-NNN-NN [--no-branch]          prenota (commit = lock; push e ramo ${BRANCH_PREFIX}… se PUSH/BRANCHES=1)
  finish [T-NNN-NN] [--force]           CHIUDI TUTTO: commit+push, merge su $BASE_BRANCH, push, task done
  finish [T-NNN-NN] -- file…            (BRANCHES=0) committa solo quei file + spunte del task, task done
  pause [T-NNN-NN] "motivo" [--force]   sospendi: salva+pusha il ramo e libera il task
  pause [T-NNN-NN] "motivo" -- file…    (BRANCHES=0) committa quei file come WIP e libera il task
  release T-NNN-NN --done               (basso livello) chiude il task (dopo il merge su $BASE_BRANCH)
  release T-NNN-NN --suspend "motivo"   libera il task, il ramo resta per chi riprende
  list [stato]  |  mine                 panoramica / i miei task
  board [--json]                        postazione: stato letto dal remoto (sola lettura)
  check [--staged | --against <ref>]    validazioni (hook e CI)
  install-hooks                         attiva il pre-commit del repo

Modalità agentica (AGENTIC=1):
  worktree T-NNN-NN <percorso>          apre il task prenotato in un checkout separato
  submit [T-NNN-NN]                     pubblica il commit dalla worktree
  review T-NNN-NN <SHA> approve|changes "verifiche o rilievi"   registra il verdetto dal ramo base
  pause T-NNN-NN "motivo"               dal ramo base, dopo submit
  finish T-NNN-NN                       dal ramo base, integra il commit approvato

Modalità (.taskflow): PUSH=$PUSH BRANCHES=$BRANCHES AGENTIC=$AGENTIC   owner: \$TASKFLOW_ME oppure git user.name
EOF
}

cmd="${1:-help}"; shift || true
if [ "$AGENTIC" = 1 ] && { [ "$PUSH" != 1 ] || [ "$BRANCHES" != 1 ]; }; then
  die "AGENTIC=1 richiede PUSH=1 e BRANCHES=1."
fi
case "$cmd" in
  new-spec) cmd_new_spec "$@";; new-task) cmd_new_task "$@";; freeze) cmd_freeze "$@";;
  claim) cmd_claim "$@";; finish) cmd_finish "$@";; pause) cmd_pause "$@";; release) cmd_release "$@";; list) cmd_list "$@";; available) cmd_available;;
  worktree) cmd_worktree "$@";; submit) cmd_submit "$@";; review) cmd_review "$@";;
  board) cmd_board "$@";; mine) cmd_mine;; check) cmd_check "$@";; install-hooks) cmd_install_hooks;; *) usage;;
esac
```

### `tools/task-herdr.sh`
```bash
#!/usr/bin/env bash
# Avvia un agente nuovo in un checkout già preparato da taskflow o Git.
set -euo pipefail

die() { printf '✗ %s\n' "$*" >&2; exit 1; }
[ "$#" -ge 3 ] && [ "$#" -le 4 ] ||
  die 'Uso: task-herdr.sh <checkout> <nome-sessione> codex|claude|cursor|grok [prompt]'
CHECKOUT="$(cd -- "$1" && pwd -P)" || die "Checkout non disponibile: $1"
NAME="$2"; KIND="$3"; PROMPT="${4:-}"
case "$KIND" in codex|claude|cursor|grok) ;; *) die "Agente sconosciuto: $KIND";; esac
[[ "$NAME" =~ ^[a-z][a-z0-9_-]{0,31}$ ]] || die 'Usa un nome minuscolo di 1–32 caratteri, iniziando con una lettera.'
[ "$(git -C "$CHECKOUT" rev-parse --is-inside-work-tree 2>/dev/null)" = true ] || die "Serve un checkout Git: $CHECKOUT"
[ "${HERDR_ENV:-}" = 1 ] || die 'Esegui il launcher in un terminale gestito da Herdr.'
command -v herdr >/dev/null || die 'Herdr non è disponibile nel PATH.'
command -v jq >/dev/null || die 'Il launcher Herdr richiede jq.'

ENV_ARGS=()
if [ -n "${TASKFLOW_ME:-}" ]; then ENV_ARGS=(--env "TASKFLOW_ME=$TASKFLOW_ME"); fi
WORKSPACE="$(herdr workspace create --cwd "$CHECKOUT" --label "$NAME" --no-focus ${ENV_ARGS[@]+"${ENV_ARGS[@]}"})"
PANE="$(printf '%s\n' "$WORKSPACE" | jq -er '.result.root_pane.pane_id | select(type == "string" and length > 0)')" ||
  die 'Herdr ha risposto senza ID del pane. Controlla il workspace creato.'
herdr agent start "$NAME" --kind "$KIND" --pane "$PANE"
if [ -n "$PROMPT" ]; then herdr agent prompt "$NAME" "$PROMPT"; fi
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
created_at: {{DATE}}
---

# {{ID}} — {{TITLE}}

## Obiettivo
Una frase: cosa esiste/funziona alla fine di questo task.

## File toccati
- `path/del/file`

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
created_at: {{DATE}}
---

# {{ID}} — {{TITLE}}

## Obiettivo
Una frase: cosa esiste/funziona alla fine di questo task.

## File toccati
- `res://game/...`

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
  pull_request:
  push:
    branches: [develop, main]
jobs:
  check:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
        with:
          fetch-depth: 0
      - name: Spec e task coerenti
        run: bash tools/task.sh check
      - name: Spec congelate non modificate nella PR
        if: github.event_name == 'pull_request'
        run: bash tools/task.sh check --against origin/${{ github.base_ref }}
```

### `CI GitLab — .gitlab-ci.yml`
```yaml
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

## Ruoli e contesto

| Ruolo | Input e responsabilità |
|---|---|
| Specialista | Regole del progetto, architettura e decisioni versionate. Redige spec, task, criteri osservabili e comandi di verifica. Riusa un profilo di dominio, per esempio `mobile-dev` su KMP. |
| Orchestratore | Spec, dipendenze, prenotazioni e log su Git. Coordina task indipendenti, assegna worktree e chiama il revisore. Ricostruisce la coda da Git dopo un cambio di client. |
| Worker | Sessione nuova per un task, con spec, file, criteri e worktree. Committa le modifiche, esegue le verifiche e consegna lo SHA con l'esito. |
| Revisore | Sessione nuova per ogni verdetto. Legge spec, criteri e diff dello SHA, ripete le verifiche rilevanti e registra l'esito con un'identità distinta dall'owner. |

Il contesto che deve sopravvivere a una sessione va nei file del progetto, nel log del task
o nel messaggio del commit. Per un passaggio sono sufficienti ID, ramo, SHA, esito delle verifiche
e prossimo passo. Chi cambia solo client mantiene il proprio `TASKFLOW_ME` e riapre il task
in una nuova sessione dopo aver fermato lo scrittore precedente. Usa valori distinti per owner
e revisore. `TASKFLOW_ME` è un'etichetta del flusso. I permessi sono quelli del remoto Git.

## Un task dall'apertura alla revisione

Usa un clone per persona. Tieni il checkout del ramo base pulito per gestire i metadati.
In ciascun esempio sostituisci ID, identità, SHA e percorso del task.

1. Dal checkout del ramo base, l'owner prenota e crea la worktree.

   ```bash
   export TASKFLOW_ME=andrea
   bash tools/task.sh claim T-000-01
   bash tools/task.sh worktree T-000-01 /percorso/assoluto/T-000-01
   ```

2. Nella worktree, il worker committa i file del task e pubblica il commit con
   `bash tools/task.sh submit T-000-01`. Il checkout deve essere pulito. Conserva nelle
   note di consegna i comandi e gli esiti reali delle verifiche. Spec, file dei task e
   `.taskflow` si gestiscono dal ramo base.
3. Il revisore recupera il ramo pubblicato e verifica lo SHA consegnato, anche da un altro clone.
   Può usare una worktree separata a quello SHA per eseguire le prove. Dal proprio checkout
   del ramo base registra il verdetto. Usa `changes` con i rilievi se servono correzioni.

   ```bash
   TASKFLOW_ME=giulia bash tools/task.sh review T-000-01 "SHA_COMPLETO" approve "RF-1 verificato, ./gradlew :feature:check superato"
   ```

4. L'owner esegue `bash tools/task.sh finish T-000-01` dal checkout del ramo base.
   Il comando integra lo SHA approvato e pubblica il codice e lo stato `done` insieme.
   Se lo SHA sul ramo è cambiato, serve una nuova revisione. Il ramo del task resta disponibile
   per consultare i commit. La revisione registra le prove dichiarate dal revisore.
   I controlli sull'intero ramo integrato vanno eseguiti dalla CI o secondo le regole del progetto.

## Passaggio di consegne

Il worker si ferma dopo aver fatto commit e `submit` dalla worktree. L'owner esegue
`bash tools/task.sh pause T-000-01 "verificato X, resta Y"` dal ramo base. Il collega
esegue `claim` e `worktree` dal suo clone e riparte dal ramo pubblicato. Il nuovo claim
azzera il verdetto precedente. Lavorare contemporaneamente è previsto su task indipendenti,
con una sola sessione che scrive per ramo.

## Herdr

Herdr è facoltativo. Da un terminale Herdr puoi aprire una sessione nuova per il worker o il
revisore. Il launcher richiede Herdr e `jq` e passa `TASKFLOW_ME` alla sessione, se impostato.

```bash
TASKFLOW_ME=andrea bash tools/task-herdr.sh /percorso/assoluto/T-000-01 worker-t00001 claude \
  "Lavora su T-000-01. Leggi la spec e AGENTIC.md, poi consegna lo SHA con submit."
```

Il revisore può lanciare `codex` con un proprio `TASKFLOW_ME`, un checkout separato e
un prompt che includa lo SHA da verificare. Chiudi il pane dopo consegna o verdetto.
Per vedere una worktree raggruppata sotto il clone principale puoi anche usare
`herdr worktree open --cwd /percorso/del/clone --path /percorso/assoluto/T-000-01`
e avviare l'agente nel pane. La [skill ufficiale](https://herdr.dev/tui/docs/agent-skill/)
spiega come osservare e gestire le sessioni. Git conserva prenotazioni, codice e verdetti. Lo stato di un pane
indica la disponibilità dell'agente durante il lavoro. Un collega con il solo accesso Git può
usare la stessa procedura dal suo terminale.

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
