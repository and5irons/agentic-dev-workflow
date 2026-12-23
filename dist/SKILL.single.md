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
   `bash <cartella-skill>/install.sh --agentic --stack godot|generic --base <ramo> --ci github|gitlab|none [--spec-engine sdd|walden|legacy] <progetto>`
   (`--spec-engine sdd` è il **default** per i nuovi progetti: Spec-Driven Development nativo in puro Markdown + Git, zero dipendenze esterne; `walden` attiva l'adapter opzionale se la CLI è già presente; `legacy` usa spec a file singolo)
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
   file in `tools/ci/` e di' all'utente di spostarlo. Aggiornare un progetto già installato: `install.sh --upgrade`
   (o `--update`; su progetti privi di `SPEC_ENGINE` mantiene `legacy` e propone l'attivazione opt-in di `sdd` o `walden`).

## Modalità B — Lavorare nel flusso

Per progetti con `AGENTIC=1` in `.taskflow`, usa la modalità C per prenotazione, consegna e chiusura.

- **Spec (default `SPEC_ENGINE=sdd`)**: `tools/task.sh new-spec "Titolo"` crea il manifest `specs/SPEC-NNN-*.md`,
  `specs/SPEC-NNN/requirements.md` (notazione EARS: `R1.AC1` + `Acceptance check:`, *Fuori scopo*) e
  `specs/SPEC-NNN/design.md` (5 sezioni canoniche). Valida con `tools/task.sh validate-spec SPEC-NNN [--json]` e
  sigilla ogni fase (operazione umana) con `tools/task.sh approve-phase SPEC-NNN requirements|design|tasks`.
  In `SPEC_ENGINE=legacy` (o `new-spec --legacy`) la spec resta un singolo file `specs/SPEC-NNN-*.md`. Prima del
  freeze committa e pusha.
- **Task atomici autonomi**: `new-task SPEC-NNN "Titolo" [--depends T-..,T-..] [--covers "R1.AC1, R1.AC2"] [--repo <nome|hub>]` (`--repo` serve negli hub con `REPOS` di più repository).
  1 task = 1 file autonomo `tasks/SPEC-NNN/T-NNN-NN-*.md` = 1 ramo = 1 PR, ≤ 1 giorno, "File toccati" precisi,
  criteri verificabili, claim/worktree/review/finish invariati. Due task sullo stesso file → dipendenza esplicita o accorpali.
- **Freeze e tracciabilità**: `freeze SPEC-NNN` in SDD verifica `validate-spec`, le 3 fasi approvate e la copertura
  di ogni `R*.AC*` (bypass registrato: `--skip-sdd-check "<motivo>"`). Dopo il freeze la spec non si tocca (hook + CI):
  cambio requisiti = nuova spec `amends:`. La matrice `R*.AC* → Task → Stato & Referto` si consulta con
  `tools/task.sh trace SPEC-NNN [--json|--markdown]`.
- **Adapter opzionale Walden (`SPEC_ENGINE=walden` o `new-spec --walden-feature <slug>`)**: sonda
  `tools/probes/walden.sh` (`walden >= v0.10.4`), import idempotente dei leaf task con `sync-walden-tasks SPEC-NNN`
  (o `new-task --walden-task <leaf-id>`), `freeze` via CLI Walden (`--skip-walden-check "<motivo>"`) ed evidenze in
  `finish`. Non installare o scaricare **mai** la CLI automaticamente e non modificare **mai** a mano i file in `.walden/`.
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
il contesto e il brief portabile (`task.sh brief T-NNN-NN [worker|revisore]`, che in
`SPEC_ENGINE=sdd` include automaticamente `requirements.md`, `design.md` e gli AC `covers:`)
con criteri, checkout, SHA, prove del task, prove di blocco e scelta di client e modello.
Per un’evolutiva lo specialista parte dall’indice delle retrospettive, struttura la spec
nel flusso SDD a 3 fasi (`requirements → design → tasks`, validata con `validate-spec` e
approvata per fase da una persona con `approve-phase`) e collega le lezioni pertinenti al
nuovo lavoro; alla chiusura dell’ultimo task `finish` include il riepilogo `trace` nella
bozza di retrospettiva.

Il worker pubblica con `submit` dalla worktree. L’orchestratore delega **sempre**
worker, revisori e analisi a **subagenti asincroni** (`subagent` con `async: true` /
`pi-subagents`) o a una sessione **Herdr** (`tools/task-herdr.sh`), mantenendo la
finestra di conversazione principale sempre libera per eventuali riscontri immediati
dell’utente senza finire in coda. Registra con `deliver` lo SHA consegnato, prepara una
sessione nuova per il revisore e importa il referto per criterio. Per il revisore usa
anche il profilo [reviewer](agents/reviewer.md).
Quando lo SHA è approvato l’orchestratore integra sul ramo base con `finish <id>`.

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

Versione 0.7.7. Copia esatta della cartella `scaffold/`: non modificare questa sezione a mano, rigenerala con `tools/build-single.py`.

### `.taskflow`
```bash
# Configurazione del flusso spec/task (letta da tools/task.sh)
BASE_BRANCH=develop
REMOTE=origin
BRANCH_PREFIX=task/
# Nome dei rami: segnaposto {prefix} {id} {slug} {spec} {date} (data UTC AAAAMMGG del claim).
# Serve almeno {id} o {slug}. Esempi: '{date}-{slug}' oppure 'feat/{id}-{slug}'. Il default è
# '{prefix}{id}-{slug}', cioè task/T-001-01-titolo. Il nome si calcola al claim e resta nel campo
# branch: del task: il task si ritrova da lì, mai dal nome del ramo. `check` rifiuta template non validi.
# BRANCH_TEMPLATE='{prefix}{id}-{slug}'
# PUSH=0 mantiene i commit locali. In modalità locale classica usa anche BRANCHES=0.
PUSH=1
# Politica push separata (opzionale): se omessi o vuoti, entrambi ereditano PUSH.
# PUSH_META=1 pusha subito i commit di coordinamento (freeze, claim, pause, deliver, review);
# PUSH_CODE=0 lascia in locale submit e il push del codice in finish fino ad autorizzazione.
# PUSH_META=1
# PUSH_CODE=0
BRANCHES=1
# Modalità agentica: BRANCHES=1, worktree separate e revisione prima del merge.
AGENTIC=0
# Massimo di worker attivi in modalità agentica (da 1 a 100).
MAX_WORKERS=100
# Motore delle specifiche (SPEC-042): sdd (default nativo Markdown + EARS, zero dipendenze),
# walden (adapter opzionale per CLI walden) oppure legacy (spec classica a file singolo).
SPEC_ENGINE=sdd
# Commit di soli metadati (claim, freeze, review, sospensioni) con [skip ci] quando vengono pushati da soli. 0 per disattivare.
SKIP_CI_META=1
# Postazione (task.sh board): escludi da non_collegati nomi o glob separati da spazi. Default: nessun filtro.
# IGNORE_BRANCHES="release develop_avant 3.1.*"
# Postazione (task.sh board): soglie di attenzione in ore.
# Prenotazione senza commit sul ramo, ramo prenotato mai pubblicato, ramo fermo.
ATTN_CLAIM_HOURS=4
ATTN_PUBLISH_HOURS=8
ATTN_IDLE_HOURS=24
# Stima AI credits dai log di sessione: costo API equivalente di 1 AI Credit in USD (default 0.01).
# Configurabile per calibrare la stima rispetto al proprio piano/provider.
# CREDIT_USD=0.01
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
~~~~bash
#!/usr/bin/env bash
# task.sh — flusso Spec → Freeze → Task con prenotazione via git.
# Funziona su macOS, Linux e Windows (Git Bash). Nessuna dipendenza oltre git/awk/sed.
#
# Il "lock" di un task è un commit pushato sul ramo di stato (STATE_BRANCH, di default BASE_BRANCH):
# se due persone prenotano lo stesso task, il secondo push viene rifiutato
# (non fast-forward), lo script riallinea, vede il task già preso e si ferma.
# Con STATE_BRANCH diverso da BASE_BRANCH lo stato (spec, task, referti) vive sul ramo di stato
# e il codice si integra in BASE_BRANCH: i due rami non si mescolano.
#
# Con PUSH=0 i commit su BASE_BRANCH restano locali e sono serializzati da un mutex nel Git comune.
# BRANCHES=0 usa un checkout condiviso. AGENTIC=1 BRANCHES=1 usa rami e worktree separati.
# Owner nel formato persona/agente@macchina: vedi me() e TASKFLOW_ME/PERSON/AGENT/MACHINE.
set -euo pipefail

CALLER_DIR="$PWD"
ROOT="$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "✗ Non sei in un repository git" >&2; exit 1; }
SELF_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
# Checkout in cui si lavora: di solito l'hub stesso. Repo fratelli (SPEC-015 RF-3): dalla worktree di un repo
# fratello, che non ha .taskflow, si lancia tools/task.sh dell'hub; stato e configurazione restano nell'hub.
WORK_DIR="$ROOT"
# Directory Git comune: le worktree dello stesso repository condividono questa directory.
git_common_dir() { (cd "$1" && cd "$(git rev-parse --git-common-dir)" && pwd -P); }
# Un ramo esplicito può precedere l'installazione di Taskflow o non contenere la
# spec. Per submit si può richiamare lo script dal checkout di controllo dello
# stesso Git, conservando WORK_DIR come checkout del codice.
if [ "${1:-}" = submit ] && [ -f "$SELF_DIR/../.taskflow" ] &&
   SCRIPT_ROOT="$(cd "$SELF_DIR/.." && pwd -P)" &&
   [ "$(git_common_dir "$SCRIPT_ROOT")" = "$(git_common_dir "$ROOT")" ]; then
  ROOT="$SCRIPT_ROOT"
fi
# Solo un hub che dichiara REPOS ha repo fratelli: senza, un repo privo di .taskflow resta se stesso.
if [ ! -f "$ROOT/.taskflow" ] && [ -f "$SELF_DIR/../.taskflow" ] &&
   ( REPOS=""; . "$SELF_DIR/../.taskflow" >/dev/null 2>&1; [ -n "$REPOS" ] ) &&
   HUB_ROOT="$(git -C "$SELF_DIR/.." rev-parse --show-toplevel 2>/dev/null)" && [ -n "$HUB_ROOT" ] &&
   [ "$(cd "$HUB_ROOT" && pwd -P)" = "$(cd "$SELF_DIR/.." && pwd -P)" ]; then
  ROOT="$HUB_ROOT"
fi
cd "$ROOT"

BASE_BRANCH=develop; REMOTE=origin; BRANCH_PREFIX=task/; PUSH=1; PUSH_META=""; PUSH_CODE=""; BRANCHES=1; AGENTIC=0; MAX_WORKERS=100
ORCHESTRATOR_ID=""; HUMAN_ID=""
BRANCH_TEMPLATE=""; STATE_BRANCH=""; FINISH_MODE=""; REPOS=""
BRANCH_DEV=""; BRANCH_RELEASE=""; BRANCH_STORE=""; HOTFIX_MERGE_INTO=""
WORKTREE_SYMLINKS=""
SHOW_MERGE_MAIN=""; EXTERNAL_ID_URL=""
REQUIRE_HUMAN_TEST=0
SPEC_ENGINE=""
[ -f .taskflow ] && . ./.taskflow
[ -n "$REQUIRE_HUMAN_TEST" ] || REQUIRE_HUMAN_TEST=0
[ -n "$SPEC_ENGINE" ] || SPEC_ENGINE=legacy
# Politica push separata (SPEC-017 RF-6): se omessi o vuoti, ereditano PUSH (retrocompatibilità 100%).
[ -n "$PUSH_META" ] || PUSH_META="$PUSH"
[ -n "$PUSH_CODE" ] || PUSH_CODE="$PUSH"
# Ramo di stato (SPEC-015 RF-1): senza STATE_BRANCH lo stato resta su BASE_BRANCH, come sempre.
[ -n "$STATE_BRANCH" ] || STATE_BRANCH="$BASE_BRANCH"
# Finish (SPEC-015 RF-2): merge (default) integra in BASE_BRANCH con un push; pr apre una pull request.
[ -n "$FINISH_MODE" ] || FINISH_MODE=merge
# Con FINISH_MODE=pr il merge dello SHA approvato si pubblica su questo ramo, testa della PR.
INTEGRATION_PREFIX=integra/
# Nome dei rami: senza BRANCH_TEMPLATE vale {prefix}{id}-{slug}, cioè il nome di sempre.
[ -n "$BRANCH_TEMPLATE" ] || BRANCH_TEMPLATE="{prefix}{id}-{slug}"
FINISH_AS_ORCHESTRATOR=0
SPECS_DIR=specs; TASKS_DIR=tasks; REVIEWS_DIR=reviews
SPEC_STATUSES="draft parked frozen ready done"
TASK_STATUSES="todo in-progress in-review integrating changes-requested suspended done"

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
# Nome del ramo da BRANCH_TEMPLATE. Segnaposto: {prefix} {id} {slug} {spec} {date}.
# Il nome si calcola una volta sola, al claim, e si salva nel campo branch: del task.
# Da quel momento il task si ritrova dal campo, mai interpretando il nome del ramo.
_branch_render() {
  printf '%s' "$1" | sed -e "s/{prefix}/$(esc "$2")/g" -e "s/{id}/$(esc "$3")/g" -e "s/{slug}/$(esc "$4")/g" \
    -e "s/{spec}/$(esc "$5")/g" -e "s/{date}/$(esc "$6")/g" | sed 's/[-_./]*$//'
}
# Stampa il motivo e restituisce 0 se BRANCH_TEMPLATE non è valido; restituisce 1 (muto) se va bene.
branch_template_error() {
  local rest sample
  case "$BRANCH_TEMPLATE" in *"{id}"*|*"{slug}"*) ;;
    *) echo "BRANCH_TEMPLATE '$BRANCH_TEMPLATE' deve contenere {id} oppure {slug}"; return 0 ;; esac
  rest="$(printf '%s' "$BRANCH_TEMPLATE" | sed 's/{prefix}//g; s/{id}//g; s/{slug}//g; s/{spec}//g; s/{date}//g')"
  case "$rest" in *"{"*|*"}"*)
    echo "BRANCH_TEMPLATE '$BRANCH_TEMPLATE' ha un segnaposto sconosciuto (ammessi: {prefix} {id} {slug} {spec} {date})"; return 0 ;; esac
  sample="$(_branch_render "$BRANCH_TEMPLATE" "$BRANCH_PREFIX" T-000-00 esempio SPEC-000 20260101)"
  if [ -z "$sample" ] || ! git check-ref-format --branch "$sample" >/dev/null 2>&1; then
    echo "BRANCH_TEMPLATE '$BRANCH_TEMPLATE' produce un nome non valido per git (es. '$sample')"; return 0
  fi
  case "$sample" in "$BASE_BRANCH"|"$STATE_BRANCH"|main|master|lane/*)
    echo "BRANCH_TEMPLATE '$BRANCH_TEMPLATE' produce nomi riservati (es. '$sample'): evita $BASE_BRANCH, main, master e lane/"; return 0 ;; esac
  return 1
}
# Nome del ramo per il file del task $1, con la data di oggi (UTC, AAAAMMGG).
branch_name_for() {
  local tf="$1" id sp base slug_part name
  id="$(fm_get "$tf" id)"; sp="$(fm_get "$tf" spec)"; base="$(basename "$tf" .md)"
  slug_part="${base#"$id"}"; slug_part="${slug_part#-}"
  name="$(_branch_render "$BRANCH_TEMPLATE" "$BRANCH_PREFIX" "$id" "$slug_part" "$sp" "$(date -u +%Y%m%d)")"
  { [ -n "$name" ] && git check-ref-format --branch "$name" >/dev/null 2>&1; } || return 1
  printf '%s\n' "$name"
}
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
# Macrostima (SPEC-018): `15m`, `1h`, `1h30m`, `2h` o minuti interi. Massimo ESTIMATE_MAX_MINUTES (2h).
ESTIMATE_MAX_MINUTES=120
# Minuti di una durata ($1); fallisce se il formato non è valido. Nessun limite sul massimo.
estimate_minutes() {
  local s="$1" h m
  case "$s" in
    ""|*[!0-9hm]*) return 1 ;;
  esac
  if [[ "$s" =~ ^[0-9]+$ ]]; then m=$((10#$s))
  elif [[ "$s" =~ ^([0-9]+)m$ ]]; then m=$((10#${BASH_REMATCH[1]}))
  elif [[ "$s" =~ ^([0-9]+)h$ ]]; then m=$((10#${BASH_REMATCH[1]} * 60))
  elif [[ "$s" =~ ^([0-9]+)h([0-9]+)m$ ]]; then h=$((10#${BASH_REMATCH[1]})); m=$((10#${BASH_REMATCH[2]})); m=$((h * 60 + m))
  else return 1; fi
  printf '%s\n' "$m"
}
# Forma normalizzata di una durata in minuti: 20 → 20m, 60 → 1h, 90 → 1h30m.
estimate_normalize() {
  local m="$1" out=""
  [ $((m / 60)) -eq 0 ] || out="$((m / 60))h"
  [ $((m % 60)) -eq 0 ] || out="$out$((m % 60))m"
  printf '%s\n' "$out"
}
# Errore (testo) se la macrostima $1 non è valida o supera 2h; niente se è valida.
estimate_error() {
  local m
  m="$(estimate_minutes "$1")" || { printf "estimate '%s' non valido (usa 15m, 30m, 1h, 1h30m, 2h oppure minuti interi, es. 20)" "$1"; return 0; }
  if [ "$m" -le 0 ]; then printf "estimate '%s' non valido: la durata deve essere maggiore di zero" "$1"; return 0; fi
  if [ "$m" -gt "$ESTIMATE_MAX_MINUTES" ]; then
    printf "estimate '%s' supera il massimo di 2h (120m): spezza il task in sotto-task più atomici" "$1"
  fi
  return 0
}
log_line() { local msg; msg="$(printf '%s' "$2" | tr '[:cntrl:]' ' ')"; printf -- '- %s — %s — %s\n' "$(now)" "$(me)" "$msg" >> "$1"; }

spec_file() { local f; f="$(find "$SPECS_DIR" -maxdepth 1 \( -name "$1-*.md" -o -name "$1.md" \) 2>/dev/null | head -1)"; [ -n "$f" ] || die "Spec $1 non trovata"; echo "$f"; }
task_file() { local f; f="$(find "$TASKS_DIR" -mindepth 2 -maxdepth 2 \( -name "$1-*.md" -o -name "$1.md" \) 2>/dev/null | head -1)"; [ -n "$f" ] || die "Task $1 non trovato"; echo "$f"; }
all_specs() { find "$SPECS_DIR" -maxdepth 1 -name 'SPEC-*.md' 2>/dev/null | sort; }
all_tasks() { find "$TASKS_DIR" -mindepth 2 -maxdepth 2 -name 'T-*.md' 2>/dev/null | sort; }

# ---------- ramo di stato (SPEC-015 RF-1) ----------
# Lo STATO (spec, task, referti, prenotazioni) vive su STATE_BRANCH; il CODICE si integra in BASE_BRANCH.
# Di default coincidono e tutto funziona come sempre.
state_split() { [ "$STATE_BRANCH" != "$BASE_BRANCH" ]; }
state_branch_error() {
  case "$STATE_BRANCH" in main|master|lane/*)
    echo "STATE_BRANCH '$STATE_BRANCH' è un nome riservato: evita main, master e lane/"; return 0 ;; esac
  git check-ref-format --branch "$STATE_BRANCH" >/dev/null 2>&1 ||
    { echo "STATE_BRANCH '$STATE_BRANCH' non è un nome di ramo valido"; return 0; }
  return 1
}
# Ref da cui leggere lo stato senza checkout: quella remota se PUSH_META=1, altrimenti la locale. Vuota se manca.
state_ref() {
  if [ "$PUSH_META" = 1 ] && git rev-parse -q --verify "refs/remotes/$REMOTE/$STATE_BRANCH^{commit}" >/dev/null; then
    echo "refs/remotes/$REMOTE/$STATE_BRANCH"
  elif git rev-parse -q --verify "refs/heads/$STATE_BRANCH^{commit}" >/dev/null; then
    echo "refs/heads/$STATE_BRANCH"
  fi
  return 0
}
# Punta del codice integrato. Con lo stato separato è BASE_BRANCH (remoto se PUSH_CODE=1), mai il checkout di stato.
code_tip() {
  if ! state_split; then git rev-parse HEAD; return; fi
  if [ "$PUSH_CODE" = 1 ]; then
    git fetch -q "$REMOTE" "refs/heads/$BASE_BRANCH:refs/remotes/$REMOTE/$BASE_BRANCH" ||
      die "Il ramo $BASE_BRANCH non è disponibile sul remoto."
    git rev-parse --verify "refs/remotes/$REMOTE/$BASE_BRANCH^{commit}"
  else
    git rev-parse --verify "refs/heads/$BASE_BRANCH^{commit}" || die "Il ramo $BASE_BRANCH non esiste."
  fi
}
# Primo uso: crea il ramo di stato dalla punta di BASE_BRANCH (STATE_CREATED=1). Se esiste non fa nulla.
STATE_CREATED=0
ensure_state_branch() {
  state_split || return 0
  local base rc=0
  if [ "$PUSH_META" = 1 ]; then
    git ls-remote --exit-code --heads "$REMOTE" "refs/heads/$STATE_BRANCH" >/dev/null 2>&1 || rc=$?
    if [ "$rc" != 0 ]; then
      [ "$rc" = 2 ] || die "Remoto non raggiungibile: non posso verificare il ramo di stato $STATE_BRANCH."
      if base="$(git rev-parse -q --verify "refs/heads/$STATE_BRANCH^{commit}")"; then
        # Un ramo di stato solo locale si pubblica così com'è: non si riparte dal base perdendone la storia.
        git push -q "$REMOTE" "$base:refs/heads/$STATE_BRANCH" 2>/dev/null ||
          die "Pubblicazione del ramo di stato locale $STATE_BRANCH non riuscita."
        info "Pubblicato il ramo di stato locale $STATE_BRANCH."
      else
        base="$(code_tip)" || exit 1
        if git push -q "$REMOTE" "$base:refs/heads/$STATE_BRANCH" 2>/dev/null; then STATE_CREATED=1
        else
          # Un collega può averlo creato un attimo prima: si usa il suo.
          git ls-remote --exit-code --heads "$REMOTE" "refs/heads/$STATE_BRANCH" >/dev/null 2>&1 ||
            die "Creazione del ramo di stato $STATE_BRANCH non riuscita."
        fi
      fi
    fi
    git fetch -q "$REMOTE" "refs/heads/$STATE_BRANCH:refs/remotes/$REMOTE/$STATE_BRANCH" ||
      die "Non riesco a leggere il ramo di stato $STATE_BRANCH."
  else
    git rev-parse -q --verify "refs/heads/$STATE_BRANCH" >/dev/null && return 0
    base="$(code_tip)" || exit 1
    git branch "$STATE_BRANCH" "$base" >/dev/null || die "Creazione del ramo di stato $STATE_BRANCH non riuscita."
    STATE_CREATED=1
  fi
  if [ "$STATE_CREATED" = 1 ]; then info "Creato il ramo di stato $STATE_BRANCH da $BASE_BRANCH (${base:0:12})."; fi
  return 0
}
# Fuori dal checkout di stato (worktree, ramo task, BASE_BRANCH) i comandi in lettura vedono spec e task
# del ramo di stato tramite una copia temporanea: SPECS_DIR e TASKS_DIR puntano lì.
STATE_VIEW=""
_exit_cleanup() {
  [ "$BASH_SUBSHELL" -eq 0 ] || return 0
  if [ "$LOCK_HELD" = 1 ]; then rm -rf "$LOCKDIR" 2>/dev/null || true; fi
  if [ -n "$STATE_VIEW" ]; then rm -rf "$STATE_VIEW"; fi
  return 0
}
_signal_cleanup() {
  local sig="$1"
  _exit_cleanup
  trap - "$sig" EXIT
  kill -s "$sig" "$$" 2>/dev/null || exit 130
}
_install_cleanup_traps() {
  trap _exit_cleanup EXIT
  trap '_signal_cleanup INT' INT
  trap '_signal_cleanup TERM' TERM
}
state_view() {
  [ "${1:-}" = submit ] || state_split || return 0
  [ -z "$STATE_VIEW" ] || return 0
  [ "$(git rev-parse --abbrev-ref HEAD)" != "$STATE_BRANCH" ] || return 0
  local ref dir
  if [ "$PUSH_META" = 1 ]; then
    git fetch -q "$REMOTE" "refs/heads/$STATE_BRANCH:refs/remotes/$REMOTE/$STATE_BRANCH" 2>/dev/null || true
  fi
  ref="$(state_ref)"
  # Ramo di stato non ancora creato: lo stato è ancora quello del checkout.
  [ -n "$ref" ] || return 0
  STATE_VIEW="$(mktemp -d "${TMPDIR:-/tmp}/taskflow-state.XXXXXXXX")" || die "Copia del ramo di stato non riuscita."
  _install_cleanup_traps
  for dir in "$SPECS_DIR" "$TASKS_DIR" "$REVIEWS_DIR"; do
    mkdir -p "$STATE_VIEW/$dir"
    if [ -n "$(git ls-tree --name-only "$ref" -- "$dir")" ]; then
      git archive --format=tar "$ref" -- "$dir" | tar -xf - -C "$STATE_VIEW" ||
        die "Lettura di $dir dal ramo di stato non riuscita."
    fi
  done
  SPECS_DIR="$STATE_VIEW/$SPECS_DIR"; TASKS_DIR="$STATE_VIEW/$TASKS_DIR"; REVIEWS_DIR="$STATE_VIEW/$REVIEWS_DIR"
}
state_view_off() {
  [ -n "$STATE_VIEW" ] || return 0
  rm -rf "$STATE_VIEW"; STATE_VIEW=""; SPECS_DIR=specs; TASKS_DIR=tasks; REVIEWS_DIR=reviews
}
# Percorso di un file di stato nel repository (senza il prefisso della copia temporanea).
state_path() { if [ -n "$STATE_VIEW" ]; then printf '%s\n' "${1#"$STATE_VIEW"/}"; else printf '%s\n' "$1"; fi; }
# Corsie future e ramo di stato separato non sono ancora combinabili.
require_no_lane_split() {
  state_split || return 0
  die "Le corsie future non sono disponibili con STATE_BRANCH ($STATE_BRANCH): usa la corsia corrente."
}

require_base() {
  local cur; cur="$(git rev-parse --abbrev-ref HEAD)"
  if state_split && [ "$cur" != "$STATE_BRANCH" ]; then
    ensure_state_branch
    if [ "$cur" = "$BASE_BRANCH" ] && [ "$STATE_CREATED" = 1 ]; then
      if [ "$PUSH_META" = 1 ]; then git switch -q -c "$STATE_BRANCH" --track "$REMOTE/$STATE_BRANCH"
      else git switch -q "$STATE_BRANCH"; fi ||
        die "Ramo di stato creato: passa al suo checkout con git switch $STATE_BRANCH"
      cur="$STATE_BRANCH"
      ok "Sei sul ramo di stato $STATE_BRANCH: da qui si gestiscono spec e task."
    fi
  fi
  [ "$cur" = "$STATE_BRANCH" ] || die "Operazione da fare su '$STATE_BRANCH' (sei su '$cur').
  Committa/pusha il lavoro sul tuo ramo, poi: git switch $STATE_BRANCH"
  git diff --cached --quiet || die "Hai modifiche in stage: committale o toglile prima."
  # Modalità locale classica: un task file modificato da un altro agente (es. spunte) non deve
  # bloccare tutti. Ogni operazione committa solo i propri file (pathspec), quindi basta l'assenza di stage.
  [ "$PUSH_META:$AGENTIC" = 0:0 ] && return 0
  if [ "$AGENTIC" = 1 ]; then
    git ls-files --error-unmatch .taskflow >/dev/null 2>&1 && git diff --quiet -- .taskflow ||
      die "Committa .taskflow sul ramo $STATE_BRANCH prima di proseguire."
  fi
  git diff --quiet -- "$SPECS_DIR" "$TASKS_DIR" || die "Modifiche non committate in $SPECS_DIR/ o $TASKS_DIR/: sistemale prima."
  [ -z "$(git ls-files --others --exclude-standard -- "$SPECS_DIR" "$TASKS_DIR")" ] || die "File nuovi non committati in $SPECS_DIR/ o $TASKS_DIR/: committali prima."
}
sync_base() {
  [ "$PUSH_META" = 0 ] && return 0
  local br="${STATE_BRANCH:-$BASE_BRANCH}"
  [ -n "$br" ] || die "Ramo di stato non configurato (STATE_BRANCH e BASE_BRANCH vuoti)."
  git fetch -q "$REMOTE" "refs/heads/$br:refs/remotes/$REMOTE/$br" || die "Fetch di $REMOTE/$br fallito: risolvi e riprova."
  git rebase -q --autostash "refs/remotes/$REMOTE/$br" || die "Rebase su $REMOTE/$br fallito: risolvi e riprova."
}
# Allinea il checkout di BASE_BRANCH (integrazione del codice). Senza STATE_BRANCH è sync_base.
sync_code() {
  [ "$PUSH_CODE" = 0 ] && return 0
  local br="$BASE_BRANCH"
  [ -n "$br" ] || die "Ramo base non configurato (BASE_BRANCH vuoto)."
  git fetch -q "$REMOTE" "refs/heads/$br:refs/remotes/$REMOTE/$br" || die "Fetch di $REMOTE/$br fallito: risolvi e riprova."
  git rebase -q --autostash "refs/remotes/$REMOTE/$br" || die "Rebase su $REMOTE/$br fallito: risolvi e riprova."
}

# Mutex di cartella: due task.sh nella stessa cartella non modificano spec/task insieme.
# I checkout collegati condividono il mutex con il clone principale.
LOCKDIR="$(git rev-parse --git-common-dir)/taskflow.lock"
LOCK_HELD=0
lock() {
  [ "$LOCK_HELD" = 0 ] || return 0
  local i pid
  for i in $(seq 1 50); do
    if mkdir "$LOCKDIR" 2>/dev/null; then
      LOCK_HELD=1
      # Il mutex resta alla shell principale anche quando l'operazione usa sostituzioni di comando.
      _install_cleanup_traps
      printf '%s\n' "$$" > "$LOCKDIR/pid" 2>/dev/null || true
      return 0
    fi
    if [ -f "$LOCKDIR/pid" ]; then
      pid="$(cat "$LOCKDIR/pid" 2>/dev/null || true)"
      case "$pid" in
        ''|*[!0-9]*) ;;
        *)
          if ! kill -0 "$pid" 2>/dev/null; then
            info "Lock orfano rilevato ($LOCKDIR, PID $pid non più attivo): rimuovo e riprovo."
            rm -rf "$LOCKDIR" 2>/dev/null || true
            continue
          fi
          ;;
      esac
    fi
    sleep 0.2
  done
  die "Un'altra operazione task.sh è in corso ($LOCKDIR). Se è rimasta appesa: rm -rf $LOCKDIR"
}

_infer_scope_spec() {
  local f sp="" cur
  for f in "$@"; do
    case "$f" in
      "$SPECS_DIR"/SPEC-*|"$TASKS_DIR"/SPEC-*)
        cur="$(printf '%s' "$f" | sed -n 's#^.*/\(SPEC-[0-9][0-9]*\).*#\1#p')"
        ;;
      "$REVIEWS_DIR"/T-*)
        cur="$(printf '%s' "$f" | sed -n 's#^.*/T-\([0-9][0-9]*\)-.*#SPEC-\1#p')"
        ;;
      *) return 1 ;;
    esac
    [ -n "$cur" ] || return 1
    if [ -z "$sp" ]; then sp="$cur"
    elif [ "$sp" != "$cur" ]; then return 1; fi
  done
  [ -n "$sp" ] && printf '%s' "$sp"
}

commit_transition() {
  local msg="$1" scope_spec=""; shift
  scope_spec="$(_infer_scope_spec "$@" || true)"
  if git add -- "$@" && TASKFLOW_CHECK_SPEC="$scope_spec" git commit -q -m "$msg" -- "$@"; then return 0; fi
  if [ "$AGENTIC" = 1 ]; then
    git restore --source=HEAD --staged --worktree -- "$@" ||
      die "Commit fallito e ripristino dei metadati non riuscito."
  fi
  die "Commit dei metadati fallito."
}

# Esegue: sync → $apply (valida+modifica, stampa i file toccati) → commit → push. Ritenta se il push è rifiutato.
# Con PUSH_META=0: solo $apply → commit locale (il lock è il commit, serializzato dal mutex).
transact() {
  local msg="$1" apply="$2" try files
  TRANSACTION_CHANGED=0
  lock
  if [ "$PUSH_META" = 0 ]; then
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
    if [ "${SKIP_CI_META:-1}" = 1 ] && [ "$(git rev-list --count "$REMOTE/$STATE_BRANCH..HEAD" 2>/dev/null || echo 1)" = 0 ]; then
      commit_transition "$msg [skip ci]" $files
    else
      commit_transition "$msg" $files
    fi
    if git push -q "$REMOTE" "HEAD:$STATE_BRANCH" 2>/dev/null; then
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
    awk -F '\t' '$2 !~ /^(specs|tasks|reviews|docs\/retrospettive)\//' | git hash-object --stdin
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
    if [ "$PUSH_CODE" = 1 ]; then lane="refs/remotes/$REMOTE/$lane"; else lane="refs/heads/$lane"; fi
  elif state_split; then
    # Il codice da verificare è quello integrato in BASE_BRANCH, non il ramo di stato.
    if [ "$PUSH_CODE" = 1 ]; then lane="refs/remotes/$REMOTE/$BASE_BRANCH"; else lane="refs/heads/$BASE_BRANCH"; fi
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
      [ "$(fm_get "$sibling" status)" = done ] && [ -z "$(fm_get "$sibling" backport_pending)" ] || all=0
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
    [ "$1" != status ] || [ "$(git rev-parse HEAD)" = "$(git rev-parse "$REMOTE/$STATE_BRANCH")" ] ||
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
  # Una dipendenza in integrating con la PR già unita si chiude prima di controllare il blocco.
  integration_sync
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
  LOCK_HELD=0; rm -rf "$LOCKDIR" || die "Impossibile rilasciare il mutex prima della prova."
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
valid_spec_branch() {
  local branch="$1" checked
  case "$branch" in ''|-*|*@\{*|*[[:space:]]*) return 1 ;; esac
  checked="$(git check-ref-format --branch "$branch" 2>/dev/null)" && [ "$checked" = "$branch" ]
}

# Valori assenti mantengono le regole storiche. Gli elementi della lista sono nomi
# di rami, non revisioni Git; `none` è un valore autonomo, non un elemento.
spec_branch_policy_error() {
  local kind="$1" base="$2" destinations="$3" current rest seen=" "
  case "$kind" in ''|standard|hotfix|standalone|custom) ;;
    *) printf 'spec_type non valido: %s (standard, hotfix, standalone o custom)\n' "$kind"; return 0 ;; esac
  if [ -n "$base" ] && ! valid_spec_branch "$base"; then
    printf 'base_branch non valido: %s\n' "$base"; return 0
  fi
  case "$destinations" in ''|none) return 1 ;; *$'\n'*|*$'\r'*) printf 'merge_into deve stare su una riga.\n'; return 0 ;; esac
  rest="$destinations"
  while :; do
    current="$(printf '%s' "${rest%%,*}" | sed 's/^[[:blank:]]*//; s/[[:blank:]]*$//')"
    if [ "$current" = none ] || ! valid_spec_branch "$current"; then
      printf 'merge_into non valida: indica rami separati da virgola, oppure none.\n'; return 0
    fi
    case "$seen" in *" $current "*) printf 'merge_into: ramo ripetuto: %s\n' "$current"; return 0 ;; esac
    seen="$seen$current "
    case "$rest" in *,*) rest="${rest#*,}" ;; *) break ;; esac
  done
  return 1
}

spec_wizard_answer() {
  local label="$1" default="$2" answer
  printf '%s [%s]: ' "$label" "$default" >&2
  IFS= read -r answer || die "Questionario interrotto: spec non creata."
  printf '%s\n' "${answer:-$default}"
}

_render_spec_template() {
  sed -e "s/{{ID}}/$2/g" -e "s/{{TITLE}}/$(esc "$3")/g" -e "s/{{AUTHOR}}/$(esc "$4")/g" -e "s/{{DATE}}/$5/g" "$1" > "$6"
}

_render_spec_template_stdin() {
  sed -e "s/{{ID}}/$1/g" -e "s/{{TITLE}}/$(esc "$2")/g" -e "s/{{AUTHOR}}/$(esc "$3")/g" -e "s/{{DATE}}/$4/g" > "$5"
}

_write_default_requirements_md() {
  _render_spec_template_stdin "$1" "$2" "$3" "$4" "$5" <<'EOF'
# {{ID}} — {{TITLE}} · Requisiti

> Documento dei requisiti in notazione **EARS** (*Easy Approach to Requirements Syntax*, `SPEC_ENGINE=sdd`).
> Compila i requisiti prima di approvare la fase con `tools/task.sh approve-phase {{ID}} requirements`.
>
> Forme EARS ammesse per ogni criterio `R*.AC*`:
> - **Ubiquitous**: `The system SHALL <azione osservabile>.`
> - **Event-driven**: `WHEN <evento>, the system SHALL <azione osservabile>.`
> - **State-driven**: `WHILE <stato>, the system SHALL <azione osservabile>.`
> - **Optional feature**: `WHERE <condizione/feature>, the system SHALL <azione osservabile>.`
> - **Unwanted behavior**: `IF <condizione anomala>, THEN the system SHALL <azione osservabile>.`

## Contesto e obiettivo
Descrivi brevemente il problema da risolvere, il valore atteso e i destinatari.

## Requisiti funzionali

### R1 — Titolo del requisito funzionale
Breve descrizione dell'intento del requisito `R1`.

- **R1.AC1**: WHEN <evento o input>, the system SHALL <comportamento osservabile>.
  - Acceptance check: `<comando di verifica o prova osservabile>`
- **R1.AC2**: IF <condizione di errore o caso limite>, THEN the system SHALL <comportamento atteso>.
  - Acceptance check: `<comando di verifica o prova osservabile>`

## Requisiti non funzionali

- **NFR1**: The system SHALL <vincolo di performance, sicurezza, compatibilità o affidabilità>.
  - Acceptance check: `<metrica o comando di verifica>`

## Vincoli

- **C1**: <vincolo tecnico, organizzativo, di piattaforma o di retrocompatibilità>.

## Fuori scopo

- <elemento esplicitamente escluso da {{ID}}>
EOF
}

_write_default_design_md() {
  _render_spec_template_stdin "$1" "$2" "$3" "$4" "$5" <<'EOF'
# {{ID}} — {{TITLE}} · Design

> Documento di design tecnico (`SPEC_ENGINE=sdd`).
> Compila le 5 sezioni canoniche prima di approvare la fase con `tools/task.sh approve-phase {{ID}} design`.

## Architettura
Componenti, moduli, file coinvolti, interfacce, flussi di dati e dipendenze.

## Alternative considerate
| Alternativa | Pro | Contro | Esito |
|---|---|---|---|
| Opzione scelta | | | Adottata |
| Alternativa scartata | | | Scartata — motivo |

## Rischi e tradeoff
- **Rischio 1**: impatto e mitigazione prevista.
- **Retrocompatibilità**: comportamento sui progetti e dati esistenti.

## Piano di verifica
- Test automatici previsti (unitari, integrazione, regressione) e comandi esatti di esecuzione.
- Eventuali verifiche manuali o ambienti richiesti.

## Copertura requisiti
| Requisito / AC | Scelta di design / componente | Verifica prevista |
|---|---|---|
| R1.AC1 | | |
| R1.AC2 | | |
| NFR1 | | |
EOF
}

# Primo ID SPEC-NNN libero sullo stato corrente: crea lo stub (e in SDD i documenti di fase) e stampa i file creati.
_new_spec_apply() {
  local n last f author ts spec_dir req_f des_f
  last="$(all_specs | sed -n 's/.*SPEC-\([0-9]*\).*/\1/p' | sort -n | tail -1)"
  if [ -z "$last" ]; then n=000; else n="$(printf '%03d' $((10#$last + 1)))"; fi
  author="$(me)"; ts="$(now)"
  f="$SPECS_DIR/SPEC-$n-$(slug "$NEW_SPEC_TITLE").md"
  _render_spec_template "$SPECS_DIR/_TEMPLATE.md" "SPEC-$n" "$NEW_SPEC_TITLE" "$author" "$ts" "$f"
  [ -z "$NEW_SPEC_KIND" ] || fm_set "$f" spec_type "$NEW_SPEC_KIND"
  [ -z "$NEW_SPEC_BASE" ] || fm_set "$f" base_branch "$NEW_SPEC_BASE"
  [ -z "$NEW_SPEC_DESTINATIONS" ] || fm_set "$f" merge_into "$NEW_SPEC_DESTINATIONS"
  if [ "$NEW_SPEC_ENGINE" = sdd ]; then
    fm_set "$f" spec_engine sdd
    fm_set "$f" phase_requirements draft
    fm_set "$f" phase_design draft
    fm_set "$f" phase_tasks draft
    spec_dir="$SPECS_DIR/SPEC-$n"
    req_f="$spec_dir/requirements.md"
    des_f="$spec_dir/design.md"
    mkdir -p "$spec_dir"
    if [ -f "$SPECS_DIR/_TEMPLATE_REQUIREMENTS.md" ]; then
      _render_spec_template "$SPECS_DIR/_TEMPLATE_REQUIREMENTS.md" "SPEC-$n" "$NEW_SPEC_TITLE" "$author" "$ts" "$req_f"
    else
      _write_default_requirements_md "SPEC-$n" "$NEW_SPEC_TITLE" "$author" "$ts" "$req_f"
    fi
    if [ -f "$SPECS_DIR/_TEMPLATE_DESIGN.md" ]; then
      _render_spec_template "$SPECS_DIR/_TEMPLATE_DESIGN.md" "SPEC-$n" "$NEW_SPEC_TITLE" "$author" "$ts" "$des_f"
    else
      _write_default_design_md "SPEC-$n" "$NEW_SPEC_TITLE" "$author" "$ts" "$des_f"
    fi
    printf '%s\n%s\n%s\n' "$f" "$req_f" "$des_f"
  elif [ "$NEW_SPEC_ENGINE" = walden ]; then
    fm_set "$f" spec_engine walden
    fm_set "$f" walden_feature "$NEW_SPEC_WALDEN_FEATURE"
    fm_set "$f" external_spec ".walden/specs/$NEW_SPEC_WALDEN_FEATURE"
    printf '%s\n' "$f"
  else
    printf '%s\n' "$f"
  fi
}

cmd_new_spec() {
  local usage='Uso: task.sh new-spec "Titolo" [--type standard|hotfix|standalone|custom] [--base <ramo>] [--merge-into <rami|none>] [--legacy] [--walden-feature <slug>] [--wizard]'
  local title="${1:-}" kind="" base="" destinations="" wizard=0 legacy=0 walden_feature="" msg
  [ -n "$title" ] || die "$usage"
  shift
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --wizard) wizard=1; shift ;;
      --legacy) legacy=1; shift ;;
      --walden-feature)
        [ "$#" -ge 2 ] && [ -n "${2:-}" ] && [[ "$2" != --* ]] || die "$usage"
        walden_feature="$2"; shift 2 ;;
      --walden-feature=*)
        walden_feature="${1#--walden-feature=}"
        [ -n "$walden_feature" ] || die "$usage"
        shift ;;
      --type|--base|--merge-into)
        [ "$#" -ge 2 ] && [[ "$2" != --* ]] || die "$usage"
        case "$1" in --type) kind="$2" ;; --base) base="$2" ;; --merge-into) destinations="$2" ;; esac
        shift 2 ;;
      *) die "$usage" ;;
    esac
  done
  if [ "$legacy" = 1 ] && [ -n "$walden_feature" ]; then
    die "Non puoi combinare --legacy e --walden-feature."
  fi
  if [ "$wizard" = 1 ]; then
    kind="$(spec_wizard_answer 'Tipo di spec (standard/hotfix/standalone/custom)' "${kind:-standard}")" || exit 1
    base="$(spec_wizard_answer 'Ramo di partenza' "${base:-$BASE_BRANCH}")" || exit 1
    local target_default="$base"; [ "$kind" != standalone ] || target_default=none
    destinations="$(spec_wizard_answer 'Rami di integrazione (virgole, oppure none)' "${destinations:-$target_default}")" || exit 1
  fi
  if msg="$(spec_branch_policy_error "$kind" "$base" "$destinations")"; then die "$msg"; fi
  NEW_SPEC_TITLE="$title"; NEW_SPEC_KIND="$kind"; NEW_SPEC_BASE="$base"; NEW_SPEC_DESTINATIONS="$destinations"
  NEW_SPEC_ENGINE="$SPEC_ENGINE"
  NEW_SPEC_WALDEN_FEATURE=""
  if [ "$legacy" = 1 ]; then
    NEW_SPEC_ENGINE=legacy
  elif [ -n "$walden_feature" ]; then
    NEW_SPEC_ENGINE=walden
    NEW_SPEC_WALDEN_FEATURE="$walden_feature"
  elif [ "$NEW_SPEC_ENGINE" = walden ]; then
    NEW_SPEC_WALDEN_FEATURE="$(slug "$title")"
  fi
  if [ "$NEW_SPEC_ENGINE" = walden ]; then
    _walden_valid_feature_slug "$NEW_SPEC_WALDEN_FEATURE" ||
      die "Slug feature Walden non valido: '${NEW_SPEC_WALDEN_FEATURE}' (usa lettere, cifre, '.', '_' o '-'; es. --walden-feature mio-slug)."
    if [ -d ".walden/specs/$NEW_SPEC_WALDEN_FEATURE" ]; then
      info "Feature Walden già presente: collego .walden/specs/$NEW_SPEC_WALDEN_FEATURE"
    else
      _walden_require_cli || exit 1
      local w_out
      if ! w_out="$("$WALDEN_BIN" feature init "$NEW_SPEC_WALDEN_FEATURE" 2>&1)"; then
        [ -z "$w_out" ] || printf '%s\n' "$w_out" >&2
        die "walden feature init $NEW_SPEC_WALDEN_FEATURE fallito."
      fi
      [ -d ".walden/specs/$NEW_SPEC_WALDEN_FEATURE" ] ||
        die "walden feature init $NEW_SPEC_WALDEN_FEATURE non ha creato .walden/specs/$NEW_SPEC_WALDEN_FEATURE/."
    fi
  fi
  local created f
  if [ "$PUSH_META" = 1 ]; then
    # Prenotazione atomica: pull → primo ID libero → stub → commit → push; se il push è rifiutato si ricalcola l'ID.
    lock; require_base
    transact "spec: nuova bozza \"$title\"" _new_spec_apply
    created="$(git diff-tree --no-commit-id --name-only -r HEAD)"
  else
    created="$(_new_spec_apply)" || exit 1
  fi
  f="$(printf '%s\n' "$created" | awk -v p="$SPECS_DIR/" '!found && index($0, p)==1 { rest=substr($0, length(p)+1); if (rest !~ /\// && rest ~ /^SPEC-[0-9]+(-.*)?\.md$/) { print; found=1 } }')"
  [ -n "$f" ] || die "Manifest della spec non trovato dopo new-spec."
  local n; n="$(basename "$f" | sed -n 's/^SPEC-\([0-9]*\).*/\1/p')"
  mkdir -p "$TASKS_DIR/SPEC-$n"
  if [ "$NEW_SPEC_ENGINE" = sdd ]; then
    ok "Creata $f (+ $SPECS_DIR/SPEC-$n/requirements.md e $SPECS_DIR/SPEC-$n/design.md) — compila requisiti e design, poi aggiungi i task con: task.sh new-task SPEC-$n \"Titolo\""
  elif [ "$NEW_SPEC_ENGINE" = walden ]; then
    ok "Creata $f (Walden feature: $NEW_SPEC_WALDEN_FEATURE → .walden/specs/$NEW_SPEC_WALDEN_FEATURE) — importa i task con: task.sh sync-walden-tasks SPEC-$n"
  else
    ok "Creata $f — compilala, poi aggiungi i task con: task.sh new-task SPEC-$n \"Titolo\""
  fi
}

# Valore di repo: del nuovo task (T-048-26). Senza REPOS il progetto è mono-repo: nessun campo.
# In un hub con REPOS: --repo esplicito; altrimenti la spec con repo: hub lascia il task all'hub (nessun campo);
# altrimenti l'unico repository dichiarato; con più repository l'indicazione è obbligatoria.
# Stampa il valore (vuoto = nessun campo); l'errore esce su stderr prima che lo stub sia creato.
_new_task_repo_value() {
  local sf="$1" names count
  [ -n "$REPOS" ] || return 0
  names="$(repos_entries | sed 's/=.*//' | paste -sd' ' -)"
  if [ -n "${NEW_TASK_REPO:-}" ]; then printf '%s\n' "$NEW_TASK_REPO"; return 0; fi
  if [ "$(fm_get "$sf" repo)" = "$REPO_HUB" ]; then return 0; fi
  count="$(printf '%s\n' "$names" | wc -w | tr -d ' ')"
  if [ "$count" = 1 ]; then
    echo "→ Repository dedotto da REPOS: $names (usa --repo $REPO_HUB per un task dell'hub)." >&2
    printf '%s\n' "$names"
    return 0
  fi
  echo "✗ $NEW_TASK_SPEC: in un hub con REPOS il task deve dichiarare il repository. Aggiungi --repo <nome> ($names) oppure --repo $REPO_HUB per un task dell'hub." >&2
  return 1
}

# Primo ID T-NNN-NN libero della spec sullo stato corrente: crea lo stub e stampa il file creato.
_new_task_apply() {
  local sf; sf="$(spec_file "$NEW_TASK_SPEC")" || return 1
  local d; for d in $(echo "$NEW_TASK_DEPS" | tr ',' ' '); do task_file "$d" >/dev/null || return 1; done
  local st; st="$(fm_get "$sf" status)"
  [ "$st" = "done" ] && { echo "✗ $NEW_TASK_SPEC è chiusa: apri una nuova spec (amends: $NEW_TASK_SPEC)." >&2; return 1; }
  [ "$st" = "frozen" ] && echo "→ Attenzione: $NEW_TASK_SPEC è congelata. Aggiungi solo task che non cambiano i requisiti." >&2
  local task_repo_value; task_repo_value="$(_new_task_repo_value "$sf")" || return 1
  if [ -n "${NEW_TASK_WALDEN_TASK:-}" ]; then
    local wf; wf="$(fm_get "$sf" walden_feature)"
    [ -n "$wf" ] || { echo "✗ $NEW_TASK_SPEC non ha walden_feature: configurato: impossibile usare --walden-task." >&2; return 1; }
    _walden_valid_feature_slug "$wf" || { echo "✗ $NEW_TASK_SPEC: walden_feature '$wf' non valido." >&2; return 1; }
    [ -f ".walden/specs/$wf/tasks.md" ] || { echo "✗ File .walden/specs/$wf/tasks.md non trovato." >&2; return 1; }
    local walden_files wtf
    walden_files="$(_walden_sync_tasks_py "$NEW_TASK_SPEC" "$wf" "$TASKS_DIR" "$NEW_TASK_WALDEN_TASK" "$NEW_TASK_TITLE" "$NEW_TASK_DEPS" "$(now)")" || return 1
    # Un repo: già scritto sul task Walden resta com'è; altrimenti vale la regola di new-task.
    if [ -n "$task_repo_value" ]; then
      for wtf in $walden_files; do
        [ -n "$(fm_get "$wtf" repo)" ] || fm_set "$wtf" repo "$task_repo_value"
      done
    fi
    [ -z "$walden_files" ] || printf '%s\n' "$walden_files"
    return 0
  fi
  local num="${NEW_TASK_SPEC#SPEC-}" dir="$TASKS_DIR/$NEW_TASK_SPEC" last n
  mkdir -p "$dir"
  last="$(find "$dir" -name "T-$num-*.md" | sed -n "s/.*T-$num-\([0-9][0-9]*\).*/\1/p" | sort -n | tail -1)"
  n="$(printf '%02d' $((10#${last:-0} + 1)))"
  local id="T-$num-$n" f="$dir/T-$num-$n-$(slug "$NEW_TASK_TITLE").md"
  sed -e "s/{{ID}}/$id/g" -e "s/{{SPEC}}/$NEW_TASK_SPEC/g" -e "s/{{TITLE}}/$(esc "$NEW_TASK_TITLE")/g" -e "s/{{DEPS}}/$NEW_TASK_DEPS/g" -e "s/{{DATE}}/$(now)/g" "$TASKS_DIR/_TEMPLATE.md" > "$f"
  [ -z "${NEW_TASK_COVERS:-}" ] || fm_set "$f" covers "$NEW_TASK_COVERS"
  [ -z "$task_repo_value" ] || fm_set "$f" repo "$task_repo_value"
  echo "$f"
}

cmd_new_task() {
  local usage='Uso: task.sh new-task SPEC-NNN "Titolo" [--depends T-..,T-..] [--covers "R1.AC1, R1.AC2"] [--walden-task <leaf-id>] [--repo <nome|hub>]'
  local spec="${1:-}" title="${2:-}" deps="" covers="" walden_task="" repo=""
  [ "$#" -ge 2 ] && [ -n "$spec" ] && [ -n "$title" ] || die "$usage"
  shift 2
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --depends)
        [ "$#" -ge 2 ] && [[ "${2:-}" != --* ]] || die "$usage"
        deps="$2"; shift 2 ;;
      --depends=*)
        deps="${1#--depends=}"; shift ;;
      --covers)
        [ "$#" -ge 2 ] && [[ "${2:-}" != --* ]] || die "$usage"
        case "$2" in *$'\n'*|*$'\r'*) die "Il valore di --covers deve stare su una riga." ;; esac
        covers="$(printf '%s' "$2" | tr ',' '\n' | awk '{gsub(/^[ \t]+|[ \t]+$/,""); if(length($0)) { printf "%s%s", (n++ ? ", " : ""), $0 }}')"
        [ -n "$covers" ] || die "Indica almeno un AC dopo --covers."
        shift 2 ;;
      --walden-task)
        [ "$#" -ge 2 ] && [ -n "${2:-}" ] && [[ "$2" != --* ]] || die "$usage"
        walden_task="$2"; shift 2 ;;
      --walden-task=*)
        walden_task="${1#--walden-task=}"
        [ -n "$walden_task" ] || die "$usage"
        shift ;;
      --repo)
        [ "$#" -ge 2 ] && [ -n "${2:-}" ] && [[ "$2" != --* ]] || die "--repo richiede il nome di un repository di REPOS oppure $REPO_HUB. $usage"
        repo="$2"; shift 2 ;;
      --repo=*)
        repo="${1#--repo=}"
        [ -n "$repo" ] || die "--repo richiede il nome di un repository di REPOS oppure $REPO_HUB. $usage"
        shift ;;
      *) die "$usage" ;;
    esac
  done
  if [ -n "$repo" ]; then
    [ -n "$REPOS" ] || die "--repo vale solo in un hub con REPOS (.taskflow): questo progetto è mono-repo."
    [ "$repo" = "$REPO_HUB" ] || repo_declared "$repo" ||
      die "--repo $repo: repository non dichiarato in REPOS (dichiarati: $(repos_entries | sed 's/=.*//' | paste -sd' ' -), oppure $REPO_HUB)."
  fi
  NEW_TASK_SPEC="$spec"; NEW_TASK_TITLE="$title"; NEW_TASK_DEPS="$deps"; NEW_TASK_COVERS="$covers"; NEW_TASK_WALDEN_TASK="$walden_task"; NEW_TASK_REPO="$repo"
  local f=""
  if [ "$PUSH_META" = 1 ]; then
    # Prenotazione atomica: pull → primo ID libero → stub → commit → push; se il push è rifiutato si ricalcola l'ID.
    lock; require_base
    transact "task($spec): nuovo task \"$title\"" _new_task_apply
    if [ "${TRANSACTION_CHANGED:-0}" = 1 ]; then
      f="$(git diff-tree --no-commit-id --name-only -r HEAD | head -1)"
    fi
  else
    f="$(_new_task_apply)" || exit 1
  fi
  if [ -n "$f" ]; then
    ok "Creato $f"
  else
    ok "$spec: task Walden $walden_task già sincronizzato (nessuna modifica)."
  fi
}

# Ambiente richiesto (SPEC-003): capacità che un task può dichiarare in requires:.
# Catalogo di base, più le sonde del progetto in tools/probes/ e tools/probes.local/ (<nome>.sh).
CAPABILITIES="git python3 node android-sdk android-emulator adb-device xcode ios-simulator godot4 gh glab herdr walden"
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
spec_is_editable() { case "$1" in draft|parked) return 0 ;; *) return 1 ;; esac; }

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

spec_merge_targets() { fm_get "$1" merge_into | tr -d ' \t'; }

# Risoluzione per-task di base_branch e merge_into (SPEC-035 RF-2):
# Restituisce il nome del repo fratello del task $1, oppure vuoto se il task è dell'hub (repo vuoto o 'hub').
task_repo() {
  local r; r="$(fm_get "$1" repo)"
  [ "$r" = "$REPO_HUB" ] && r=""
  printf '%s' "$r"
}

# override esplicito sul task > politica da spec_type + chiavi _<repo> > campi della spec.
# Senza repo: mantiene il comportamento esistente della spec.
task_effective_base_branch() {
  local tf="$1" tbase sf sbase repo stype rel dev
  tbase="$(fm_get "$tf" base_branch)"
  if [ -n "$tbase" ]; then printf '%s\n' "$tbase"; return 0; fi
  sf="$(spec_file "$(fm_get "$tf" spec)")" || return 1
  sbase="$(fm_get "$sf" base_branch)"
  repo="$(task_repo "$tf")"
  if [ -z "$repo" ]; then
    printf '%s\n' "$sbase"
    return 0
  fi
  stype="$(fm_get "$sf" spec_type)"
  case "$stype" in
    hotfix)
      rel="$(repo_branch_release "$repo")"
      if [ -n "$rel" ]; then printf '%s\n' "$rel"
      elif [ -n "$sbase" ]; then printf '%s\n' "$sbase"
      else repo_base_branch "$repo"; fi
      ;;
    standard)
      if [ -n "$sbase" ]; then printf '%s\n' "$sbase"
      else
        dev="$(repo_branch_dev "$repo")"
        printf '%s\n' "${dev:-$(repo_base_branch "$repo")}"
      fi
      ;;
    *)
      if [ -n "$sbase" ]; then printf '%s\n' "$sbase"
      else repo_base_branch "$repo"; fi
      ;;
  esac
}

task_effective_merge_targets() {
  local tf="$1" tmerge sf smerge repo stype hmerge rel dev v
  tmerge="$(fm_get "$tf" merge_into | tr -d ' \t')"
  if [ -n "$tmerge" ]; then printf '%s\n' "$tmerge"; return 0; fi
  sf="$(spec_file "$(fm_get "$tf" spec)")" || return 1
  smerge="$(spec_merge_targets "$sf")"
  repo="$(task_repo "$tf")"
  if [ -z "$repo" ]; then
    printf '%s\n' "$smerge"
    return 0
  fi
  stype="$(fm_get "$sf" spec_type)"
  case "$stype" in
    hotfix)
      v="HOTFIX_MERGE_INTO_$repo"; hmerge="$(printf '%s' "${!v:-}" | tr -d ' \t')"
      if [ -n "$hmerge" ]; then
        printf '%s\n' "$hmerge"
      else
        v="BRANCH_RELEASE_$repo"; rel="${!v:-}"
        if [ -n "$rel" ]; then
          dev="$(repo_branch_dev "$repo")"
          if [ -n "$dev" ] && [ "$dev" != "$rel" ]; then
            printf '%s,%s\n' "$rel" "$dev"
          else
            printf '%s\n' "$rel"
          fi
        else
          hmerge="$(repo_hotfix_merge_into "$repo" | tr -d ' \t')"
          if [ -n "$hmerge" ]; then
            printf '%s\n' "$hmerge"
          else
            rel="$(repo_branch_release "$repo")"
            if [ -n "$rel" ]; then
              dev="$(repo_branch_dev "$repo")"
              if [ -n "$dev" ] && [ "$dev" != "$rel" ]; then
                printf '%s,%s\n' "$rel" "$dev"
              else
                printf '%s\n' "$rel"
              fi
            else
              printf '%s\n' "$smerge"
            fi
          fi
        fi
      fi
      ;;
    standard)
      if [ -n "$smerge" ]; then
        printf '%s\n' "$smerge"
      else
        dev="$(repo_branch_dev "$repo")"
        printf '%s\n' "${dev:-$(repo_base_branch "$repo")}"
      fi
      ;;
    *)
      printf '%s\n' "$smerge"
      ;;
  esac
}

task_primary_target() {
  local targets
  targets="$(task_effective_merge_targets "$1")" || return 1
  printf '%s\n' "${targets%%,*}"
}

# La base da registrare in deliver è quella dell'integrazione primaria. Una
# spec standalone è revisionata rispetto al suo ramo di partenza, se esplicito.
task_integration_tip() {
  local tf="$1" lane="$2" target
  target="$(task_primary_target "$tf")" || return 1
  if [ "$target" = none ]; then
    target="$(task_effective_base_branch "$tf")" || return 1
  fi
  if [ -z "$target" ]; then integration_tip "$lane"; return; fi
  valid_spec_branch "$target" || die "Ramo di integrazione non valido: $target"
  worktree_spec_base_tip "${CODE_DIR:-$ROOT}" "$target"
}

init_backports() {
  local tf="$1" targets
  targets="$(task_effective_merge_targets "$tf")" || return 1
  case "$targets" in *,*) fm_set "$tf" backport_pending "${targets#*,}" ;; esac
}

integration_tip() {
  local lane="$1"
  # Repo fratello (SPEC-015 RF-3): il codice si integra nel suo ramo base; niente corsie.
  if [ -n "$CODE_REPO" ]; then repo_base_tip "$CODE_DIR" "$CODE_REPO"; return; fi
  if [ -z "$lane" ]; then code_tip; return; fi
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

# Il merge vive in una worktree temporanea. Anche un conflitto o un hook
# fallito lascia intatti il checkout di controllo e il ramo di corsia.
_lane_sync_merge() (
  local lane="$1" previous="$2" source="$3"
  stage="$(mktemp -d "${TMPDIR:-/tmp}/taskflow-sync.XXXXXXXX")" || return 1
  trap '
    if [ -d "$stage/lane" ]; then git worktree remove --force "$stage/lane" >&2; fi
    rmdir "$stage" 2>/dev/null || true
  ' EXIT
  git worktree add -q --detach "$stage/lane" "$previous" >&2 || return 1
  git -C "$stage/lane" merge -q --ff --no-edit -m "lane-sync: integra $BASE_BRANCH in $lane" "$source" >&2 ||
    die "$lane: merge non riuscito. Risolvi i conflitti nella corsia e riprova."
  git -C "$stage/lane" rev-parse HEAD
)

cmd_lane_sync() {
  local id="${1:-}" spec lane source previous result
  [ "$#" = 1 ] && [[ "$id" =~ ^SPEC-[0-9]+$ ]] || die "Uso: task.sh lane-sync SPEC-NNN"
  require_no_lane_split
  lock; require_base; require_clean
  require_operator orchestratore
  source="$(git rev-parse HEAD)"
  if [ "$PUSH" = 1 ]; then
    git fetch -q "$REMOTE" "refs/heads/$BASE_BRANCH:refs/remotes/$REMOTE/$BASE_BRANCH" ||
      die "Il ramo $BASE_BRANCH non è disponibile sul remoto."
    source="$(git rev-parse "refs/remotes/$REMOTE/$BASE_BRANCH")"
    [ "$source" = "$(git rev-parse HEAD)" ] ||
      die "Aggiorna il checkout locale di $BASE_BRANCH prima di sincronizzare la corsia."
  fi
  spec="$(spec_file "$id")" || return 1
  lane="$(spec_lane "$spec")" || return 1
  [ -n "$lane" ] || die "$id appartiene alla corsia corrente."
  previous="$(integration_tip "$lane")" || return 1
  if git merge-base --is-ancestor "$source" "$previous"; then
    ok "$lane è già allineato a $BASE_BRANCH."
    return
  fi
  if [ "$PUSH" = 0 ] && git worktree list --porcelain | grep -Fxq "branch refs/heads/$lane"; then
    die "Libera il checkout della corsia prima di aggiornare $lane."
  fi
  result="$(_lane_sync_merge "$lane" "$previous" "$source")" || return 1
  if [ "$PUSH" = 1 ]; then
    git push -q --force-with-lease="refs/heads/$lane:$previous" "$REMOTE" "$result:refs/heads/$lane" ||
      die "$lane: pubblicazione rifiutata. Ricontrolla la corsia e riprova."
  else
    git update-ref "refs/heads/$lane" "$result" "$previous" ||
      die "$lane è cambiato durante il merge. Riprova."
  fi
  ok "$lane sincronizzato con $BASE_BRANCH a $result."
}

# Tutti i commit sono preparati in checkout temporanei prima di spostare riferimenti.
_promote_commit() {
  local checkout="$1" base="$2" lane_tip="$3" spec="$4" destination="$5"
  git worktree add -q --detach "$checkout" "$base" >&2 || return 1
  (
    cd "$checkout" || exit 1
    if [ -n "$lane_tip" ]; then
      git merge -q --no-ff --no-commit "$lane_tip" >&2 ||
        die "Conflitto nella promozione verso $destination."
      git rev-parse -q --verify MERGE_HEAD >/dev/null ||
        die "La corsia è già contenuta in $destination."
    fi
    [ "$(fm_get "$spec" status)" = ready ] ||
      die "I metadati della spec sul merge non consentono la promozione."
    fm_set "$spec" target corrente
    fm_set "$spec" status done
    {
      printf '\n## Promozione\n'
      printf -- '- %s — %s — promote %s verso %s\n' "$(now)" "$(me)" "$(fm_get "$spec" lane_branch)" "$destination"
    } >> "$spec"
    git add -- "$spec" && git commit -qm "promote $(fm_get "$spec" id) verso $destination" >&2 &&
      git rev-parse HEAD
  )
}

_promote_publish() (
  local spec="$1" lane="$2" lane_tip="$3" base_tip="$4" into="$5" into_tip="$6"
  local result control
  stage="$(mktemp -d "${TMPDIR:-/tmp}/taskflow-promote.XXXXXXXX")" || return 1
  trap '
    for checkout in "$stage/target" "$stage/control"; do
      if [ -d "$checkout" ]; then git worktree remove --force "$checkout" >&2; fi
    done
    rmdir "$stage" 2>/dev/null || true
  ' EXIT
  result="$(_promote_commit "$stage/target" "$into_tip" "$lane_tip" "$spec" "$into")" || return 1
  control="$result"
  if [ "$into" != "$BASE_BRANCH" ]; then
    control="$(_promote_commit "$stage/control" "$base_tip" "" "$spec" "$into")" || return 1
  fi
  if [ "$PUSH" = 1 ]; then
    [ "$(published_commit "$lane")" = "$lane_tip" ] ||
      die "$lane è cambiato durante la promozione. Riprova."
    local updates=("$control:refs/heads/$BASE_BRANCH")
    local leases=("--force-with-lease=refs/heads/$BASE_BRANCH:$base_tip")
    if [ "$into" != "$BASE_BRANCH" ]; then
      updates+=("$result:refs/heads/$into")
      leases+=("--force-with-lease=refs/heads/$into:$into_tip")
    fi
    git push -q --atomic "${leases[@]}" "$REMOTE" "${updates[@]}" ||
      die "Pubblicazione della promozione rifiutata. Controlla i rami e riprova."
    git merge -q --ff-only "$control" ||
      die "Promozione pubblicata. Riallinea il checkout locale di $BASE_BRANCH."
  else
    {
      printf 'verify refs/heads/%s %s\n' "$lane" "$lane_tip"
      printf 'update refs/heads/%s %s %s\n' "$BASE_BRANCH" "$control" "$base_tip"
      if [ "$into" != "$BASE_BRANCH" ]; then
        printf 'update refs/heads/%s %s %s\n' "$into" "$result" "$into_tip"
      fi
    } | git update-ref --stdin ||
      die "Un ramo è cambiato durante la promozione. Riprova."
    git read-tree -u -m "$base_tip" "$control" ||
      die "Promozione pubblicata nei riferimenti locali. Riallinea il checkout di $BASE_BRANCH."
  fi
  ok "$(fm_get "$spec" id) promossa in $into a $result."
)

cmd_promote() {
  local id="${1:-}" into="${3:-}" spec lane lane_tip base_tip into_tip actor task count=0
  [ "$#" = 3 ] && [[ "$id" =~ ^SPEC-[0-9]+$ ]] && [ "$2" = --into ] ||
    die "Uso: task.sh promote SPEC-NNN --into $BASE_BRANCH|release/<versione>"
  case "$into" in "$BASE_BRANCH"|release/?*) ;; *) die "Destinazione di promozione non valida: $into." ;; esac
  require_no_lane_split
  [ "$into" != main ] && git check-ref-format --branch "$into" >/dev/null ||
    die "Destinazione di promozione non valida: $into."
  lock; require_base; require_clean
  actor="$(me)"
  case "$actor" in ""|*/*|*[[:cntrl:]]*) die "La promozione richiede una persona senza /agente." ;; esac
  require_operator persona
  base_tip="$(git rev-parse HEAD)"
  if [ "$PUSH" = 1 ]; then
    [ "$(integration_tip "$BASE_BRANCH")" = "$base_tip" ] ||
      die "Aggiorna il checkout locale di $BASE_BRANCH prima della promozione."
  fi
  spec="$(spec_file "$id")" || return 1
  lane="$(spec_lane "$spec")" || return 1
  [ -n "$lane" ] || die "$id appartiene alla corsia corrente."
  for task in "$TASKS_DIR/$id"/T-*.md; do
    [ -f "$task" ] || continue
    count=$((count + 1))
    [ "$(fm_get "$task" status)" = done ] || die "$(fm_get "$task" id) deve essere done prima della promozione."
  done
  [ "$count" -gt 0 ] && [ "$(fm_get "$spec" status)" = ready ] ||
    die "$id deve avere tutti i task chiusi e lo stato ready."
  lane_tip="$(integration_tip "$lane")" || return 1
  git merge-base --is-ancestor "$base_tip" "$lane_tip" ||
    die "$lane è indietro rispetto a $BASE_BRANCH. Usa lane-sync $id."
  into_tip="$base_tip"
  if [ "$into" != "$BASE_BRANCH" ]; then
    if [ "$PUSH" = 0 ] && git worktree list --porcelain | grep -Fxq "branch refs/heads/$into"; then
      die "Libera il checkout di $into prima della promozione."
    fi
    into_tip="$(integration_tip "$into")" || return 1
  fi
  _promote_publish "$spec" "$lane" "$lane_tip" "$base_tip" "$into" "$into_tip"
}

# ---------- SDD: validazione, approvazione fasi e gate (SPEC-042) ----------
spec_is_sdd() {
  local sf="$1" id eng
  [ -f "$sf" ] || return 1
  eng="$(fm_get "$sf" spec_engine)"
  [ "$eng" = sdd ] && return 0
  [ "$eng" != walden ] || return 1
  [ -z "$(fm_get "$sf" walden_feature)" ] || return 1
  id="$(fm_get "$sf" id)"
  [ -n "$id" ] && [ -d "$SPECS_DIR/$id" ]
}

_spec_log_line() {
  local sf="$1" msg="$2"
  if ! grep -qE '^##[[:space:]]+Log[[:space:]]*$' "$sf"; then
    printf '\n## Log\n' >> "$sf"
  fi
  log_line "$sf" "$msg"
}

_sdd_validate_py() {
  local spec_id="$1" sf="$2" specs_dir="$3" tasks_dir="$4" mode="$5" fmt="$6"
  command -v python3 >/dev/null 2>&1 || die "La validazione SDD richiede python3."
  python3 - "$spec_id" "$sf" "$specs_dir" "$tasks_dir" "$mode" "$fmt" <<'PYSDD'
import json
import re
import sys
from pathlib import Path

spec_id, manifest_str, specs_dir_str, tasks_dir_str, mode, fmt = sys.argv[1:]
manifest_path = Path(manifest_str) if manifest_str else None
specs_dir = Path(specs_dir_str)
tasks_dir = Path(tasks_dir_str)

CANONICAL_SECTIONS = [
    "Architettura",
    "Alternative considerate",
    "Rischi e tradeoff",
    "Piano di verifica",
    "Copertura requisiti",
]

AC_LINE_RE = re.compile(
    r"^(\s*)[-*+]\s+(?:\*\*|`)?(R\d+\.AC\d+)(?:(?:\*\*|`)?\s*[:—–-]|:\*\*)\s*(.*)$"
)
ACCEPTANCE_CHECK_RE = re.compile(
    r"^\s*(?:[-*+]\s+)?(?:\*\*)?Acceptance\s+check(?:\*\*)?\s*:\s*(?:\*\*)?\s*(.*?)\s*$",
    re.IGNORECASE,
)
EARS_PATTERNS = (
    ("ubiquitous", re.compile(
        r"^the\s+system\s+SHALL\s+(?=.*\w)\S.*$", re.IGNORECASE
    )),
    ("event-driven", re.compile(
        r"^WHEN\s+[^\s,](?:.*?[^\s,])?,\s*the\s+system\s+SHALL\s+(?=.*\w)\S.*$", re.IGNORECASE
    )),
    ("state-driven", re.compile(
        r"^WHILE\s+[^\s,](?:.*?[^\s,])?,\s*the\s+system\s+SHALL\s+(?=.*\w)\S.*$", re.IGNORECASE
    )),
    ("optional-feature", re.compile(
        r"^WHERE\s+[^\s,](?:.*?[^\s,])?,\s*the\s+system\s+SHALL\s+(?=.*\w)\S.*$", re.IGNORECASE
    )),
    ("unwanted-behavior", re.compile(
        r"^IF\s+[^\s,](?:.*?[^\s,])?,\s*THEN,?\s+the\s+system\s+SHALL\s+(?=.*\w)\S.*$", re.IGNORECASE
    )),
)
HEADING_RE = re.compile(r"^(#{1,6})\s+(.+?)\s*#*\s*$")
TABLE_SEP_RE = re.compile(r"^\s*\|?(?:\s*:?-{3,}:?\s*\|)+\s*:?-{3,}:?\s*\|?\s*$")


def parse_frontmatter(path):
    fm = {}
    covers = []
    if not path or not path.is_file():
        return fm, covers
    lines = path.read_text(encoding="utf-8", errors="replace").splitlines()
    if not lines or lines[0].strip() != "---":
        return fm, covers
    i = 1
    while i < len(lines):
        line = lines[i]
        if line.strip() == "---":
            break
        if ":" in line and not line[0].isspace():
            key, val = line.split(":", 1)
            key = key.strip()
            val = val.strip()
            if key not in fm:
                fm[key] = val
            if key == "covers":
                if val:
                    cleaned = val.strip()
                    if cleaned.startswith("[") and cleaned.endswith("]"):
                        cleaned = cleaned[1:-1]
                    for part in re.split(r"[,\s]+", cleaned):
                        tok = part.strip().strip("'\"")
                        if tok:
                            covers.append(tok)
                else:
                    j = i + 1
                    while j < len(lines) and lines[j].strip() != "---":
                        m = re.match(r"^\s+-\s+(.+?)\s*$", lines[j])
                        if not m:
                            break
                        tok = m.group(1).strip().strip("'\"")
                        if tok:
                            covers.append(tok)
                        j += 1
                    i = j - 1
        i += 1
    return fm, covers


def match_ears(text):
    t = text.strip()
    for name, pat in EARS_PATTERNS:
        if pat.match(t):
            return name
    return None


def validate_requirements(req_path):
    errors = []
    acs = []
    duplicates = []
    seen = set()
    rel = f"specs/{spec_id}/requirements.md"
    if not req_path.is_file():
        errors.append(f"[requirements] file mancante: {rel}")
        return {"ok": False, "file": rel, "acs": [], "duplicates": [], "errors": errors}
    raw = req_path.read_text(encoding="utf-8", errors="replace")
    if not raw.strip():
        errors.append(f"[requirements] file vuoto: {rel}")
        return {"ok": False, "file": rel, "acs": [], "duplicates": [], "errors": errors}

    in_fence = False
    fence_char = ""
    current = None
    records = []

    def close_current():
        nonlocal current
        if current is not None:
            records.append(current)
            current = None

    for lineno, line in enumerate(raw.splitlines(), 1):
        stripped = line.strip()
        fm_fence = re.match(r"^(`{3,}|~{3,})", stripped)
        if fm_fence:
            ch = fm_fence.group(1)[0]
            if not in_fence:
                in_fence = True
                fence_char = ch
            elif ch == fence_char:
                in_fence = False
                fence_char = ""
            continue
        if in_fence:
            continue
        if stripped.startswith(">"):
            continue

        m_ac = AC_LINE_RE.match(line)
        if m_ac:
            close_current()
            indent = len(m_ac.group(1).expandtabs(2))
            ac_id = m_ac.group(2)
            text = m_ac.group(3).strip()
            current = {
                "id": ac_id,
                "line": lineno,
                "indent": indent,
                "text": text,
                "acceptance_check": "",
            }
            continue

        if current is not None:
            m_chk = ACCEPTANCE_CHECK_RE.match(line)
            if m_chk:
                val = m_chk.group(1).strip().strip("`").strip()
                if val:
                    current["acceptance_check"] = val
                continue
            if not stripped:
                continue
            if HEADING_RE.match(line):
                close_current()
                continue
            m_bullet = re.match(r"^(\s*)[-*+]\s+", line)
            if m_bullet:
                b_indent = len(m_bullet.group(1).expandtabs(2))
                if b_indent <= current["indent"]:
                    close_current()
                continue
            # Continuation line for wrapped EARS sentence
            l_indent = len(line) - len(line.lstrip(" \t"))
            if l_indent > current["indent"] and not current["acceptance_check"]:
                current["text"] = (current["text"] + " " + stripped).strip()
                continue
            close_current()

    close_current()

    if not records:
        errors.append(f"[requirements] nessun criterio R*.AC* trovato in {rel}")
    for rec in records:
        ac_id = rec["id"]
        if ac_id in seen:
            if ac_id not in duplicates:
                duplicates.append(ac_id)
            errors.append(f"[requirements] ID AC duplicato: {ac_id} (riga {rec['line']})")
        else:
            seen.add(ac_id)
            acs.append(ac_id)
        if not match_ears(rec["text"]):
            errors.append(
                f"[requirements] {ac_id} (riga {rec['line']}): sintassi EARS non riconosciuta "
                "(attese: 'The system SHALL ...', 'WHEN ..., the system SHALL ...', "
                "'WHILE ..., the system SHALL ...', 'WHERE ..., the system SHALL ...', "
                "'IF ..., THEN the system SHALL ...')"
            )
        if not rec["acceptance_check"]:
            errors.append(
                f"[requirements] {ac_id} (riga {rec['line']}): manca 'Acceptance check:' associato (o valore vuoto)"
            )

    return {
        "ok": len(errors) == 0,
        "file": rel,
        "acs": acs,
        "duplicates": duplicates,
        "errors": errors,
    }


def normalize_heading(title):
    t = re.sub(r"^\d+(?:\.\d+)*[.)]?\s+", "", title.strip())
    t = re.sub(r"\s+", " ", t)
    return t.lower()


def validate_design(des_path, req_acs, strict_coverage=True):
    errors = []
    rel = f"specs/{spec_id}/design.md"
    if not des_path.is_file():
        errors.append(f"[design] file mancante: {rel}")
        return {
            "ok": False,
            "file": rel,
            "sections": [],
            "missing_sections": list(CANONICAL_SECTIONS),
            "covered_in_design": [],
            "errors": errors,
        }
    raw = des_path.read_text(encoding="utf-8", errors="replace")
    if not raw.strip():
        errors.append(f"[design] file vuoto: {rel}")
        return {
            "ok": False,
            "file": rel,
            "sections": [],
            "missing_sections": list(CANONICAL_SECTIONS),
            "covered_in_design": [],
            "errors": errors,
        }

    in_fence = False
    fence_char = ""
    canonical_map = {s.lower(): s for s in CANONICAL_SECTIONS}
    section_lines = {}
    found_order = []
    active_key = None
    active_level = 0

    for line in raw.splitlines():
        stripped = line.strip()
        fm_fence = re.match(r"^(`{3,}|~{3,})", stripped)
        if fm_fence:
            ch = fm_fence.group(1)[0]
            if not in_fence:
                in_fence = True
                fence_char = ch
            elif ch == fence_char:
                in_fence = False
                fence_char = ""
            if active_key is not None:
                section_lines[active_key].append(line)
            continue
        if in_fence:
            if active_key is not None:
                section_lines[active_key].append(line)
            continue
        m_h = HEADING_RE.match(line)
        if m_h:
            level = len(m_h.group(1))
            norm = normalize_heading(m_h.group(2))
            if norm in canonical_map:
                cname = canonical_map[norm]
                if cname not in section_lines:
                    section_lines[cname] = []
                    found_order.append(cname)
                active_key = cname
                active_level = level
                continue
            elif active_key is not None and level <= active_level:
                active_key = None
                active_level = 0
        if active_key is not None:
            section_lines[active_key].append(line)

    missing_sections = [s for s in CANONICAL_SECTIONS if s not in section_lines]
    for ms in missing_sections:
        errors.append(f"[design] sezione canonica mancante: '{ms}'")

    covered_in_design = []
    if "Copertura requisiti" in section_lines:
        cov_lines = section_lines["Copertura requisiti"]
        data_rows = []
        i = 0
        has_table = False
        while i < len(cov_lines):
            if "|" in cov_lines[i] and i + 1 < len(cov_lines) and TABLE_SEP_RE.match(cov_lines[i + 1]):
                has_table = True
                j = i + 2
                while j < len(cov_lines) and "|" in cov_lines[j] and cov_lines[j].strip():
                    data_rows.append(cov_lines[j])
                    j += 1
                i = j
            else:
                i += 1
        if not has_table or not data_rows:
            errors.append(
                "[design] sezione 'Copertura requisiti' priva di tabella Markdown con righe di copertura"
            )
        else:
            table_acs = set()
            table_reqs = set()
            table_nfrs = set()
            for row in data_rows:
                table_acs.update(re.findall(r"\bR\d+\.AC\d+\b", row))
                table_reqs.update(re.findall(r"\bR\d+\b(?!\.AC\d+)", row))
                table_nfrs.update(re.findall(r"\bNFR\d+\b", row))
            if not table_acs and not table_reqs and not table_nfrs:
                errors.append(
                    "[design] tabella 'Copertura requisiti' non cita alcun requisito o AC (es. R1.AC1)"
                )
            else:
                if req_acs:
                    missing_ac = []
                    for ac in req_acs:
                        parent_r = ac.split(".", 1)[0]
                        if ac in table_acs or parent_r in table_reqs:
                            covered_in_design.append(ac)
                        else:
                            missing_ac.append(ac)
                    if strict_coverage and missing_ac:
                        errors.append(
                            f"[design] tabella 'Copertura requisiti' non cita i seguenti AC: {', '.join(missing_ac)}"
                        )
                else:
                    covered_in_design = sorted(table_acs | table_reqs | table_nfrs)

    return {
        "ok": len(errors) == 0,
        "file": rel,
        "sections": found_order,
        "missing_sections": missing_sections,
        "covered_in_design": covered_in_design,
        "errors": errors,
    }


def validate_tasks(req_acs, require_tasks=False, require_full_coverage=False):
    errors = []
    tdir = tasks_dir / spec_id
    tfiles = sorted(tdir.glob("T-*.md")) if tdir.is_dir() else []
    req_set = set(req_acs)
    covered_set = set()
    unknown_covers = []
    task_map = {}

    for tf in tfiles:
        tfm, covers = parse_frontmatter(tf)
        tid = tfm.get("id") or tf.stem
        task_map[tid] = covers
        for c in covers:
            if c in req_set:
                covered_set.add(c)
            else:
                unknown_covers.append({"task": tid, "ac": c})
                errors.append(
                    f"[tasks] {tid}: covers '{c}' non corrisponde ad alcun AC in specs/{spec_id}/requirements.md"
                )

    if require_tasks and not tfiles:
        errors.append(f"[tasks] nessun task T-*.md presente in tasks/{spec_id}/")

    covered_acs = [ac for ac in req_acs if ac in covered_set]
    uncovered_acs = [ac for ac in req_acs if ac not in covered_set]

    if require_full_coverage and req_acs and uncovered_acs:
        errors.append(
            f"[tasks] AC non coperti dal campo covers: dei task: {', '.join(uncovered_acs)}"
        )

    return {
        "ok": len(errors) == 0,
        "task_count": len(tfiles),
        "tasks": task_map,
        "covered_acs": covered_acs,
        "uncovered_acs": uncovered_acs,
        "unknown_covers": unknown_covers,
        "errors": errors,
    }


def validate_phase_metadata(fm):
    errors = []
    allowed = ("", "draft", "approved")
    pr = fm.get("phase_requirements", "")
    pd = fm.get("phase_design", "")
    pt = fm.get("phase_tasks", "")
    for key, val in (("phase_requirements", pr), ("phase_design", pd), ("phase_tasks", pt)):
        if val not in allowed:
            errors.append(f"[manifest] {key} '{val}' non valido (atteso: draft o approved)")
    if pd == "approved" and pr != "approved":
        errors.append("[manifest] phase_design è approved ma phase_requirements non è approved")
    if pt == "approved" and (pd != "approved" or pr != "approved"):
        errors.append("[manifest] phase_tasks è approved ma requirements/design non sono approved")
    return errors, pr, pd, pt


manifest_fm, _ = parse_frontmatter(manifest_path) if manifest_path else ({}, [])
spec_status = manifest_fm.get("status", "")
spec_engine = manifest_fm.get("spec_engine", "") or ("sdd" if (specs_dir / spec_id).is_dir() else "legacy")
sdd_skipped = manifest_fm.get("sdd_check_skipped", "")
meta_errors, pr, pd, pt = validate_phase_metadata(manifest_fm)

req_path = specs_dir / spec_id / "requirements.md"
des_path = specs_dir / spec_id / "design.md"

all_errors = []
phases_out = {}

if mode == "check":
    all_errors.extend(meta_errors)
    active = spec_status not in ("done", "parked")
    skip_frozen = spec_status in ("frozen", "ready") and bool(sdd_skipped)
    if active and not skip_frozen:
        req_res = validate_requirements(req_path)
        req_res["status"] = pr or "draft"
        strict_des = (pd == "approved") or (spec_status in ("frozen", "ready"))
        des_res = validate_design(des_path, req_res["acs"], strict_coverage=strict_des)
        des_res["status"] = pd or "draft"
        req_tasks = (pt == "approved") or (spec_status in ("frozen", "ready"))
        req_cov = spec_status in ("frozen", "ready")
        tsk_res = validate_tasks(req_res["acs"], require_tasks=req_tasks, require_full_coverage=req_cov)
        tsk_res["status"] = pt or "draft"
        phases_out = {"requirements": req_res, "design": des_res, "tasks": tsk_res}
        all_errors.extend(req_res["errors"])
        all_errors.extend(des_res["errors"])
        all_errors.extend(tsk_res["errors"])
        if spec_status in ("frozen", "ready"):
            for pname, pval in (("requirements", pr), ("design", pd), ("tasks", pt)):
                if pval != "approved":
                    all_errors.append(f"[manifest] spec {spec_status} ma phase_{pname} non è approved (valore: '{pval or 'mancante'}')")
elif mode == "requirements":
    req_res = validate_requirements(req_path)
    req_res["status"] = pr or "draft"
    phases_out = {"requirements": req_res}
    all_errors.extend(req_res["errors"])
elif mode == "design":
    req_res = validate_requirements(req_path)
    req_res["status"] = pr or "draft"
    des_res = validate_design(des_path, req_res["acs"], strict_coverage=True)
    des_res["status"] = pd or "draft"
    phases_out = {"requirements": req_res, "design": des_res}
    all_errors.extend(req_res["errors"])
    all_errors.extend(des_res["errors"])
elif mode == "tasks":
    req_res = validate_requirements(req_path)
    req_res["status"] = pr or "draft"
    des_res = validate_design(des_path, req_res["acs"], strict_coverage=True)
    des_res["status"] = pd or "draft"
    tsk_res = validate_tasks(req_res["acs"], require_tasks=True, require_full_coverage=False)
    tsk_res["status"] = pt or "draft"
    phases_out = {"requirements": req_res, "design": des_res, "tasks": tsk_res}
    all_errors.extend(req_res["errors"])
    all_errors.extend(des_res["errors"])
    all_errors.extend(tsk_res["errors"])
elif mode == "freeze":
    all_errors.extend(meta_errors)
    for pname, pval in (("requirements", pr), ("design", pd), ("tasks", pt)):
        if pval != "approved":
            all_errors.append(
                f"[phases] fase '{pname}' non approvata (phase_{pname}: {pval or 'mancante'}) — esegui: task.sh approve-phase {spec_id} {pname}"
            )
    req_res = validate_requirements(req_path)
    req_res["status"] = pr or "draft"
    des_res = validate_design(des_path, req_res["acs"], strict_coverage=True)
    des_res["status"] = pd or "draft"
    tsk_res = validate_tasks(req_res["acs"], require_tasks=True, require_full_coverage=True)
    tsk_res["status"] = pt or "draft"
    phases_out = {"requirements": req_res, "design": des_res, "tasks": tsk_res}
    all_errors.extend(req_res["errors"])
    all_errors.extend(des_res["errors"])
    all_errors.extend(tsk_res["errors"])
else:  # "all" (default validate-spec)
    req_res = validate_requirements(req_path)
    req_res["status"] = pr or "draft"
    des_res = validate_design(des_path, req_res["acs"], strict_coverage=True)
    des_res["status"] = pd or "draft"
    tsk_res = validate_tasks(req_res["acs"], require_tasks=False, require_full_coverage=False)
    tsk_res["status"] = pt or "draft"
    phases_out = {"requirements": req_res, "design": des_res, "tasks": tsk_res}
    all_errors.extend(req_res["errors"])
    all_errors.extend(des_res["errors"])
    all_errors.extend(tsk_res["errors"])

result = {
    "spec": spec_id,
    "manifest": f"specs/{manifest_path.name}" if manifest_path else None,
    "engine": spec_engine,
    "phase": mode,
    "ok": len(all_errors) == 0,
    "phases": phases_out,
    "errors": all_errors,
}

if fmt == "json":
    print(json.dumps(result, ensure_ascii=False, indent=2))
else:
    if result["ok"]:
        parts = []
        if "requirements" in phases_out:
            parts.append(f"requirements: {len(phases_out['requirements']['acs'])} AC")
        if "design" in phases_out:
            parts.append(f"design: {len(phases_out['design']['sections'])}/{len(CANONICAL_SECTIONS)} sezioni")
        if "tasks" in phases_out:
            tr = phases_out["tasks"]
            tot_ac = len(phases_out.get("requirements", {}).get("acs", []))
            parts.append(f"tasks: {tr['task_count']} task, copertura AC: {len(tr['covered_acs'])}/{tot_ac}")
        summary = f" ({', '.join(parts)})" if parts else ""
        print(f"✓ {spec_id}: validazione SDD superata{summary}")
    else:
        print(f"✗ {spec_id}: validazione SDD fallita ({len(all_errors)} difetti)")
        for err in all_errors:
            print(f"  - {err}")

sys.exit(0 if result["ok"] else 1)
PYSDD
}

cmd_validate_spec() {
  local usage="Uso: task.sh validate-spec SPEC-NNN [--json] [--phase requirements|design|tasks]"
  local id="" fmt=text phase=all sf=""
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --json) fmt=json; shift ;;
      --phase)
        [ "$#" -ge 2 ] || die "$usage"
        case "$2" in requirements|design|tasks) phase="$2" ;; *) die "$usage" ;; esac
        shift 2 ;;
      SPEC-[0-9]*)
        [ -z "$id" ] || die "$usage"
        id="$1"; shift ;;
      *) die "$usage" ;;
    esac
  done
  [[ "$id" =~ ^SPEC-[0-9]+$ ]] || die "$usage"
  sf="$(find "$SPECS_DIR" -maxdepth 1 \( -name "$id-*.md" -o -name "$id.md" \) 2>/dev/null | head -1)"
  if [ -z "$sf" ]; then
    if [ "$fmt" = json ]; then
      python3 - "$id" "$phase" <<'PYERR'
import json, sys
print(json.dumps({
    "spec": sys.argv[1],
    "manifest": None,
    "engine": None,
    "phase": sys.argv[2],
    "ok": False,
    "phases": {},
    "errors": [f"Spec {sys.argv[1]} non trovata"],
}, ensure_ascii=False, indent=2))
PYERR
      exit 1
    fi
    die "Spec $id non trovata"
  fi
  _sdd_validate_py "$id" "$sf" "$SPECS_DIR" "$TASKS_DIR" "$phase" "$fmt"
}

_sdd_trace_py() {
  local spec_id="$1" sf="$2" specs_dir="$3" tasks_dir="$4" reviews_dir="$5" fmt="$6"
  command -v python3 >/dev/null 2>&1 || die "La tracciabilità SDD richiede python3."
  python3 - "$spec_id" "$sf" "$specs_dir" "$tasks_dir" "$reviews_dir" "$fmt" <<'PYTRACE'
import json
import re
import sys
from pathlib import Path

spec_id, manifest_str, specs_dir_str, tasks_dir_str, reviews_dir_str, fmt = sys.argv[1:]
manifest_path = Path(manifest_str) if manifest_str else None
specs_dir = Path(specs_dir_str)
tasks_dir = Path(tasks_dir_str)
reviews_dir = Path(reviews_dir_str)

AC_LINE_RE = re.compile(
    r"^(\s*)[-*+]\s+(?:\*\*|`)?(R\d+\.AC\d+)(?:(?:\*\*|`)?\s*[:—–-]|:\*\*)\s*(.*)$"
)
ACCEPTANCE_CHECK_RE = re.compile(
    r"^\s*(?:[-*+]\s+)?(?:\*\*)?Acceptance\s+check(?:\*\*)?\s*:\s*(?:\*\*)?\s*(.*?)\s*$",
    re.IGNORECASE,
)
HEADING_RE = re.compile(r"^(#{1,6})\s+(.+?)\s*#*\s*$")
ROUND_FILE_RE = re.compile(r"^round-(\d+)\.json$")


def parse_frontmatter(path):
    fm = {}
    covers = []
    if not path or not path.is_file():
        return fm, covers
    lines = path.read_text(encoding="utf-8", errors="replace").splitlines()
    if not lines or lines[0].strip() != "---":
        return fm, covers
    i = 1
    while i < len(lines):
        line = lines[i]
        if line.strip() == "---":
            break
        if ":" in line and not line[0].isspace():
            key, val = line.split(":", 1)
            key = key.strip()
            val = val.strip()
            if key not in fm:
                fm[key] = val
            if key == "covers":
                if val:
                    cleaned = val.strip()
                    if cleaned.startswith("[") and cleaned.endswith("]"):
                        cleaned = cleaned[1:-1]
                    for part in re.split(r"[,\s]+", cleaned):
                        tok = part.strip().strip("'\"")
                        if tok and tok not in covers:
                            covers.append(tok)
                else:
                    j = i + 1
                    while j < len(lines) and lines[j].strip() != "---":
                        m = re.match(r"^\s+-\s+(.+?)\s*$", lines[j])
                        if not m:
                            break
                        tok = m.group(1).strip().strip("'\"")
                        if tok and tok not in covers:
                            covers.append(tok)
                        j += 1
                    i = j - 1
        i += 1
    return fm, covers


def parse_requirements_acs(req_path):
    raw = req_path.read_text(encoding="utf-8", errors="replace")
    in_fence = False
    fence_char = ""
    current = None
    records = []

    def close_current():
        nonlocal current
        if current is not None:
            records.append(current)
            current = None

    for lineno, line in enumerate(raw.splitlines(), 1):
        stripped = line.strip()
        fm_fence = re.match(r"^(`{3,}|~{3,})", stripped)
        if fm_fence:
            ch = fm_fence.group(1)[0]
            if not in_fence:
                in_fence = True
                fence_char = ch
            elif ch == fence_char:
                in_fence = False
                fence_char = ""
            continue
        if in_fence or stripped.startswith(">"):
            continue
        m_ac = AC_LINE_RE.match(line)
        if m_ac:
            close_current()
            indent = len(m_ac.group(1).expandtabs(2))
            current = {
                "id": m_ac.group(2),
                "line": lineno,
                "indent": indent,
                "text": m_ac.group(3).strip(),
                "acceptance_check": "",
            }
            continue
        if current is not None:
            m_chk = ACCEPTANCE_CHECK_RE.match(line)
            if m_chk:
                raw_val = m_chk.group(1).strip()
                if raw_val.strip("`").strip():
                    current["acceptance_check"] = raw_val
                continue
            if not stripped:
                continue
            if HEADING_RE.match(line):
                close_current()
                continue
            m_bullet = re.match(r"^(\s*)[-*+]\s+", line)
            if m_bullet:
                b_indent = len(m_bullet.group(1).expandtabs(2))
                if b_indent <= current["indent"]:
                    close_current()
                continue
            l_indent = len(line) - len(line.lstrip(" \t"))
            if l_indent > current["indent"] and not current["acceptance_check"]:
                current["text"] = (current["text"] + " " + stripped).strip()
                continue
            close_current()
    close_current()

    dedup = []
    seen = set()
    for rec in records:
        if rec["id"] not in seen:
            seen.add(rec["id"])
            dedup.append(rec)
    return dedup


def resolve_latest_review(tid, tfm):
    candidates = []
    t_rev_dir = reviews_dir / tid
    if t_rev_dir.is_dir():
        for entry in sorted(t_rev_dir.iterdir()):
            if not entry.is_file():
                continue
            m = ROUND_FILE_RE.match(entry.name)
            if m:
                candidates.append((int(m.group(1)), 0, entry, f"reviews/{tid}/{entry.name}"))

    fm_report = (tfm.get("review_report") or "").strip()
    fm_round_raw = (tfm.get("review_round") or "").strip()
    fm_round = int(fm_round_raw) if fm_round_raw.isdigit() else 0
    if fm_report:
        resolved = None
        if fm_report.startswith("reviews/"):
            p = reviews_dir / fm_report[len("reviews/"):]
            if p.is_file():
                resolved = p
        if resolved is None:
            for base in (reviews_dir.parent, Path.cwd()):
                p = base / fm_report
                if p.is_file():
                    resolved = p
                    break
        if resolved is not None:
            m = ROUND_FILE_RE.match(resolved.name)
            rnum = int(m.group(1)) if m else fm_round
            candidates.append((rnum, 1, resolved, fm_report))

    if candidates:
        candidates.sort(key=lambda item: (item[0], item[1]))
        rnum, _, rpath, display = candidates[-1]
        try:
            data = json.loads(rpath.read_text(encoding="utf-8", errors="replace"))
            verdict = data.get("verdict")
            if verdict not in ("approve", "changes"):
                verdict = "invalid"
            r_round = data.get("round") if isinstance(data.get("round"), int) else (rnum or None)
            reviewer = data.get("reviewer") if isinstance(data.get("reviewer"), str) else None
            return {
                "verdict": verdict,
                "round": r_round,
                "report": display,
                "reviewer": reviewer,
            }
        except (OSError, ValueError, TypeError):
            return {
                "verdict": "invalid",
                "round": rnum or None,
                "report": display,
                "reviewer": None,
            }

    approved_commit = (tfm.get("approved_commit") or "").strip()
    if approved_commit:
        return {
            "verdict": "approve",
            "round": fm_round or None,
            "report": None,
            "reviewer": None,
        }
    return {"verdict": None, "round": None, "report": None, "reviewer": None}


def md_esc(value):
    return str(value).replace("|", r"\|").replace("\n", " ")


def format_review(t, markdown=False):
    v = t["review_verdict"]
    if not v:
        return "—"
    parts = []
    if t["review_round"] is not None:
        parts.append(f"round {t['review_round']}")
    if t["review_report"]:
        parts.append(f"`{t['review_report']}`" if markdown else t["review_report"])
    elif v == "approve":
        parts.append("inline")
    sep = " · " if markdown else ", "
    return f"{v} ({sep.join(parts)})" if parts else v


manifest_fm, _ = parse_frontmatter(manifest_path) if manifest_path else ({}, [])
spec_title = manifest_fm.get("title", "")
spec_status = manifest_fm.get("status", "")
spec_engine = manifest_fm.get("spec_engine", "") or ("sdd" if (specs_dir / spec_id).is_dir() else "legacy")
req_rel = f"specs/{spec_id}/requirements.md"
req_path = specs_dir / spec_id / "requirements.md"

if not req_path.is_file():
    err = f"File requisiti SDD non trovato: {req_rel} (la spec {spec_id} non è una spec SDD o manca requirements.md)"
    if fmt == "json":
        print(json.dumps({
            "spec": spec_id,
            "manifest": f"specs/{manifest_path.name}" if manifest_path else None,
            "requirements_file": req_rel,
            "engine": spec_engine,
            "status": spec_status,
            "ok": False,
            "complete": False,
            "summary": {},
            "acs": [],
            "tasks": [],
            "uncovered_acs": [],
            "unknown_acs": [],
            "unverified_acs": [],
            "tasks_without_covers": [],
            "errors": [err],
        }, ensure_ascii=False, indent=2))
    else:
        print(f"✗ {err}", file=sys.stderr)
    sys.exit(1)

req_records = parse_requirements_acs(req_path)
req_ids = [r["id"] for r in req_records]
req_set = set(req_ids)

tdir = tasks_dir / spec_id
tfiles = sorted(tdir.glob("T-*.md")) if tdir.is_dir() else []

tasks_out = []
ac_tasks = {ac_id: [] for ac_id in req_ids}
unknown_acs = []
tasks_without_covers = []

for tf in tfiles:
    tfm, covers = parse_frontmatter(tf)
    tid = tfm.get("id") or tf.stem
    tstatus = tfm.get("status", "")
    ttitle = tfm.get("title", "")
    rev = resolve_latest_review(tid, tfm)
    verified = (tstatus == "done" and rev["verdict"] == "approve")
    unknown_for_task = []
    if not covers:
        tasks_without_covers.append(tid)
    task_entry = {
        "id": tid,
        "title": ttitle,
        "status": tstatus,
        "covers": covers,
        "unknown_covers": unknown_for_task,
        "review_verdict": rev["verdict"],
        "review_round": rev["round"],
        "review_report": rev["report"],
        "reviewer": rev["reviewer"],
        "verified": verified,
    }
    for c in covers:
        if c in req_set:
            ac_tasks[c].append({
                "id": tid,
                "title": ttitle,
                "status": tstatus,
                "review_verdict": rev["verdict"],
                "review_round": rev["round"],
                "review_report": rev["report"],
                "reviewer": rev["reviewer"],
                "verified": verified,
            })
        else:
            unknown_for_task.append(c)
            unknown_acs.append({"task": tid, "ac": c})
    tasks_out.append(task_entry)

acs_out = []
uncovered_acs = []
unverified_acs = []

for rec in req_records:
    ac_id = rec["id"]
    covering = ac_tasks[ac_id]
    covered = len(covering) > 0
    verified = covered and all(t["verified"] for t in covering)
    ac_status = "verified" if verified else ("covered" if covered else "uncovered")
    if not covered:
        uncovered_acs.append(ac_id)
    if not verified:
        unverified_acs.append(ac_id)
    acs_out.append({
        "id": ac_id,
        "text": rec["text"],
        "acceptance_check": rec["acceptance_check"],
        "covered": covered,
        "verified": verified,
        "status": ac_status,
        "tasks": covering,
    })

covered_count = len(req_ids) - len(uncovered_acs)
verified_count = len(req_ids) - len(unverified_acs)
complete = (
    len(req_ids) > 0
    and len(uncovered_acs) == 0
    and len(unknown_acs) == 0
    and len(unverified_acs) == 0
)

result = {
    "spec": spec_id,
    "title": spec_title,
    "manifest": f"specs/{manifest_path.name}" if manifest_path else None,
    "requirements_file": req_rel,
    "engine": spec_engine,
    "status": spec_status,
    "ok": True,
    "complete": complete,
    "summary": {
        "total_acs": len(req_ids),
        "covered_acs": covered_count,
        "verified_acs": verified_count,
        "uncovered_acs": len(uncovered_acs),
        "unverified_acs": len(unverified_acs),
        "unknown_acs": len(unknown_acs),
        "tasks_total": len(tasks_out),
        "tasks_without_covers": len(tasks_without_covers),
    },
    "acs": acs_out,
    "tasks": tasks_out,
    "uncovered_acs": uncovered_acs,
    "unknown_acs": unknown_acs,
    "unverified_acs": unverified_acs,
    "tasks_without_covers": tasks_without_covers,
    "errors": [],
}

STATUS_IT = {
    "verified": "verificato",
    "covered": "coperto",
    "uncovered": "scoperto",
}

if fmt == "json":
    print(json.dumps(result, ensure_ascii=False, indent=2))
elif fmt == "markdown":
    print(f"### Tracciabilità AC (`{spec_id}`)")
    print()
    print(
        f"Copertura: **{covered_count}/{len(req_ids)}** AC coperti · "
        f"**{verified_count}/{len(req_ids)}** verificati · "
        f"**{len(uncovered_acs)}** scoperti · "
        f"**{len(unknown_acs)}** riferimenti sconosciuti."
    )
    print()
    print("| AC | Stato AC | Task | Stato task | Referto revisione |")
    print("| --- | --- | --- | --- | --- |")
    if not acs_out:
        print("| — | — | — | — | Nessun AC R*.AC* in requirements.md |")
    for ac in acs_out:
        st_it = STATUS_IT[ac["status"]]
        if not ac["tasks"]:
            print(f"| {md_esc(ac['id'])} | {st_it} | — | — | — |")
        else:
            for t in ac["tasks"]:
                print(
                    f"| {md_esc(ac['id'])} | {st_it} | {md_esc(t['id'])} | "
                    f"{md_esc(t['status'] or '—')} | {md_esc(format_review(t, markdown=True))} |"
                )
    print()
    has_gaps = bool(uncovered_acs or unknown_acs or unverified_acs or tasks_without_covers)
    if not has_gaps and req_ids:
        print("Copertura completa: tutti gli AC risultano coperti e verificati.")
    else:
        print("**Buchi rilevati:**")
        if uncovered_acs:
            print("- AC non coperti (`uncovered_acs`): " + ", ".join(f"`{x}`" for x in uncovered_acs))
        if unknown_acs:
            items = ", ".join(f"`{u['task']}` → `{u['ac']}`" for u in unknown_acs)
            print(f"- AC inesistenti in `requirements.md` (`unknown_acs`): {items}")
        if unverified_acs:
            print("- AC non ancora verificati (`unverified_acs`): " + ", ".join(f"`{x}`" for x in unverified_acs))
        if tasks_without_covers:
            print("- Task senza `covers:`: " + ", ".join(f"`{x}`" for x in tasks_without_covers))
        if not req_ids:
            print("- Nessun criterio `R*.AC*` trovato in `requirements.md`.")
else:
    header = f"Tracciabilità {spec_id}" + (f" — {spec_title}" if spec_title else "") + (f" (stato: {spec_status})" if spec_status else "")
    print(header)
    print(f"Copertura: {covered_count}/{len(req_ids)} AC coperti, {verified_count}/{len(req_ids)} verificati")
    print()
    rows = [("AC", "Stato AC", "Task", "Stato task", "Referto revisione")]
    for ac in acs_out:
        st_it = STATUS_IT[ac["status"]]
        if not ac["tasks"]:
            rows.append((ac["id"], st_it, "—", "—", "—"))
        else:
            for t in ac["tasks"]:
                rows.append((ac["id"], st_it, t["id"], t["status"] or "—", format_review(t, markdown=False)))
    widths = [max(len(r[i]) for r in rows) for i in range(5)]
    for idx, r in enumerate(rows):
        print(" | ".join(r[i].ljust(widths[i]) for i in range(5)).rstrip())
        if idx == 0:
            print("-+-".join("-" * widths[i] for i in range(5)))
    print()
    has_gaps = bool(uncovered_acs or unknown_acs or unverified_acs or tasks_without_covers)
    if not has_gaps and req_ids:
        print("✓ Copertura completa: tutti gli AC sono coperti e verificati (0 buchi).")
    else:
        print("Buchi rilevati:")
        if uncovered_acs:
            print(f"  - AC non coperti (uncovered_acs): {', '.join(uncovered_acs)}")
        if unknown_acs:
            items = ", ".join(f"{u['task']} -> {u['ac']}" for u in unknown_acs)
            print(f"  - AC inesistenti in requirements.md (unknown_acs): {items}")
        if unverified_acs:
            print(f"  - AC non ancora verificati (unverified_acs): {', '.join(unverified_acs)}")
        if tasks_without_covers:
            print(f"  - Task senza covers: {', '.join(tasks_without_covers)}")
        if not req_ids:
            print("  - Nessun criterio R*.AC* trovato in requirements.md")
PYTRACE
}

cmd_trace() {
  local usage="Uso: task.sh trace SPEC-NNN [--json|--markdown]"
  local id="" fmt=text sf=""
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --json)
        [ "$fmt" = text ] || die "$usage"
        fmt=json; shift ;;
      --markdown)
        [ "$fmt" = text ] || die "$usage"
        fmt=markdown; shift ;;
      SPEC-[0-9]*)
        [ -z "$id" ] || die "$usage"
        id="$1"; shift ;;
      *) die "$usage" ;;
    esac
  done
  [[ "$id" =~ ^SPEC-[0-9]+$ ]] || die "$usage"
  sf="$(find "$SPECS_DIR" -maxdepth 1 \( -name "$id-*.md" -o -name "$id.md" \) 2>/dev/null | head -1)"
  if [ -z "$sf" ]; then
    if [ "$fmt" = json ]; then
      python3 - "$id" <<'PYTERR'
import json, sys
sid = sys.argv[1]
print(json.dumps({
    "spec": sid,
    "manifest": None,
    "requirements_file": f"specs/{sid}/requirements.md",
    "engine": None,
    "status": None,
    "ok": False,
    "complete": False,
    "summary": {},
    "acs": [],
    "tasks": [],
    "uncovered_acs": [],
    "unknown_acs": [],
    "unverified_acs": [],
    "tasks_without_covers": [],
    "errors": [f"Spec {sid} non trovata"],
}, ensure_ascii=False, indent=2))
PYTERR
      exit 1
    fi
    die "Spec $id non trovata"
  fi
  _sdd_trace_py "$id" "$sf" "$SPECS_DIR" "$TASKS_DIR" "$REVIEWS_DIR" "$fmt"
}

_sdd_brief_covers_py() {
  local tf="$1" req_file="$2" sid="$3"
  command -v python3 >/dev/null 2>&1 || return 0
  python3 - "$tf" "$req_file" "$sid" <<'PYBRIEF'
import re
import sys
from pathlib import Path

task_path = Path(sys.argv[1])
req_path = Path(sys.argv[2])
spec_id = sys.argv[3]

AC_LINE_RE = re.compile(
    r"^(\s*)[-*+]\s+(?:\*\*|`)?(R\d+\.AC\d+)(?:(?:\*\*|`)?\s*[:—–-]|:\*\*)\s*(.*)$"
)
ACCEPTANCE_CHECK_RE = re.compile(
    r"^\s*(?:[-*+]\s+)?(?:\*\*)?Acceptance\s+check(?:\*\*)?\s*:\s*(?:\*\*)?\s*(.*?)\s*$",
    re.IGNORECASE,
)
HEADING_RE = re.compile(r"^(#{1,6})\s+(.+?)\s*#*\s*$")

covers = []
if task_path.is_file():
    lines = task_path.read_text(encoding="utf-8", errors="replace").splitlines()
    if lines and lines[0].strip() == "---":
        i = 1
        while i < len(lines) and lines[i].strip() != "---":
            line = lines[i]
            if ":" in line and not line[0].isspace():
                key, val = line.split(":", 1)
                if key.strip() == "covers":
                    val = val.strip()
                    if val:
                        cleaned = val[1:-1] if val.startswith("[") and val.endswith("]") else val
                        for part in re.split(r"[,\s]+", cleaned):
                            tok = part.strip().strip("'\"")
                            if tok and tok not in covers:
                                covers.append(tok)
                    else:
                        j = i + 1
                        while j < len(lines) and lines[j].strip() != "---":
                            m = re.match(r"^\s+-\s+(.+?)\s*$", lines[j])
                            if not m:
                                break
                            tok = m.group(1).strip().strip("'\"")
                            if tok and tok not in covers:
                                covers.append(tok)
                            j += 1
                        i = j - 1
            i += 1

if not covers:
    print("AC coperti (covers): (nessuno)")
    sys.exit(0)

ac_map = {}
if req_path.is_file():
    def _parse_req():
        in_fence = False
        fence_char = ""
        current = None

        def close_current():
            nonlocal current
            if current is not None and current["id"] not in ac_map:
                ac_map[current["id"]] = current
            current = None

        for line in req_path.read_text(encoding="utf-8", errors="replace").splitlines():
            stripped = line.strip()
            fm_fence = re.match(r"^(`{3,}|~{3,})", stripped)
            if fm_fence:
                ch = fm_fence.group(1)[0]
                if not in_fence:
                    in_fence = True
                    fence_char = ch
                elif ch == fence_char:
                    in_fence = False
                    fence_char = ""
                continue
            if in_fence or stripped.startswith(">"):
                continue
            m_ac = AC_LINE_RE.match(line)
            if m_ac:
                close_current()
                current = {
                    "id": m_ac.group(2),
                    "indent": len(m_ac.group(1).expandtabs(2)),
                    "text": m_ac.group(3).strip(),
                    "acceptance_check": "",
                }
                continue
            if current is not None:
                m_chk = ACCEPTANCE_CHECK_RE.match(line)
                if m_chk:
                    raw_val = m_chk.group(1).strip()
                    if raw_val.strip("`").strip():
                        current["acceptance_check"] = raw_val
                    continue
                if not stripped:
                    continue
                if HEADING_RE.match(line):
                    close_current()
                    continue
                m_bullet = re.match(r"^(\s*)[-*+]\s+", line)
                if m_bullet:
                    if len(m_bullet.group(1).expandtabs(2)) <= current["indent"]:
                        close_current()
                    continue
                l_indent = len(line) - len(line.lstrip(" \t"))
                if l_indent > current["indent"] and not current["acceptance_check"]:
                    current["text"] = (current["text"] + " " + stripped).strip()
                    continue
                close_current()
        close_current()

    _parse_req()

print("AC coperti (covers):")
for ac_id in covers:
    rec = ac_map.get(ac_id)
    if rec is None:
        print(f"  - {ac_id}: (non trovato in specs/{spec_id}/requirements.md)")
    else:
        print(f"  - {ac_id}: {rec['text']}")
        chk = rec["acceptance_check"] or "(mancante)"
        print(f"    Acceptance check: {chk}")
PYBRIEF
}

_sdd_finish_trace_summary() {
  local arg tid="" sid="" tf sf
  for arg in "$@"; do
    case "$arg" in
      T-[0-9]*-[0-9]*) tid="$arg"; break ;;
      SPEC-[0-9]*) sid="$arg"; break ;;
    esac
  done
  [ -n "$tid" ] || [ -n "$sid" ] || tid="${ID:-}"
  [ -n "$tid" ] || [ -n "$sid" ] || return 0
  command -v python3 >/dev/null 2>&1 || return 0
  if [ -n "$tid" ]; then
    tf="$(task_file "$tid" 2>/dev/null)" || return 0
    sid="$(fm_get "$tf" spec)"
  fi
  sf="$(spec_file "$sid" 2>/dev/null)" || return 0
  case "$(fm_get "$sf" status)" in done|ready) ;; *) return 0 ;; esac
  spec_is_sdd "$sf" || return 0
  [ -f "$SPECS_DIR/$sid/requirements.md" ] || return 0
  echo ""
  _sdd_trace_py "$sid" "$sf" "$SPECS_DIR" "$TASKS_DIR" "$REVIEWS_DIR" text || true
}

_approve_phase_apply() {
  require_operator persona || return 1
  local sf st pr pd val_out
  sf="$(spec_file "$ID")" || return 1
  spec_is_sdd "$sf" || { echo "✗ $ID non è una spec SDD (manca spec_engine: sdd e la directory $SPECS_DIR/$ID/)." >&2; return 1; }
  st="$(fm_get "$sf" status)"
  [ "$st" = "draft" ] || { echo "✗ $ID non è in draft (stato: $st)." >&2; return 1; }
  pr="$(fm_get "$sf" phase_requirements)"
  pd="$(fm_get "$sf" phase_design)"
  case "$PHASE" in
    requirements) ;;
    design)
      [ "$pr" = approved ] || { echo "✗ $ID: approva prima la fase requirements (stato attuale: ${pr:-draft})." >&2; return 1; }
      ;;
    tasks)
      [ "$pr" = approved ] || { echo "✗ $ID: approva prima la fase requirements (stato attuale: ${pr:-draft})." >&2; return 1; }
      [ "$pd" = approved ] || { echo "✗ $ID: approva prima la fase design (stato attuale: ${pd:-draft})." >&2; return 1; }
      ;;
    *) echo "✗ Fase sconosciuta: $PHASE" >&2; return 1 ;;
  esac
  if ! val_out="$(_sdd_validate_py "$ID" "$sf" "$SPECS_DIR" "$TASKS_DIR" "$PHASE" text 2>&1)"; then
    printf '%s\n' "$val_out" >&2
    return 1
  fi
  if [ "$(fm_get "$sf" "phase_$PHASE")" = approved ]; then
    return 0
  fi
  fm_set "$sf" "phase_$PHASE" approved
  echo "$sf"
}

cmd_approve_phase() {
  local usage="Uso: task.sh approve-phase SPEC-NNN requirements|design|tasks"
  ID="${1:-}"; PHASE="${2:-}"
  [ "$#" = 2 ] && [[ "$ID" =~ ^SPEC-[0-9]+$ ]] || die "$usage"
  case "$PHASE" in requirements|design|tasks) ;; *) die "$usage" ;; esac
  local actor; actor="$(me)"
  case "$actor" in ""|*/*|*[[:cntrl:]]*) die "approve-phase richiede un'identità persona senza /agente (identità corrente: '$actor')." ;; esac
  require_operator persona
  lock; require_base
  transact "spec($ID): approve-phase $PHASE" _approve_phase_apply
  if [ "${TRANSACTION_CHANGED:-0}" = 1 ]; then
    ok "$ID: fase $PHASE approvata da $actor."
  else
    ok "$ID: fase $PHASE già approvata."
  fi
}

# ---------- Adapter opzionale Walden (SPEC-042 RF-4) ----------
# Strettamente opzionale: non installa né scarica mai la CLI walden e non modifica mai file sotto .walden/ a mano.
_walden_bin() {
  if command -v walden >/dev/null 2>&1; then
    command -v walden
    return 0
  fi
  if [ -x "$HOME/.local/bin/walden" ]; then
    printf '%s\n' "$HOME/.local/bin/walden"
    return 0
  fi
  return 1
}

_walden_valid_feature_slug() {
  local s="${1:-}"
  [ -n "$s" ] || return 1
  case "$s" in *..*|*/*|*\\*) return 1 ;; esac
  printf '%s' "$s" | grep -Eq '^[A-Za-z0-9][A-Za-z0-9._-]*$'
}

_walden_parse_version() {
  local raw="$1"
  if command -v python3 >/dev/null 2>&1; then
    WALDEN_RAW="$raw" python3 - <<'PY'
import json
import os
import re
import sys

raw = os.environ.get("WALDEN_RAW", "")
candidates = []
try:
    data = json.loads(raw)
    if isinstance(data, dict):
        if data.get("ok") is False:
            sys.exit(2)
        res = data.get("result") if isinstance(data.get("result"), dict) else {}
        for val in (
            data.get("version"),
            data.get("cli_version"),
            res.get("version"),
            res.get("cli_version"),
            res.get("summary"),
        ):
            if isinstance(val, str) and val.strip():
                candidates.append(val)
except Exception:
    pass
candidates.append(raw)

ver = None
for text in candidates:
    m = re.search(r"v?(\d+)\.(\d+)\.(\d+)", text)
    if m:
        ver = (int(m.group(1)), int(m.group(2)), int(m.group(3)))
        break

if ver is None:
    sys.exit(2)

print(f"{ver[0]}.{ver[1]}.{ver[2]}")
sys.exit(0 if ver >= (0, 10, 4) else 1)
PY
  else
    printf '%s\n' "$raw" | awk '
      { buf = buf "\n" $0 }
      END {
        if (buf ~ /"ok"[[:space:]]*:[[:space:]]*false/) exit 2
        if (match(buf, /[0-9]+\.[0-9]+\.[0-9]+/)) {
          v = substr(buf, RSTART, RLENGTH)
          split(v, a, ".")
          maj = a[1] + 0; min = a[2] + 0; pat = a[3] + 0
          print maj "." min "." pat
          if (maj > 0 || (maj == 0 && (min > 10 || (min == 10 && pat >= 4)))) exit 0
          exit 1
        }
        exit 2
      }
    '
  fi
}

_walden_require_cli() {
  local bin raw ver rc=0
  WALDEN_BIN=""; WALDEN_VERSION=""
  bin="$(_walden_bin)" || {
    echo "✗ CLI walden non trovata (cercata in PATH e \$HOME/.local/bin/walden). Installa manualmente walden >= v0.10.4." >&2
    return 1
  }
  raw="$("$bin" version --json 2>&1)" || {
    echo "✗ CLI walden ($bin): 'walden version --json' fallito (richiesto >= v0.10.4)." >&2
    return 3
  }
  ver="$(_walden_parse_version "$raw")" || rc=$?
  case "$rc" in
    0)
      WALDEN_BIN="$bin"
      WALDEN_VERSION="$ver"
      return 0 ;;
    1)
      echo "✗ CLI walden v$ver non compatibile ($bin): richiesto >= v0.10.4. Aggiorna manualmente walden." >&2
      return 2 ;;
    *)
      echo "✗ CLI walden ($bin): versione non rilevabile da 'walden version --json' (richiesto >= v0.10.4)." >&2
      return 3 ;;
  esac
}

spec_is_walden() {
  local sf="$1"
  [ -f "$sf" ] || return 1
  [ -n "$(fm_get "$sf" walden_feature)" ] || [ "$(fm_get "$sf" spec_engine)" = walden ]
}

_walden_validate_freeze() {
  local spec_id="$1" wf="$2"
  _walden_valid_feature_slug "$wf" || { echo "✗ $spec_id: walden_feature '$wf' non valido." >&2; return 1; }
  _walden_require_cli || return 1
  [ -d ".walden/specs/$wf" ] || { echo "✗ $spec_id: directory feature Walden assente (.walden/specs/$wf/)." >&2; return 1; }
  command -v python3 >/dev/null 2>&1 || { echo "✗ La verifica Walden richiede python3." >&2; return 1; }
  local status_out="" status_rc=0 val_out="" val_rc=0
  status_out="$("$WALDEN_BIN" status "$wf" --json 2>&1)" || status_rc=$?
  val_out="$("$WALDEN_BIN" validate "$wf" --all --json 2>&1)" || val_rc=$?
  W_SPEC_ID="$spec_id" W_FEATURE="$wf" \
  W_STATUS_OUT="$status_out" W_STATUS_RC="$status_rc" \
  W_VAL_OUT="$val_out" W_VAL_RC="$val_rc" \
  python3 - <<'PYWFRZ'
import json
import os
import sys

spec_id = os.environ["W_SPEC_ID"]
feature = os.environ["W_FEATURE"]
status_out = os.environ["W_STATUS_OUT"]
status_rc = int(os.environ["W_STATUS_RC"])
val_out = os.environ["W_VAL_OUT"]
val_rc = int(os.environ["W_VAL_RC"])

errors = []
REQUIRED_PHASES = ("requirements", "design", "tasks")


def parse_json_payload(raw, label):
    try:
        data = json.loads(raw)
        if isinstance(data, dict):
            return data
        errors.append(f"[{label}] output JSON non è un oggetto per '{feature}'")
        return None
    except Exception:
        snippet = raw.strip().splitlines()[0] if raw.strip() else "output vuoto"
        errors.append(f"[{label}] output JSON non valido per '{feature}': {snippet[:200]}")
        return None


def extract_phases(data):
    phases = {}
    res = data.get("result") if isinstance(data.get("result"), dict) else {}
    docs = res.get("documents") if isinstance(res.get("documents"), list) else data.get("documents")
    if isinstance(docs, list):
        for item in docs:
            if not isinstance(item, dict):
                continue
            name = str(item.get("name") or item.get("phase") or "").strip().lower()
            if name.endswith(".md"):
                name = name[:-3]
            if name:
                phases[name] = item
    ph = res.get("phases") if res.get("phases") is not None else data.get("phases")
    if isinstance(ph, dict):
        for k, v in ph.items():
            name = str(k).strip().lower()
            if name.endswith(".md"):
                name = name[:-3]
            if isinstance(v, dict):
                phases.setdefault(name, v)
            elif isinstance(v, str):
                phases.setdefault(name, {"status": v})
    elif isinstance(ph, list):
        for item in ph:
            if not isinstance(item, dict):
                continue
            name = str(item.get("phase") or item.get("name") or "").strip().lower()
            if name.endswith(".md"):
                name = name[:-3]
            if name:
                phases.setdefault(name, item)
    return phases


st_data = parse_json_payload(status_out, "walden status")
if st_data is not None:
    st_res = st_data.get("result") if isinstance(st_data.get("result"), dict) else {}
    if status_rc != 0 or st_data.get("ok") is False or st_res.get("exit_code", 0) not in (0, None):
        summary = st_res.get("summary") or st_data.get("summary") or f"exit {status_rc}"
        errors.append(f"[walden status] fallito per '{feature}': {summary}")
    else:
        phases = extract_phases(st_data)
        for p in REQUIRED_PHASES:
            info = phases.get(p)
            if not isinstance(info, dict):
                errors.append(f"[walden status] fase '{p}' assente nella risposta per '{feature}'")
                continue
            st = str(info.get("status") or "").strip().lower()
            if st != "approved":
                errors.append(f"[walden status] fase '{p}' non approvata (status={st or 'n/d'})")
            fresh = info.get("fresh")
            stale = info.get("stale")
            if fresh is False or stale is True or (fresh is not True and stale is not False):
                errors.append(f"[walden status] fase '{p}' non fresca (fresh={fresh})")
elif status_rc != 0 and not errors:
    errors.append(f"[walden status] exit {status_rc}")

val_data = parse_json_payload(val_out, "walden validate")
if val_data is not None:
    val_res = val_data.get("result") if isinstance(val_data.get("result"), dict) else {}
    val_errs = val_res.get("errors") if isinstance(val_res.get("errors"), list) else val_data.get("errors")
    failed = (
        val_rc != 0
        or val_data.get("ok") is False
        or val_res.get("exit_code", 0) not in (0, None)
        or val_res.get("valid") is False
        or val_data.get("valid") is False
        or (isinstance(val_errs, list) and len(val_errs) > 0)
    )
    if failed:
        summary = val_res.get("summary") or val_data.get("summary") or f"exit {val_rc}"
        errors.append(f"[walden validate] validazione fallita per '{feature}': {summary}")
        if isinstance(val_errs, list):
            for ve in val_errs:
                errors.append(f"[walden validate] {ve}")
elif val_rc != 0 and not errors:
    errors.append(f"[walden validate] exit {val_rc}")

if errors:
    for err in errors:
        print(f"✗ {spec_id}: {err}", file=sys.stderr)
    sys.exit(1)
sys.exit(0)
PYWFRZ
}

_walden_sync_tasks_py() {
  local spec_id="$1" wf="$2" tasks_dir="$3" only_leaf="${4:-}" override_title="${5:-}" override_deps="${6:-}" now_ts="${7:-$(now)}"
  command -v python3 >/dev/null 2>&1 || { echo "✗ La sincronizzazione task Walden richiede python3." >&2; return 1; }
  python3 - "$spec_id" "$wf" "$tasks_dir" "$only_leaf" "$override_title" "$override_deps" "$now_ts" <<'PYWSYNC'
import ast
import json
import re
import shlex
import sys
from pathlib import Path

spec_id, feature, tasks_dir_str, only_leaf, override_title, override_deps, now_ts = sys.argv[1:]
tasks_md_path = Path(".walden") / "specs" / feature / "tasks.md"
tasks_dir = Path(tasks_dir_str)
spec_tasks_dir = tasks_dir / spec_id
template_path = tasks_dir / "_TEMPLATE.md"

if not tasks_md_path.is_file():
    print(f"✗ File non trovato: {tasks_md_path}", file=sys.stderr)
    sys.exit(1)

TASK_LINE_RE = re.compile(r"^(\s*)[-*+]\s+\[([ xX])\]\s+(\d+(?:\.\d+)*)\.?\s+(.+?)\s*$")
REQ_RE = re.compile(r"^(\s*)(?:[-*+]\s+)?(?:\*\*)?Requirements(?:\*\*)?\s*:\s*(.*)$", re.IGNORECASE)
DESIGN_RE = re.compile(r"^(\s*)(?:[-*+]\s+)?(?:\*\*)?Design(?:\*\*)?\s*:\s*(.*)$", re.IGNORECASE)
VERIF_RE = re.compile(r"^(\s*)(?:[-*+]\s+)?(?:\*\*)?Verification(?:\*\*)?\s*:\s*(.*)$", re.IGNORECASE)
CMD_RE = re.compile(r"^(\s*)(?:[-*+]\s+)?(?:\*\*)?command(?:\*\*)?\s*:\s*(.*)$", re.IGNORECASE)
EXPECT_RE = re.compile(r"^(\s*)(?:[-*+]\s+)?(?:\*\*)?expect_output(?:\*\*)?\s*:\s*(.*)$", re.IGNORECASE)
COVERS_RE = re.compile(r"^(\s*)(?:[-*+]\s+)?(?:\*\*)?covers(?:\*\*)?\s*:\s*(.*)$", re.IGNORECASE)


def slugify(text):
    s = re.sub(r"[^a-z0-9]", "-", text.lower())
    s = re.sub(r"-+", "-", s).strip("-")
    return s[:40]


def parse_id_list(raw):
    val = raw.strip()
    if not val:
        return []
    if val.startswith("[") and val.endswith("]"):
        for loader in (json.loads, ast.literal_eval):
            try:
                arr = loader(val)
                if isinstance(arr, list):
                    return [str(x).strip().strip("`") for x in arr if str(x).strip()]
            except Exception:
                pass
        val = val[1:-1]
    out = []
    for part in re.split(r"[,\s]+", val):
        tok = part.strip().strip("`'\"")
        if tok and tok not in out:
            out.append(tok)
    return out


def parse_command_value(raw):
    val = raw.strip()
    if not val:
        return ""
    if val.startswith("[") and val.endswith("]"):
        for loader in (json.loads, ast.literal_eval):
            try:
                arr = loader(val)
                if isinstance(arr, list):
                    return " ".join(shlex.quote(str(x)) for x in arr)
            except Exception:
                pass
    if (val.startswith('"') and val.endswith('"')) or (val.startswith("'") and val.endswith("'")):
        try:
            parsed = json.loads(val) if val.startswith('"') else ast.literal_eval(val)
            if isinstance(parsed, str):
                return parsed
        except Exception:
            return val[1:-1]
    return val.strip("`")


def parse_string_value(raw):
    val = raw.strip()
    if not val:
        return ""
    if (val.startswith('"') and val.endswith('"')) or (val.startswith("'") and val.endswith("'")):
        try:
            parsed = json.loads(val) if val.startswith('"') else ast.literal_eval(val)
            if isinstance(parsed, str):
                return parsed
        except Exception:
            return val[1:-1]
    return val.strip("`")


def parse_walden_tasks_md(path):
    raw_lines = path.read_text(encoding="utf-8", errors="replace").splitlines()
    idx = 0
    if raw_lines and raw_lines[0].strip() == "---":
        idx = 1
        while idx < len(raw_lines) and raw_lines[idx].strip() != "---":
            idx += 1
        idx += 1

    tasks = []
    in_fence = False
    current = None
    section = None
    verif_indent = -1

    for line in raw_lines[idx:]:
        stripped = line.strip()
        if stripped.startswith("```"):
            in_fence = not in_fence
            continue
        if in_fence:
            continue
        if stripped.startswith("#"):
            current = None
            section = None
            continue

        tm = TASK_LINE_RE.match(line)
        if tm:
            indent = len(tm.group(1).expandtabs(2))
            checked = tm.group(2).lower() == "x"
            tid = tm.group(3)
            title = tm.group(4).strip()
            current = {
                "id": tid,
                "title": title,
                "checked": checked,
                "indent": indent,
                "requirements": [],
                "design": [],
                "verifications": [],
            }
            tasks.append(current)
            section = None
            verif_indent = -1
            continue

        if current is None or not stripped:
            continue

        line_indent = len(line[: len(line) - len(line.lstrip())].expandtabs(2))
        if line_indent <= current["indent"]:
            current = None
            section = None
            continue

        rm = REQ_RE.match(line)
        if rm:
            section = "requirements"
            for item in parse_id_list(rm.group(2)):
                if item not in current["requirements"]:
                    current["requirements"].append(item)
            continue

        dm = DESIGN_RE.match(line)
        if dm:
            section = "design"
            dval = dm.group(2).strip()
            if dval:
                current["design"].append(dval)
            continue

        vm = VERIF_RE.match(line)
        if vm:
            section = "verification"
            verif_indent = len(vm.group(1).expandtabs(2))
            vval = vm.group(2).strip()
            if vval:
                current["verifications"].append(
                    {"command": parse_command_value(vval), "expect_output": "", "covers": []}
                )
            continue

        if section == "verification" and line_indent > verif_indent:
            cm = CMD_RE.match(line)
            if cm:
                cmd_str = parse_command_value(cm.group(2))
                is_bullet = bool(re.match(r"^\s*[-*+]\s+", line))
                if is_bullet or not current["verifications"] or current["verifications"][-1].get("command"):
                    current["verifications"].append({"command": cmd_str, "expect_output": "", "covers": []})
                else:
                    current["verifications"][-1]["command"] = cmd_str
                continue
            em = EXPECT_RE.match(line)
            if em:
                if not current["verifications"]:
                    current["verifications"].append({"command": "", "expect_output": "", "covers": []})
                current["verifications"][-1]["expect_output"] = parse_string_value(em.group(2))
                continue
            covm = COVERS_RE.match(line)
            if covm:
                if not current["verifications"]:
                    current["verifications"].append({"command": "", "expect_output": "", "covers": []})
                for item in parse_id_list(covm.group(2)):
                    if item not in current["verifications"][-1]["covers"]:
                        current["verifications"][-1]["covers"].append(item)
                continue
        elif section == "requirements":
            bm = re.match(r"^\s*[-*+]\s+(.+?)\s*$", line)
            if bm:
                for item in parse_id_list(bm.group(1)):
                    if item not in current["requirements"]:
                        current["requirements"].append(item)
        elif section == "design":
            bm = re.match(r"^\s*[-*+]\s+(.+?)\s*$", line)
            if bm:
                current["design"].append(bm.group(1).strip())

    # Identify leaf tasks (tasks with no children by ID prefix or indentation nesting)
    all_ids = [t["id"] for t in tasks]
    leaves = []
    for i, t in enumerate(tasks):
        tid_prefix = t["id"] + "."
        has_id_child = any(oid.startswith(tid_prefix) for oid in all_ids)
        has_indent_child = (i + 1 < len(tasks)) and (tasks[i + 1]["indent"] > t["indent"])
        if not has_id_child and not has_indent_child:
            leaves.append(t)
    return leaves


def read_frontmatter(path):
    fm = {}
    lines = path.read_text(encoding="utf-8", errors="replace").splitlines()
    if not lines or lines[0].strip() != "---":
        return fm
    for line in lines[1:]:
        if line.strip() == "---":
            break
        if ":" in line and not line[0].isspace():
            k, v = line.split(":", 1)
            k = k.strip()
            if k not in fm:
                fm[k] = v.strip()
    return fm


def update_frontmatter_keys(text, updates):
    lines = text.splitlines(keepends=True)
    if not lines or lines[0].strip() != "---":
        return text
    end_idx = None
    for i in range(1, len(lines)):
        if lines[i].strip() == "---":
            end_idx = i
            break
    if end_idx is None:
        return text

    seen = set()
    new_fm = [lines[0]]
    for line in lines[1:end_idx]:
        if ":" in line and not line[0].isspace():
            k = line.split(":", 1)[0].strip()
            if k in updates and k not in seen:
                val = updates[k]
                new_fm.append(f"{k}: {val}\n" if val else f"{k}:\n")
                seen.add(k)
                continue
        new_fm.append(line)
    for k, val in updates.items():
        if k not in seen:
            new_fm.append(f"{k}: {val}\n" if val else f"{k}:\n")
    new_fm.extend(lines[end_idx:])
    return "".join(new_fm)


def build_covers(leaf):
    out = []
    for step in leaf["verifications"]:
        for c in step.get("covers", []):
            if c not in out:
                out.append(c)
    for r in leaf["requirements"]:
        if r not in out:
            out.append(r)
    return out


def extract_checked_ac(text):
    checked = set()
    in_crit = False
    for line in text.splitlines():
        if re.match(r"^##\s+Criteri di accettazione\s*$", line):
            in_crit = True
            continue
        if in_crit and re.match(r"^##\s+", line):
            in_crit = False
            continue
        if in_crit:
            m = re.match(r"^\s*[-*+]\s+\[([xX])\]\s+(AC-\d+)\b", line)
            if m:
                checked.add(m.group(2))
    return checked


def build_criteria_lines(leaf, covers_list, existing_checked):
    lines = []
    ac_num = 1
    mark1 = "x" if f"AC-{ac_num}" in existing_checked else " "
    if covers_list:
        cov_txt = ", ".join(covers_list)
        lines.append(
            f"- [{mark1}] AC-{ac_num}: Implementare il leaf task Walden {leaf['id']} ({leaf['title']}) coprendo {cov_txt}."
        )
    else:
        lines.append(
            f"- [{mark1}] AC-{ac_num}: Implementare il leaf task Walden {leaf['id']} ({leaf['title']})."
        )
    if leaf["verifications"]:
        for step in leaf["verifications"]:
            ac_num += 1
            mark = "x" if f"AC-{ac_num}" in existing_checked else " "
            parts = []
            if step.get("command"):
                parts.append(f"`{step['command']}`")
            if step.get("expect_output"):
                parts.append(f"output atteso: `{step['expect_output']}`")
            if step.get("covers"):
                parts.append(f"copre: {', '.join(step['covers'])}")
            detail = " — ".join(parts) if parts else "verifica Walden superata"
            lines.append(f"- [{mark}] AC-{ac_num}: Verifica Walden superata: {detail}.")
    else:
        ac_num += 1
        mark = "x" if f"AC-{ac_num}" in existing_checked else " "
        lines.append(f"- [{mark}] AC-{ac_num}: Build e test passano senza regressioni.")
    return lines


def build_verifica_section(leaf, feature_name):
    out = [
        "## Verifica Walden",
        f"- Feature: `{feature_name}` (`.walden/specs/{feature_name}/tasks.md`)",
        f"- Leaf task: `{leaf['id']}` — {leaf['title']}",
    ]
    if leaf["requirements"]:
        reqs = ", ".join(f"`{r}`" for r in leaf["requirements"])
        out.append(f"- Requirements: {reqs}")
    else:
        out.append("- Requirements: n/d")
    if leaf["design"]:
        out.append(f"- Design: {'; '.join(leaf['design'])}")
    else:
        out.append("- Design: n/d")
    if leaf["verifications"]:
        out.append("- Prove:")
        for idx_s, step in enumerate(leaf["verifications"], 1):
            cmd = step.get("command") or "n/d"
            out.append(f"  {idx_s}. Comando: `{cmd}`")
            if step.get("expect_output"):
                out.append(f"     - Output atteso: `{step['expect_output']}`")
            if step.get("covers"):
                cov = ", ".join(f"`{c}`" for c in step["covers"])
                out.append(f"     - Copre: {cov}")
    else:
        out.append("- Prove: nessuna verifica dichiarata in tasks.md")
    return "\n".join(out) + "\n"


def replace_section(text, heading, new_body_lines):
    lines = text.splitlines(keepends=True)
    pat = re.compile(rf"^##\s+{re.escape(heading)}\s*$")
    start = None
    for i, line in enumerate(lines):
        if pat.match(line.rstrip("\r\n")):
            start = i
            break
    if start is None:
        return None
    end = len(lines)
    for j in range(start + 1, len(lines)):
        if re.match(r"^##\s+", lines[j]):
            end = j
            break
    block = [f"## {heading}\n"] + [l + "\n" for l in new_body_lines] + ["\n"]
    return "".join(lines[:start] + block + lines[end:])


def upsert_verifica_section(text, verifica_block):
    lines = text.splitlines(keepends=True)
    pat = re.compile(r"^##\s+Verifica Walden\s*$")
    start = None
    for i, line in enumerate(lines):
        if pat.match(line.rstrip("\r\n")):
            start = i
            break
    if start is not None:
        end = len(lines)
        for j in range(start + 1, len(lines)):
            if re.match(r"^##\s+", lines[j]):
                end = j
                break
        return "".join(lines[:start] + [verifica_block + "\n"] + lines[end:])

    # Insert before ## Note or ## Log, else append
    for anchor in (r"^##\s+Note\s*$", r"^##\s+Log\s*$"):
        apat = re.compile(anchor)
        for i, line in enumerate(lines):
            if apat.match(line.rstrip("\r\n")):
                prefix = "".join(lines[:i])
                if not prefix.endswith("\n\n"):
                    prefix = prefix.rstrip("\n") + "\n\n"
                return prefix + verifica_block + "\n" + "".join(lines[i:])
    base = text.rstrip("\n") + "\n\n" if text.strip() else ""
    return base + verifica_block


def render_new_task(task_id, title, deps, leaf, feature_name, covers_str, criteria_lines, verifica_block):
    if template_path.is_file():
        tpl = template_path.read_text(encoding="utf-8", errors="replace")
    else:
        tpl = (
            "---\n"
            "id: {{ID}}\n"
            "spec: {{SPEC}}\n"
            "title: {{TITLE}}\n"
            "status: todo\n"
            "owner:\n"
            "claimed_at:\n"
            "branch:\n"
            "delivered_commit:\n"
            "approved_commit:\n"
            "review_round:\n"
            "criteria_format: ids\n"
            "depends_on: {{DEPS}}\n"
            "covers:\n"
            "level: forte\n"
            "requires:\n"
            "external_spec:\n"
            "external_id:\n"
            "walden_feature:\n"
            "walden_task:\n"
            "created_at: {{DATE}}\n"
            "---\n\n"
            "# {{ID}} — {{TITLE}}\n\n"
            "## Obiettivo\n\n"
            "## File toccati\n- `path/del/file`\n\n"
            "## Ambiente richiesto\n\n"
            "## Verifica preliminare fattibilità\n\n"
            "## Livello del modello\n- `forte`\n\n"
            "## Criteri di accettazione\n\n"
            "## Note\n\n"
            "## Log\n"
        )
    content = (
        tpl.replace("{{ID}}", task_id)
        .replace("{{SPEC}}", spec_id)
        .replace("{{TITLE}}", title)
        .replace("depends_on: {{DEPS}}", f"depends_on: {deps}" if deps else "depends_on:")
        .replace("{{DEPS}}", deps)
        .replace("{{DATE}}", now_ts)
    )
    content = update_frontmatter_keys(
        content,
        {
            "covers": covers_str,
            "external_spec": f".walden/specs/{feature_name}/tasks.md",
            "external_id": f"{feature_name}:{leaf['id']}",
            "walden_feature": feature_name,
            "walden_task": leaf["id"],
        },
    )
    obj_replaced = replace_section(
        content,
        "Obiettivo",
        [f"Leaf task Walden `{leaf['id']}` (`{feature_name}`): {leaf['title']}."],
    )
    if obj_replaced is not None:
        content = obj_replaced
    crit_replaced = replace_section(content, "Criteri di accettazione", criteria_lines)
    if crit_replaced is not None:
        content = crit_replaced
    content = upsert_verifica_section(content, verifica_block)
    return content


leaves = parse_walden_tasks_md(tasks_md_path)
if not leaves:
    print(f"✗ Nessun leaf task trovato in {tasks_md_path}.", file=sys.stderr)
    sys.exit(1)

if only_leaf:
    selected = [l for l in leaves if l["id"] == only_leaf]
    if not selected:
        avail = ", ".join(l["id"] for l in leaves)
        print(
            f"✗ Leaf task Walden '{only_leaf}' non trovato in {tasks_md_path} (disponibili: {avail}).",
            file=sys.stderr,
        )
        sys.exit(1)
else:
    selected = leaves

spec_tasks_dir.mkdir(parents=True, exist_ok=True)
spec_num = spec_id[len("SPEC-") :]
existing_by_wt = {}
last_num = 0
for tf in sorted(spec_tasks_dir.glob(f"T-{spec_num}-*.md")):
    m = re.match(rf"^T-{re.escape(spec_num)}-(\d+)", tf.name)
    if m:
        last_num = max(last_num, int(m.group(1)))
    fm = read_frontmatter(tf)
    wt = fm.get("walden_task", "").strip()
    if wt and wt not in existing_by_wt:
        existing_by_wt[wt] = tf

changed_files = []
for leaf in selected:
    covers_list = build_covers(leaf)
    covers_str = ", ".join(covers_list)
    verifica_block = build_verifica_section(leaf, feature)

    if leaf["id"] in existing_by_wt:
        tf = existing_by_wt[leaf["id"]]
        old_text = tf.read_text(encoding="utf-8", errors="replace")
        existing_checked = extract_checked_ac(old_text)
        criteria_lines = build_criteria_lines(leaf, covers_list, existing_checked)
        # Aggiorna SOLO i metadati Walden: mai repo:, depends_on:, level:, requires:, skills:, estimate:, status:, owner:.
        new_text = update_frontmatter_keys(
            old_text,
            {
                "walden_feature": feature,
                "walden_task": leaf["id"],
                "external_id": f"{feature}:{leaf['id']}",
                "external_spec": f".walden/specs/{feature}/tasks.md",
                "covers": covers_str,
            },
        )
        crit_replaced = replace_section(new_text, "Criteri di accettazione", criteria_lines)
        if crit_replaced is not None:
            new_text = crit_replaced
        new_text = upsert_verifica_section(new_text, verifica_block)
        if new_text != old_text:
            tf.write_text(new_text, encoding="utf-8")
            changed_files.append(str(tf))
    else:
        last_num += 1
        task_id = f"T-{spec_num}-{last_num:02d}"
        title = override_title if override_title else leaf["title"]
        sl = slugify(title) or f"walden-{slugify(leaf['id'])}"
        tf = spec_tasks_dir / f"{task_id}-{sl}.md"
        criteria_lines = build_criteria_lines(leaf, covers_list, set())
        new_text = render_new_task(
            task_id,
            title,
            override_deps,
            leaf,
            feature,
            covers_str,
            criteria_lines,
            verifica_block,
        )
        tf.write_text(new_text, encoding="utf-8")
        existing_by_wt[leaf["id"]] = tf
        changed_files.append(str(tf))

for p in changed_files:
    print(p)
PYWSYNC
}

_sync_walden_tasks_apply() {
  local sf st wf
  sf="$(spec_file "$SYNC_WALDEN_SPEC")" || return 1
  st="$(fm_get "$sf" status)"
  [ "$st" != "done" ] || { echo "✗ $SYNC_WALDEN_SPEC è chiusa: apri una nuova spec (amends: $SYNC_WALDEN_SPEC)." >&2; return 1; }
  [ "$st" != "frozen" ] || echo "→ Attenzione: $SYNC_WALDEN_SPEC è congelata. Sincronizza solo task coerenti con la spec." >&2
  wf="$(fm_get "$sf" walden_feature)"
  [ -n "$wf" ] || { echo "✗ $SYNC_WALDEN_SPEC non ha walden_feature: configurato." >&2; return 1; }
  _walden_valid_feature_slug "$wf" || { echo "✗ $SYNC_WALDEN_SPEC: walden_feature '$wf' non valido." >&2; return 1; }
  [ -f ".walden/specs/$wf/tasks.md" ] || { echo "✗ File .walden/specs/$wf/tasks.md non trovato." >&2; return 1; }
  _walden_sync_tasks_py "$SYNC_WALDEN_SPEC" "$wf" "$TASKS_DIR" "" "" "" "$(now)"
}

cmd_sync_walden_tasks() {
  local usage="Uso: task.sh sync-walden-tasks SPEC-NNN"
  local spec="${1:-}"
  [ "$#" = 1 ] && [[ "$spec" =~ ^SPEC-[0-9]+$ ]] || die "$usage"
  SYNC_WALDEN_SPEC="$spec"
  local sf wf changed="" count=0
  sf="$(spec_file "$spec")"
  wf="$(fm_get "$sf" walden_feature)"
  [ -n "$wf" ] || die "$spec non ha walden_feature: configurato."
  if [ "$PUSH_META" = 1 ]; then
    lock; require_base
    transact "task($spec): sync-walden-tasks ($wf)" _sync_walden_tasks_apply
    if [ "${TRANSACTION_CHANGED:-0}" = 1 ]; then
      changed="$(git diff-tree --no-commit-id --name-only -r HEAD)"
    fi
  else
    changed="$(_sync_walden_tasks_apply)" || exit 1
  fi
  if [ -n "$changed" ]; then
    count="$(printf '%s\n' "$changed" | awk 'NF{c++} END{print c+0}')"
    ok "$spec: sincronizzati $count file task da .walden/specs/$wf/tasks.md."
  else
    ok "$spec: tutti i task Walden da .walden/specs/$wf/tasks.md sono già sincronizzati (nessuna modifica)."
  fi
}

_walden_log_apply() {
  local tf
  tf="$(task_file "$WALDEN_LOG_TASK")" || return 1
  log_line "$tf" "$WALDEN_LOG_MSG"
  echo "$tf"
}

_walden_record_task_log() {
  local tid="$1" msg="$2"
  WALDEN_LOG_TASK="$tid"
  WALDEN_LOG_MSG="$msg"
  if [ "$(git rev-parse --abbrev-ref HEAD 2>/dev/null || true)" != "$STATE_BRANCH" ]; then
    return 0
  fi
  if ! state_split && [ "$PUSH_CODE" = 0 ]; then
    ( PUSH_META=0 transact "task($tid): evidenza walden" _walden_log_apply ) >/dev/null 2>&1 ||
      info "⚠ Impossibile committare la voce di log Walden su $tid (stato del task preservato)."
  else
    ( transact "task($tid): evidenza walden" _walden_log_apply ) >/dev/null 2>&1 ||
      info "⚠ Impossibile committare la voce di log Walden su $tid (stato del task preservato)."
  fi
}

_walden_leaf_is_checked() {
  local wf="$1" wt="$2"
  local tmd=".walden/specs/$wf/tasks.md"
  [ -f "$tmd" ] || return 1
  awk -v wt="$wt" '
    /^---[[:space:]]*$/ { if (NR==1) { fm=1; next } else if (fm) { fm=0; next } }
    fm { next }
    /^[[:space:]]*[-*+][[:space:]]+\[[xX]\][[:space:]]+/ {
      line=$0
      sub(/^[[:space:]]*[-*+][[:space:]]+\[[xX]\][[:space:]]+/, "", line)
      split(line, a, /[[:space:]]+/)
      id=a[1]; sub(/\.$/, "", id)
      if (id == wt) { found=1; exit 0 }
    }
    END { exit(found ? 0 : 1) }
  ' "$tmd"
}

_walden_after_finish() {
  local arg tid="" tf sid sf wt wf cli_ok=0 is_last=0
  for arg in "$@"; do
    case "$arg" in
      T-[0-9]*-[0-9]*) tid="$arg"; break ;;
    esac
  done
  [ -n "$tid" ] || tid="${ID:-}"
  [ -n "$tid" ] || return 0
  tf="$(task_file "$tid" 2>/dev/null)" || return 0
  [ "$(fm_get "$tf" status)" = done ] || return 0
  sid="$(fm_get "$tf" spec)"
  sf="$(spec_file "$sid" 2>/dev/null)" || return 0
  wt="$(fm_get "$tf" walden_task)"
  wf="$(fm_get "$tf" walden_feature)"
  [ -n "$wf" ] || wf="$(fm_get "$sf" walden_feature)"
  if [ -z "$wt" ] && [ -z "$wf" ]; then
    return 0
  fi
  if [ -z "$wf" ] || ! _walden_valid_feature_slug "$wf"; then
    [ -z "$wt" ] || info "⚠ Evidenza Walden pendente per $tid: walden_feature mancante o non valido."
    return 0
  fi
  case "$(fm_get "$sf" status)" in done|ready) is_last=1 ;; esac

  if _walden_require_cli 2>/dev/null; then
    cli_ok=1
  fi

  if [ -n "$wt" ]; then
    if [ "$cli_ok" != 1 ]; then
      info "⚠ Evidenza Walden pendente per $tid ($wf/$wt): CLI walden >= v0.10.4 non disponibile. Esegui manualmente: walden task complete $wf $wt --json"
      _walden_record_task_log "$tid" "walden-evidence: pendente ($wf/$wt) — CLI walden non disponibile o < v0.10.4"
    else
      local action="" w_out="" w_rc=0 parsed="" status_tag="" summary=""
      if _walden_leaf_is_checked "$wf" "$wt"; then
        action="verify --task"
        w_out="$("$WALDEN_BIN" verify "$wf" --task "$wt" --json 2>&1)" || w_rc=$?
      else
        action="task complete"
        w_out="$("$WALDEN_BIN" task complete "$wf" "$wt" --json 2>&1)" || w_rc=$?
        if [ "$w_rc" != 0 ] || printf '%s' "$w_out" | grep -qiE 'already[[:space:]]+(completed|complete|done)'; then
          if printf '%s' "$w_out" | grep -qiE 'already[[:space:]]+(completed|complete|done)'; then
            action="verify --task"
            w_rc=0
            w_out="$("$WALDEN_BIN" verify "$wf" --task "$wt" --json 2>&1)" || w_rc=$?
          fi
        fi
      fi
      if command -v python3 >/dev/null 2>&1; then
        parsed="$(W_OUT="$w_out" W_RC="$w_rc" python3 - <<'PYWEV'
import json
import os

raw = os.environ["W_OUT"]
rc = int(os.environ["W_RC"])
ok = (rc == 0)
summary = ""
try:
    d = json.loads(raw)
    if isinstance(d, dict):
        res = d.get("result") if isinstance(d.get("result"), dict) else {}
        if d.get("ok") is False or res.get("exit_code", 0) not in (0, None):
            ok = False
        summary = str(res.get("summary") or d.get("summary") or "").strip()
except Exception:
    pass
if not summary:
    first = raw.strip().splitlines()[0] if raw.strip() else f"exit {rc}"
    summary = first[:200]
summary = " ".join(summary.split())
print(("OK\t" if ok else "ERR\t") + summary)
PYWEV
)"
        status_tag="${parsed%%	*}"
        summary="${parsed#*	}"
      else
        if [ "$w_rc" = 0 ]; then status_tag=OK; else status_tag=ERR; fi
        summary="exit $w_rc"
      fi
      if [ "$status_tag" = OK ]; then
        ok "Evidenza Walden registrata ($action $wf/$wt): $summary"
        _walden_record_task_log "$tid" "walden-evidence: ok ($action $wf/$wt) — $summary"
      else
        info "⚠ Evidenza Walden pendente per $tid ($wf/$wt): '$action' fallito ($summary). Stato del task preservato; completa a mano con: walden $action $wf $wt --json"
        _walden_record_task_log "$tid" "walden-evidence: pendente ($action $wf/$wt fallito) — $summary"
      fi
    fi
  fi

  if [ "$is_last" = 1 ]; then
    if [ "$cli_ok" != 1 ]; then
      info "⚠ Riepilogo Walden ($wf) alla chiusura di $sid saltato: CLI walden >= v0.10.4 non disponibile."
      return 0
    fi
    local tr_out="" tr_rc=0 rc_out="" rc_rc=0
    tr_out="$("$WALDEN_BIN" trace "$wf" --json 2>&1)" || tr_rc=$?
    rc_out="$("$WALDEN_BIN" release check "$wf" --json 2>&1)" || rc_rc=$?
    if command -v python3 >/dev/null 2>&1; then
      W_FEATURE="$wf" W_VER="$WALDEN_VERSION" \
      W_TR_OUT="$tr_out" W_TR_RC="$tr_rc" \
      W_RC_OUT="$rc_out" W_RC_RC="$rc_rc" \
      python3 - <<'PYWSUM'
import json
import os
import re

feature = os.environ["W_FEATURE"]
ver = os.environ["W_VER"]
tr_out = os.environ["W_TR_OUT"]
tr_rc = int(os.environ["W_TR_RC"])
rc_out = os.environ["W_RC_OUT"]
rc_rc = int(os.environ["W_RC_RC"])

# 1. walden trace (read-only; tollerante verso versioni senza trace)
tr_data = None
try:
    parsed = json.loads(tr_out)
    if isinstance(parsed, dict):
        tr_data = parsed
except Exception:
    pass

unsupported_re = re.compile(r"unknown\s+(sub)?command|unrecognized|not\s+found|usage:", re.IGNORECASE)
if tr_rc != 0 and (tr_data is None or tr_data.get("ok") is False) and unsupported_re.search(tr_out or ""):
    print(f"→ Walden trace ({feature}): comando 'trace' non supportato da walden v{ver} (ignorato).")
elif tr_data is not None and tr_rc == 0 and tr_data.get("ok") is not False:
    res = tr_data.get("result") if isinstance(tr_data.get("result"), dict) else {}
    summary = res.get("summary") or tr_data.get("summary") or ""
    if not summary:
        tr_obj = res.get("trace") if isinstance(res.get("trace"), dict) else tr_data.get("trace")
        if isinstance(tr_obj, dict):
            st_cnt = len(tr_obj.get("statements") or [])
            hl_cnt = len(tr_obj.get("holes") or [])
            summary = f"{st_cnt} statement(s), {hl_cnt} hole(s)"
        else:
            summary = "ok"
    print(f"✓ Walden trace ({feature}): {summary}")
else:
    snippet = ""
    if tr_data is not None:
        res = tr_data.get("result") if isinstance(tr_data.get("result"), dict) else {}
        snippet = str(res.get("summary") or tr_data.get("summary") or "")
    if not snippet:
        snippet = (tr_out.strip().splitlines()[0] if tr_out.strip() else f"exit {tr_rc}")[:200]
    print(f"→ Walden trace ({feature}): avviso — {snippet}")

# 2. walden release check (read-only)
rc_data = None
try:
    parsed = json.loads(rc_out)
    if isinstance(parsed, dict):
        rc_data = parsed
except Exception:
    pass

if rc_data is not None:
    res = rc_data.get("result") if isinstance(rc_data.get("result"), dict) else {}
    rel = res.get("release") if isinstance(res.get("release"), dict) else {}
    releasable = rel.get("releasable")
    if releasable is None:
        releasable = (rc_rc == 0 and rc_data.get("ok") is not False)
    summary = str(res.get("summary") or rc_data.get("summary") or ("RELEASABLE" if releasable else "NOT RELEASABLE"))
    mark = "✓" if releasable else "→"
    print(f"{mark} Walden release check ({feature}): {summary}")
    blockers = res.get("blockers") if isinstance(res.get("blockers"), list) else rc_data.get("blockers")
    if isinstance(blockers, list) and blockers:
        for b in blockers[:5]:
            print(f"  - {b}")
else:
    snippet = (rc_out.strip().splitlines()[0] if rc_out.strip() else f"exit {rc_rc}")[:200]
    print(f"→ Walden release check ({feature}): avviso — {snippet}")
PYWSUM
    else
      info "Walden trace ($wf): exit $tr_rc; release check: exit $rc_rc."
    fi
  fi
  return 0
}

_freeze_apply() {
  require_operator persona || return 1
  local sf tg wf; sf="$(spec_file "$ID")" || return 1
  [ "$(fm_get "$sf" status)" = "draft" ] || { echo "✗ $ID non è in draft (stato: $(fm_get "$sf" status))" >&2; return 1; }
  [ -n "$(find "$TASKS_DIR/$ID" -name 'T-*.md' 2>/dev/null)" ] || { echo "✗ $ID non ha task: scomponila prima di congelarla" >&2; return 1; }
  tg="${FREEZE_TARGET:-$(fm_get "$sf" target)}"
  valid_target "$tg" || { echo "✗ target '$tg' sconosciuto: corrente, futura o un nome di versione (es. 2.0)" >&2; return 1; }
  # Rifiuto prima di toccare la spec: nessuna modifica resta nel checkout.
  if is_lane_target "$tg" && state_split; then
    echo "✗ Le corsie future non sono disponibili con STATE_BRANCH ($STATE_BRANCH): usa la corsia corrente." >&2; return 1
  fi
  if spec_is_sdd "$sf" && [ "${FREEZE_SKIP_SDD:-0}" != 1 ]; then
    local sdd_err
    if ! sdd_err="$(_sdd_validate_py "$ID" "$sf" "$SPECS_DIR" "$TASKS_DIR" freeze text 2>&1)"; then
      printf '%s\n' "$sdd_err" >&2
      echo "✗ $ID: freeze SDD bloccato. Completa validazione, approvazione fasi e copertura AC, oppure usa --skip-sdd-check \"<motivo>\"." >&2
      return 1
    fi
  fi
  wf="$(fm_get "$sf" walden_feature)"
  if [ -n "$wf" ] && [ "${FREEZE_SKIP_WALDEN:-0}" != 1 ]; then
    if ! _walden_validate_freeze "$ID" "$wf"; then
      echo "✗ $ID: freeze Walden bloccato per feature '$wf'. Approva e mantieni fresche le 3 fasi (requirements, design, tasks) in Walden, oppure usa --skip-walden-check \"<motivo>\"." >&2
      return 1
    fi
  fi
  [ -z "$FREEZE_TARGET" ] || fm_set "$sf" target "$FREEZE_TARGET"
  # Il target si decide al freeze: una spec non corrente ha un ramo di integrazione proprio.
  if is_lane_target "$tg"; then fm_set "$sf" lane_branch "lane/$(basename "$sf" .md)"; fi
  if spec_is_sdd "$sf" && [ "${FREEZE_SKIP_SDD:-0}" = 1 ]; then
    fm_set "$sf" sdd_check_skipped "$FREEZE_SKIP_SDD_REASON"
    _spec_log_line "$sf" "skip-sdd-check: $FREEZE_SKIP_SDD_REASON"
  fi
  if [ -n "$wf" ] && [ "${FREEZE_SKIP_WALDEN:-0}" = 1 ]; then
    fm_set "$sf" walden_check_skipped "$FREEZE_SKIP_WALDEN_REASON"
    _spec_log_line "$sf" "skip-walden-check: $FREEZE_SKIP_WALDEN_REASON"
  fi
  fm_set "$sf" status frozen; fm_set "$sf" frozen_at "$(now)"
  echo "$sf"
}
cmd_freeze() {
  local usage='Uso: task.sh freeze SPEC-NNN [--target corrente|futura|<versione>] [--skip-sdd-check "<motivo>"] [--skip-walden-check "<motivo>"]'
  ID="${1:-}"; FREEZE_TARGET=""; FREEZE_SKIP_SDD=0; FREEZE_SKIP_SDD_REASON=""; FREEZE_SKIP_WALDEN=0; FREEZE_SKIP_WALDEN_REASON=""
  [ -n "$ID" ] || die "$usage"
  shift
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --target)
        [ "$#" -ge 2 ] && [ -n "${2:-}" ] && [[ "$2" != --* ]] || die "Indica il target dopo --target."
        FREEZE_TARGET="$2"; shift 2 ;;
      --skip-sdd-check)
        [ "$#" -ge 2 ] && [ -n "$(printf '%s' "${2:-}" | tr -d '[:space:]')" ] && [[ "$2" != --* ]] ||
          die 'Uso: --skip-sdd-check "<motivo>" (richiede un motivo non vuoto).'
        case "$2" in *$'\n'*|*$'\r'*) die "Il motivo di --skip-sdd-check deve stare su una riga." ;; esac
        FREEZE_SKIP_SDD=1; FREEZE_SKIP_SDD_REASON="$2"; shift 2 ;;
      --skip-sdd-check=*)
        FREEZE_SKIP_SDD_REASON="${1#--skip-sdd-check=}"
        [ -n "$(printf '%s' "$FREEZE_SKIP_SDD_REASON" | tr -d '[:space:]')" ] ||
          die 'Uso: --skip-sdd-check "<motivo>" (richiede un motivo non vuoto).'
        case "$FREEZE_SKIP_SDD_REASON" in *$'\n'*|*$'\r'*) die "Il motivo di --skip-sdd-check deve stare su una riga." ;; esac
        FREEZE_SKIP_SDD=1; shift ;;
      --skip-walden-check)
        [ "$#" -ge 2 ] && [ -n "$(printf '%s' "${2:-}" | tr -d '[:space:]')" ] && [[ "$2" != --* ]] ||
          die 'Uso: --skip-walden-check "<motivo>" (richiede un motivo non vuoto).'
        case "$2" in *$'\n'*|*$'\r'*) die "Il motivo di --skip-walden-check deve stare su una riga." ;; esac
        FREEZE_SKIP_WALDEN=1; FREEZE_SKIP_WALDEN_REASON="$2"; shift 2 ;;
      --skip-walden-check=*)
        FREEZE_SKIP_WALDEN_REASON="${1#--skip-walden-check=}"
        [ -n "$(printf '%s' "$FREEZE_SKIP_WALDEN_REASON" | tr -d '[:space:]')" ] ||
          die 'Uso: --skip-walden-check "<motivo>" (richiede un motivo non vuoto).'
        case "$FREEZE_SKIP_WALDEN_REASON" in *$'\n'*|*$'\r'*) die "Il motivo di --skip-walden-check deve stare su una riga." ;; esac
        FREEZE_SKIP_WALDEN=1; shift ;;
      *) die "$usage" ;;
    esac
  done
  valid_target "$FREEZE_TARGET" || die "target '$FREEZE_TARGET' sconosciuto: corrente, futura o un nome di versione (es. 2.0)"
  require_base; transact "spec($ID): freeze" _freeze_apply
  local sf lb; sf="$(spec_file "$ID")"; lb="$(fm_get "$sf" lane_branch)"
  if [ -n "$lb" ]; then
    # Il ramo di corsia parte da develop (che ora contiene il freeze); se c'è già, si riusa.
    if [ "$PUSH_CODE" = 1 ]; then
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
    [1-9]|[1-9][0-9]|100) ;;
    *) die "MAX_WORKERS deve essere un numero da 1 a 100 (valore: '$MAX_WORKERS')." ;;
  esac
}

require_worker_slot() (
  local f active=0
  # In remoto sync_base può aver aggiornato il cap prima di questo tentativo.
  MAX_WORKERS=100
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
  local branch tip CODE_REPO="" CODE_DIR="" CODE_BASE=""
  branch="$(fm_get "$1" branch)"
  [ -n "$branch" ] || return 1
  task_code_context "$1" || return 1
  tip="$(published_commit "$branch")" || return 1
  [ -n "$tip" ] && [ "$tip" != "$(fm_get "$1" delivered_commit)" ]
}

_claim_apply() {
  local tf sf st owner dep; tf="$(task_file "$ID")" || return 1; sf="$(spec_file "$(fm_get "$tf" spec)")" || return 1
  case "$(fm_get "$sf" status)" in
    frozen) ;;
    parked) echo "✗ La spec $(fm_get "$tf" spec) è parcheggiata (parked): riportala in draft e congelala prima di prenotare." >&2; return 1 ;;
    *) echo "✗ La spec $(fm_get "$tf" spec) non è congelata: niente sviluppo." >&2; return 1 ;;
  esac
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
  # Un ramo collegato con adopt (o di un claim precedente) resta quello del task.
  local newbr="" other msg
  if [ -z "$(fm_get "$tf" branch)" ]; then
    if msg="$(branch_template_error)"; then echo "✗ $msg" >&2; return 1; fi
    newbr="$(branch_name_for "$tf")" || { echo "✗ $ID: BRANCH_TEMPLATE '$BRANCH_TEMPLATE' non produce un nome di ramo valido." >&2; return 1; }
    for other in $(all_tasks); do
      [ "$other" = "$tf" ] && continue
      if [ "$(fm_get "$other" status)" != done ] && [ "$(fm_get "$other" branch)" = "$newbr" ]; then
        echo "✗ $ID: il ramo $newbr è già di $(fm_get "$other" id): il template deve dare nomi distinti (usa {id})." >&2; return 1
      fi
    done
  fi
  local claim_identity
  if [ -n "${CLAIM_MEMBER:-}" ]; then
    claim_identity="$(_claim_member_identity "$tf" "$CLAIM_MEMBER")" || return 1
  else
    claim_identity="$(me)"
  fi
  local TASKFLOW_ME="$claim_identity"
  fm_set "$tf" status in-progress; fm_set "$tf" owner "$claim_identity"; fm_set "$tf" claimed_at "$(now)"
  [ -z "${CLAIM_ESTIMATE:-}" ] || fm_set "$tf" estimate "$CLAIM_ESTIMATE"
  [ -z "$newbr" ] || fm_set "$tf" branch "$newbr"
  if [ "$AGENTIC" = 1 ]; then
    fm_set "$tf" approved_commit ""
    if [ -n "$(fm_get "$tf" delivered_commit)" ]; then fm_set "$tf" delivered_commit ""; fi
    # Una PR chiusa senza merge appartiene alla consegna precedente.
    if [ -n "$(fm_get "$tf" integration_commit)" ]; then fm_set "$tf" integration_commit ""; fm_set "$tf" pr_url ""; fi
  fi
  log_line "$tf" "claim${st:+ (era $st)}"
  echo "$tf"
}
cmd_claim() {
  local CLAIM_MEMBER="" no_branch=0 claim_msg est_set=0 est_arg="" est_err
  local usage="Uso: task.sh claim T-NNN-NN [--no-branch] [--member <membro>] [--estimate <durata>]"
  ID="${1:-}"; [ -n "$ID" ] || die "$usage"
  shift
  CLAIM_ESTIMATE=""
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --no-branch) no_branch=1 ;;
      --member)
        [ -z "$CLAIM_MEMBER" ] && [ -n "${2:-}" ] && [[ "$2" != --* ]] || die "$usage"
        CLAIM_MEMBER="$2"; shift ;;
      --estimate) [ $# -ge 2 ] || die "--estimate richiede una durata (es. 15m, 1h30m, 2h). $usage"; est_set=1; est_arg="$2"; shift ;;
      --estimate=*) est_set=1; est_arg="${1#--estimate=}" ;;
      *) die "claim: opzione sconosciuta: $1. $usage" ;;
    esac
    shift
  done
  if [ "$est_set" = 1 ]; then
    est_err="$(estimate_error "$est_arg")"
    [ -z "$est_err" ] || die "$ID: $est_err"
    CLAIM_ESTIMATE="$(estimate_normalize "$(estimate_minutes "$est_arg")")"
  fi
  # Anche il controllo dell'indice va serializzato con il commit del collega.
  lock
  # La modalità agentica non assegna task finché la squadra proposta non è confermata da una persona.
  if [ "$AGENTIC" = 1 ] && [ -f team.tsv ] && ! team_confirmed; then
    die "team.tsv non è confermato: rivedi la squadra e scrivi chi e quando dopo '# confermato:'. Fino ad allora niente assegnazioni."
  fi
  claim_msg="task($ID): claim"
  if [ -z "$CLAIM_MEMBER" ]; then
    _claim_level_check
    claim_msg="$claim_msg by $(me)"
  fi
  require_base; transact "$claim_msg" _claim_apply
  local tf br owner; tf="$(task_file "$ID")"; br="$(fm_get "$tf" branch)"
  [ "$(fm_get "$tf" status)" = in-progress ] ||
    die "$ID: escalation registrata, serve authorize-review prima di prenotare."
  owner="$(fm_get "$tf" owner)"
  _usage_mark_baseline "$ID"
  ok "$ID prenotato da $owner."
  if [ "$AGENTIC" = 1 ]; then
    info "Delega l'esecuzione a un subagente asincrono (o Herdr) nella worktree per mantenere libera la finestra di conversazione principale."
  fi
  if [ "$owner" != "$(me)" ]; then
    info "Per i prossimi comandi del task usa TASKFLOW_ME=$(printf '%q' "$owner")."
  fi
  _multirepo_branch_guidance "$tf"
  if [ "$BRANCHES" = 1 ] && [ "$AGENTIC" != 1 ] && [ "$no_branch" = 0 ]; then
    if git ls-remote --exit-code --heads "$REMOTE" "$br" >/dev/null 2>&1; then
      git fetch -q "$REMOTE" "$br" && git switch -q -c "$br" --track "$REMOTE/$br" 2>/dev/null || git switch -q "$br"
      ok "Ripreso il ramo esistente $br (task sospeso in precedenza)."
    else
      if state_split; then
        # Il ramo del task parte dal codice integrato, non dal ramo di stato.
        git switch -q -c "$br" "$(code_tip)" || die "Creazione del ramo $br non riuscita."
      else
        git switch -q -c "$br"
      fi
      ok "Sei sul ramo $br — buon lavoro."
    fi
  fi
}

_release_apply() {
  local tf owner state; tf="$(task_file "$ID")" || return 1; owner="$(fm_get "$tf" owner)"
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
    [ "$AGENTIC" != 1 ] || init_backports "$tf" || return 1
    if [ "${SKIP_HUMAN_TEST:-0}" = 1 ]; then
      log_line "$tf" "skip-human-test: $SKIP_HUMAN_TEST_REASON"
    fi
    if [ -z "${RELEASE_TOKENS:-}" ]; then
      local _u_out _u_net _u_cache _u_cost _u_cred _u_bd _u_mod
      _u_out="$(_usage_consume_delta "$ID" worker)"
      if [ -n "$_u_out" ]; then
        IFS=$'\x1f' read -r _u_net _u_cache _u_cost _u_cred _u_bd _u_mod <<< "$_u_out"
        [ "${_u_net:-0}" -gt 0 ] 2>/dev/null && RELEASE_TOKENS="$_u_net"
        [ "${_u_cache:-0}" -gt 0 ] 2>/dev/null && _task_add_cache_tokens "$tf" "$_u_cache"
        [ -n "${_u_cost:-}" ] && _task_add_float_field "$tf" cost_usd "$_u_cost" 4
        if [ -n "${_u_cred:-}" ]; then
          _task_add_float_field "$tf" credits "$_u_cred" 2
          [ -n "$(fm_get "$tf" credit_source)" ] || fm_set "$tf" credit_source "${CREDIT_SOURCE:-estimated}"
        fi
        [ -n "${_u_bd:-}" ] && _task_merge_usage_breakdown "$tf" "$_u_bd"
        if [ -z "${RELEASE_MODEL:-}" ] && [ -z "$(fm_get "$tf" model)" ] && [ -n "${_u_mod:-}" ]; then
          RELEASE_MODEL="$_u_mod"
        fi
      fi
    fi
    if [ -z "${RELEASE_MODEL:-}" ] && [ -z "$(fm_get "$tf" model)" ]; then
      RELEASE_MODEL="$(_detect_runtime_model)"
    fi
    [ -z "${RELEASE_MODEL:-}" ] || fm_set "$tf" model "$RELEASE_MODEL"
    [ -z "${RELEASE_TOKENS:-}" ] || _task_add_tokens "$tf" "$RELEASE_TOKENS"
    local done_log="done"
    [ -z "${RELEASE_MODEL:-}" ] || done_log="$done_log — modello=$RELEASE_MODEL"
    [ -z "${RELEASE_TOKENS:-}" ] || done_log="$done_log — token=$RELEASE_TOKENS"
    fm_set "$tf" status done; log_line "$tf" "$done_log"
  else
    fm_set "$tf" status suspended; log_line "$tf" "suspended: $REASON"
  fi
  echo "$tf"
  close_spec_if_done "$tf"
}
# Con tutti i task done e nessun backport pendente la spec si chiude (o diventa ready se è di una corsia futura): stampa il file se cambia.
close_spec_if_done() {
  local tf="$1" sf all=1 t next
  sf="$(spec_file "$(fm_get "$tf" spec)")" || return 1
  for t in $(find "$TASKS_DIR/$(fm_get "$tf" spec)" -name 'T-*.md'); do
    [ "$(fm_get "$t" status)" = done ] && [ -z "$(fm_get "$t" backport_pending)" ] || all=0
  done
  if [ "$all" = 1 ]; then
    if is_lane_target "$(spec_target "$sf")"; then next=ready; else next=done; fi
    if [ "$(fm_get "$sf" status)" != "$next" ]; then
      fm_set "$sf" status "$next"
      echo "$sf"
    fi
  fi
}
cmd_release() {
  ID="${1:-}"; MODE=""; REASON=""; FORCE=0; RELEASE_MODEL=""; RELEASE_TOKENS=""; shift || true
  while [ $# -gt 0 ]; do
    case "$1" in
      --done) MODE=done; shift ;;
      --suspend) MODE=suspend; REASON="${2:-}"; shift 2 || shift ;;
      --force) FORCE=1; shift ;;
      --model)
        [ -n "${2:-}" ] && [[ "$2" != --* ]] || die "Manca il valore per --model."
        case "$2" in *$'\r'*|*$'\n'*|*$'\t'*) die "Il valore di --model deve stare su una riga." ;; esac
        [ -z "$RELEASE_MODEL" ] || die "Specifica un solo modello."
        RELEASE_MODEL="$2"; shift 2 ;;
      --tokens)
        [ -n "${2:-}" ] && [[ "$2" != --* ]] || die "Manca il valore per --tokens."
        case "$2" in *$'\r'*|*$'\n'*|*$'\t'*) die "Il valore di --tokens deve stare su una riga." ;; esac
        [ -z "$RELEASE_TOKENS" ] || die "Specifica un solo valore di token."
        [[ "$2" =~ ^[0-9]+$ ]] || die "Valore non valido per --tokens: '$2' (atteso intero non negativo)."
        RELEASE_TOKENS="$2"; shift 2 ;;
      *) die "Opzione sconosciuta: $1." ;;
    esac
  done
  [ -n "$ID" ] && [ -n "$MODE" ] || die "Uso: task.sh release T-NNN-NN --done [--model <modello>] [--tokens <N>] | --suspend \"motivo\" [--force]"
  [ "$AGENTIC" != 1 ] || die "In modalità agentica usa finish o pause dal checkout del ramo base."
  [ "$MODE" = suspend ] && [ -z "$REASON" ] && die "Indica il motivo della sospensione."
  if [ "$MODE" != done ] && { [ -n "$RELEASE_MODEL" ] || [ -n "$RELEASE_TOKENS" ]; }; then
    die "--model e --tokens si usano solo con --done."
  fi
  if [ "$MODE" = suspend ] && [ "$BRANCHES" = 1 ] && [ "$PUSH_CODE" = 1 ]; then
    local tf0 br; tf0="$(task_file "$ID")"; br="$(fm_get "$tf0" branch)"
    git ls-remote --exit-code --heads "$REMOTE" "$br" >/dev/null 2>&1 || info "Attenzione: il ramo $br non è su $REMOTE. Pushalo, così chi riprende il task trova il lavoro."
  fi
  require_base; transact "task($ID): $MODE" _release_apply
  ok "$ID rilasciato ($MODE)."
}

cmd_list() {
  local filter="${1:-}" f st delivered approval round sp lane lvl profile check_state repo
  printf '%-10s %-8s %-10s %s\n' SPEC STATO CORSIA TITOLO
  for f in $(all_specs); do printf '%-10s %-8s %-10s %s\n' "$(fm_get "$f" id)" "$(fm_get "$f" status)" "$(spec_target "$f")" "$(fm_get "$f" title)"; done
  echo
  # In un hub con REPOS (SPEC-015 RF-4) la colonna REPO dice dove sta il codice del task: il fratello o l'hub.
  if [ -n "$REPOS" ]; then
    printf '%-10s %-12s %-18s %-10s %-8s %-10s %s\n' TASK STATO OWNER CORSIA LIVELLO REPO TITOLO
  else
    printf '%-10s %-12s %-18s %-10s %-8s %s\n' TASK STATO OWNER CORSIA LIVELLO TITOLO
  fi
  for f in $(all_tasks); do
    st="$(fm_get "$f" status)"
    [ -z "$filter" ] || [ "$filter" = "$st" ] || continue
    delivered="$(fm_get "$f" delivered_commit)"
    approval="$(fm_get "$f" approved_commit)"
    round="$(fm_get "$f" review_round)"
    sp="$(find "$SPECS_DIR" -maxdepth 1 -name "$(fm_get "$f" spec)-*.md" 2>/dev/null | head -1)"
    if [ -n "$sp" ]; then lane="$(spec_target "$sp")"; else lane="?"; fi
    lvl="$(fm_get "$f" level)"
    printf '%-10s %-12s %-18s %-10s %-8s ' "$(fm_get "$f" id)" "$st" "$(fm_get "$f" owner)" "$lane" "${lvl:-forte}"
    if [ -n "$REPOS" ]; then repo="$(fm_get "$f" repo)"; printf '%-10s ' "${repo:-$REPO_HUB}"; fi
    printf '%s' "$(fm_get "$f" title)"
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
spec_frozen_part() {
  awk -v promotion="${1:-0}" '
    /^---[[:space:]]*$/{n++}
    n==1 && (/^status:/ || /^frozen_at:/ || (promotion && /^target:/)) {next}
    {sub(/\r$/,""); print}
  '
}

spec_transition_field() {
  awk -v key="$1:" '/^---[[:space:]]*$/{n++;next} n==1 && $1==key {print $2;exit}'
}

valid_spec_promotion() {
  local old="$1" new="$2" old_target old_lane line prefix
  [ "$(printf '%s\n' "$old" | spec_transition_field status)" = ready ] &&
    [ "$(printf '%s\n' "$new" | spec_transition_field status)" = done ] &&
    [ "$(printf '%s\n' "$new" | spec_transition_field target)" = corrente ] || return 1
  old_target="$(printf '%s\n' "$old" | spec_transition_field target)"
  is_lane_target "$old_target" || return 1
  old_lane="$(printf '%s\n' "$old" | spec_transition_field lane_branch)"
  case "$old_lane" in lane/?*) ;; *) return 1 ;; esac
  line="${new##*$'\n'}"
  prefix="${new%$'\n'*}"
  case "$line" in "- "*" — promote $old_lane verso $BASE_BRANCH"|"- "*" — promote $old_lane verso release/"?*) ;; *) return 1 ;; esac
  case "$prefix" in
    *$'\n\n## Promozione') prefix="${prefix%$'\n\n## Promozione'}" ;;
    *) return 1 ;;
  esac
  prefix="$(printf '%s\n' "$prefix")"
  [ "$(printf '%s\n' "$old" | spec_frozen_part 1)" = "$(printf '%s\n' "$prefix" | spec_frozen_part 1)" ]
}

is_commit_id() { [[ "$1" =~ ^([[:xdigit:]]{40}|[[:xdigit:]]{64})$ ]]; }

check_review_metadata() {
  local f="$1" id="$2" st="$3" delivered approval round branch manual_test
  delivered="$(fm_get "$f" delivered_commit)"
  approval="$(fm_get "$f" approved_commit)"
  round="$(fm_get "$f" review_round)"
  manual_test="$(fm_get "$f" manual_test_commit)"

  case "$st" in
    in-progress|in-review|integrating|changes-requested)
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
  if [ -n "$manual_test" ] && ! is_commit_id "$manual_test"; then
    e "$id: manual_test_commit deve essere uno SHA completo"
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
    integrating)
      [ -n "$(fm_get "$f" branch)" ] && [ -n "$delivered" ] && [ -n "$approval" ] ||
        e "$id integrating senza branch/delivered_commit/approved_commit"
      is_commit_id "$(fm_get "$f" integration_commit)" ||
        e "$id: integrating richiede integration_commit (SHA completo)"
      ;;
  esac
  case "$(fm_get "$f" pr_url)" in
    ""|http://?*|https://?*) ;;
    *) e "$id: pr_url deve essere un indirizzo http(s)" ;;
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

# La tabella della spec può usare ID completi o il suffisso di un task della stessa spec.
spec_task_dependencies() {
  awk -F'|' -v task="$2" '
    function trim(s) { gsub(/^[[:space:]]+|[[:space:]]+$/, "", s); return s }
    /^##[[:space:]]+5\.[[:space:]]+Task([[:space:]]|$)/ { section=1; next }
    /^##[[:space:]]/ { section=0; column=0 }
    section && /^[[:space:]]*\|/ {
      id=trim($2); gsub(/\x60/, "", id)
      if (id == "ID" || id == "Task") {
        for (i=3; i<NF; i++) if (trim($i) == "Dipende da") column=i
      }
      if (!column || id != task) next
      prefix=task; sub(/-[0-9]+$/, "", prefix)
      deps=$column; gsub(/\x60/, "", deps)
      n=split(deps, ids, /[[:space:],]+/)
      for (i=1; i<=n; i++) {
        if (ids[i] ~ /^T-[0-9]+-[0-9]+$/) print ids[i]
        else if (ids[i] ~ /^[0-9]+$/) print prefix "-" ids[i]
      }
    }
  ' "$1"
}

# Spec e task si scrivono solo sul ramo di stato. BASE_BRANCH ne conserva la copia del momento in cui
# il ramo di stato è nato: è incoerente un file di spec/task cambiato su BASE_BRANCH dopo quel punto
# e diverso dalla versione del ramo di stato (stato scritto sul ramo sbagliato, o perso).
check_state_branch() {
  local msg sref bref mb f rc=0
  if msg="$(state_branch_error)"; then e "$msg"; return 0; fi
  [ "$BRANCHES" = 1 ] || e "STATE_BRANCH richiede BRANCHES=1: con un checkout condiviso stato e codice stanno sullo stesso ramo."
  sref="$(state_ref)"
  if [ -z "$sref" ] && [ "$PUSH" = 1 ]; then
    git ls-remote --exit-code --heads "$REMOTE" "refs/heads/$STATE_BRANCH" >/dev/null 2>&1 || rc=$?
    case "$rc" in
      0) git fetch -q "$REMOTE" "refs/heads/$STATE_BRANCH:refs/remotes/$REMOTE/$STATE_BRANCH" 2>/dev/null || true
         sref="$(state_ref)" ;;
      2) ;;
      *) info "Remoto non raggiungibile: non verifico il ramo di stato $STATE_BRANCH."; return 0 ;;
    esac
  fi
  if [ -z "$sref" ]; then
    e "Ramo di stato $STATE_BRANCH mancante: lo crea dal ramo $BASE_BRANCH il primo comando di stato (es. claim) dal checkout di $BASE_BRANCH."
    return 0
  fi
  if [ "$PUSH" = 1 ] && git rev-parse -q --verify "refs/remotes/$REMOTE/$BASE_BRANCH^{commit}" >/dev/null; then bref="refs/remotes/$REMOTE/$BASE_BRANCH"
  elif git rev-parse -q --verify "refs/heads/$BASE_BRANCH^{commit}" >/dev/null; then bref="refs/heads/$BASE_BRANCH"
  else return 0; fi
  # Configurazione e squadra si leggono dal checkout di stato: se differiscono da BASE_BRANCH è solo un avviso.
  for f in .taskflow team.tsv; do
    git diff --quiet "$bref" "$sref" -- "$f" ||
      info "Avviso: $f è diverso tra $BASE_BRANCH e $STATE_BRANCH; i comandi di stato usano quello di $STATE_BRANCH."
  done
  # In un clone superficiale la base comune può mancare: il confronto non è affidabile e si salta.
  if [ "$(git rev-parse --is-shallow-repository 2>/dev/null)" = true ]; then
    info "Clone superficiale: salto il controllo di divergenza tra $STATE_BRANCH e $BASE_BRANCH (serve la storia completa)."
    return 0
  fi
  mb="$(git merge-base "$bref" "$sref" 2>/dev/null)" ||
    { e "$STATE_BRANCH e $BASE_BRANCH non hanno una storia comune: il ramo di stato deve nascere da $BASE_BRANCH."; return 0; }
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    git diff --quiet "$bref" "$sref" -- "$f" ||
      e "$f: modificato su $BASE_BRANCH dopo la nascita di $STATE_BRANCH e diverso dal ramo di stato. Spec e task si scrivono solo su $STATE_BRANCH."
  done <<EOF
$(git diff --name-only "$mb" "$bref" -- "$SPECS_DIR" "$TASKS_DIR")
EOF
  return 0
}

cmd_check() {
  local err=0 f mode="" ref="" scope_spec="${TASKFLOW_CHECK_SPEC:-}" scope_task="${TASKFLOW_CHECK_TASK:-}"
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --staged) mode="--staged"; shift ;;
      --against) mode="--against"; ref="${2:-}"; [ -n "$ref" ] || die "Uso: task.sh check --against <ref>"; shift 2 ;;
      --spec) scope_spec="${2:-}"; [[ "$scope_spec" =~ ^SPEC-[0-9]+$ ]] || die "Uso: task.sh check --spec SPEC-NNN"; shift 2 ;;
      --spec=*) scope_spec="${1#--spec=}"; [[ "$scope_spec" =~ ^SPEC-[0-9]+$ ]] || die "Uso: task.sh check --spec SPEC-NNN"; shift ;;
      --task) scope_task="${2:-}"; [[ "$scope_task" =~ ^T-[0-9]+-[0-9]+$ ]] || die "Uso: task.sh check --task T-NNN-NN"; shift 2 ;;
      --task=*) scope_task="${1#--task=}"; [[ "$scope_task" =~ ^T-[0-9]+-[0-9]+$ ]] || die "Uso: task.sh check --task T-NNN-NN"; shift ;;
      *) die "Uso: task.sh check [--staged | --against <ref>] [--spec SPEC-NNN | --task T-NNN-NN]" ;;
    esac
  done
  if [ -n "$scope_task" ] && [ -z "$scope_spec" ]; then
    local _tnum="${scope_task#T-}"; scope_spec="SPEC-${_tnum%%-*}"
  fi
  local scoped=0
  if [ -n "$scope_spec" ] || [ -n "$scope_task" ]; then scoped=1; fi
  e() { echo "✗ $*" >&2; err=1; }
  w() { echo "⚠ $*" >&2; }
  case "$REQUIRE_HUMAN_TEST" in 0|1) ;; *) e "REQUIRE_HUMAN_TEST deve essere 0 o 1 (valore: '$REQUIRE_HUMAN_TEST')." ;; esac
  case "$SPEC_ENGINE" in sdd|walden|legacy) ;; *) e "SPEC_ENGINE deve essere sdd, walden o legacy (valore: '$SPEC_ENGINE')." ;; esac
  local tplmsg
  # Nome dei rami (SPEC-014 RF-2): il template deve essere valido prima che qualcuno prenoti un task.
  if tplmsg="$(branch_template_error)"; then e "$tplmsg"; fi
  # Ramo di stato (SPEC-015 RF-1): deve esistere e spec/task non devono divergere da BASE_BRANCH in modo
  # incoerente. Il pre-commit (--staged) non lo ripete: serve la rete e riguarda i rami, non il commit.
  if state_split && [ "$mode" != --staged ]; then check_state_branch; fi
  # Repository fratelli (SPEC-015 RF-3): REPOS e le impostazioni per repo devono essere valide.
  local rmsg repo_names
  while IFS= read -r rmsg; do [ -z "$rmsg" ] || e "$rmsg"; done <<EOF
$(repos_errors)
EOF
  repo_names="$(repos_entries | sed 's/=.*//' | paste -sd' ' -)"
  # ID unici (SPEC-030): due spec con lo stesso SPEC-NNN o due task con lo stesso T-NNN-NN si bloccano qui.
  local dup dupfiles dupid
  for dup in "$(all_specs)" "$(all_tasks)"; do
    while IFS= read -r dupid; do
      [ -n "$dupid" ] || continue
      dupfiles="$(for f in $dup; do if [ "$(fm_get "$f" id)" = "$dupid" ]; then printf ' %s' "$f"; fi; done)"
      e "ID duplicato: $dupid in${dupfiles}"
    done <<DUP
$(for f in $dup; do fm_get "$f" id; done | sort | uniq -d)
DUP
  done
  local has_active_walden_spec=0
  for f in $(all_specs); do
    local id st sp_in_scope=1; id="$(fm_get "$f" id)"; st="$(fm_get "$f" status)"
    if [ "$scoped" = 1 ] && [ "$id" != "$scope_spec" ]; then sp_in_scope=0; fi
    if [ "$sp_in_scope" = 1 ]; then report() { e "$@"; }; else report() { w "$@"; }; fi
    case "$(basename "$f")" in "$id"-*|"$id".md) ;; *) report "$f: id '$id' non coerente col nome file";; esac
    in_list "$st" "$SPEC_STATUSES" || report "$f: stato spec non valido '$st'"
    local policy_error
    if policy_error="$(spec_branch_policy_error "$(fm_get "$f" spec_type)" "$(fm_get "$f" base_branch)" "$(fm_get "$f" merge_into)")"; then
      report "$f: $policy_error"
    fi
    spec_is_editable "$st" || [ -n "$(fm_get "$f" frozen_at)" ] || report "$f: manca frozen_at"
    local tg lb; tg="$(fm_get "$f" target)"; lb="$(fm_get "$f" lane_branch)"
    valid_target "$tg" || report "$f: target sconosciuto '$tg' (corrente, futura o un nome di versione)"
    if ! spec_is_editable "$st" && is_lane_target "$tg" && [ -z "$lb" ]; then report "$f: target '$tg' senza lane_branch"; fi
    case "$lb" in ""|lane/*) ;; *) report "$f: lane_branch '$lb' deve iniziare con lane/";; esac
    case "$(fm_get "$f" repo)" in ""|"$REPO_HUB") ;; *) report "$f: repo '$(fm_get "$f" repo)' non valido nella spec (vuoto oppure $REPO_HUB)";; esac
    local sp_eng sp_wf
    sp_eng="$(fm_get "$f" spec_engine)"
    sp_wf="$(fm_get "$f" walden_feature)"
    case "$sp_eng" in ""|sdd|walden|legacy) ;; *) report "$f: spec_engine '$sp_eng' non valido (sdd, walden o legacy)";; esac
    if [ -n "$sp_wf" ]; then
      _walden_valid_feature_slug "$sp_wf" || report "$f: walden_feature '$sp_wf' non valido"
      if [ "$st" != done ] && [ "$sp_in_scope" = 1 ]; then
        has_active_walden_spec=1
        [ -d ".walden/specs/$sp_wf" ] || report "$f: directory feature Walden mancante (.walden/specs/$sp_wf/)"
      fi
    elif [ "$sp_eng" = walden ] && [ "$st" != done ] && [ "$sp_in_scope" = 1 ]; then
      has_active_walden_spec=1
      report "$f: spec_engine: walden richiede walden_feature:"
    fi
    if [ "$sp_in_scope" = 1 ] && spec_is_sdd "$f"; then
      local sdd_chk
      if ! sdd_chk="$(_sdd_validate_py "$id" "$f" "$SPECS_DIR" "$TASKS_DIR" check text 2>&1)"; then
        printf '%s\n' "$sdd_chk" >&2
        err=1
      fi
    fi
  done
  if [ "$SPEC_ENGINE" = walden ] || [ "$has_active_walden_spec" = 1 ]; then
    local w_rc=0 w_err=""
    w_err="$(_walden_require_cli 2>&1)" || w_rc=$?
    if [ "$w_rc" = 2 ] || [ "$w_rc" = 3 ]; then
      printf '%s\n' "$w_err" >&2
      err=1
    elif [ "$w_rc" != 0 ]; then
      if [ -d ".walden" ] || [ "$has_active_walden_spec" = 1 ]; then
        printf '%s\n' "$w_err" >&2
        err=1
      else
        echo "⚠ SPEC_ENGINE=walden: CLI walden non trovata e .walden/ non ancora inizializzata (installa manualmente walden >= v0.10.4 ed esegui 'walden repo init')." >&2
      fi
    fi
    if [ ! -d ".walden" ]; then
      if [ "$has_active_walden_spec" = 1 ]; then
        e "Spec Walden attiva ma manca la directory .walden/ (esegui 'walden repo init')."
      elif [ "$w_rc" = 0 ]; then
        echo "⚠ SPEC_ENGINE=walden: directory .walden/ non ancora inizializzata (esegui 'walden repo init')." >&2
      fi
    fi
  fi
  for f in $(all_tasks); do
    local id st sp tk_in_scope=1; id="$(fm_get "$f" id)"; st="$(fm_get "$f" status)"; sp="$(fm_get "$f" spec)"
    if [ "$scoped" = 1 ]; then
      if [ -n "$scope_task" ]; then
        [ "$id" = "$scope_task" ] || tk_in_scope=0
      elif [ "$sp" != "$scope_spec" ]; then
        tk_in_scope=0
      fi
    fi
    if [ "$tk_in_scope" = 1 ]; then report() { e "$@"; }; else report() { w "$@"; }; fi
    case "$(basename "$f")" in "$id"-*|"$id".md) ;; *) report "$f: id '$id' non coerente col nome file";; esac
    in_list "$st" "$TASK_STATUSES" || { report "$f: stato task non valido '$st'"; continue; }
    local spf; spf="$(find "$SPECS_DIR" -maxdepth 1 -name "$sp-*.md" | head -1)"
    [ -n "$spf" ] || { report "$f: spec '$sp' inesistente"; continue; }
    local sp_st; sp_st="$(fm_get "$spf" status)"
    [ "$st" = todo ] || ! spec_is_editable "$sp_st" || report "$id è '$st' ma $sp è ancora $sp_st"
    # Repo del task: uno di REPOS oppure 'hub'; in un hub con REPOS, senza repo: solo se la spec indica repo: hub.
    local repo; repo="$(fm_get "$f" repo)"
    if [ -n "$repo" ] && [ "$repo" != "$REPO_HUB" ]; then
      repo_declared "$repo" || report "$id: repo '$repo' non dichiarato in REPOS (dichiarati: ${repo_names:-nessuno}, oppure $REPO_HUB)"
    elif [ -z "$repo" ] && [ -n "$repo_names" ] && [ "$st" != done ] && [ "$(fm_get "$spf" repo)" != "$REPO_HUB" ]; then
      report "$id: senza repo: in un hub con REPOS. Indica repo: <nome> ($repo_names) oppure repo: $REPO_HUB (sul task o nella spec $sp)"
    fi
    # Politica branch per-task opzionale (SPEC-035 RF-2): stesse regole di sicurezza delle spec.
    local tbase tmerge tpolicy_error
    tbase="$(fm_get "$f" base_branch)"
    tmerge="$(fm_get "$f" merge_into)"
    if tpolicy_error="$(spec_branch_policy_error "" "$tbase" "$tmerge")"; then
      report "$f: $tpolicy_error"
    fi
    # Livello del modello (SPEC-006): base o forte; senza level: vale forte.
    case "$(fm_get "$f" level)" in ""|base|forte) ;; *) report "$id: level '$(fm_get "$f" level)' non valido (base o forte)" ;; esac
    # Ambiente richiesto: ogni capacità deve avere una sonda. Senza requires: solo git e shell.
    local cap
    set -f
    for cap in $(fm_get "$f" requires | tr ',' ' '); do
      known_capability "$cap" || report "$id: capacità sconosciuta '$cap' in requires (catalogo: $CAPABILITIES, network:<host>, jdk<N>, oppure tools/probes.local/${cap%%:*}.sh)"
    done
    set +f
    # Corsie: un task dipende solo dalla corrente o dalla propria corsia, mai da un'altra corsia.
    local dep df dsp dspf deps
    deps="$(fm_get "$f" depends_on | tr ',' ' ')"
    for dep in $(spec_task_dependencies "$spf" "$id"); do
      in_list "$dep" "$deps" || report "$id: $dep dichiarata nella tabella di $sp ma assente in depends_on"
    done
    for dep in $deps; do
      df="$(find "$TASKS_DIR" -mindepth 2 -maxdepth 2 -name "$dep-*.md" 2>/dev/null | head -1)"; [ -n "$df" ] || continue
      dsp="$(fm_get "$df" spec)"; [ "$dsp" = "$sp" ] && continue
      dspf="$(find "$SPECS_DIR" -maxdepth 1 -name "$dsp-*.md" | head -1)"; [ -n "$dspf" ] || continue
      if is_lane_target "$(fm_get "$dspf" target)"; then
        if is_lane_target "$(fm_get "$spf" target)"; then report "$id dipende da $dep, che è in un'altra corsia ($dsp)"
        else report "$id è nella corrente ma dipende da $dep, della corsia $(fm_get "$dspf" target) ($dsp)"; fi
      fi
    done
    if [ "$tk_in_scope" = 1 ]; then
      check_review_metadata "$f" "$id" "$st"
    else
      local _rm_out; _rm_out="$(e() { echo "⚠ $*" >&2; }; check_review_metadata "$f" "$id" "$st" 2>&1 || true)"
      [ -z "$_rm_out" ] || printf '%s\n' "$_rm_out" >&2
    fi
    # Macrostima (SPEC-018): opzionale; se c'è, valida e al massimo 2h. Sui task chiusi non si controlla.
    if [ "$st" != done ] && [ -n "$(fm_get "$f" estimate)" ]; then
      local esterr; esterr="$(estimate_error "$(fm_get "$f" estimate)")"
      [ -z "$esterr" ] || report "$id: $esterr"
    fi
    if [ "$AGENTIC" = 1 ]; then
      if [ "$tk_in_scope" = 1 ]; then
        check_criteria_ids "$f" "$id" || err=1
      else
        local _ci_out; _ci_out="$(check_criteria_ids "$f" "$id" 2>&1 || true)"
        [ -z "$_ci_out" ] || printf '%s\n' "$_ci_out" | sed 's/^✗ /⚠ /' >&2
      fi
    fi
  done
  # Spec congelate: il contenuto non deve cambiare (staged vs HEAD, oppure working tree vs ref)
  if [ "$mode" = --staged ] || [ "$mode" = --against ]; then
    local base="HEAD"; [ "$mode" = --against ] && base="${ref:?Uso: check --against <ref>}"
    local files
    if [ "$mode" = --staged ]; then files="$(git diff --cached --name-only --diff-filter=M -- "$SPECS_DIR")"
    else files="$(git diff --name-only --diff-filter=M "$base"...HEAD -- "$SPECS_DIR")"; fi
    for f in $files; do
      case "$f" in
        "$SPECS_DIR"/_TEMPLATE*.md) continue ;;
        "$SPECS_DIR"/SPEC-*/*)
          local sub_spec sub_manifest sub_old sub_st
          sub_spec="${f#"$SPECS_DIR/"}"
          sub_spec="${sub_spec%%/*}"
          sub_manifest="$(find "$SPECS_DIR" -maxdepth 1 \( -name "$sub_spec-*.md" -o -name "$sub_spec.md" \) 2>/dev/null | awk 'NR==1{print}')"
          [ -n "$sub_manifest" ] || continue
          sub_old="$(git show "$base:$sub_manifest" 2>/dev/null)" || continue
          sub_st="$(printf '%s\n' "$sub_old" | awk '/^---/{n++;next} n==1&&/^status:/{print $2;exit}')"
          spec_is_editable "$sub_st" && continue
          e "$f appartiene a $sub_spec che è congelata ($sub_st): non si modifica. Crea una nuova spec con 'amends: $sub_spec'."
          continue ;;
      esac
      local old new oldst
      old="$(git show "$base:$f" 2>/dev/null)" || continue
      oldst="$(printf '%s\n' "$old" | awk '/^---/{n++;next} n==1&&/^status:/{print $2;exit}')"
      spec_is_editable "$oldst" && continue
      if [ "$mode" = --staged ]; then new="$(git show ":$f")"; else new="$(cat "$f")"; fi
      if [ "$(printf '%s\n' "$new" | spec_transition_field status)" = parked ]; then
        e "$f è congelata ($oldst): non può tornare parked."
        continue
      fi
      if [ "$(printf '%s\n' "$old" | spec_frozen_part)" = "$(printf '%s\n' "$new" | spec_frozen_part)" ] ||
         valid_spec_promotion "$old" "$new"; then continue; fi
      local lane_version="" merge_parent=""
      if [ "$mode" = --staged ]; then merge_parent="$(git rev-parse -q --verify MERGE_HEAD || true)"
      else merge_parent="$(git rev-parse -q --verify HEAD^2 || true)"; fi
      if [ -n "$merge_parent" ]; then lane_version="$(git show "$merge_parent:$f" 2>/dev/null || true)"; fi
      { [ -n "$lane_version" ] && valid_spec_promotion "$lane_version" "$new" &&
        [ "$(printf '%s\n' "$old" | spec_frozen_part)" = "$(printf '%s\n' "$lane_version" | spec_frozen_part)" ]; } || e "$f è congelata ($oldst): non si modifica. Crea una nuova spec con 'amends: $(basename "$f" .md | cut -c1-8)'."
    done
  fi
  # Squadra: se c'è team.tsv deve essere confermato da una persona e coerente con il catalogo delle sonde.
  if [ -f team.tsv ]; then
    load_clients
    team_confirmed || e "team.tsv non confermato: rivedilo e scrivi chi e quando dopo '# confermato:' (es. # confermato: andrea 2026-12-06)"
    local trow tcap tlv tcl
    set -f
    while IFS= read -r trow; do
      case "$trow" in
        ERR"	"*) e "team.tsv: ${trow#ERR	}" ;;
        *) for tcap in $(printf '%s' "$trow" | cut -f6); do
             known_capability "$tcap" || e "team.tsv: ${trow%%	*} dichiara una capacità sconosciuta '$tcap'"
           done
           printf '%s' "$trow" | cut -f7 | grep -Eq '^[A-Za-z0-9._-]+@[A-Za-z0-9._-]+$' ||
             e "team.tsv: ${trow%%	*} ha persona@macchina non valido '$(printf '%s' "$trow" | cut -f7)' (es. andrea@mac)"
           if [ "$(printf '%s' "$trow" | cut -f7)" = tu@macchina ] && team_confirmed; then
             e "team.tsv: $(printf '%s' "$trow" | cut -f1) ha ancora il segnaposto tu@macchina: sostituiscilo con persona@macchina"
           fi
           # Client: "-" o vuoto = nessun client agente; altrimenti deve essere nella mappa (SPEC-014 RF-3).
           tcl="$(printf '%s' "$trow" | cut -f4)"
           if [ -n "$tcl" ] && [ "$tcl" != - ] && ! client_known "$tcl"; then
             e "team.tsv: ${trow%%	*} usa il client '$tcl', assente dalla mappa: aggiungilo in tools/clients.local.sh con client_define (client noti: $(client_names))"
           fi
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
# Legge spec e task dalla ref remota del ramo di stato (non dal checkout, che può essere
# indietro o su un altro ramo). Senza rete usa l'ultima ref nota e lo dichiara.
BOARD_SCHEMA=1
_BOARD_FM_AWK='
{ sub(/\r$/, "") }
/^---[[:space:]]*$/ { n++; next }
n == 1 { i = index($0, ":"); if (i) { k = substr($0, 1, i - 1); v = substr($0, i + 1)
         sub(/^[ \t]+/, "", v); sub(/[ \t]+$/, "", v); gsub(/\t/, " ", v); if (!(k in f)) f[k] = v }; next }
n >= 2 && /^##[[:space:]]/ { infiles = ($0 ~ /^##[[:space:]]+File toccati/); inlog = ($0 ~ /^##[[:space:]]+Log/); next }
# Log: ultima voce timestampata e ultima voce di chiusura (finish / done), per completed_at dei task done;
# fallback su modello=<val> e token=<N> per task storici senza model/tokens nel frontmatter.
n >= 2 && inlog && /^- / {
  if (/^- [0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]/) {
    ts = $0; sub(/^- /, "", ts); sub(/[ \t].*$/, "", ts); lastts = ts
    sep = " — "; m = $0; j = index(m, sep); if (j) { m = substr(m, j + length(sep)); j = index(m, sep); if (j) { m = substr(m, j + length(sep))
      if (m ~ /^(finish|done)([^[:alnum:]]|$)/) donets = ts } }
  }
  np = split($0, parts, " — ")
  for (pi = 1; pi <= np; pi++) {
    p = parts[pi]; sub(/^[ \t]+/, "", p); sub(/[ \t]+$/, "", p)
    if (index(p, "modello=") == 1) {
      mv = substr(p, 9)
      if (mv != "" && mv != "n/d" && mv != "ND" && mv != "NA") log_model = mv
    }
    if (match(p, /(^|[ \t])token=[0-9]+($|[ \t])/)) {
      tv = substr(p, RSTART, RLENGTH); sub(/^.*token=/, "", tv); sub(/[ \t].*$/, "", tv)
      log_tokens += tv + 0; has_log_tokens = 1
    }
  }
}
n >= 2 && infiles && /^- `/ { s = $0; sub(/^- `/, "", s); sub(/`.*$/, "", s); files = files (files == "" ? "" : ",") s }
END { completed = ""
      if (f["status"] == "done") completed = (donets != "" ? donets : (lastts != "" ? lastts : f["claimed_at"]))
      mod = (f["model"] != "" ? f["model"] : log_model)
      tok = (f["tokens"] != "" ? f["tokens"] : (has_log_tokens ? log_tokens : ""))
      printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s", kind, f["id"], f["spec"], f["title"], f["status"],
      f["owner"], f["branch"], f["claimed_at"], f["depends_on"], f["delivered_commit"], f["approved_commit"],
      f["review_round"], f["target"], files "\t" f["level"] "\t" f["external_spec"] "\t" f["external_id"] \
      "\t" f["pr_url"] "\t" f["integration_commit"] "\t" f["repo"] "\t" f["estimate"] "\t" completed
      if (kind == "S") printf "\t%s\t%s\t%s", f["spec_type"], f["base_branch"], f["merge_into"]
      else printf "\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s", f["backport_pending"], f["skills"], f["manual_test_commit"], f["manual_test_by"], f["manual_test_at"], mod, f["review_model"], tok, f["cache_tokens"], f["cost_usd"], f["credits"], f["usage_breakdown"], f["credit_source"] }'

# Una riga per spec (S) e per task (T); i task hanno in coda sha, ora e pubblicazione del ramo,
# i commit propri del ramo rispetto al ramo di integrazione e, con FINISH_MODE=pr, PR, commit di
# integrazione e se questo è già nel ramo di integrazione. Poi una riga per corsia (L).
_board_rows() {
  local ref="$1" sref="${2:-$1}" path row br head pub own lref level xspec xid pr ic merged trepo gd cref name est completed pending skills mtc mtby mtat tmodel rmodel tok ctok tcost tcred ubd csrc
  git ls-tree -r --name-only "$sref" -- "$SPECS_DIR" "$TASKS_DIR" 2>/dev/null | while IFS= read -r path; do
    case "$path" in
      "$SPECS_DIR"/SPEC-*/*) ;;
      "$SPECS_DIR"/SPEC-*.md) git show "$sref:$path" | awk -v kind=S "$_BOARD_FM_AWK"; printf '\t\t\t\t\n' ;;
      "$TASKS_DIR"/SPEC-*/T-*.md)
        row="$(git show "$sref:$path" | awk -v kind=T "$_BOARD_FM_AWK")"
        csrc="${row##*	}"; row="${row%	*}"
        ubd="${row##*	}"; row="${row%	*}"
        tcred="${row##*	}"; row="${row%	*}"
        tcost="${row##*	}"; row="${row%	*}"
        ctok="${row##*	}"; row="${row%	*}"
        tok="${row##*	}"; row="${row%	*}"
        rmodel="${row##*	}"; row="${row%	*}"
        tmodel="${row##*	}"; row="${row%	*}"
        mtat="${row##*	}"; row="${row%	*}"
        mtby="${row##*	}"; row="${row%	*}"
        mtc="${row##*	}"; row="${row%	*}"
        skills="${row##*	}"; row="${row%	*}"
        pending="${row##*	}"; row="${row%	*}"
        completed="${row##*	}"; row="${row%	*}"
        est="${row##*	}"; row="${row%	*}"
        trepo="${row##*	}"; row="${row%	*}"
        ic="${row##*	}"; row="${row%	*}"
        pr="${row##*	}"; row="${row%	*}"
        xid="${row##*	}"; row="${row%	*}"
        xspec="${row##*	}"; row="${row%	*}"
        level="${row##*	}"; row="${row%	*}"
        br="$(printf '%s' "$row" | cut -f7)"; head=""; pub=""; own=""; lref=""
        # Repo fratello (SPEC-015 RF-4): ramo e integrazione si leggono nel suo checkout, se c'è su questa macchina.
        [ "$trepo" != "$REPO_HUB" ] || trepo=""
        gd=.; cref="$ref"
        if [ -n "$trepo" ]; then
          gd="$(repo_local_dir "$trepo")"; cref=""
          [ -z "$gd" ] || cref="$(repo_local_base_ref "$gd" "$trepo")"
          [ -n "$cref" ] || gd=""
        fi
        if [ -n "$br" ] && [ -n "$gd" ]; then
          if git -C "$gd" rev-parse -q --verify "refs/remotes/$REMOTE/$br" >/dev/null; then lref="refs/remotes/$REMOTE/$br"; pub=1
          elif git -C "$gd" rev-parse -q --verify "refs/heads/$br" >/dev/null; then lref="refs/heads/$br"; pub=0
          fi
        fi
        if [ -n "$lref" ]; then
          head="$(git -C "$gd" log -1 --format='%H%x09%cI' "$lref")"
          own="$(git -C "$gd" rev-list --count "$cref..$lref" 2>/dev/null || true)"
        fi
        [ -n "$head" ] || head="$(printf '\t')"
        merged=0
        if [ -n "$ic" ] && [ -n "$gd" ] && git -C "$gd" merge-base --is-ancestor "$ic" "$cref" 2>/dev/null; then merged=1; fi
        printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$row" "$head" "$pub" "$own" "$level" "$xspec" "$xid" "$pr" "$ic" "$merged" "$trepo" "$est" "$completed" "$pending" "$skills" "$mtc" "$mtby" "$mtat" "$tmodel" "$rmodel" "$tok" "$ctok" "$tcost" "$tcred" "$ubd" "$csrc" ;;
    esac
  done
  # Repo fratelli dichiarati: nome, ramo base e modalità di finish.
  repos_entries | sed 's/=.*//' | while IFS= read -r name; do
    [ -z "$name" ] || printf 'R\t%s\t%s\t%s\n' "$name" "$(repo_base_branch "$name")" "$(repo_finish_mode "$name")"
  done
  _board_lanes "$ref"
  _board_branches "$ref" "${3:-}"
}
# Squadra (SPEC-029 RF-1): team.tsv dalla ref di stato $1. Una riga C (presente, confermato, da chi, preset)
# e una riga M per membro (membro, persona@macchina, ruolo, profilo, client, modello, effort, skill, capacità, livelli).
# Nessun output se team.tsv manca.
_board_team() {
  git cat-file -e "$1:team.tsv" 2>/dev/null || return 0
  git show "$1:team.tsv" | awk -F'\t' '
    function trim(s) { gsub(/^[ \t]+|[ \t]+$/, "", s); return s }
    function col(n) { return (n in idx ? trim($(idx[n])) : "") }
    function csv(s) { gsub(/[ ,]+/, ",", s); gsub(/^,|,$/, "", s); return s }
    function firstword(s) { s = trim(s); sub(/[ \t].*$/, "", s); gsub(/[".,;]/, "", s); return s }
    { sub(/\r$/, "") }
    /^#/ {
      l = $0; sub(/^#[ \t]*/, "", l)
      if (l ~ /^confermato:[ \t]*[^ \t]/) { by = l; sub(/^confermato:[ \t]*/, "", by); if (conf == "") conf = trim(by); next }
      if (l ~ /^(preset|squadra)[ \t]*:/) { v = l; sub(/^[^:]*:/, "", v); if (p1 == "") p1 = firstword(v); next }
      if (l ~ /^proposta/) { for (i = split("kmp web godot generic", kn, " "); i >= 1; i--) if (l ~ ("(^|[^[:alnum:]_-])" kn[i] "([^[:alnum:]_-]|$)")) if (p3 == "") p3 = kn[i]; next }
      i = index(l, "preset \""); if (i) { v = substr(l, i + 8); sub(/".*$/, "", v); if (p2 == "") p2 = trim(v) }
      next }
    /^[ \t]*$/ { next }
    !h { h = 1; nh = NF
      for (i = 1; i <= NF; i++) { c = tolower(trim($i)); if (c == "capacita") c = "capacità"; idx[c] = i }
      next }
    { m = col("membro"); if (m == "") next
      rows = rows sprintf("M\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n", m, col("persona@macchina"), col("ruolo"), col("profilo"),
        col("client"), col("modello"), col("effort"), csv(col("skill")), csv(col("capacità")), csv(col("livelli"))) }
    END { printf "C\t%s\t%s\t%s\n", (conf != "" ? "1" : "0"), conf, (p1 != "" ? p1 : (p2 != "" ? p2 : p3)); printf "%s", rows }'
}
# Checkout locale del repo fratello $1, senza clonarlo: la postazione è in sola lettura. Vuoto se manca.
repo_local_dir() {
  local dir; dir="$(repo_dir_path "$1")" || return 0
  if git -C "$dir" rev-parse --git-dir >/dev/null 2>&1; then printf '%s\n' "$dir"; fi
  return 0
}
# Ref del ramo base del repo fratello $2 nel suo checkout $1 (remota se PUSH=1 e nota). Vuota se manca.
repo_local_base_ref() {
  local br; br="$(repo_base_branch "$2")"
  if [ "$PUSH" = 1 ] && git -C "$1" rev-parse -q --verify "refs/remotes/$REMOTE/$br" >/dev/null; then echo "refs/remotes/$REMOTE/$br"
  elif git -C "$1" rev-parse -q --verify "refs/heads/$br" >/dev/null; then echo "refs/heads/$br"; fi
  return 0
}

# Rami candidati al "lavoro non collegato" (RF-5): tutti tranne integrazione, main/master e corsie.
# Chi è collegato a un task lo decide l'awk, che conosce il campo branch dei task.
_board_branches() {
  local ref="$1" pfx r name pattern
  local -a ignored
  IFS=$' \t' read -r -a ignored <<< "${2:-}"
  case "$ref" in "$REMOTE"/*) pfx="refs/remotes/$REMOTE/" ;; *) pfx="refs/heads/" ;; esac
  git for-each-ref --format='%(refname)%09%(objectname)%09%(committerdate:iso-strict)' "$pfx" 2>/dev/null |
    while IFS="$(printf '\t')" read -r r sha t; do
      name="${r#"$pfx"}"
      case "$name" in HEAD|"$BASE_BRANCH"|"$STATE_BRANCH"|main|master|lane/*|"$INTEGRATION_PREFIX"*) continue ;; esac
      for pattern in "${ignored[@]:-}"; do
        [[ "$name" == $pattern ]] && continue 2
      done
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
      "$(git rev-list --count "$l..$ref" 2>/dev/null || echo 0)" "$(_merge_conflict "$l" "$ref")"
  done
}

# Il nucleo della postazione continua a funzionare anche senza Python o CLI facoltative.
_board_layers() {
  local view="$ROOT/tools/board-view.py" remote="" name dir
  [ -f "$view" ] && command -v python3 >/dev/null 2>&1 || return 0
  if [ "$PUSH:$1" = 1:false ]; then remote="$(git config --get "remote.$REMOTE.url" || true)"; fi
  python3 "$view" --layer-rows "$remote" 2>/dev/null || true
  # PR e CI di ogni repo fratello (SPEC-015 RF-4), dal suo remoto: righe con il nome del repo in coda.
  [ "$PUSH:$1" = 1:false ] || return 0
  repos_entries | sed 's/=.*//' | while IFS= read -r name; do
    [ -n "$name" ] || continue
    dir="$(repo_local_dir "$name")"; remote=""
    if [ -n "$dir" ]; then remote="$(git -C "$dir" config --get "remote.$REMOTE.url" || true)"
    elif repo_is_url "$(repo_source "$name")"; then remote="$(repo_source "$name")"; fi
    [ -z "$remote" ] || python3 "$view" --layer-rows "$remote" "$name" 2>/dev/null || true
  done
}

# Versione della factory installata nel repository (SPEC-043 RF-1).
_factory_version() {
  local f v=""
  for f in "$ROOT/tools/VERSION" "$ROOT/VERSION"; do
    if [ -f "$f" ]; then
      v="$(tr -d ' \t\r\n' < "$f" 2>/dev/null || true)"
      [ -n "$v" ] && { printf '%s' "$v"; return 0; }
    fi
  done
  printf ''
}

# Controllo non bloccante di nuove release GitHub alla prima apertura CLI (SPEC-044 RF-1).
_check_factory_update() {
  [ "${TASKFLOW_NO_UPDATE_CHECK:-0}" != 1 ] || return 0
  case "${CI:-}" in 1|true|TRUE|yes) return 0 ;; esac
  command -v python3 >/dev/null 2>&1 || return 0
  local cur gdir cache_file url ttl
  cur="$(_factory_version)"
  [ -n "$cur" ] || return 0
  gdir="$(git rev-parse --git-common-dir 2>/dev/null || true)"
  [ -n "$gdir" ] || return 0
  cache_file="$gdir/taskflow-update-check"
  url="${TASKFLOW_UPDATE_URL:-https://api.github.com/repos/and5irons/agentic-dev-workflow/releases/latest}"
  ttl="${TASKFLOW_UPDATE_TTL:-86400}"
  python3 - "$cur" "$cache_file" "$url" "$ttl" <<'PYUPD' >&2 2>/dev/null || true
import json, os, re, sys, time, urllib.request, urllib.error

cur, cache_file, url, ttl_s = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4]
try:
    ttl = max(0, int(ttl_s))
except ValueError:
    ttl = 86400

def ver_tuple(v):
    nums = [int(x) for x in re.findall(r"\d+", (v or "").lstrip("vV"))]
    return tuple(nums) if nums else (0,)

now = int(time.time())
latest = ""
from_cache = False
try:
    cached = json.load(open(cache_file, encoding="utf-8"))
    if isinstance(cached, dict) and isinstance(cached.get("checked_at"), int):
        if ttl > 0 and (now - cached["checked_at"]) < ttl:
            latest = str(cached.get("latest") or "").strip()
            from_cache = True
except (OSError, ValueError):
    pass

def fetch_latest(endpoint):
    req = urllib.request.Request(endpoint, headers={"User-Agent": "agentic-dev-workflow-cli", "Accept": "application/vnd.github+json"})
    with urllib.request.urlopen(req, timeout=2) as resp:
        payload = json.loads(resp.read().decode("utf-8", errors="replace"))
    if isinstance(payload, dict) and isinstance(payload.get("tag_name"), str):
        return payload["tag_name"].strip()
    if isinstance(payload, list):
        tags = [item.get("name", "").strip() for item in payload if isinstance(item, dict) and item.get("name")]
        if tags:
            return sorted(tags, key=ver_tuple, reverse=True)[0]
    return ""

if not from_cache:
    try:
        latest = fetch_latest(url)
    except urllib.error.HTTPError as err:
        if err.code == 404 and url.endswith("/releases/latest"):
            try:
                latest = fetch_latest(url[:-len("/releases/latest")] + "/tags?per_page=10")
            except Exception:
                latest = ""
        else:
            latest = ""
    except Exception:
        latest = ""
    try:
        with open(cache_file, "w", encoding="utf-8") as fh:
            json.dump({"checked_at": now, "latest": latest}, fh)
    except OSError:
        pass

if latest and ver_tuple(latest) > ver_tuple(cur):
    disp_latest = latest if latest.startswith(("v", "V")) else f"v{latest}"
    disp_cur = cur if cur.startswith(("v", "V")) else f"v{cur}"
    print(
        f"ℹ Nuova release di agentic-dev-workflow disponibile: {disp_latest} (installata: {disp_cur}). "
        f"Aggiorna con: install.sh --upgrade"
    )
PYUPD
}

# Riepilogo dell'ultimo referto di revisione per task in board --json (SPEC-043 RF-4).
# Emette: RV\t<task_id>\t<reason>\t<quality_blocking>\t<quality_advisory>
_board_reviews() {
  local sref="$1"
  command -v python3 >/dev/null 2>&1 || return 0
  python3 - "$sref" "$REVIEWS_DIR" <<'PYBREV' 2>/dev/null || true
import json
import re
import subprocess
import sys

sref, reviews_dir = sys.argv[1], sys.argv[2]
try:
    out = subprocess.check_output(
        ["git", "ls-tree", "-r", "--name-only", sref, "--", reviews_dir],
        stderr=subprocess.DEVNULL, text=True
    )
except subprocess.CalledProcessError:
    sys.exit(0)

pat = re.compile(r"^" + re.escape(reviews_dir) + r"/([^/]+)/round-(\d+)\.json$")
latest = {}
for line in out.splitlines():
    m = pat.match(line.strip())
    if not m:
        continue
    tid, rnum = m.group(1), int(m.group(2))
    if tid not in latest or rnum > latest[tid][0]:
        latest[tid] = (rnum, line.strip())

ordered = sorted(latest)
if not ordered:
    sys.exit(0)

batch_in = "".join(f"{sref}:{latest[tid][1]}\n" for tid in ordered).encode("utf-8")
proc = subprocess.Popen(
    ["git", "cat-file", "--batch"],
    stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL
)
stdout, _ = proc.communicate(batch_in)
pos, total_len = 0, len(stdout)

for tid in ordered:
    nl = stdout.find(b"\n", pos)
    if nl == -1:
        break
    header = stdout[pos:nl].decode("utf-8", errors="replace")
    pos = nl + 1
    if header.endswith(" missing"):
        continue
    parts = header.split()
    if len(parts) < 3 or not parts[2].isdigit():
        break
    size = int(parts[2])
    blob = stdout[pos:pos + size]
    pos += size + 1  # trailing newline
    try:
        data = json.loads(blob.decode("utf-8", errors="replace"))
    except ValueError:
        continue
    if not isinstance(data, dict):
        continue
    verdict = data.get("verdict")
    criteria = data.get("criteria") if isinstance(data.get("criteria"), list) else []
    qfindings = data.get("quality_findings") if isinstance(data.get("quality_findings"), list) else []
    has_func_fail = any(
        isinstance(c, dict) and c.get("outcome") in ("fallito", "non verificabile")
        for c in criteria
    )
    q_blocking = sum(1 for q in qfindings if isinstance(q, dict) and q.get("severity") == "blocking")
    q_advisory = sum(1 for q in qfindings if isinstance(q, dict) and q.get("severity") == "advisory")
    reason = ""
    if verdict == "changes":
        if has_func_fail and q_blocking > 0:
            reason = "funzionale+qualita"
        elif q_blocking > 0:
            reason = "qualita"
        elif has_func_fail:
            reason = "funzionale"
    reviewer = data.get("reviewer") if isinstance(data.get("reviewer"), str) else ""
    reviewer = reviewer.replace("\t", " ").replace("\n", " ").replace("\r", " ").strip()
    print(f"RV\t{tid}\t{reason}\t{q_blocking}\t{q_advisory}\t{reviewer}")
PYBREV
}

# Stato normalizzato SDD / Walden per board --json (SPEC-042 RF-6):
# emette una riga D per ogni spec SDD o Walden, degradando in modo pulito se walden manca o fallisce.
_board_sdd() {
  local sref="$1"
  command -v python3 >/dev/null 2>&1 || return 0
  python3 - "$sref" "$SPECS_DIR" "$TASKS_DIR" "$REVIEWS_DIR" "$ROOT" <<'PYBSDD' 2>/dev/null || true
import json
import os
import re
import shutil
import stat
import subprocess
import sys

sref, specs_dir, tasks_dir, reviews_dir, root_dir = sys.argv[1:6]
root_real = os.path.realpath(root_dir)


def git_out(*args):
    try:
        r = subprocess.run(["git", *args], capture_output=True, text=True, timeout=10)
        return r.stdout if r.returncode == 0 else None
    except Exception:
        return None


tree_raw = git_out("ls-tree", "-r", "--name-only", sref, "--", specs_dir, tasks_dir, reviews_dir, ".walden")
if tree_raw is None:
    sys.exit(0)
tree_files = [line for line in tree_raw.splitlines() if line]
tree_set = set(tree_files)

spec_manifest_re = re.compile(r"^" + re.escape(specs_dir) + r"/(SPEC-[0-9]+)(?:-[^/]+)?\.md$")
manifests = []
for path in tree_files:
    m = spec_manifest_re.match(path)
    if m:
        manifests.append((m.group(1), path))

if not manifests:
    sys.exit(0)

VALID_FEATURE_RE = re.compile(r"^[a-z0-9][a-z0-9_-]{0,63}$")
AC_LINE_RE = re.compile(
    r"^(\s*)[-*+]\s+(?:\*\*|`)?(R\d+\.AC\d+)(?:(?:\*\*|`)?\s*[:—–-]|:\*\*)\s*(.*)$"
)
ROUND_RE = re.compile(r"^" + re.escape(reviews_dir) + r"/([^/]+)/round-(\d+)\.json$")


def parse_frontmatter_text(body):
    fm = {}
    covers = []
    lines = (body or "").splitlines()
    if not lines or lines[0].strip() != "---":
        return fm, covers
    i = 1
    while i < len(lines) and lines[i].strip() != "---":
        line = lines[i]
        if ":" in line and not line[0].isspace():
            key, val = line.split(":", 1)
            key = key.strip()
            val = val.strip()
            if key not in fm:
                fm[key] = val
            if key == "covers":
                if val:
                    cleaned = val[1:-1] if val.startswith("[") and val.endswith("]") else val
                    for part in re.split(r"[,\s]+", cleaned):
                        tok = part.strip().strip("'\"")
                        if tok and tok not in covers:
                            covers.append(tok)
                else:
                    j = i + 1
                    while j < len(lines) and lines[j].strip() != "---":
                        m = re.match(r"^\s+-\s+(.+?)\s*$", lines[j])
                        if not m:
                            break
                        tok = m.group(1).strip().strip("'\"")
                        if tok and tok not in covers:
                            covers.append(tok)
                        j += 1
                    i = j - 1
        i += 1
    return fm, covers


def parse_requirements_ac_ids(text):
    ids = []
    seen = set()
    in_fence = False
    fence_char = ""
    for line in (text or "").splitlines():
        stripped = line.strip()
        fm_fence = re.match(r"^(`{3,}|~{3,})", stripped)
        if fm_fence:
            ch = fm_fence.group(1)[0]
            if not in_fence:
                in_fence = True
                fence_char = ch
            elif ch == fence_char:
                in_fence = False
                fence_char = ""
            continue
        if in_fence or stripped.startswith(">"):
            continue
        m_ac = AC_LINE_RE.match(line)
        if m_ac:
            ac_id = m_ac.group(2)
            if ac_id not in seen:
                seen.add(ac_id)
                ids.append(ac_id)
    return ids


def safe_read_local(rel_parts):
    cand = os.path.join(root_real, *rel_parts)
    if not os.path.lexists(cand):
        return None, False
    expected_dir = os.path.realpath(os.path.join(root_real, *rel_parts[:-1]))
    try:
        if os.path.commonpath([root_real, expected_dir]) != root_real:
            return None, True
        resolved = os.path.realpath(cand)
        if os.path.commonpath([root_real, resolved]) != root_real:
            return None, True
        if os.path.commonpath([expected_dir, resolved]) != expected_dir:
            return None, True
        st = os.stat(resolved)
        if not stat.S_ISREG(st.st_mode):
            return None, True
        with open(resolved, "r", encoding="utf-8", errors="replace") as fh:
            return fh.read(524288), True
    except OSError:
        return None, True


def read_walden_doc(feature, doc_name):
    text, existed_local = safe_read_local((".walden", "specs", feature, doc_name))
    if existed_local:
        return text
    rel = f".walden/specs/{feature}/{doc_name}"
    if rel in tree_set:
        return git_out("show", f"{sref}:{rel}")
    return None


rev_by_task = {}
for path in tree_files:
    m = ROUND_RE.match(path)
    if m:
        rev_by_task.setdefault(m.group(1), []).append((int(m.group(2)), 0, path))

tasks_by_spec = {}
task_re = re.compile(r"^" + re.escape(tasks_dir) + r"/(SPEC-[0-9]+)/(T-[^/]+\.md)$")
for path in tree_files:
    m = task_re.match(path)
    if m:
        tasks_by_spec.setdefault(m.group(1), []).append(path)


def task_trace_from_git(spec_id, ac_ids):
    req_set = set(ac_ids)
    ac_tasks = {ac_id: [] for ac_id in ac_ids}
    unknown_covers = 0
    tpaths = sorted(tasks_by_spec.get(spec_id, []))
    for tpath in tpaths:
        tbody = git_out("show", f"{sref}:{tpath}") or ""
        tfm, covers = parse_frontmatter_text(tbody)
        tid = tfm.get("id") or os.path.splitext(os.path.basename(tpath))[0]
        tstatus = tfm.get("status", "").strip()
        candidates = list(rev_by_task.get(tid, []))
        fm_report = (tfm.get("review_report") or "").strip()
        fm_round_raw = (tfm.get("review_round") or "").strip()
        fm_round = int(fm_round_raw) if fm_round_raw.isdigit() else 0
        if fm_report and fm_report in tree_set:
            rm = re.search(r"round-(\d+)\.json$", fm_report)
            rnum = int(rm.group(1)) if rm else fm_round
            candidates.append((rnum, 1, fm_report))
        verdict = None
        if candidates:
            candidates.sort(key=lambda item: (item[0], item[1]))
            _, _, rpath = candidates[-1]
            rraw = git_out("show", f"{sref}:{rpath}")
            if rraw:
                try:
                    rdata = json.loads(rraw)
                    v = rdata.get("verdict") if isinstance(rdata, dict) else None
                    verdict = v if v in ("approve", "changes") else "invalid"
                except ValueError:
                    verdict = "invalid"
        elif (tfm.get("approved_commit") or "").strip():
            verdict = "approve"
        verified = (tstatus == "done" and verdict == "approve")
        for c in covers:
            if c in req_set:
                ac_tasks[c].append(verified)
            else:
                unknown_covers += 1
    covered_ac = sum(1 for ac in ac_ids if ac_tasks[ac])
    verified_ac = sum(1 for ac in ac_ids if ac_tasks[ac] and all(ac_tasks[ac]))
    uncovered_ac = len(ac_ids) - covered_ac
    return len(tpaths), covered_ac, verified_ac, uncovered_ac, unknown_covers


def find_walden_bin():
    b = shutil.which("walden")
    if b:
        return b
    home_bin = os.path.join(os.environ.get("HOME", ""), ".local", "bin", "walden")
    if home_bin and os.path.isfile(home_bin) and os.access(home_bin, os.X_OK):
        return home_bin
    return None


def extract_walden_phases(data):
    phases = {}
    res = data.get("result") if isinstance(data.get("result"), dict) else {}
    docs = res.get("documents") if isinstance(res.get("documents"), list) else data.get("documents")
    if isinstance(docs, list):
        for item in docs:
            if not isinstance(item, dict):
                continue
            name = str(item.get("name") or item.get("phase") or "").strip().lower()
            if name.endswith(".md"):
                name = name[:-3]
            if name:
                phases[name] = item
    ph = res.get("phases") if res.get("phases") is not None else data.get("phases")
    if isinstance(ph, dict):
        for k, v in ph.items():
            name = str(k).strip().lower()
            if name.endswith(".md"):
                name = name[:-3]
            if isinstance(v, dict):
                phases.setdefault(name, v)
            elif isinstance(v, str):
                phases.setdefault(name, {"status": v})
    elif isinstance(ph, list):
        for item in ph:
            if not isinstance(item, dict):
                continue
            name = str(item.get("phase") or item.get("name") or "").strip().lower()
            if name.endswith(".md"):
                name = name[:-3]
            if name:
                phases.setdefault(name, item)
    return phases


def map_walden_phase(info):
    if not isinstance(info, dict):
        return "missing"
    st = str(info.get("status") or "").strip().lower()
    fresh = info.get("fresh")
    stale = info.get("stale")
    if st in ("", "missing", "absent", "none"):
        return "missing"
    if fresh is False or stale is True or st == "stale":
        return "stale"
    if st == "approved":
        return "approved"
    return "draft"


walden_bin = None
walden_checked = False

for spec_id, mpath in manifests:
    mbody = git_out("show", f"{sref}:{mpath}") or ""
    fm, _ = parse_frontmatter_text(mbody)
    wf = fm.get("walden_feature", "").strip()
    eng = fm.get("spec_engine", "").strip()
    spec_prefix = f"{specs_dir}/{spec_id}/"
    has_spec_dir = any(p.startswith(spec_prefix) for p in tree_files)

    if wf or eng == "walden":
        engine = "walden"
    elif eng == "sdd" or (eng != "legacy" and has_spec_dir):
        engine = "sdd"
    else:
        continue

    if engine == "sdd":
        req_rel = f"{specs_dir}/{spec_id}/requirements.md"
        des_rel = f"{specs_dir}/{spec_id}/design.md"
        req_exists = req_rel in tree_set
        des_exists = des_rel in tree_set
        req_text = (git_out("show", f"{sref}:{req_rel}") or "") if req_exists else ""
        ac_ids = parse_requirements_ac_ids(req_text) if req_exists else []
        task_count, covered_ac, verified_ac, uncovered_ac, unknown_covers = task_trace_from_git(spec_id, ac_ids)
        total_ac = len(ac_ids)
        holes = uncovered_ac + unknown_covers
        pr = fm.get("phase_requirements", "").strip()
        pd = fm.get("phase_design", "").strip()
        pt = fm.get("phase_tasks", "").strip()
        p_req = "missing" if not req_exists else ("approved" if pr == "approved" else "draft")
        p_des = "missing" if not des_exists else ("approved" if pd == "approved" else "draft")
        if pt == "approved":
            p_tsk = "approved" if task_count > 0 else "missing"
        elif pt == "draft" or task_count > 0:
            p_tsk = "draft"
        else:
            p_tsk = "missing"
        rtf = (
            p_req == "approved"
            and p_des == "approved"
            and p_tsk == "approved"
            and total_ac > 0
            and covered_ac == total_ac
            and holes == 0
            and task_count > 0
        )
        print(f"D\t{spec_id}\tsdd\t\t{p_req}\t{p_des}\t{p_tsk}\t{1 if rtf else 0}\t{total_ac}\t{covered_ac}\t{verified_ac}\t{holes}")
    else:
        wf_valid = bool(wf and VALID_FEATURE_RE.fullmatch(wf))
        p_req = p_des = p_tsk = "missing"
        total_ac = covered_ac = verified_ac = holes = 0
        walden_status_ok = False
        trace_ok = False

        if wf_valid:
            if not walden_checked:
                walden_bin = find_walden_bin()
                walden_checked = True
            if walden_bin:
                try:
                    st_proc = subprocess.run(
                        [walden_bin, "status", wf, "--json"],
                        cwd=root_dir,
                        stdin=subprocess.DEVNULL,
                        capture_output=True,
                        text=True,
                        timeout=5,
                    )
                    if st_proc.returncode == 0 and st_proc.stdout.strip():
                        st_data = json.loads(st_proc.stdout)
                        if isinstance(st_data, dict):
                            st_res = st_data.get("result") if isinstance(st_data.get("result"), dict) else {}
                            if st_data.get("ok") is not False and st_res.get("exit_code", 0) in (0, None):
                                phases = extract_walden_phases(st_data)
                                if phases:
                                    walden_status_ok = True
                                    p_req = map_walden_phase(phases.get("requirements"))
                                    p_des = map_walden_phase(phases.get("design"))
                                    p_tsk = map_walden_phase(phases.get("tasks"))
                except Exception:
                    walden_status_ok = False

                try:
                    tr_proc = subprocess.run(
                        [walden_bin, "trace", wf, "--json"],
                        cwd=root_dir,
                        stdin=subprocess.DEVNULL,
                        capture_output=True,
                        text=True,
                        timeout=5,
                    )
                    if tr_proc.returncode == 0 and tr_proc.stdout.strip():
                        tr_data = json.loads(tr_proc.stdout)
                        if isinstance(tr_data, dict):
                            tr_res = tr_data.get("result") if isinstance(tr_data.get("result"), dict) else {}
                            if tr_data.get("ok") is not False and tr_res.get("exit_code", 0) in (0, None):
                                tobj = tr_res.get("trace") if isinstance(tr_res.get("trace"), dict) else (
                                    tr_data.get("trace") if isinstance(tr_data.get("trace"), dict) else tr_res or tr_data
                                )
                                stmts = tobj.get("statements") if isinstance(tobj, dict) else None
                                if isinstance(stmts, list):
                                    stmt_ids = []
                                    seen_s = set()
                                    for item in stmts:
                                        sid = (item.get("id") if isinstance(item, dict) else str(item or "")).strip()
                                        if sid and sid not in seen_s:
                                            seen_s.add(sid)
                                            stmt_ids.append(sid)
                                    holes_raw = tobj.get("holes") if isinstance(tobj, dict) else None
                                    if isinstance(holes_raw, list):
                                        holes = len(holes_raw)
                                    elif isinstance(holes_raw, int) and holes_raw >= 0:
                                        holes = holes_raw
                                    else:
                                        holes = 0
                                    total_ac = len(stmt_ids)
                                    if any(isinstance(s, dict) and "covered" in s for s in stmts):
                                        covered_ac = sum(1 for s in stmts if isinstance(s, dict) and s.get("covered"))
                                    else:
                                        covered_ac = max(0, total_ac - holes)
                                    if any(isinstance(s, dict) and "verified" in s for s in stmts):
                                        verified_ac = sum(1 for s in stmts if isinstance(s, dict) and s.get("verified"))
                                    else:
                                        _, _, verified_ac, _, _ = task_trace_from_git(spec_id, stmt_ids)
                                    trace_ok = True
                except Exception:
                    trace_ok = False

            if not walden_status_ok:
                fallback = {}
                for pname, fname in (("requirements", "requirements.md"), ("design", "design.md"), ("tasks", "tasks.md")):
                    content = read_walden_doc(wf, fname)
                    if content is None:
                        fallback[pname] = "missing"
                    else:
                        dfm, _ = parse_frontmatter_text(content)
                        dst = dfm.get("status", "").strip().lower()
                        if dst == "approved":
                            fallback[pname] = "approved"
                        elif dst == "stale":
                            fallback[pname] = "stale"
                        else:
                            fallback[pname] = "draft"
                p_req, p_des, p_tsk = fallback["requirements"], fallback["design"], fallback["tasks"]

            if not trace_ok:
                req_content = read_walden_doc(wf, "requirements.md")
                ac_ids = parse_requirements_ac_ids(req_content) if req_content else []
                _, covered_ac, verified_ac, uncovered_ac, unknown_covers = task_trace_from_git(spec_id, ac_ids)
                total_ac = len(ac_ids)
                holes = uncovered_ac + unknown_covers

        rtf = (
            walden_status_ok
            and p_req == "approved"
            and p_des == "approved"
            and p_tsk == "approved"
            and holes == 0
        )
        feat_out = wf if wf_valid else ""
        print(f"D\t{spec_id}\twalden\t{feat_out}\t{p_req}\t{p_des}\t{p_tsk}\t{1 if rtf else 0}\t{total_ac}\t{covered_ac}\t{verified_ac}\t{holes}")
PYBSDD
}

_BOARD_OUT_AWK='
BEGIN { FS = "\t"; external_id_url = ENVIRON["BOARD_EXTERNAL_ID_URL"]; credit_usd_rate = (ENVIRON["BOARD_CREDIT_USD"] + 0 > 0 ? ENVIRON["BOARD_CREDIT_USD"] + 0 : 0.01) }
function esc(s) { gsub(/\\/, "\\\\", s); gsub(/"/, "\\\"", s); return "\"" s "\"" }
function breakdown_json(s,   items, n, i, p, m, o, cost_v, cred_v) {
  if (s == "") return "[]"
  n = split(s, items, ";"); o = ""
  for (i = 1; i <= n; i++) {
    if (items[i] == "") continue
    m = split(items[i], p, "|")
    if (m < 5) continue
    cost_v = p[5] + 0
    cred_v = (cost_v > 0 && credit_usd_rate > 0 ? cost_v / credit_usd_rate : 0)
    o = o (o == "" ? "" : ",") sprintf("{\"role\":%s,\"model\":%s,\"tokens\":%d,\"cache_tokens\":%d,\"cost_usd\":%.4f,\"credits\":%.2f,\"runs\":%d,\"failed_runs\":%d}",
      esc(p[1]), esc(p[2]), p[3] + 0, p[4] + 0, cost_v, cred_v, (m >= 6 ? p[6] + 0 : 1), (m >= 7 ? p[7] + 0 : 0))
  }
  return "[" o "]"
}
function repo_lt(a, b) { if (a == b) return 0; if (a == "hub") return 1; if (b == "hub") return 0; return a < b }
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
# minuti di una macrostima (15m, 1h, 1h30m, 2h, 20); -1 se illeggibile, nulla o oltre 2h
function est_min(s,   i, m) {
  if (s ~ /^[0-9]+$/) m = s + 0
  else if (s ~ /^[0-9]+m$/) m = substr(s, 1, length(s) - 1) + 0
  else if (s ~ /^[0-9]+h$/) m = substr(s, 1, length(s) - 1) * 60
  else if (s ~ /^[0-9]+h[0-9]+m$/) { i = index(s, "h"); m = substr(s, 1, i - 1) * 60 + substr(s, i + 1, length(s) - i - 1) }
  else return -1
  return (m > 0 && m <= 120 ? m : -1)
}
function est_fmt(m,   o) { o = ""; if (int(m / 60) > 0) o = int(m / 60) "h"; if (m % 60 > 0) o = o (m % 60) "m"; return o }
# ISO UTC (AAAA-MM-GGTHH:MMZ) di un epoch positivo
function iso_utc(e,   z, era, doe, yoe, y, doy, mp, d, m, sod) {
  z = int(e / 86400) + 719468; sod = e - int(e / 86400) * 86400
  era = int(z / 146097); doe = z - era * 146097
  yoe = int((doe - int(doe / 1460) + int(doe / 36524) - int(doe / 146096)) / 365)
  y = yoe + era * 400; doy = doe - (365 * yoe + int(yoe / 4) - int(yoe / 100))
  mp = int((5 * doy + 2) / 153); d = doy - int((153 * mp + 2) / 5) + 1; m = (mp < 10 ? mp + 3 : mp - 9)
  if (m <= 2) y++
  return sprintf("%04d-%02d-%02dT%02d:%02dZ", y, m, d, int(sod / 3600), int((sod - int(sod / 3600) * 3600) / 60))
}
function hours(t,   e) { e = epoch(t); return (e < 0 ? -1 : int((nowe - e) / 3600)) }
function attn(rule, task, spec, reason) { na++; A_rule[na] = rule; A_task[na] = task; A_spec[na] = spec; A_why[na] = reason }
# lista CSV senza duplicati, ordine mantenuto, scartando vuoti e "-" (segnaposto di team.tsv)
function uniq(csv,   a, n, i, o, seen) { o = ""; n = split(csv, a, /[][ ,"]+/)
  for (i = 1; i <= n; i++) if (a[i] != "" && a[i] != "-" && !(a[i] in seen)) { seen[a[i]] = 1; o = o (o == "" ? "" : ",") a[i] }
  return o }
# skill del task k: campo skills: del task più quelle dei membri di team.tsv che corrispondono all owner
# (owner == membro, owner == persona@macchina del membro, o persona/agente@macchina con agente = nome del membro,
# modello sanitizzato come in _claim_member_identity o, se il modello è default/-, il client)
function agent_slug(v) { v = tolower(v); gsub(/[^a-z0-9._-]+/, "-", v); gsub(/^[._-]+/, "", v); gsub(/[._-]+$/, "", v); return v }
function member_agent(j,   m) { m = M[j, 7]; return agent_slug(m == "" || m == "default" || m == "-" ? M[j, 6] : m) }
function task_skills(k,   o, sl, at, s, j, ag) { o = T[k, 6]; s = T[k, 29]
  sl = index(o, "/"); at = 0; for (j = length(o); j > 0; j--) if (substr(o, j, 1) == "@") { at = j; break }
  ag = (sl > 0 && at > sl ? substr(o, sl + 1, at - sl - 1) : "")
  if (o != "") for (j = 1; j <= nm; j++)
    if (o == M[j, 2] || o == M[j, 3] || (ag != "" && (ag == M[j, 2] || ag == member_agent(j)) && substr(o, 1, sl - 1) "@" substr(o, at + 1) == M[j, 3]))
      s = s "," M[j, 9]
  return uniq(s) }
function list(csv,   a, n, i, o) { o = ""; n = split(csv, a, /[ ,]+/)
  for (i = 1; i <= n; i++) if (a[i] != "") o = o (o == "" ? "" : ",") esc(a[i]); return "[" o "]" }
# PR del task k nel suo repo (vuoto: l hub): quelle del ramo del task e, se c e, quella di integrazione.
# Riempie PN, PS e PC e restituisce quante sono; PROV è il provider del repo.
function task_prs(k,   r, n, i, h, s) {
  r = T[k, 25]; n = 0; PROV = (r == "" ? layer["prs"] : repo_layer[r])
  h = T[k, 7]; s = T[k, 15]
  for (i = 1; i <= pr_count[r, h, s]; i++) { n++; PN[n] = pr_num[r, h, s, i]; PS[n] = pr_state[r, h, s, i]; PC[n] = pr_ci[r, h, s, i] }
  h = iprefix T[k, 2]; s = T[k, 23]
  if (s != "") for (i = 1; i <= pr_count[r, h, s]; i++) { n++; PN[n] = pr_num[r, h, s, i]; PS[n] = pr_state[r, h, s, i]; PC[n] = pr_ci[r, h, s, i] }
  return n
}
$1 == "S" { ns++; S_id[ns] = $2; S_title[ns] = $4; S_st[ns] = $5; S_tg[ns] = ($13 == "" ? "corrente" : $13); S_xs[ns] = $16; S_xi[ns] = $17
            S_type[ns] = $23; S_base[ns] = $24; S_merge[ns] = $25
            spec_st[$2] = $5; spec_tg[$2] = S_tg[ns]; spec_xs[$2] = $16; spec_xi[$2] = $17; next }
$1 == "T" { nt++; for (i = 2; i <= 40; i++) T[nt, i] = $i; task_st[$2] = $5; next }
$1 == "C" { team_present = 1; team_conf = $2; team_by = $3; team_preset = $4; next }
$1 == "M" { nm++; for (i = 2; i <= 11; i++) M[nm, i] = $i; next }
$1 == "R" { nr++; R_name[nr] = $2; R_base[nr] = $3; R_mode[nr] = $4; repo_base[$2] = $3; next }
$1 == "B" { nb++; B_name[nb] = $2; B_sha[nb] = $3; B_time[nb] = $4; next }
$1 == "L" { nlb++; L_spec[nlb] = $2; L_br[nlb] = $3; L_behind[nlb] = $4 + 0; L_conf[nlb] = $5 + 0; next }
$1 == "X" { if ($4 != "") repo_layer[$4] = $3; else layer[$2] = $3; next }
$1 == "P" {
  pr_count[$7,$2,$3]++; p = pr_count[$7,$2,$3]
  pr_num[$7,$2,$3,p] = $4 + 0; pr_state[$7,$2,$3,p] = $5; pr_ci[$7,$2,$3,p] = $6; next
}
$1 == "H" {
  agent_count[$2]++; a = agent_count[$2]
  agent_name[$2,a] = $3; agent_state[$2,a] = $4; next
}
$1 == "D" {
  sp = $2; S_has_sdd[sp] = 1; S_sdd_eng[sp] = $3; S_sdd_feat[sp] = $4
  S_sdd_req[sp] = $5; S_sdd_des[sp] = $6; S_sdd_tsk[sp] = $7
  S_sdd_rtf[sp] = ($8 == "1" ? 1 : 0)
  S_sdd_tot[sp] = $9 + 0; S_sdd_cov[sp] = $10 + 0; S_sdd_ver[sp] = $11 + 0; S_sdd_hol[sp] = $12 + 0
  next
}
$1 == "RV" {
  RV_reason[$2] = $3; RV_block[$2] = $4 + 0; RV_adv[$2] = $5 + 0; RV_reviewer[$2] = $6
  next
}
END {
  nsec = split("lavorabili in_corso in_revisione in_integrazione da_correggere bloccati fatti altro parcheggiati", SEC, " ")
  active = 0; for (k = 1; k <= nt; k++) if (T[k, 5] == "in-progress") active++
  full = (agentic == 1 && active >= maxw)
  for (k = 1; k <= nt; k++) {
    st = T[k, 5]; sp = T[k, 3]; why = ""
    if (spec_st[sp] == "parked") sec = "parcheggiati"
    else if (st == "done") sec = "fatti"
    else if (st == "in-progress") sec = "in_corso"
    else if (st == "in-review") sec = "in_revisione"
    else if (st == "integrating") sec = "in_integrazione"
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
    # aggregati per repo e checklist chiusura spec (SPEC-039 RF-1)
    r = (T[k, 25] == "" ? "hub" : T[k, 25])
    if (!((sp SUBSEP r) in sp_repo_seen)) { sp_repo_seen[sp, r] = 1; sp_repo[sp, ++sp_nrepo[sp]] = r }
    sr_tot[sp, r]++
    if (st == "done") sr_done[sp, r]++
    else if (st == "in-progress") sr_inprog[sp, r]++
    else if (st == "in-review") sr_inrev[sp, r]++
    else if (st == "integrating") sr_integ[sp, r]++
    else if (st == "changes-requested") sr_chg[sp, r]++
    else if (st == "suspended") sr_susp[sp, r]++
    else if (st == "todo") sr_todo[sp, r]++
    r_disp = (T[k, 25] != "" ? " (" T[k, 25] ")" : (has_repos + 0 ? " (hub)" : ""))
    if (st != "done") {
      if (st == "in-review") { mkind = "review"; mlabel = T[k, 2] r_disp ": review pendente (in-review)" }
      else if (st == "changes-requested") { mkind = "review"; mlabel = T[k, 2] r_disp ": modifiche richieste (changes-requested)" }
      else if (st == "integrating") { mkind = "integration"; mlabel = T[k, 2] r_disp ": integrazione pendente (integrating)" }
      else { mkind = "task"; mlabel = T[k, 2] r_disp ": " st }
      mc = ++sp_nmiss[sp]
      MC_kind[sp, mc] = mkind; MC_task[sp, mc] = T[k, 2]; MC_repo[sp, mc] = r
      MC_status[sp, mc] = st; MC_target[sp, mc] = ""; MC_label[sp, mc] = mlabel
    }
    nbp = split(T[k, 28], bpt, /[ ,]+/)
    for (b = 1; b <= nbp; b++) {
      if (bpt[b] == "") continue
      sr_bp[sp, r]++
      mc = ++sp_nmiss[sp]
      MC_kind[sp, mc] = "backport"; MC_task[sp, mc] = T[k, 2]; MC_repo[sp, mc] = r
      MC_status[sp, mc] = "backport_pending"; MC_target[sp, mc] = bpt[b]
      MC_label[sp, mc] = T[k, 2] r_disp ": backport verso " bpt[b]
    }
  }
  emit_merge_main = (ahead > 0 && (has_repos + 0 == 0 || show_merge_main == "1"))
  # macrostima (SPEC-018): stringa normalizzata e fine stimata = claimed_at + estimate, "" se non validi
  for (k = 1; k <= nt; k++) {
    T_est[k] = ""; T_end[k] = ""; em = est_min(T[k, 26])
    if (em > 0) { T_est[k] = est_fmt(em); ce = epoch(T[k, 8]); if (ce >= 0) T_end[k] = iso_utc(ce + em * 60) }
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
  # FINISH_MODE=pr: il commit di integrazione è già nel ramo di integrazione, sync chiude il task.
  for (k = 1; k <= nt; k++) if (T[k, 5] == "integrating" && T[k, 24] == "1")
    attn("integrazione_unita", T[k, 2], T[k, 3], sprintf("integrazione %s unita in %s: task.sh sync chiude il task", substr(T[k, 23], 1, 7),
      (T[k, 25] == "" ? base : repo_base[T[k, 25]] " del repo " T[k, 25])))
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
    if (L_behind[i] > 0) attn("corsia_indietro", "", L_spec[i], sprintf("%s indietro di %d commit rispetto a %s", L_br[i], L_behind[i], base))
    if (L_conf[i]) attn("corsia_in_conflitto", "", L_spec[i], sprintf("%s andrebbe in conflitto con %s", L_br[i], base))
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
    printf "Postazione — %s (%s)%s%s\n", ref, kind, (base != ref ? ", codice su " base : ""), (offline == "true" ? ", OFFLINE: ultima ref nota" : "")
    printf "Aggiornato: %s\n", (fetched == "" ? "mai" : fetched)
    printf "Strati: PR/CI %s · Herdr locale %s\n", (layer["prs"] == "" ? "non disponibile" : layer["prs"]),
      (layer["herdr"] == "" ? "non disponibile" : "disponibile")
    if (nr > 0) { printf "Repo fratelli:"
      for (i = 1; i <= nr; i++) printf "%s %s (%s, %s, PR/CI %s)", (i > 1 ? " ·" : ""), R_name[i], R_base[i], R_mode[i],
        (repo_layer[R_name[i]] == "" ? "non disponibile" : repo_layer[R_name[i]])
      printf "\n" }
    if (agentic == 1) printf "Worker attivi: %d su %d%s\n", active, maxw, (full ? " (nessuno slot libero)" : "")
    for (i = 1; i <= ns; i++) if (S_st[i] == "draft") printf "  decisione: congelare %s — %s\n", S_id[i], S_title[i]
    for (i = 1; i <= ns; i++) if (S_st[i] == "ready") printf "  decisione: promuovere %s — %s\n", S_id[i], S_title[i]
    nrt = split(retros, RT, " "); for (i = 1; i <= nrt; i++) printf "  decisione: retrospettiva da rivedere: %s\n", RT[i]
    for (k = 1; k <= nt; k++) if (T[k, 5] == "done" && T[k, 28] != "") {
      n = split(T[k, 28], bp, ",")
      for (i = 1; i <= n; i++) printf "  decisione: backport %s (%s) verso %s\n", T[k, 2], T[k, 3], bp[i]
    }
    for (k = 1; k <= nt; k++) if (T[k, 5] == "changes-requested" && T[k, 12] + 0 >= budget) printf "  decisione: escalation %s — %d giri respinti\n", T[k, 2], T[k, 12]
    for (k = 1; k <= nt; k++) if (T[k, 5] == "in-review" && T[k, 23] != "") printf "  decisione: PR chiusa senza merge %s — %s (finish di nuovo o nuova consegna)\n", T[k, 2], T[k, 22]
    if (require_human_test == 1) {
      for (k = 1; k <= nt; k++) if (T[k, 5] != "done" && T[k, 5] != "integrating" && T[k, 11] != "" && T[k, 30] != T[k, 11])
        printf "  decisione: confermare test manuale %s (%s) — %s [%s]\n", T[k, 2], T[k, 3], T[k, 4], substr(T[k, 11], 1, 7)
    }
    if (emit_merge_main) printf "  decisione: merge su main — %d commit in attesa\n", ahead
    if (nu > 0) { printf "\nnon_collegati\n"; for (i = 1; i <= nu; i++) printf "  %-30s → %s\n", U_br[i], U_cmd[i] }
    if (na > 0) { printf "\nattenzione\n"; for (i = 1; i <= na; i++) printf "  %-10s %s\n", (A_task[i] != "" ? A_task[i] : A_spec[i]), A_why[i] }
    for (s = 1; s <= nsec; s++) {
      name = SEC[s]; if (ids[name] == "" && (name == "altro" || name == "in_integrazione" || name == "parcheggiati")) continue
      printf "\n%s\n", name
      for (k = 1; k <= nt; k++) if (T_sec[k] == name) {
        printf "  %-10s %-18s %s", T[k, 2], T[k, 6], T[k, 4]
        if (T_why[k] != "") printf "  (aspetta %s)", T_why[k]
        if (name == "in_corso" && (T[k, 8] != "" || T_est[k] != "")) {
          printf "  [preso %s", (T[k, 8] == "" ? "?" : T[k, 8])
          if (T_est[k] != "") printf " · stima %s", T_est[k]
          if (T_end[k] != "") printf " · fine ~%s", T_end[k]
          printf "]"
        }
        if (T[k, 25] != "") printf "  [repo: %s]", T[k, 25]
        xs = T[k, 20]; xi = T[k, 21]
        if (xs == "" && xi == "") { xs = spec_xs[T[k, 3]]; xi = spec_xi[T[k, 3]] }
        if (xs != "" || xi != "") printf "  [spec esterna: %s]", (xi != "" && xs != "" ? xi " " xs : xi xs)
        if (T[k, 5] == "integrating") printf "  [PR: %s%s]", (T[k, 22] != "" ? T[k, 22] : "da aprire a mano"), (T[k, 24] == "1" ? ", unita" : "")
        br = T[k, 7]; np = task_prs(k)
        for (i = 1; i <= np; i++)
          printf " · %s #%d %s · CI %s", (PROV == "gitlab" ? "MR" : "PR"), PN[i], PS[i], PC[i]
        for (i = 1; i <= agent_count[br]; i++)
          printf " · Herdr locale %s %s", agent_name[br,i], agent_state[br,i]
        printf "\n"
      }
    }
    exit
  }
  printf "{\"schema\":%d,\"factory_version\":%s,\"spec_engine\":%s,\"source\":{\"ref\":%s,\"kind\":%s,\"commit\":%s,\"commit_time\":%s,\"base_ref\":%s},", schema, (factory_version == "" ? "null" : esc(factory_version)), esc(spec_engine == "" ? "legacy" : spec_engine), esc(ref), esc(kind), esc(commit), esc(ctime), esc(base)
  printf "\"fetched_at\":%s,\"offline\":%s,\"external_id_url\":%s,\"credit_usd_rate\":%.4f,", (fetched == "" ? "null" : esc(fetched)), offline, esc(external_id_url), credit_usd_rate
  printf "\"layers\":{\"prs\":{\"available\":%s,\"provider\":%s},\"herdr\":{\"available\":%s,\"scope\":\"locale\"}},",
    (layer["prs"] == "" ? "false" : "true"), (layer["prs"] == "" ? "null" : esc(layer["prs"])),
    (layer["herdr"] == "" ? "false" : "true")
  printf "\"workers\":{\"agentic\":%s,\"active\":%d,\"max\":%d,\"full\":%s},", (agentic == 1 ? "true" : "false"), active, maxw, (full ? "true" : "false")
  # repo fratelli (SPEC-015 RF-4): ramo base, modalità di finish e strato PR/CI di ognuno
  printf "\"repos\":["
  for (i = 1; i <= nr; i++) printf "%s{\"name\":%s,\"base_branch\":%s,\"finish_mode\":%s,\"prs\":{\"available\":%s,\"provider\":%s}}",
    (i > 1 ? "," : ""), esc(R_name[i]), esc(R_base[i]), esc(R_mode[i]), (repo_layer[R_name[i]] == "" ? "false" : "true"),
    (repo_layer[R_name[i]] == "" ? "null" : esc(repo_layer[R_name[i]]))
  printf "],"
  # squadra (SPEC-029): team.tsv dal ramo di stato; senza file present è false e members è vuoto
  printf "\"team\":{\"present\":%s,\"confirmed\":%s,\"confirmed_by\":%s,\"preset\":%s,\"members\":[", (team_present ? "true" : "false"),
    (team_conf == "1" ? "true" : "false"), esc(team_by), esc(team_preset)
  for (i = 1; i <= nm; i++) printf "%s{\"member\":%s,\"person_machine\":%s,\"role\":%s,\"profile\":%s,\"client\":%s,\"model\":%s,\"effort\":%s,\"skills\":%s,\"capabilities\":%s,\"levels\":%s}",
    (i > 1 ? "," : ""), esc(M[i, 2]), esc(M[i, 3]), esc(M[i, 4]), esc(M[i, 5]), esc(M[i, 6]), esc(M[i, 7]), esc(M[i, 8]),
    list(uniq(M[i, 9])), list(M[i, 10]), list(M[i, 11])
  printf "]},"
  # corsie: una per target (SPEC-002); senza target tutte nella corrente
  printf "\"lanes\":["; nl = 0
  for (i = 1; i <= ns; i++) if (!(S_tg[i] in seen_lane)) { seen_lane[S_tg[i]] = 1; lanes[++nl] = S_tg[i] }
  if (nl == 0) lanes[++nl] = "corrente"
  for (l = 1; l <= nl; l++) { o = ""; for (i = 1; i <= ns; i++) if (S_tg[i] == lanes[l]) o = o (o == "" ? "" : ",") S_id[i]
    lc = 0; lb = 0; lf = 0; rows = ""
    for (i = 1; i <= nlb; i++) if (lanes[l] != "corrente" && spec_tg[L_spec[i]] == lanes[l]) {
      if (L_behind[i] > lb) lb = L_behind[i]
      if (L_conf[i]) lf = 1
      rows = rows sprintf("%s{\"spec\":%s,\"branch\":%s,\"indietro_di\":%d,\"conflitto_previsto\":%s}",
        (lc++ ? "," : ""), esc(L_spec[i]), esc(L_br[i]), L_behind[i], (L_conf[i] ? "true" : "false"))
    }
    known = (lc > 0 || lanes[l] == "corrente")
    printf "%s{\"name\":%s,\"specs\":%s,\"indietro_di\":%s,\"conflitto_previsto\":%s,\"branches\":[%s]}",
      (l > 1 ? "," : ""), esc(lanes[l]), list(o), (known ? lb : "null"),
      (known ? (lf ? "true" : "false") : "null"), rows
  }
  printf "],\"specs\":["
  for (i = 1; i <= ns; i++) {
    sp = S_id[i]
    printf "%s{\"id\":%s,\"title\":%s,\"status\":%s,\"lane\":%s,\"external_spec\":%s,\"external_id\":%s,\"tasks_total\":%d,\"tasks_done\":%d,\"spec_type\":%s,\"base_branch\":%s,\"merge_into\":%s,\"by_repo\":[",
      (i > 1 ? "," : ""), esc(sp), esc(S_title[i]), esc(S_st[i]), esc(S_tg[i]), esc(S_xs[i]), esc(S_xi[i]), tot[sp], fatti[sp],
      esc(S_type[i]), esc(S_base[i]), esc(S_merge[i])
    nr_sp = sp_nrepo[sp] + 0
    for (a = 2; a <= nr_sp; a++) {
      key = sp_repo[sp, a]; b = a - 1
      while (b >= 1 && repo_lt(key, sp_repo[sp, b])) { sp_repo[sp, b + 1] = sp_repo[sp, b]; b-- }
      sp_repo[sp, b + 1] = key
    }
    for (a = 1; a <= nr_sp; a++) {
      r = sp_repo[sp, a]
      printf "%s{\"repo\":%s,\"total\":%d,\"done\":%d,\"in_progress\":%d,\"in_review\":%d,\"integrating\":%d,\"changes_requested\":%d,\"suspended\":%d,\"todo\":%d,\"backport_pending\":%d}",
        (a > 1 ? "," : ""), esc(r), sr_tot[sp, r] + 0, sr_done[sp, r] + 0, sr_inprog[sp, r] + 0, sr_inrev[sp, r] + 0,
        sr_integ[sp, r] + 0, sr_chg[sp, r] + 0, sr_susp[sp, r] + 0, sr_todo[sp, r] + 0, sr_bp[sp, r] + 0
    }
    printf "],\"missing_to_close\":["
    nm_sp = sp_nmiss[sp] + 0
    for (a = 1; a <= nm_sp; a++) {
      printf "%s{\"kind\":%s,\"task\":%s,\"repo\":%s,\"status\":%s,\"target\":%s,\"label\":%s}",
        (a > 1 ? "," : ""), esc(MC_kind[sp, a]), esc(MC_task[sp, a]), esc(MC_repo[sp, a]),
        esc(MC_status[sp, a]), esc(MC_target[sp, a]), esc(MC_label[sp, a])
    }
    printf "]"
    if (S_has_sdd[sp]) {
      printf ",\"sdd\":{\"engine\":%s,\"feature\":%s,\"phases\":{\"requirements\":%s,\"design\":%s,\"tasks\":%s},\"ready_to_freeze\":%s,\"trace\":{\"total_ac\":%d,\"covered_ac\":%d,\"verified_ac\":%d,\"holes\":%d}}",
        esc(S_sdd_eng[sp]), (S_sdd_eng[sp] == "walden" && S_sdd_feat[sp] != "" ? esc(S_sdd_feat[sp]) : "null"),
        esc(S_sdd_req[sp]), esc(S_sdd_des[sp]), esc(S_sdd_tsk[sp]),
        (S_sdd_rtf[sp] ? "true" : "false"),
        S_sdd_tot[sp], S_sdd_cov[sp], S_sdd_ver[sp], S_sdd_hol[sp]
    }
    printf "}"
  }
  printf "],\"tasks\":["
  for (k = 1; k <= nt; k++) {
    printf "%s{\"id\":%s,\"spec\":%s,\"title\":%s,\"status\":%s,\"section\":%s,\"lane\":%s,\"owner\":%s,\"branch\":%s,\"claimed_at\":%s,\"estimate\":%s,\"estimated_end\":%s,\"completed_at\":%s,\"external_spec\":%s,\"external_id\":%s,",
      (k > 1 ? "," : ""), esc(T[k, 2]), esc(T[k, 3]), esc(T[k, 4]), esc(T[k, 5]), esc(T_sec[k]),
      esc(spec_tg[T[k, 3]] == "" ? "corrente" : spec_tg[T[k, 3]]), esc(T[k, 6]), esc(T[k, 7]), esc(T[k, 8]), esc(T_est[k]), esc(T_end[k]), esc(T[k, 27]), esc(T[k, 20]), esc(T[k, 21])
    printf "\"depends_on\":%s,\"blocked_by\":%s,\"delivered_commit\":%s,\"approved_commit\":%s,\"manual_test_commit\":%s,\"manual_test_by\":%s,\"manual_test_at\":%s,\"review_round\":%s,\"reviewer\":%s,\"review_changes_reason\":%s,\"quality_blocking\":%d,\"quality_advisory\":%d,\"files\":%s,\"level\":%s,\"skills\":%s,\"repo\":%s,\"backport_pending\":%s,\"model\":%s,\"review_model\":%s,\"tokens\":%s,\"cache_tokens\":%s,\"cost_usd\":%s,\"credits\":%s,\"usage_breakdown\":%s,\"credit_source\":%s,",
      list(T[k, 9]), list(T_why[k]), esc(T[k, 10]), esc(T[k, 11]), esc(T[k, 30]), esc(T[k, 31]), esc(T[k, 32]), esc(T[k, 12]),
      (RV_reviewer[T[k, 2]] == "" ? "null" : esc(RV_reviewer[T[k, 2]])),
      (RV_reason[T[k, 2]] == "" ? "null" : esc(RV_reason[T[k, 2]])), RV_block[T[k, 2]] + 0, RV_adv[T[k, 2]] + 0,
      list(T[k, 14]), esc((T[k, 19] == "" ? "forte" : T[k, 19])),
      list(task_skills(k)), (T[k, 25] == "" ? "null" : esc(T[k, 25])), list(T[k, 28]),
      esc(T[k, 33]), esc(T[k, 34]),
      (T[k, 35] ~ /^[0-9]+$/ && (T[k, 35] + 0) > 0 ? sprintf("%d", T[k, 35] + 0) : "null"),
      (T[k, 36] ~ /^[0-9]+$/ && (T[k, 36] + 0) > 0 ? sprintf("%d", T[k, 36] + 0) : "null"),
      (T[k, 37] ~ /^[0-9]+(\.[0-9]+)?$/ && (T[k, 37] + 0) > 0 ? sprintf("%.4f", T[k, 37] + 0) : "null"),
      (T[k, 38] ~ /^[0-9]+(\.[0-9]+)?$/ && (T[k, 38] + 0) > 0 ? sprintf("%.2f", T[k, 38] + 0) : "null"),
      breakdown_json(T[k, 39]),
      (T[k, 40] == "" ? "null" : esc(T[k, 40]))
    if (T[k, 23] == "") printf "\"integration\":null,"
    else printf "\"integration\":{\"commit\":%s,\"pr_url\":%s,\"merged\":%s},", esc(T[k, 23]), (T[k, 22] == "" ? "null" : esc(T[k, 22])), (T[k, 24] == "1" ? "true" : "false")
    if (T[k, 15] == "") printf "\"branch_head\":null"
    else printf "\"branch_head\":{\"sha\":%s,\"time\":%s,\"published\":%s}", esc(T[k, 15]), esc(T[k, 16]), (T[k, 17] == "1" ? "true" : "false")
    br = T[k, 7]; np = task_prs(k)
    if (np > 0) {
      printf ",\"prs\":["
      for (i = 1; i <= np; i++)
        printf "%s{\"provider\":%s,\"number\":%d,\"state\":%s,\"ci\":%s}", (i > 1 ? "," : ""), esc(PROV),
          PN[i], esc(PS[i]), esc(PC[i])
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
  for (s = 1; s <= nsec; s++) printf "%s%s:%s", (s > 1 ? "," : ""), esc(SEC[s]), list(ids[SEC[s]])
  printf "},\"decisions\":["; c = 0
  for (i = 1; i <= ns; i++) if (S_st[i] == "draft") printf "%s{\"kind\":\"freeze\",\"spec\":%s,\"title\":%s}", (c++ ? "," : ""), esc(S_id[i]), esc(S_title[i])
  for (i = 1; i <= ns; i++) if (S_st[i] == "ready") printf "%s{\"kind\":\"promote\",\"spec\":%s,\"title\":%s}", (c++ ? "," : ""), esc(S_id[i]), esc(S_title[i])
  nrt = split(retros, RT, " "); for (i = 1; i <= nrt; i++) printf "%s{\"kind\":\"retro\",\"spec\":%s}", (c++ ? "," : ""), esc(RT[i])
  for (k = 1; k <= nt; k++) if (T[k, 5] == "done" && T[k, 28] != "") {
    n = split(T[k, 28], bp, ",")
    for (i = 1; i <= n; i++) printf "%s{\"kind\":\"backport\",\"spec\":%s,\"task\":%s,\"target\":%s}",
      (c++ ? "," : ""), esc(T[k, 3]), esc(T[k, 2]), esc(bp[i])
  }
  for (k = 1; k <= nt; k++) if (T[k, 5] == "changes-requested" && T[k, 12] + 0 >= budget)
    printf "%s{\"kind\":\"escalation\",\"task\":%s,\"title\":%s,\"review_round\":%d}", (c++ ? "," : ""), esc(T[k, 2]), esc(T[k, 4]), T[k, 12]
  for (k = 1; k <= nt; k++) if (T[k, 5] == "in-review" && T[k, 23] != "")
    printf "%s{\"kind\":\"pr_closed\",\"task\":%s,\"title\":%s,\"pr_url\":%s}", (c++ ? "," : ""), esc(T[k, 2]), esc(T[k, 4]), (T[k, 22] == "" ? "null" : esc(T[k, 22]))
  if (require_human_test == 1) {
    for (k = 1; k <= nt; k++) if (T[k, 5] != "done" && T[k, 5] != "integrating" && T[k, 11] != "" && T[k, 30] != T[k, 11])
      printf "%s{\"kind\":\"confirm_test\",\"task\":%s,\"spec\":%s,\"sha\":%s,\"title\":%s}", (c++ ? "," : ""), esc(T[k, 2]), esc(T[k, 3]), esc(T[k, 11]), esc(T[k, 4])
  }
  if (emit_merge_main) printf "%s{\"kind\":\"merge_main\",\"commits\":%d}", (c++ ? "," : ""), ahead
  printf "],\"thresholds\":{\"claim_hours\":%d,\"publish_hours\":%d,\"idle_hours\":%d},\"attention\":[", claimh, pubh, idleh
  for (i = 1; i <= na; i++) printf "%s{\"rule\":%s,\"task\":%s,\"spec\":%s,\"reason\":%s}", (i > 1 ? "," : ""),
    esc(A_rule[i]), (A_task[i] == "" ? "null" : esc(A_task[i])), esc(A_spec[i]), esc(A_why[i])
  printf "],\"non_collegati\":["
  for (i = 1; i <= nu; i++) printf "%s{\"branch\":%s,\"sha\":%s,\"time\":%s,\"proposal\":%s,\"task\":%s,\"command\":%s}", (i > 1 ? "," : ""),
    esc(U_br[i]), esc(U_sha[i]), esc(U_time[i]), (U_task[i] != "" ? "\"adopt\"" : "\"new_task\""),
    (U_task[i] == "" ? "null" : esc(U_task[i])), esc(U_cmd[i])
  printf "]}\n"
}'

# Retrospettive ancora in bozza con proposte non registrate in docs/decisioni.md (SPEC-013 RF-2).
_board_retro_pending() {
  local ref="$1"
  if command -v python3 >/dev/null 2>&1; then
    python3 - "$ref" <<'PYRETROP' 2>/dev/null || true
import os, re, subprocess, sys

ref = sys.argv[1]
try:
    paths = subprocess.check_output(
        ["git", "ls-tree", "-r", "--name-only", ref, "--", "docs/retrospettive"],
        stderr=subprocess.DEVNULL, text=True
    ).splitlines()
except subprocess.CalledProcessError:
    sys.exit(0)

retro_paths = [p for p in paths if re.search(r"/SPEC-[0-9]+\.md$", p)]
if not retro_paths:
    sys.exit(0)

objs = [f"{ref}:docs/decisioni.md"] + [f"{ref}:{p}" for p in retro_paths]
proc = subprocess.Popen(
    ["git", "cat-file", "--batch"],
    stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL
)
stdout, _ = proc.communicate(("".join(o + "\n" for o in objs)).encode("utf-8"))
pos = 0
blobs = []
for _ in objs:
    nl = stdout.find(b"\n", pos)
    if nl == -1:
        blobs.append("")
        break
    header = stdout[pos:nl].decode("utf-8", errors="replace")
    pos = nl + 1
    if header.endswith(" missing"):
        blobs.append("")
        continue
    parts = header.split()
    size = int(parts[2])
    blobs.append(stdout[pos:pos + size].decode("utf-8", errors="replace"))
    pos += size + 1

decisions = blobs[0] if blobs else ""
pending = []
for path, body in zip(retro_paths, blobs[1:]):
    if not body.startswith("<!-- taskflow: retrospettiva in bozza -->"):
        continue
    spec = os.path.basename(path)[:-3]
    ids = sorted(set(re.findall(r"retro:SPEC-[0-9]+:[A-Za-z0-9_-]+", body)))
    for rid in ids:
        if not re.search(r"(^|[^A-Za-z0-9_-])" + re.escape(rid) + r"([^A-Za-z0-9_-]|$)", decisions):
            pending.append(spec)
            break
sys.stdout.write(" ".join(pending))
PYRETROP
    return 0
  fi
  local decisions path body spec id out=""
  decisions="$(git show "$ref:docs/decisioni.md" 2>/dev/null || true)"
  for path in $(git ls-tree -r --name-only "$ref" -- docs/retrospettive 2>/dev/null | grep -E '/SPEC-[0-9]+\.md$' || true); do
    body="$(git show "$ref:$path")"
    case "$body" in "<!-- taskflow: retrospettiva in bozza -->"*) ;; *) continue ;; esac
    spec="$(basename "$path" .md)"
    for id in $(printf '%s\n' "$body" | grep -Eo 'retro:SPEC-[0-9]+:[[:alnum:]_-]+' | sort -u); do
      if ! printf '%s\n' "$decisions" | grep -Eq "(^|[^[:alnum:]_-])$id([^[:alnum:]_-]|\$)"; then out="$out $spec"; break; fi
    done
  done
  printf '%s' "${out# }"
}

# Estrae come dato una chiave da .taskflow (senza eseguire la configurazione remota).
_board_cfg_get() {
  printf '%s\n' "$1" | awk -v k="$2" '
    {
      line = $0; sub(/^[ \t]+/, "", line)
      if (index(line, k "=") == 1) {
        v = substr(line, length(k) + 2); sub(/[ \t\r]+$/, "", v)
        q = substr(v, 1, 1)
        if (q == "\"" || q == sprintf("%c", 39)) {
          v = substr(v, 2); end = index(v, q); v = (end ? substr(v, 1, end - 1) : "")
        } else {
          sub(/[ \t]+#.*/, "", v)
        }
      }
    }
    END { print v }'
}

cmd_board() {
  local mode=text offline=false fetched="" ref kind stamp rdir name
  case "${1:-}" in --json) mode=json ;; "") ;; *) die "Uso: task.sh board [--json]" ;; esac
  stamp="$(cd "$(git rev-parse --git-common-dir)" && pwd)/taskflow-board-fetch"
  if [ "$PUSH" = 1 ]; then
    # Tutti i rami: servono anche quelli non collegati a nessun task (RF-5).
    if git fetch -q --prune "$REMOTE" "+refs/heads/*:refs/remotes/$REMOTE/*" 2>/dev/null; then
      fetched="$(now)"; printf '%s\n' "$fetched" > "$stamp" 2>/dev/null || true
      # Rami e integrazioni dei task dei repo fratelli si leggono dai loro checkout: si aggiornano anche quelli.
      repos_entries | sed 's/=.*//' | while IFS= read -r name; do
        [ -n "$name" ] && rdir="$(repo_local_dir "$name")" && [ -n "$rdir" ] || continue
        git -C "$rdir" fetch -q --prune "$REMOTE" "+refs/heads/*:refs/remotes/$REMOTE/*" 2>/dev/null || true
      done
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
  # Lo stato si legge dal ramo di stato (SPEC-015 RF-1); i confronti dei rami restano sul codice ($ref).
  # Finché il ramo di stato non esiste, lo stato è ancora quello di BASE_BRANCH.
  local sref="$ref"
  if state_split; then
    if [ "$kind" = remote ] && git rev-parse -q --verify "refs/remotes/$REMOTE/$STATE_BRANCH" >/dev/null; then sref="$REMOTE/$STATE_BRANCH"
    elif [ "$kind" = local ] && git rev-parse -q --verify "refs/heads/$STATE_BRANCH" >/dev/null; then sref="$STATE_BRANCH"
    fi
  fi
  # La configurazione che conta è quella pubblicata sul ramo di stato, non quella locale.
  local cfg agentic maxw require_human_test ignore_branches show_merge_main external_id_url cfg_repos has_repos=0 main ahead=0 spec_engine
  cfg="$(git show "$sref:.taskflow" 2>/dev/null || true)"
  agentic="$(printf '%s\n' "$cfg" | awk -F= '/^AGENTIC=/{v=$2} END{print v+0}')"
  maxw="$(printf '%s\n' "$cfg" | awk -F= '/^MAX_WORKERS=/{v=$2} END{print (v=="" ? 100 : v+0)}')"
  # Leggi le chiavi come dati dal ramo di stato, senza eseguire la configurazione remota.
  require_human_test="$(_board_cfg_get "$cfg" REQUIRE_HUMAN_TEST)"
  [ "$require_human_test" = 1 ] || require_human_test=0
  spec_engine="$(_board_cfg_get "$cfg" SPEC_ENGINE)"
  case "$spec_engine" in sdd|walden|legacy) ;; *) spec_engine=legacy ;; esac
  ignore_branches="$(_board_cfg_get "$cfg" IGNORE_BRANCHES)"
  show_merge_main="$(_board_cfg_get "$cfg" SHOW_MERGE_MAIN)"
  external_id_url="$(_board_cfg_get "$cfg" EXTERNAL_ID_URL)"
  cfg_repos="$(_board_cfg_get "$cfg" REPOS)"
  case "$cfg_repos" in *[![:space:]]*) has_repos=1 ;; esac
  # Soglie di attenzione in ore (default 4, 8, 24).
  local claimh pubh idleh
  claimh="$(printf '%s\n' "$cfg" | awk -F= '/^ATTN_CLAIM_HOURS=/{v=$2} END{print (v=="" ? 4 : v+0)}')"
  pubh="$(printf '%s\n' "$cfg" | awk -F= '/^ATTN_PUBLISH_HOURS=/{v=$2} END{print (v=="" ? 8 : v+0)}')"
  idleh="$(printf '%s\n' "$cfg" | awk -F= '/^ATTN_IDLE_HOURS=/{v=$2} END{print (v=="" ? 24 : v+0)}')"
  if [ "$kind" = remote ]; then main="refs/remotes/$REMOTE/main"; else main="refs/heads/main"; fi
  if [ "$BASE_BRANCH" != main ] && git rev-parse -q --verify "$main" >/dev/null; then
    ahead="$(git rev-list --count "$main..$ref" 2>/dev/null || echo 0)"
  fi
  { _board_rows "$ref" "$sref" "$ignore_branches"; _board_team "$sref"; _board_layers "$offline"; _board_sdd "$sref"; _board_reviews "$sref"; } | \
    BOARD_EXTERNAL_ID_URL="$external_id_url" BOARD_CREDIT_USD="${CREDIT_USD:-0.01}" LC_ALL=C awk -v mode="$mode" -v schema="$BOARD_SCHEMA" -v factory_version="$(_factory_version)" -v spec_engine="$spec_engine" -v ref="$sref" -v base="$ref" -v kind="$kind" \
    -v commit="$(git rev-parse "$sref")" -v ctime="$(git log -1 --format=%cI "$sref")" \
    -v fetched="$fetched" -v offline="$offline" -v agentic="$agentic" -v maxw="$maxw" \
    -v require_human_test="$require_human_test" \
    -v ahead="$ahead" -v has_repos="$has_repos" -v show_merge_main="$show_merge_main" \
    -v budget=2 -v claimh="$claimh" -v pubh="$pubh" -v idleh="$idleh" \
    -v iprefix="$INTEGRATION_PREFIX" -v retros="$(_board_retro_pending "$sref")" \
    -v nowe="${TASKFLOW_NOW_EPOCH:-$(date +%s)}" "$_BOARD_OUT_AWK"
}

cmd_install_hooks() {
  local force=0 append=0 cur cur_disp a hook_dir hook_file
  for a in "$@"; do
    case "$a" in
      --force) force=1 ;;
      --append) append=1 ;;
      *) die "install-hooks: opzione sconosciuta: $a" ;;
    esac
  done
  [ "$force:$append" != "1:1" ] || die "install-hooks: usa --append oppure --force, non entrambi."
  cur="$(git config --get core.hooksPath || true)"
  if [ -n "$cur" ] && [ "$cur" != tools/hooks ] && [ "$force" = 0 ]; then
    if [ "$append" = 1 ]; then
      case "$cur" in
        /*|[A-Za-z]:[\\/]*) hook_dir="$cur" ;;
        *) hook_dir="$ROOT/$cur" ;;
      esac
      hook_dir="${hook_dir%/}"
      cur_disp="${cur%/}"
      [ -d "$hook_dir" ] || die "install-hooks --append: la directory core.hooksPath \"$cur\" non esiste ($hook_dir)."
      hook_file="$hook_dir/pre-commit"
      if [ ! -f "$hook_file" ]; then
        printf '#!/usr/bin/env bash\n' > "$hook_file"
      fi
      if grep -Fq 'tools/hooks/pre-commit' "$hook_file"; then
        chmod +x "$hook_file" tools/hooks/* tools/task.sh 2>/dev/null || true
        ok "Hook già collegato in $cur_disp/pre-commit (core.hooksPath=$cur)."
      else
        if [ -s "$hook_file" ] && [ -n "$(tail -c 1 "$hook_file" 2>/dev/null || true)" ]; then
          printf '\n' >> "$hook_file"
        fi
        printf 'bash tools/hooks/pre-commit || exit $?\n' >> "$hook_file"
        chmod +x "$hook_file" tools/hooks/* tools/task.sh 2>/dev/null || true
        ok "Hook accodato a $cur_disp/pre-commit (core.hooksPath=$cur)."
      fi
      return 0
    fi
    echo "⚠ core.hooksPath è già \"$cur\": non lo cambio, per non disattivare i hook esistenti." >&2
    echo "  Per accodare il controllo al pre-commit in $cur:" >&2
    echo "    bash tools/task.sh install-hooks --append" >&2
    echo "  Oppure aggiungi questa riga al pre-commit già in uso in $cur:" >&2
    echo "    bash tools/hooks/pre-commit || exit \$?" >&2
    echo "  Oppure rilancia con: bash tools/task.sh install-hooks --force" >&2
    return 0
  fi
  git config core.hooksPath tools/hooks; chmod +x tools/hooks/* tools/task.sh 2>/dev/null || true; ok "Hook attivi (core.hooksPath=tools/hooks)."
}

# Id del task che registra il ramo $1 nel campo branch: (mai interpretando il nome del ramo).
# Prima la copia nel checkout, poi il ramo base, che è autorevole e può essere più recente del ramo task.
# Se più task hanno lo stesso ramo vince quello in-progress.
_task_id_for_branch() {
  local br="$1" f st found="" fallback="" path ref tmp
  [ -n "$br" ] && [ "$br" != HEAD ] || return 1
  for f in $(all_tasks); do
    [ "$(fm_get "$f" branch)" = "$br" ] || continue
    st="$(fm_get "$f" status)"
    if [ "$st" = in-progress ]; then found="$(fm_get "$f" id)"; break; fi
    [ -n "$fallback" ] || fallback="$(fm_get "$f" id)"
  done
  if [ -z "$found" ]; then
    if [ "$PUSH" = 1 ] && git rev-parse -q --verify "refs/remotes/$REMOTE/$STATE_BRANCH" >/dev/null; then ref="refs/remotes/$REMOTE/$STATE_BRANCH"
    else ref="refs/heads/$STATE_BRANCH"; fi
    if git rev-parse -q --verify "$ref" >/dev/null; then
      tmp="$(mktemp)"
      while IFS= read -r path; do
        case "$path" in "$TASKS_DIR"/SPEC-*/T-*.md) ;; *) continue ;; esac
        git show "$ref:$path" > "$tmp" 2>/dev/null || continue
        [ "$(fm_get "$tmp" branch)" = "$br" ] || continue
        if [ "$(fm_get "$tmp" status)" = in-progress ]; then found="$(fm_get "$tmp" id)"; break; fi
        [ -n "$fallback" ] || fallback="$(fm_get "$tmp" id)"
      done <<LISTA
$(git ls-tree -r --name-only "$ref" -- "$TASKS_DIR" 2>/dev/null)
LISTA
      rm -f "$tmp"
    fi
  fi
  [ -n "$found" ] || found="$fallback"
  [ -n "$found" ] || return 1
  printf '%s\n' "$found"
}
# Id del task dal primo argomento oppure dal campo branch: del ramo corrente.
_cur_task_id() {
  local id="${1:-}"
  [ -n "$id" ] || id="$(_task_id_for_branch "$(git -C "$WORK_DIR" rev-parse --abbrev-ref HEAD)" || true)"
  if [ -z "$id" ] && [ "$(cmd_mine | wc -l | tr -d ' ')" = 1 ]; then id="$(cmd_mine | cut -d' ' -f1)"; fi
  [ -n "$id" ] || die "Nessun task registra questo ramo e non hai un solo task in corso: indica l'id (es. T-001-03)."
  echo "$id"
}
# Prima di toccare rami e develop: il task dev'essere in-progress e mio (o --force).
# Il ramo di integrazione è autorevole: sul ramo task il file può essere vecchio.
_assert_mine() {
  local tf="$1" id="$2" expected_branch="${3:-}" allow_review="${4:-0}" st owner br tmp rel mode repo
  tmp="$(mktemp)"; rel="$(state_path "$tf")"
  if [ "$PUSH_META:$AGENTIC" = 0:1 ]; then
    if ! git show "refs/heads/$STATE_BRANCH:$rel" > "$tmp"; then
      rm -f "$tmp"
      die "$id non è registrato su $STATE_BRANCH."
    fi
  elif [ "$PUSH_META" = 0 ]; then cat "$tf" > "$tmp"; else
    git fetch -q "$REMOTE" "$STATE_BRANCH" 2>/dev/null || true
    git show "$REMOTE/$STATE_BRANCH:$rel" > "$tmp" 2>/dev/null || cat "$tf" > "$tmp"
  fi
  st="$(fm_get "$tmp" status)"; owner="$(fm_get "$tmp" owner)"; br="$(fm_get "$tmp" branch)"
  # FINISH_MODE del codice del task: quello del repo fratello (FINISH_MODE_<nome>) se il task ha repo:.
  mode="$FINISH_MODE"; repo="$(task_repo "$tmp")"; rm -f "$tmp"
  [ -z "$repo" ] || mode="$(repo_finish_mode "$repo")"
  if [ "$st" != in-progress ] && [ "$allow_review:$st" != 1:in-review ] &&
     { [ "$allow_review:$st" != 1:integrating ] || [ "$mode" != pr ]; }; then
    die "$id non è in-progress (stato: $st)."
  fi
  owner_is_me "$owner" || [ "${FORCE:-0}" = 1 ] || die "$id è di $owner, non tuo. Usa --force solo se concordato."
  [ -z "$expected_branch" ] || [ "$expected_branch" = "$br" ] || die "Consegna dalla worktree del ramo $br."
}
# Committa tutto il lavoro in corso sul ramo task e lo pusha se PUSH_CODE=1.
_save_branch() {
  local br="$1" msg="$2"
  [ "$(git rev-parse --abbrev-ref HEAD)" = "$br" ] || git switch -q "$br"
  git add -A
  git diff --cached --quiet || git commit -q -m "$msg" || die "Commit fallito (controlla l'output sopra)."
  if [ "$PUSH_CODE" = 1 ]; then
    git push -q -u "$REMOTE" "$br" || die "Push del ramo $br fallito."
  else
    info "Push del codice disabilitato (PUSH_CODE=0): ramo $br salvato solo in locale."
  fi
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
# Punta pubblicata del ramo $1 nel checkout del codice del task (code_git: l'hub o il repo fratello).
published_commit() {
  if [ "$PUSH_CODE" = 0 ]; then
    code_git rev-parse --verify --quiet "refs/heads/$1^{commit}" || true
  else
    code_git ls-remote --heads "$REMOTE" "refs/heads/$1" | awk 'NR==1 {print $1}'
  fi
}
# ---------- repository fratelli (SPEC-015 RF-3) ----------
# L'hub dichiara in .taskflow REPOS="nome=percorso-o-URL ..."; un task con repo: <nome> lavora su quel repo.
# Spec, task e referti restano nell'hub. Senza REPOS il progetto è mono-repo, come sempre.
# Per repo: BASE_BRANCH_<nome> (default BASE_BRANCH) e FINISH_MODE_<nome> (default FINISH_MODE).
# Una spec con repo: hub dichiara l'hub stesso come destinazione dei suoi task senza repo:.
REPO_HUB=hub
# Coppie nome=valore di REPOS, una per riga, senza espandere glob.
repos_entries() { local w; set -f; for w in $REPOS; do printf '%s\n' "$w"; done; set +f; }
repo_source() { repos_entries | awk -v n="$1" 'index($0, n "=") == 1 { print substr($0, length(n) + 2); exit }'; }
repo_declared() { [ -n "$1" ] && [ -n "$(repo_source "$1")" ]; }
# Valore di <variabile>_<nome>, oppure il default. Il nome è già validato come identificatore shell.
repo_setting() { local v="$1_$2"; printf '%s\n' "${!v:-$3}"; }
repo_base_branch() { repo_setting BASE_BRANCH "$1" "$BASE_BRANCH"; }
repo_finish_mode() { repo_setting FINISH_MODE "$1" "$FINISH_MODE"; }
repo_branch_dev() {
  local v="BASE_BRANCH_$1" d
  d="${!v:-${BRANCH_DEV:-$BASE_BRANCH}}"
  repo_setting BRANCH_DEV "$1" "$d"
}
repo_branch_release() { repo_setting BRANCH_RELEASE "$1" "$BRANCH_RELEASE"; }
repo_branch_store() { repo_setting BRANCH_STORE "$1" "$BRANCH_STORE"; }
repo_hotfix_merge_into() { repo_setting HOTFIX_MERGE_INTO "$1" "$HOTFIX_MERGE_INTO"; }
repo_worktree_symlinks() { repo_setting WORKTREE_SYMLINKS "$1" "$WORKTREE_SYMLINKS"; }
# URL (schema://… o scp host:percorso) da clonare; altrimenti percorso locale (C:/… è un percorso).
repo_is_url() {
  case "$1" in *://*) return 0 ;; [A-Za-z]:[\\/]*) return 1 ;; *:*) case "${1%%:*}" in ""|*/*) return 1 ;; esac; return 0 ;; esac
  return 1
}
# Checkout principale dell'hub: ancora dei percorsi relativi di REPOS e della cartella delle worktree.
main_checkout() {
  local project; project="$(git worktree list --porcelain | sed -n '1s/^worktree //p')"
  [ -n "$project" ] || die "Impossibile individuare il checkout principale."
  printf '%s\n' "$project"
}
# Errori di configurazione di REPOS, uno per riga; nessuna riga se la configurazione è valida.
repos_errors() {
  local w name src seen=" " v key val mode br rdev rrel rsto rfix rest cur fseen
  while IFS= read -r w; do
    [ -n "$w" ] || continue
    name="${w%%=*}"; src="${w#*=}"
    if [ "$w" = "$name" ] || [ -z "$src" ]; then echo "REPOS: '$w' deve essere nome=percorso oppure nome=URL"; continue; fi
    if ! [[ "$name" =~ ^[A-Za-z][A-Za-z0-9_]*$ ]]; then
      echo "REPOS: nome '$name' non valido (lettere, cifre e _, iniziale una lettera: serve per BASE_BRANCH_<nome>)"; continue
    fi
    [ "$name" != "$REPO_HUB" ] || { echo "REPOS: '$REPO_HUB' è riservato all'hub stesso (repo: $REPO_HUB nella spec)"; continue; }
    case "$seen" in *" $name "*) echo "REPOS: repo '$name' dichiarato due volte"; continue ;; esac
    seen="$seen$name "
    br="$(repo_base_branch "$name")"
    git check-ref-format --branch "$br" >/dev/null 2>&1 || echo "BASE_BRANCH_$name '$br' non è un nome di ramo valido"
    mode="$(repo_finish_mode "$name")"
    case "$mode" in
      merge) ;;
      pr) [ "$PUSH_CODE" = 1 ] || echo "FINISH_MODE_$name=pr richiede PUSH_CODE=1: la PR vive sul remoto del repo $name." ;;
      *) echo "FINISH_MODE_$name deve essere merge o pr (valore: '$mode')" ;;
    esac
    # Rami permanenti per-repo opzionali (SPEC-035 RF-1).
    v="BRANCH_DEV_$name"; rdev="${!v:-}"
    v="BRANCH_RELEASE_$name"; rrel="${!v:-}"
    v="BRANCH_STORE_$name"; rsto="${!v:-}"
    v="HOTFIX_MERGE_INTO_$name"; rfix="${!v:-}"
    for key in BRANCH_DEV BRANCH_RELEASE BRANCH_STORE; do
      v="${key}_$name"; val="${!v:-}"
      [ -n "$val" ] || continue
      case "$val" in -*) echo "$v '$val' non è un nome di ramo valido" ;;
        *) git check-ref-format --branch "$val" >/dev/null 2>&1 || echo "$v '$val' non è un nome di ramo valido" ;; esac
    done
    if { [ -n "$rdev" ] && [ -n "$rrel" ] && [ "$rdev" = "$rrel" ]; } ||
       { [ -n "$rdev" ] && [ -n "$rsto" ] && [ "$rdev" = "$rsto" ]; } ||
       { [ -n "$rrel" ] && [ -n "$rsto" ] && [ "$rrel" = "$rsto" ]; }; then
      echo "BRANCH_DEV_$name, BRANCH_RELEASE_$name e BRANCH_STORE_$name devono essere rami distinti"
    fi
    if [ -n "$rfix" ]; then
      case "$rfix" in *$'\n'*|*$'\r'*) echo "HOTFIX_MERGE_INTO_$name deve stare su una riga" ;;
        *)
          rest="$rfix"; fseen=" "
          while :; do
            cur="$(printf '%s' "${rest%%,*}" | sed 's/^[[:blank:]]*//; s/[[:blank:]]*$//')"
            if [ -z "$cur" ] || [ "${cur#-}" != "$cur" ] || ! git check-ref-format --branch "$cur" >/dev/null 2>&1; then
              echo "HOTFIX_MERGE_INTO_$name: nome ramo non valido '$cur'"
            else
              case "$fseen" in *" $cur "*) echo "HOTFIX_MERGE_INTO_$name: ramo duplicato '$cur'" ;; esac
              fseen="$fseen$cur "
            fi
            case "$rest" in *,*) rest="${rest#*,}" ;; *) break ;; esac
          done ;;
      esac
    fi
  done <<EOF
$(repos_entries)
EOF
  if [ -n "$REPOS" ] && [ "$AGENTIC" != 1 ]; then echo "REPOS richiede AGENTIC=1: i task dei repo fratelli si aprono con task.sh worktree."; fi
  # Impostazioni per un repo non dichiarato: quasi sempre un refuso nel nome.
  for v in $(compgen -v BASE_BRANCH_; compgen -v FINISH_MODE_; compgen -v BRANCH_DEV_; compgen -v BRANCH_RELEASE_; compgen -v BRANCH_STORE_; compgen -v HOTFIX_MERGE_INTO_; compgen -v WORKTREE_SYMLINKS_); do
    name="${v#BASE_BRANCH_}"; name="${name#FINISH_MODE_}"
    name="${name#BRANCH_DEV_}"; name="${name#BRANCH_RELEASE_}"
    name="${name#BRANCH_STORE_}"; name="${name#HOTFIX_MERGE_INTO_}"
    name="${name#WORKTREE_SYMLINKS_}"
    case "$seen" in *" $name "*) ;; *) echo "$v: repo '$name' non dichiarato in REPOS" ;; esac
  done
  return 0
}
# Cartella del checkout del repo fratello $1, senza crearla né verificarla.
repo_dir_path() {
  local src; src="$(repo_source "$1")"; [ -n "$src" ] || return 1
  if repo_is_url "$src"; then printf '%s\n' "$(main_checkout).worktrees/.repos/$1"; return; fi
  case "$src" in /*|[A-Za-z]:[\\/]*) printf '%s\n' "$src" ;; *) printf '%s\n' "$(main_checkout)/$src" ;; esac
}
# Checkout locale del repo fratello $1. Un percorso (relativo al checkout principale dell'hub, o assoluto)
# si usa così com'è; un URL si clona, se manca, in <progetto>.worktrees/.repos/<nome> sul ramo richiesto o su quello base.
repo_checkout() {
  local name="$1" clone_branch="${2:-}" src dir
  src="$(repo_source "$name")"; [ -n "$src" ] || die "Repo '$name' non dichiarato in REPOS."
  dir="$(repo_dir_path "$name")" || exit 1
  if repo_is_url "$src"; then
    if [ ! -e "$dir" ]; then
      mkdir -p -- "$(dirname "$dir")"
      info "Clono il repo $name da $src in $dir." >&2
      git clone -q -o "$REMOTE" -b "${clone_branch:-$(repo_base_branch "$name")}" "$src" "$dir" >&2 ||
        die "Clone del repo $name da $src non riuscito."
    fi
  else
    [ -d "$dir" ] || die "Repo $name: la cartella $dir non esiste (REPOS: $name=$src)."
  fi
  dir="$(cd "$dir" && pwd -P)" || die "Repo $name: cartella $dir non accessibile."
  git -C "$dir" rev-parse --git-dir >/dev/null 2>&1 || die "Repo $name: $dir non è un repository git."
  printf '%s\n' "$dir"
}
# Punta del ramo base del repo fratello in $1 (remota se PUSH=1).
repo_base_tip() {
  local dir="$1" name="$2" br; br="$(repo_base_branch "$name")"
  if [ "$PUSH" = 1 ]; then
    git -C "$dir" fetch -q "$REMOTE" "refs/heads/$br:refs/remotes/$REMOTE/$br" ||
      die "Il ramo $br del repo $name non è disponibile sul remoto."
    git -C "$dir" rev-parse --verify "refs/remotes/$REMOTE/$br^{commit}"
  else
    git -C "$dir" rev-parse --verify "refs/heads/$br^{commit}" || die "Il ramo $br del repo $name non esiste."
  fi
}
# Cartella in cui girano le sonde del task $1: il checkout del suo repo fratello, o l'hub.
task_probe_dir() {
  local repo; repo="$(task_repo "$1")"
  if [ -n "$repo" ]; then repo_checkout "$repo"; else printf '%s\n' "$ROOT"; fi
}
# Codice del task $1 (SPEC-015 RF-3): con repo: <nome> rami, SHA, integrazione e PR stanno nel repo fratello.
# Imposta CODE_REPO, CODE_DIR (il suo checkout) e CODE_BASE (BASE_BRANCH_<nome>); per un task dell'hub restano
# vuoti e valgono il checkout corrente e BASE_BRANCH. Il chiamante le dichiara local. Lo stato resta nell'hub.
CODE_REPO=""; CODE_DIR=""; CODE_BASE=""
task_code_context() {
  CODE_REPO="$(task_repo "$1")"; CODE_DIR=""; CODE_BASE=""
  [ -n "$CODE_REPO" ] || return 0
  repo_declared "$CODE_REPO" ||
    { echo "✗ $(fm_get "$1" id): repo '$CODE_REPO' non dichiarato in REPOS." >&2; return 1; }
  local checkout_base
  checkout_base="$(task_effective_base_branch "$1")" || return 1
  [ -z "$checkout_base" ] || valid_spec_branch "$checkout_base" || return 1
  CODE_DIR="$(repo_checkout "$CODE_REPO" "$checkout_base")" || return 1
  CODE_BASE="$(repo_base_branch "$CODE_REPO")"
}
# git nel checkout del codice del task; ramo base e modalità di finish del codice del task.
code_git() { git -C "${CODE_DIR:-.}" "$@"; }
code_base() { printf '%s\n' "${CODE_BASE:-$BASE_BRANCH}"; }
code_finish_mode() { if [ -n "$CODE_REPO" ]; then repo_finish_mode "$CODE_REPO"; else printf '%s\n' "$FINISH_MODE"; fi; }
# ---------- preflight (SPEC-003 RF-3): l'ambiente offre ciò che il task richiede? ----------
# Esegue le sonde di requires: con tools/probes/run.sh dell'hub, nella cartella $2 (default: l'hub).
# PF_OK e PF_MISSING raccolgono l'esito.
_preflight_run() {
  local tf="$1" dir="${2:-$ROOT}" runner="tools/probes/run.sh" reqs cap out rc
  PF_OK=""; PF_MISSING=""
  reqs="$(fm_get "$tf" requires | tr ',' ' ')"
  set -f
  # shellcheck disable=SC2086
  set -- $reqs
  set +f
  if [ "$#" = 0 ]; then echo "  ok     nessun requires: bastano git e shell"; return 0; fi
  [ -f "$runner" ] || die "Manca $runner: aggiorna gli strumenti con install.sh --update."
  for cap in "$@"; do
    rc=0; out="$(cd "$dir" && bash "$ROOT/$runner" "$cap" 2>/dev/null)" || rc=$?
    if [ "$rc" = 0 ]; then PF_OK="$PF_OK $cap"; printf '  ok     %-18s %s\n' "$cap" "${out#ok: }"
    else PF_MISSING="$PF_MISSING $cap"; printf '  manca  %-18s %s\n' "$cap" "${out#manca: }"; fi
  done
  PF_OK="${PF_OK# }"; PF_MISSING="${PF_MISSING# }"
  [ -z "$PF_MISSING" ]
}
# ---------- squadra (SPEC-003 RF-4): team.tsv ----------
# Mappa dei client (SPEC-014 RF-3): tools/clients.sh e, se presente, tools/clients.local.sh del progetto.
load_clients() {
  [ -n "${CLIENTS_LOADED:-}" ] && return 0
  [ -r "$SELF_DIR/clients.sh" ] || die "Manca clients.sh accanto a task.sh: aggiorna con install.sh --update."
  . "$SELF_DIR/clients.sh"; CLIENTS_LOADED=1
}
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
# Capacità richieste dal task (requires:), senza espandere glob, separate da spazi.
task_requires() {
  local r; set -f; r="$(fm_get "$1" requires | tr ',' ' ')"; set +f
  # shellcheck disable=SC2086
  echo $r
}
# Claim di un task forte (SPEC-010 RF-3): serve un membro forte della persona corrente con le capacità richieste.
# Senza team.tsv, senza modalità agentica o con task base non cambia nulla (team_confirmed è già garantito dal chiamante).
_claim_level_check() {
  local tf lvl reqs person
  [ "$AGENTIC" = 1 ] && [ -f team.tsv ] || return 0
  tf="$(task_file "$ID")" || return 0
  local sf; sf="$(spec_file "$(fm_get "$tf" spec)")" || return 0
  [ "$(fm_get "$sf" status)" != parked ] || return 0  # _claim_apply segnala il parcheggio.
  lvl="$(fm_get "$tf" level)"; [ "${lvl:-forte}" = forte ] || return 0
  reqs="$(task_requires "$tf")"; person="$(me_person)"
  # shellcheck disable=SC2086
  [ -n "$(TEAM_LEVEL=forte TEAM_PERSON="$person" team_cover $reqs)" ] && return 0
  die "$ID è un task forte${reqs:+ (requires: $reqs)} e la squadra di $person non ha un membro forte con queste capacità. Chi può farlo: task.sh who-can $ID"
}
# Con --member il nome del modello diventa soltanto la componente agente dell'owner.
# Risolvi il membro dentro la transazione: su un retry conta il team.tsv appena sincronizzato.
_claim_member_identity() {
  local tf="$1" member="$2" person lvl reqs row model agent identity machine actor
  team_confirmed || die "--member richiede un team.tsv confermato."
  person="$(me_person)"; person="${person%%[/@]*}"
  lvl="$(fm_get "$tf" level)"; reqs="$(task_requires "$tf")"
  # shellcheck disable=SC2086
  row="$(TEAM_LEVEL="${lvl:-forte}" TEAM_PERSON="$person" team_cover $reqs | TASKFLOW_MEMBER="$member" awk -F '\t' '
    $1 == ENVIRON["TASKFLOW_MEMBER"] { row=$0; n++ }
    END { if (n == 1) print row }')"
  [ -n "$row" ] || die "Membro '$member' non univoco o non compatibile con $ID nella squadra di $person. Usa task.sh who-can $ID --mine."
  identity="$(me)"
  model="$(printf '%s\n' "$row" | cut -f5)"
  case "$model" in ''|default|-) printf '%s\n' "$identity"; return ;; esac
  agent="$(printf '%s' "$model" | LC_ALL=C tr '[:upper:]' '[:lower:]' | LC_ALL=C sed 's/[^a-z0-9._-][^a-z0-9._-]*/-/g; s/^[._-]*//; s/[._-]*$//')"
  [ -n "$agent" ] || die "Modello senza un nome utilizzabile per il membro '$member'."
  case "$identity" in
    *@?*) machine="${identity##*@}" ;;
    *) actor="$(printf '%s\n' "$row" | cut -f7)"; machine="${actor##*@}" ;;
  esac
  [[ "$machine" =~ ^[A-Za-z0-9._-]+$ ]] || die "Macchina non valida per il membro '$member'."
  printf '%s/%s@%s\n' "$person" "$agent" "$machine"
}
cmd_who_can() {
  local id="${1:-}" tf reqs lvl mine=""
  [ -n "$id" ] || die "Uso: task.sh who-can T-NNN-NN [--mine]"
  case "${2:-}" in "") ;; --mine) mine="$(me_person)"; mine="${mine%%[/@]*}" ;; *) die "Uso: task.sh who-can T-NNN-NN [--mine]" ;; esac
  tf="$(task_file "$id")"; lvl="$(fm_get "$tf" level)"; lvl="${lvl:-forte}"
  [ -f team.tsv ] || die "Nessun team.tsv: la squadra si sceglie con install.sh --team kmp|godot|web|generic."
  team_confirmed || info "team.tsv non è ancora confermato: è una proposta."
  reqs="$(task_requires "$tf")"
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
  local id="${1:-}" tf started dir
  [ -n "$id" ] || die "Uso: task.sh preflight T-NNN-NN"
  lock; require_base; require_clean; sync_base
  tf="$(task_file "$id")"
  dir="$(task_probe_dir "$tf")" || exit 1
  echo "Preflight $id su $(me)$([ "$dir" = "$ROOT" ] || echo " nel repo $(fm_get "$tf" repo) ($dir)"):"
  started="$SECONDS"
  if _preflight_run "$tf" "$dir"; then
    _preflight_record "$id" "preflight ok${PF_OK:+: $PF_OK}" "preflight ok"
    ok "Ambiente pronto per $id."
  else
    _preflight_record "$id" "preflight ko: manca $PF_MISSING — durata_s=$((SECONDS - started))" "preflight ko"
    echo "Chi dichiara le capacità mancanti:"; _preflight_who
    die "Ambiente incompleto per $id: manca $PF_MISSING."
  fi
}

# Risolvi solo il ramo richiesto, mai HEAD o un ramo di fallback. Con PUSH_CODE=1
# conta il ramo remoto; i metadati possono seguire una politica diversa (PUSH_META).
worktree_spec_base_tip() {
  local dir="$1" branch="$2" ref="refs/heads/$2"
  if [ "$PUSH_CODE" = 1 ]; then
    ref="refs/remotes/$REMOTE/$branch"
    git -C "$dir" fetch -q "$REMOTE" "refs/heads/$branch:$ref" ||
      die "base_branch '$branch' non disponibile sul remoto $REMOTE ($dir)."
  fi
  git -C "$dir" rev-parse --verify --quiet "$ref^{commit}" || die "base_branch '$branch' non disponibile in $dir."
}

cmd_worktree() {
  require_agentic
  local id="${1:-}" path="" tf sf spec_base br published="" skip="" lane base started default_path=0 repo dir
  local usage='Uso: task.sh worktree T-NNN-NN [percorso] [--skip-preflight "motivo"]'
  [[ "$id" =~ ^T-[0-9]+-[0-9]+$ ]] || die "$usage"
  shift
  if [ "$#" -gt 0 ] && [ "$1" != --skip-preflight ]; then path="$1"; shift; fi
  if [ "$#" -gt 0 ]; then
    [ "$#" = 2 ] && [ "$1" = --skip-preflight ] || die "$usage"
    skip="$2"
    [ -n "$(printf '%s' "$skip" | tr -d '[:space:]')" ] || die "--skip-preflight richiede il motivo, che va nel log del task."
  fi
  if [ -z "$path" ]; then
    path="$(main_checkout).worktrees/$id" || exit 1
    default_path=1
  fi
  # Un percorso relativo vale rispetto all'hub anche quando la worktree è di un repo fratello.
  case "$path" in /*|[A-Za-z]:[\\/]*) ;; *) path="$ROOT/$path" ;; esac
  lock; require_base; require_clean; sync_base
  tf="$(task_file "$id")"; _assert_mine "$tf" "$id"
  sf="$(spec_file "$(fm_get "$tf" spec)")" || return 1
  spec_base="$(task_effective_base_branch "$tf")" || return 1
  [ -z "$spec_base" ] || valid_spec_branch "$spec_base" || die "base_branch non valido: $spec_base"
  lane="$(spec_lane "$sf")" || return 1
  # Repo fratello (SPEC-015 RF-3): checkout, sonde e ramo del task stanno nel repo dichiarato da repo:.
  repo="$(task_repo "$tf")"
  if [ -n "$repo" ]; then
    repo_declared "$repo" || die "$id: repo '$repo' non dichiarato in REPOS."
    [ -z "$lane" ] || die "$id: le corsie non sono disponibili per i task di un repo fratello (repo: $repo): usa la corsia corrente."
    dir="$(repo_checkout "$repo" "$spec_base")" || exit 1
  else
    dir="$ROOT"
  fi
  _multirepo_branch_guidance "$tf"
  # Prima di aprire il checkout: l'ambiente deve offrire ciò che il task richiede.
  if [ -n "$skip" ]; then
    _preflight_record "$id" "preflight saltato: $skip" "preflight saltato"
    info "Preflight saltato per $id: $skip"
  else
    echo "Preflight $id su $(me)${repo:+ nel repo $repo ($dir)}:"
    started="$SECONDS"
    if _preflight_run "$tf" "$dir"; then
      _preflight_record "$id" "preflight ok${PF_OK:+: $PF_OK}" "preflight ok"
    else
      _preflight_record "$id" "preflight ko: manca $PF_MISSING — durata_s=$((SECONDS - started))" "preflight ko"
      echo "Chi dichiara le capacità mancanti:"; _preflight_who
      die "Checkout non aperto: manca $PF_MISSING. Procurati le capacità, passa il task (pause) o usa --skip-preflight \"motivo\"."
    fi
  fi
  br="$(fm_get "$tf" branch)"
  if [ "$PUSH_CODE" = 1 ]; then
    published="$(cd "$dir" && published_commit "$br")" || die "Non riesco a leggere il ramo remoto $br."
  fi
  if [ -n "$published" ]; then
    git -C "$dir" fetch -q "$REMOTE" "refs/heads/$br:refs/remotes/$REMOTE/$br"
    if git -C "$dir" show-ref --verify --quiet "refs/heads/$br"; then
      git -C "$dir" merge-base --is-ancestor "$br" "$REMOTE/$br" || die "Il ramo locale diverge o ha commit non pubblicati: controlla $br."
      git -C "$dir" branch -f "$br" "$REMOTE/$br" >/dev/null
    fi
  fi
  if [ "$default_path" = 1 ]; then mkdir -p -- "$(dirname "$path")"; fi
  if git -C "$dir" show-ref --verify --quiet "refs/heads/$br"; then
    git -C "$dir" worktree add "$path" "$br"
  elif [ -n "$published" ]; then
    git -C "$dir" worktree add --track -b "$br" "$path" "$REMOTE/$br"
  else
    if [ -n "$spec_base" ]; then base="$(worktree_spec_base_tip "$dir" "$spec_base")" || return 1
    elif [ -n "$repo" ]; then base="$(repo_base_tip "$dir" "$repo")" || return 1
    else base="$(integration_tip "$lane")" || return 1; fi
    git -C "$dir" worktree add -b "$br" "$path" "$base"
  fi
  _worktree_apply_symlinks "$dir" "$path" "$repo"
  post_worktree_hook "$id" "$path"
  if [ "$AGENTIC" = 1 ]; then
    info "Worktree pronta ($path): avvia sempre un nuovo subagente asincrono (o Herdr) su questa worktree per lasciare libera la finestra di conversazione principale."
  fi
}
# Verifica guidata dei rami per-repo in modalità hub multi-repo (SPEC-038 RF-4).
_multirepo_branch_guidance() {
  local tf="$1" repo sf stype base dest v rrel tbase sbase id
  [ -n "$REPOS" ] || return 0
  repo="$(task_repo "$tf")"
  [ -n "$repo" ] || return 0
  sf="$(spec_file "$(fm_get "$tf" spec)")" || return 0
  id="$(fm_get "$tf" id)"
  base="$(task_effective_base_branch "$tf" 2>/dev/null || true)"
  [ -n "$base" ] || base="$(repo_base_branch "$repo")"
  dest="$(task_effective_merge_targets "$tf" 2>/dev/null || true)"
  [ -n "$dest" ] || dest="$(repo_base_branch "$repo")"
  info "repo=$repo: base=$base -> merge_into=$dest"
  stype="$(fm_get "$sf" spec_type)"
  case "$stype" in
    hotfix|release-fix)
      v="BRANCH_RELEASE_$repo"; rrel="${!v:-}"
      tbase="$(fm_get "$tf" base_branch)"
      sbase="$(fm_get "$sf" base_branch)"
      if [ -z "$rrel" ] && [ -z "$tbase" ] && [ -z "$sbase" ]; then
        echo "⚠ $id (repo=$repo, spec_type=$stype): BRANCH_RELEASE_$repo non è configurato in .taskflow e manca un base_branch: esplicito." >&2
        echo "  Rami attuali: base=$base -> merge_into=$dest." >&2
        echo "  Per gestire i rami di '$repo' mantenendo un'unica macro-specifica sull'hub:" >&2
        echo "    • configura BRANCH_RELEASE_$repo=<ramo> (e opz. HOTFIX_MERGE_INTO_$repo=\"<ramo>, <dev>\") in .taskflow, oppure" >&2
        echo "    • imposta base_branch: <ramo> e merge_into: <rami> sul task ($tf)." >&2
      fi
      ;;
  esac
}
# Valida che un percorso per WORKTREE_SYMLINKS sia relativo e sicuro (no assoluti, no .., no \).
_worktree_symlink_safe_rel() {
  local p="$1"
  [ -n "$p" ] || return 1
  case "$p" in
    /*|[A-Za-z]:*|*\\*) return 1 ;;
    .|..|../*|*/..|*/../*|*/.|*/./*) return 1 ;;
  esac
  return 0
}
# Crea nella nuova worktree i symlink dichiarati in WORKTREE_SYMLINKS_<repo> (fallback WORKTREE_SYMLINKS)
# per i file/directory esistenti nel checkout principale del repo del task (SPEC-038 RF-4).
_worktree_apply_symlinks() {
  local dir="$1" worktree="$2" repo="${3:-}" raw="" src_root item rel src dst dst_dir
  if [ -n "$repo" ]; then
    raw="$(repo_worktree_symlinks "$repo")"
  else
    raw="$WORKTREE_SYMLINKS"
  fi
  [ -n "$raw" ] || return 0
  src_root="$(git -C "$dir" worktree list --porcelain | sed -n '1s/^worktree //p')"
  [ -n "$src_root" ] || src_root="$dir"
  src_root="$(cd "$src_root" && pwd -P)"
  set -f
  # shellcheck disable=SC2086
  set -- $raw
  set +f
  for item in "$@"; do
    rel="$item"
    if ! _worktree_symlink_safe_rel "$rel"; then
      echo "⚠ WORKTREE_SYMLINKS: percorso relativo non sicuro ignorato: $item" >&2
      continue
    fi
    while [ "${rel%/}" != "$rel" ]; do rel="${rel%/}"; done
    while [ "${rel#./}" != "$rel" ]; do rel="${rel#./}"; done
    if ! _worktree_symlink_safe_rel "$rel"; then
      echo "⚠ WORKTREE_SYMLINKS: percorso relativo non sicuro ignorato: $item" >&2
      continue
    fi
    src="$src_root/$rel"
    dst="$worktree/$rel"
    [ -e "$src" ] || continue
    if [ -e "$dst" ] || [ -L "$dst" ]; then
      info "Symlink worktree saltato (esiste già): $rel"
      continue
    fi
    dst_dir="$(dirname "$dst")"
    mkdir -p -- "$dst_dir"
    ln -s "$src" "$dst"
    info "Symlink worktree: $rel -> $src"
  done
}
# Hook locale facoltativo del clone principale (non versionato): prepara la worktree appena creata,
# per esempio file gitignored come local.properties o codegen. Argomenti: clone principale, worktree.
post_worktree_hook() {
  local id="$1" worktree="$2" main hook rc=0
  main="$(main_checkout)" || return 1
  hook="$main/tools/hooks.local/post-worktree.sh"
  [ -e "$hook" ] || return 0
  [ -x "$hook" ] || { info "Hook $hook non eseguibile: lo salto (chmod +x per attivarlo)."; return 0; }
  info "Hook post-worktree: $hook"
  TASKFLOW_TASK_ID="$id" "$hook" "$main" "$worktree" || rc=$?
  [ "$rc" = 0 ] || die "Hook post-worktree fallito (exit $rc): $hook. La worktree $worktree esiste già: correggi l'hook e rieseguilo a mano."
}
cmd_submit() {
  require_agentic
  local id tf br CODE_REPO="" CODE_DIR="" CODE_BASE=""
  lock
  id="$(_cur_task_id "${1:-}")"; tf="$(task_file "$id")"
  br="$(git -C "$WORK_DIR" symbolic-ref --short HEAD)" || die "Consegna dal ramo del task."
  _assert_mine "$tf" "$id" "$br"
  [ -z "$(git -C "$WORK_DIR" status --porcelain)" ] || die "Serve un checkout pulito: salva prima le modifiche."
  # Il ramo si consegna dal repo del task: il fratello di repo: (con tools/task.sh dell'hub), altrimenti l'hub.
  task_code_context "$tf" || exit 1
  [ "$(git_common_dir "$WORK_DIR")" = "$(git_common_dir "${CODE_DIR:-$ROOT}")" ] ||
    die "$id: consegna dalla worktree del task nel repo ${CODE_REPO:-$REPO_HUB} (${CODE_DIR:-$ROOT}), non da $WORK_DIR."
  if [ "$PUSH_CODE" = 1 ]; then
    git -C "$WORK_DIR" push -q -u "$REMOTE" "$br"
    ok "$id pubblicato${CODE_REPO:+ nel repo $CODE_REPO}: $(git -C "$WORK_DIR" rev-parse HEAD)"
  else
    ok "$id disponibile nel Git locale${CODE_REPO:+ del repo $CODE_REPO}: $(git -C "$WORK_DIR" rev-parse HEAD) (push del codice disabilitato: PUSH_CODE=0)"
  fi
}
# Il modello registrato è quello comunicato dal client.
parse_actor_metadata() {
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --member|--model|--tokens)
        [ -n "${2:-}" ] && [[ "$2" != --* ]] || die "Manca il valore per $1."
        case "$2" in *$'\r'*|*$'\n'*|*$'\t'*) die "Il valore di $1 deve stare su una riga." ;; esac
        if [ "$1" = --member ]; then
          [ -z "$ACTOR_MEMBER" ] || die "Specifica un solo membro."
          ACTOR_MEMBER="$2"
        elif [ "$1" = --model ]; then
          [ -z "$ACTOR_MODEL" ] || die "Specifica un solo modello."
          ACTOR_MODEL="$2"
        else
          [ -z "$ACTOR_TOKENS" ] || die "Specifica un solo valore di token."
          [[ "$2" =~ ^[0-9]+$ ]] || die "Valore non valido per --tokens: '$2' (atteso intero non negativo)."
          ACTOR_TOKENS="$2"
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
  if [ -n "${ACTOR_TOKENS:-}" ]; then
    printf 'persona=%s — membro=%s — modello=%s — token=%s' "${person:-n/d}" "${member:-n/d}" "${ACTOR_MODEL:-n/d}" "$ACTOR_TOKENS"
  else
    printf 'persona=%s — membro=%s — modello=%s' "${person:-n/d}" "${member:-n/d}" "${ACTOR_MODEL:-n/d}"
  fi
}
# Rilevamento automatico modello e delta token da sessione (SPEC-044 RF-3).
_detect_runtime_model() {
  [ "${TASKFLOW_AUTO_USAGE:-1}" != 0 ] || return 0
  local m=""
  for m in "${TASKFLOW_MODEL:-}" "${PI_MODEL:-}" "${CLAUDE_MODEL:-}" "${ANTHROPIC_MODEL:-}" "${CODEX_MODEL:-}" "${OPENAI_MODEL:-}"; do
    if [ -n "$m" ]; then
      printf '%s' "$m" | tr -d '\r\n\t'
      return 0
    fi
  done
  printf ''
}

_usage_session_file() {
  [ "${TASKFLOW_AUTO_USAGE:-1}" != 0 ] || return 0
  local sf="${TASKFLOW_SESSION_FILE:-${PI_SESSION_FILE:-}}"
  [ -n "$sf" ] && [ -f "$sf" ] && [ -r "$sf" ] && printf '%s' "$sf" || printf ''
}

_usage_mark_baseline() {
  local tid="$1" sf gdir
  sf="$(_usage_session_file)"
  [ -n "$sf" ] || return 0
  command -v python3 >/dev/null 2>&1 || return 0
  gdir="$(git rev-parse --git-common-dir 2>/dev/null || true)"
  [ -n "$gdir" ] || return 0
  python3 - "$sf" "$gdir/taskflow-usage" "$tid" <<'PYUMARK' 2>/dev/null || true
import hashlib, json, os, sys

session_file, store_dir, tid = sys.argv[1], sys.argv[2], sys.argv[3]

def parse_jsonl(path):
    net, cache, cost = 0, 0, 0.0
    models = {}
    cur_model = ""
    with open(path, encoding="utf-8", errors="replace") as fh:
        for line in fh:
            try:
                obj = json.loads(line)
            except ValueError:
                continue
            if not isinstance(obj, dict):
                continue
            if obj.get("type") == "model_change" and isinstance(obj.get("modelId"), str) and obj["modelId"].strip():
                cur_model = obj["modelId"].strip()
            if obj.get("type") == "cost-state" and isinstance(obj.get("totalCostUSD"), (int, float)):
                cost = max(cost, float(obj["totalCostUSD"]))
            u = None
            msg = obj.get("message")
            mname = cur_model
            if isinstance(msg, dict):
                if isinstance(msg.get("model"), str) and msg["model"].strip():
                    mname = msg["model"].strip()
                if isinstance(msg.get("usage"), dict):
                    u = msg["usage"]
            elif isinstance(obj.get("usage"), dict):
                u = obj["usage"]
            if not isinstance(u, dict):
                continue
            net_keys = ("input", "output", "cacheWrite", "input_tokens", "output_tokens", "cache_creation_input_tokens")
            cache_keys = ("cacheRead", "cache_read_input_tokens")
            has_split = any(isinstance(u.get(k), int) for k in net_keys + cache_keys)
            m_net, m_cache, m_cost = 0, 0, 0.0
            if has_split:
                m_net = sum(u[k] for k in net_keys if isinstance(u.get(k), int) and u[k] >= 0)
                m_cache = sum(u[k] for k in cache_keys if isinstance(u.get(k), int) and u[k] >= 0)
            elif isinstance(u.get("totalTokens"), int) and u["totalTokens"] >= 0:
                m_net = u["totalTokens"]
            c = u.get("cost")
            if isinstance(c, dict) and isinstance(c.get("total"), (int, float)) and c["total"] >= 0:
                m_cost = float(c["total"])
            elif isinstance(c, (int, float)) and c >= 0:
                m_cost = float(c)
            net += m_net
            cache += m_cache
            cost += m_cost
            mk = mname or "unknown"
            acc = models.setdefault(mk, [0, 0, 0.0])
            acc[0] += m_net
            acc[1] += m_cache
            acc[2] += m_cost
    return {"net": net, "cache": cache, "cost": cost, "models": models}

def list_subagent_files(abs_sf):
    sub_dir = os.path.splitext(abs_sf)[0]
    if not os.path.isdir(sub_dir):
        return []
    found = []
    for root, dirs, files in os.walk(sub_dir):
        dirs.sort()
        for fn in sorted(files):
            if fn.endswith(".jsonl"):
                full = os.path.join(root, fn)
                rel = os.path.relpath(full, sub_dir)
                found.append((rel, full))
    return found

os.makedirs(store_dir, exist_ok=True)
abs_sf = os.path.abspath(session_file)
cur = parse_jsonl(abs_sf)
sid = hashlib.sha1(abs_sf.encode("utf-8")).hexdigest()[:16]
s_path = os.path.join(store_dir, f"session-{sid}.json")
prev_net, prev_cache, prev_cost = 0, 0, 0.0
prev_models = {}
prev_subs = {}
try:
    sdata = json.load(open(s_path, encoding="utf-8"))
    if sdata.get("session") == abs_sf:
        if isinstance(sdata.get("last_net"), int):
            prev_net = sdata["last_net"]
        if isinstance(sdata.get("last_cache"), int):
            prev_cache = sdata["last_cache"]
        if isinstance(sdata.get("last_cost"), (int, float)):
            prev_cost = float(sdata["last_cost"])
        if isinstance(sdata.get("last_models"), dict):
            prev_models = sdata["last_models"]
        if isinstance(sdata.get("subagents"), dict):
            prev_subs = sdata["subagents"]
except (OSError, ValueError):
    pass

base_net = max(cur["net"], prev_net)
base_cache = max(cur["cache"], prev_cache)
base_cost = max(cur["cost"], prev_cost)
base_models = {}
for mk in set(cur["models"]) | set(prev_models):
    cm = cur["models"].get(mk, [0, 0, 0.0])
    pm = prev_models.get(mk, [0, 0, 0.0])
    base_models[mk] = [max(int(cm[0]), int(pm[0])), max(int(cm[1]), int(pm[1])), max(float(cm[2]), float(pm[2]))]

base_subs = {}
for rel, full in list_subagent_files(abs_sf):
    st = parse_jsonl(full)
    ps = prev_subs.get(rel, {})
    base_subs[rel] = {
        "net": max(st["net"], int(ps.get("net", 0))),
        "cache": max(st["cache"], int(ps.get("cache", 0))),
        "cost": max(st["cost"], float(ps.get("cost", 0.0))),
    }

with open(os.path.join(store_dir, f"{tid}.json"), "w", encoding="utf-8") as fh:
    json.dump({
        "session": abs_sf,
        "active": True,
        "baseline_net": base_net,
        "baseline_cache": base_cache,
        "baseline_cost": base_cost,
        "baseline_models": base_models,
        "baseline_subagents": base_subs,
    }, fh)
with open(s_path, "w", encoding="utf-8") as fh:
    json.dump({
        "session": abs_sf,
        "last_net": base_net,
        "last_cache": base_cache,
        "last_cost": base_cost,
        "last_models": base_models,
        "subagents": prev_subs,
    }, fh)
PYUMARK
}

_usage_consume_delta() {
  local tid="$1" phase="${2:-worker}" sf gdir credit_usd
  sf="$(_usage_session_file)"
  [ -n "$sf" ] || return 0
  command -v python3 >/dev/null 2>&1 || return 0
  gdir="$(git rev-parse --git-common-dir 2>/dev/null || true)"
  [ -n "$gdir" ] || return 0
  credit_usd="${CREDIT_USD:-0.01}"
  python3 - "$sf" "$gdir/taskflow-usage" "$tid" "$credit_usd" "$phase" <<'PYUDELTA' 2>/dev/null || true
import glob, hashlib, json, os, re, sys

session_file, store_dir, tid, credit_usd_raw, phase = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4], sys.argv[5]
try:
    credit_usd = float(credit_usd_raw)
    if credit_usd <= 0:
        credit_usd = 0.01
except ValueError:
    credit_usd = 0.01

TASK_RE = re.compile(r"\bT-\d+-\d+\b")

def parse_jsonl(path, with_meta=False):
    net, cache, cost = 0, 0, 0.0
    models = {}
    cur_model = ""
    cwd = ""
    session_name = ""
    mentioned_tasks = set()
    user_msgs = 0
    last_stop = ""
    has_error = False
    assistant_turns = 0
    with open(path, encoding="utf-8", errors="replace") as fh:
        for line in fh:
            try:
                obj = json.loads(line)
            except ValueError:
                continue
            if not isinstance(obj, dict):
                continue
            otype = obj.get("type")
            if with_meta:
                if otype == "session" and isinstance(obj.get("cwd"), str):
                    cwd = obj["cwd"]
                elif otype == "session_info" and isinstance(obj.get("name"), str):
                    session_name = obj["name"]
            if otype == "model_change" and isinstance(obj.get("modelId"), str) and obj["modelId"].strip():
                cur_model = obj["modelId"].strip()
            if otype == "cost-state" and isinstance(obj.get("totalCostUSD"), (int, float)):
                cost = max(cost, float(obj["totalCostUSD"]))
            u = None
            msg = obj.get("message")
            mname = cur_model
            if isinstance(msg, dict):
                role = msg.get("role")
                if with_meta and role == "user" and user_msgs < 5:
                    user_msgs += 1
                    content = msg.get("content")
                    txt = ""
                    if isinstance(content, str):
                        txt = content[:4000]
                    elif isinstance(content, list):
                        parts = [c.get("text", "")[:2000] for c in content if isinstance(c, dict) and isinstance(c.get("text"), str)]
                        txt = "\n".join(parts)[:4000]
                    for m in TASK_RE.findall(txt):
                        mentioned_tasks.add(m)
                if with_meta and role == "assistant":
                    assistant_turns += 1
                    sr = msg.get("stopReason")
                    if isinstance(sr, str) and sr:
                        last_stop = sr
                    if msg.get("errorMessage"):
                        has_error = True
                if isinstance(msg.get("model"), str) and msg["model"].strip():
                    mname = msg["model"].strip()
                if isinstance(msg.get("usage"), dict):
                    u = msg["usage"]
            elif isinstance(obj.get("usage"), dict):
                u = obj["usage"]
            if not isinstance(u, dict):
                continue
            net_keys = ("input", "output", "cacheWrite", "input_tokens", "output_tokens", "cache_creation_input_tokens")
            cache_keys = ("cacheRead", "cache_read_input_tokens")
            has_split = any(isinstance(u.get(k), int) for k in net_keys + cache_keys)
            m_net, m_cache, m_cost = 0, 0, 0.0
            if has_split:
                m_net = sum(u[k] for k in net_keys if isinstance(u.get(k), int) and u[k] >= 0)
                m_cache = sum(u[k] for k in cache_keys if isinstance(u.get(k), int) and u[k] >= 0)
            elif isinstance(u.get("totalTokens"), int) and u["totalTokens"] >= 0:
                m_net = u["totalTokens"]
            c = u.get("cost")
            if isinstance(c, dict) and isinstance(c.get("total"), (int, float)) and c["total"] >= 0:
                m_cost = float(c["total"])
            elif isinstance(c, (int, float)) and c >= 0:
                m_cost = float(c)
            net += m_net
            cache += m_cache
            cost += m_cost
            mk = mname or "unknown"
            acc = models.setdefault(mk, [0, 0, 0.0])
            acc[0] += m_net
            acc[1] += m_cache
            acc[2] += m_cost
    res = {"net": net, "cache": cache, "cost": cost, "models": models}
    if with_meta:
        cwd_tasks = set(TASK_RE.findall(cwd))
        name_tasks = set(TASK_RE.findall(session_name))
        is_reviewer = ("review" in session_name.lower())
        failed = (last_stop in ("error", "aborted")) or (has_error and last_stop != "stop")
        res.update({
            "cwd": cwd,
            "cwd_tasks": cwd_tasks,
            "name_tasks": name_tasks,
            "mentioned_tasks": mentioned_tasks,
            "session_name": session_name,
            "is_reviewer": is_reviewer,
            "failed": failed,
        })
    return res

def list_subagent_files(abs_sf):
    sub_dir = os.path.splitext(abs_sf)[0]
    if not os.path.isdir(sub_dir):
        return []
    found = []
    for root, dirs, files in os.walk(sub_dir):
        dirs.sort()
        for fn in sorted(files):
            if fn.endswith(".jsonl"):
                full = os.path.join(root, fn)
                rel = os.path.relpath(full, sub_dir)
                found.append((rel, full))
    return found

os.makedirs(store_dir, exist_ok=True)
abs_sf = os.path.abspath(session_file)
cur = parse_jsonl(abs_sf, with_meta=False)
sid = hashlib.sha1(abs_sf.encode("utf-8")).hexdigest()[:16]
s_path = os.path.join(store_dir, f"session-{sid}.json")
t_path = os.path.join(store_dir, f"{tid}.json")

parallel_active = 0
for p in glob.glob(os.path.join(store_dir, "T-*.json")):
    try:
        td = json.load(open(p, encoding="utf-8"))
        if td.get("session") == abs_sf and td.get("active"):
            parallel_active += 1
    except (OSError, ValueError):
        pass
divisor = max(1, parallel_active)

net_bases, cache_bases, cost_bases = [], [], []
model_bases = {}
task_base_subs = {}
try:
    tdata = json.load(open(t_path, encoding="utf-8"))
    if tdata.get("session") == abs_sf:
        if isinstance(tdata.get("baseline_net"), int):
            net_bases.append(tdata["baseline_net"])
        if isinstance(tdata.get("baseline_cache"), int):
            cache_bases.append(tdata["baseline_cache"])
        if isinstance(tdata.get("baseline_cost"), (int, float)):
            cost_bases.append(float(tdata["baseline_cost"]))
        if isinstance(tdata.get("baseline_models"), dict):
            for mk, mv in tdata["baseline_models"].items():
                cur_mb = model_bases.get(mk, [0, 0, 0.0])
                model_bases[mk] = [max(cur_mb[0], int(mv[0])), max(cur_mb[1], int(mv[1])), max(cur_mb[2], float(mv[2]))]
        if isinstance(tdata.get("baseline_subagents"), dict):
            task_base_subs = tdata["baseline_subagents"]
except (OSError, ValueError):
    pass

sess_subs = {}
try:
    sdata = json.load(open(s_path, encoding="utf-8"))
    if sdata.get("session") == abs_sf:
        if isinstance(sdata.get("last_net"), int):
            net_bases.append(sdata["last_net"])
        if isinstance(sdata.get("last_cache"), int):
            cache_bases.append(sdata["last_cache"])
        if isinstance(sdata.get("last_cost"), (int, float)):
            cost_bases.append(float(sdata["last_cost"]))
        if isinstance(sdata.get("last_models"), dict):
            for mk, mv in sdata["last_models"].items():
                cur_mb = model_bases.get(mk, [0, 0, 0.0])
                model_bases[mk] = [max(cur_mb[0], int(mv[0])), max(cur_mb[1], int(mv[1])), max(cur_mb[2], float(mv[2]))]
        if isinstance(sdata.get("subagents"), dict):
            sess_subs = dict(sdata["subagents"])
except (OSError, ValueError):
    pass

new_net = max([cur["net"]] + net_bases) if net_bases else cur["net"]
new_cache = max([cur["cache"]] + cache_bases) if cache_bases else cur["cache"]
new_cost = max([cur["cost"]] + cost_bases) if cost_bases else cur["cost"]
new_models = {}
for mk in set(cur["models"]) | set(model_bases):
    cm = cur["models"].get(mk, [0, 0, 0.0])
    bm = model_bases.get(mk, [0, 0, 0.0])
    new_models[mk] = [max(int(cm[0]), int(bm[0])), max(int(cm[1]), int(bm[1])), max(float(cm[2]), float(bm[2]))]

d_net = int(round(max(0, cur["net"] - max(net_bases)) / divisor)) if net_bases else 0
d_cache = int(round(max(0, cur["cache"] - max(cache_bases)) / divisor)) if cache_bases else 0
d_cost = max(0.0, cur["cost"] - max(cost_bases)) / divisor if cost_bases else 0.0

# Breakdown per (role, model): [net, cache, cost, runs, failed_runs]
breakdown = {}
parent_role = "review" if phase == "review" else "worker"
if net_bases or cache_bases or cost_bases:
    for mk, cm in cur["models"].items():
        bm = model_bases.get(mk, [0, 0, 0.0])
        mn = int(round(max(0, int(cm[0]) - int(bm[0])) / divisor))
        mc = int(round(max(0, int(cm[1]) - int(bm[1])) / divisor))
        mo = max(0.0, float(cm[2]) - float(bm[2])) / divisor
        if mn > 0 or mc > 0 or mo > 0:
            acc = breakdown.setdefault((parent_role, mk), [0, 0, 0.0, 0, 0])
            acc[0] += mn
            acc[1] += mc
            acc[2] += mo
            if acc[3] == 0:
                acc[3] = 1

# Raccolta ricorsiva dei subagenti Pi (<session-stem>/**/*.jsonl)
sub_model_weights = {}
for rel, full in list_subagent_files(abs_sf):
    st = parse_jsonl(full, with_meta=True)
    bs = task_base_subs.get(rel, {})
    ps = sess_subs.get(rel, {})
    base_sn = max(int(bs.get("net", 0)), int(ps.get("net", 0)))
    base_sc = max(int(bs.get("cache", 0)), int(ps.get("cache", 0)))
    base_so = max(float(bs.get("cost", 0.0)), float(ps.get("cost", 0.0)))
    sn = max(0, st["net"] - base_sn)
    sc = max(0, st["cache"] - base_sc)
    so = max(0.0, st["cost"] - base_so)
    if sn <= 0 and sc <= 0 and so <= 0.0:
        continue
    # Separazione fasi: un subagente reviewer non viene consumato da deliver, resta per review
    if phase == "worker" and st["is_reviewer"]:
        continue
    # Attribuzione al task
    matched = False
    if st["cwd_tasks"]:
        matched = (tid in st["cwd_tasks"])
    elif st["name_tasks"]:
        matched = (tid in st["name_tasks"])
    elif st["mentioned_tasks"]:
        matched = (tid in st["mentioned_tasks"])
    else:
        matched = (parallel_active <= 1)
    if not matched:
        continue

    d_net += sn
    d_cache += sc
    d_cost += so
    sub_role = "review" if (phase == "review" or st["is_reviewer"]) else "worker"
    ps_models = ps.get("models", {}) if isinstance(ps.get("models"), dict) else {}
    sub_has_model_delta = False
    for mk, cm in st["models"].items():
        pm = ps_models.get(mk, [0, 0, 0.0])
        mn = max(0, int(cm[0]) - int(pm[0]))
        mc = max(0, int(cm[1]) - int(pm[1]))
        mo = max(0.0, float(cm[2]) - float(pm[2]))
        if mn > 0 or mc > 0 or mo > 0:
            sub_has_model_delta = True
            acc = breakdown.setdefault((sub_role, mk), [0, 0, 0.0, 0, 0])
            acc[0] += mn
            acc[1] += mc
            acc[2] += mo
            acc[3] += 1
            if st["failed"]:
                acc[4] += 1
            if mk != "unknown":
                sub_model_weights[mk] = sub_model_weights.get(mk, 0.0) + (mo * 1000.0 + mn)
    if not sub_has_model_delta:
        acc = breakdown.setdefault((sub_role, "unknown"), [0, 0, 0.0, 0, 0])
        acc[0] += sn
        acc[1] += sc
        acc[2] += so
        acc[3] += 1
        if st["failed"]:
            acc[4] += 1

    sess_subs[rel] = {
        "net": max(st["net"], base_sn),
        "cache": max(st["cache"], base_sc),
        "cost": max(st["cost"], base_so),
        "models": st["models"],
    }

with open(t_path, "w", encoding="utf-8") as fh:
    json.dump({
        "session": abs_sf,
        "active": False,
        "baseline_net": new_net,
        "baseline_cache": new_cache,
        "baseline_cost": new_cost,
        "baseline_models": new_models,
        "baseline_subagents": task_base_subs,
    }, fh)
with open(s_path, "w", encoding="utf-8") as fh:
    json.dump({
        "session": abs_sf,
        "last_net": new_net,
        "last_cache": new_cache,
        "last_cost": new_cost,
        "last_models": new_models,
        "subagents": sess_subs,
    }, fh)

if not net_bases and not cache_bases and not cost_bases and d_net <= 0 and d_cache <= 0 and d_cost <= 0:
    sys.exit(0)

d_cred = round(d_cost / credit_usd, 2) if d_cost > 0 else 0.0
bd_parts = []
for (role, mk), vals in sorted(breakdown.items()):
    clean_mk = mk.replace("|", "_").replace(";", "_").replace("\t", "_")
    bd_parts.append(f"{role}|{clean_mk}|{vals[0]}|{vals[1]}|{vals[2]:.4f}|{vals[3]}|{vals[4]}")
bd_str = ";".join(bd_parts)
det_model = ""
if sub_model_weights:
    det_model = max(sub_model_weights.items(), key=lambda kv: (kv[1], kv[0]))[0]
if d_net > 0 or d_cache > 0 or d_cost > 0:
    cost_s = f"{d_cost:.4f}" if d_cost > 0 else ""
    cred_s = f"{d_cred:.2f}" if d_cred > 0 else ""
    print(f"{d_net}\x1f{d_cache}\x1f{cost_s}\x1f{cred_s}\x1f{bd_str}\x1f{det_model}")
PYUDELTA
}

_task_merge_usage_breakdown() {
  local file="$1" delta="$2" cur merged
  [ -n "$delta" ] || return 0
  command -v python3 >/dev/null 2>&1 || return 0
  cur="$(fm_get "$file" usage_breakdown)"
  merged="$(python3 - "$cur" "$delta" <<'PYBDM' 2>/dev/null || true
import sys
acc = {}
for raw in (sys.argv[1], sys.argv[2]):
    for item in raw.split(";"):
        item = item.strip()
        if not item:
            continue
        p = item.split("|")
        if len(p) < 5:
            continue
        key = (p[0], p[1])
        cur_v = acc.setdefault(key, [0, 0, 0.0, 0, 0])
        cur_v[0] += int(p[2])
        cur_v[1] += int(p[3])
        cur_v[2] += float(p[4])
        cur_v[3] += int(p[5]) if len(p) >= 6 else 1
        cur_v[4] += int(p[6]) if len(p) >= 7 else 0
out = [f"{r}|{m}|{v[0]}|{v[1]}|{v[2]:.4f}|{v[3]}|{v[4]}" for (r, m), v in sorted(acc.items())]
print(";".join(out))
PYBDM
)"
  [ -z "$merged" ] || fm_set "$file" usage_breakdown "$merged"
}

_task_add_tokens() {
  local file="$1" delta="$2" cur new_total
  [[ "$delta" =~ ^[0-9]+$ ]] || return 0
  cur="$(fm_get "$file" tokens)"
  if ! [[ "$cur" =~ ^[0-9]+$ ]]; then cur=0; fi
  new_total=$(( 10#$cur + 10#$delta ))
  fm_set "$file" tokens "$new_total"
}
_task_add_cache_tokens() {
  local file="$1" delta="$2" cur new_total
  [[ "$delta" =~ ^[0-9]+$ ]] || return 0
  [ "$delta" -gt 0 ] 2>/dev/null || return 0
  cur="$(fm_get "$file" cache_tokens)"
  if ! [[ "$cur" =~ ^[0-9]+$ ]]; then cur=0; fi
  new_total=$(( 10#$cur + 10#$delta ))
  fm_set "$file" cache_tokens "$new_total"
}
_task_add_float_field() {
  local file="$1" field="$2" delta="$3" decimals="${4:-2}" cur new_val
  [[ "$delta" =~ ^[0-9]+(\.[0-9]+)?$ ]] || return 0
  cur="$(fm_get "$file" "$field")"
  [[ "$cur" =~ ^[0-9]+(\.[0-9]+)?$ ]] || cur="0"
  new_val="$(LC_ALL=C awk -v a="$cur" -v b="$delta" -v d="$decimals" 'BEGIN{printf "%.*f", d, a+b}')"
  LC_ALL=C awk -v v="$new_val" 'BEGIN{exit (v+0 > 0 ? 0 : 1)}' || return 0
  fm_set "$file" "$field" "$new_val"
}
# L'orchestratore registra lo SHA già pubblicato da submit. Nessun aggiornamento
# ai metadati avviene prima della convalida sullo stato corrente.
_deliver_apply() {
  require_operator orchestratore || return 1
  local tf owner state branch published base lane tip CODE_REPO="" CODE_DIR="" CODE_BASE=""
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
  # Repo fratello (SPEC-015 RF-3): ramo, SHA e base della consegna stanno nel repo di repo:.
  task_code_context "$tf" || return 1
  published="$(published_commit "$branch")" || return 1
  [ "$published" = "$DELIVER_SHA" ] ||
    { echo "✗ Lo SHA della consegna non coincide con la punta disponibile di $branch." >&2; return 1; }
  # Un retry non modifica nota, approvazione o contatore del giro.
  [ "$state" != in-review ] || return 0
  review_budget_allows "$tf" || { echo "✗ $ID: budget esaurito, serve authorize-review." >&2; return 1; }
  # Il checkout di controllo può avere soltanto il ramo base e una base più recente.
  if [ "$PUSH_CODE" = 1 ] && ! code_git cat-file -e "$DELIVER_SHA^{commit}" 2>/dev/null; then
    code_git fetch -q "$REMOTE" "refs/heads/$branch" || return 1
  fi
  lane="$(task_lane "$tf")" || return 1
  tip="$(task_integration_tip "$tf" "$lane")" || return 1
  base="$(code_git merge-base "$DELIVER_SHA" "$tip")" ||
    { echo "✗ $ID: nessuna base comune tra la consegna e il ramo di integrazione." >&2; return 1; }
  fm_set "$tf" review_mode report
  fm_set "$tf" status in-review
  fm_set "$tf" delivered_commit "$DELIVER_SHA"
  fm_set "$tf" delivery_base "$base"
  fm_set "$tf" approved_commit ""
  [ -z "${ACTOR_MODEL:-}" ] || fm_set "$tf" model "$ACTOR_MODEL"
  [ -z "${ACTOR_TOKENS:-}" ] || _task_add_tokens "$tf" "$ACTOR_TOKENS"
  [ -z "${ACTOR_CACHE_TOKENS:-}" ] || _task_add_cache_tokens "$tf" "$ACTOR_CACHE_TOKENS"
  [ -z "${ACTOR_COST_USD:-}" ] || _task_add_float_field "$tf" cost_usd "$ACTOR_COST_USD" 4
  if [ -n "${ACTOR_CREDITS:-}" ]; then
    _task_add_float_field "$tf" credits "$ACTOR_CREDITS" 2
    [ -n "$(fm_get "$tf" credit_source)" ] || fm_set "$tf" credit_source "${CREDIT_SOURCE:-estimated}"
  fi
  [ -z "${ACTOR_BREAKDOWN:-}" ] || _task_merge_usage_breakdown "$tf" "$ACTOR_BREAKDOWN"
  log_line "$tf" "deliver $DELIVER_SHA — owner $DELIVER_OWNER — $DELIVER_NOTE — $(actor_log_context "$DELIVER_OWNER")"
  echo "$tf"
}
cmd_deliver() {
  require_agentic
  local ID="${1:-}" DELIVER_SHA="${2:-}" DELIVER_OWNER="${3:-}" DELIVER_NOTE="${4:-}"
  local ACTOR_MEMBER="" ACTOR_MODEL="" ACTOR_TOKENS="" ACTOR_CACHE_TOKENS="" ACTOR_COST_USD="" ACTOR_CREDITS="" ACTOR_BREAKDOWN="" _u_out="" _u_net="" _u_cache="" _u_cost="" _u_cred="" _u_bd="" _u_mod=""
  [ "$#" -ge 4 ] && [ -n "$ID" ] && is_commit_id "$DELIVER_SHA" &&
    [ -n "$DELIVER_OWNER" ] && [ -n "$DELIVER_NOTE" ] ||
    die 'Uso: task.sh deliver T-NNN-NN <SHA completo> <owner> "nota" [--member <membro>] [--model <modello>] [--tokens <N>]'
  shift 4
  parse_actor_metadata "$@"
  if [ -z "${ACTOR_TOKENS:-}" ]; then
    _u_out="$(_usage_consume_delta "$ID" worker)"
    if [ -n "$_u_out" ]; then
      IFS=$'\x1f' read -r _u_net _u_cache _u_cost _u_cred _u_bd _u_mod <<< "$_u_out"
      [ "${_u_net:-0}" -gt 0 ] 2>/dev/null && ACTOR_TOKENS="$_u_net"
      [ "${_u_cache:-0}" -gt 0 ] 2>/dev/null && ACTOR_CACHE_TOKENS="$_u_cache"
      [ -n "${_u_cost:-}" ] && ACTOR_COST_USD="$_u_cost"
      [ -n "${_u_cred:-}" ] && ACTOR_CREDITS="$_u_cred"
      [ -n "${_u_bd:-}" ] && ACTOR_BREAKDOWN="$_u_bd"
      if [ -z "${ACTOR_MODEL:-}" ] && [ -n "${_u_mod:-}" ]; then ACTOR_MODEL="$_u_mod"; fi
    fi
  fi
  if [ -z "${ACTOR_MODEL:-}" ]; then ACTOR_MODEL="$(_detect_runtime_model)"; fi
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
    required_keys = {"task", "round", "sha", "reviewer", "criteria", "verdict"}
    allowed_keys = required_keys | {"quality_findings"}
    require(isinstance(report, dict) and required_keys <= set(report) <= allowed_keys,
            "campi del referto non validi")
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
    quality_findings = report.get("quality_findings", [])
    require(isinstance(quality_findings, list), "quality_findings del referto non validi")
    quality_severities = ("blocking", "advisory")
    quality_categories = ("qualita", "complessita", "duplicazione", "dead-code", "architettura")
    has_blocking_quality = False
    for finding in quality_findings:
        require(isinstance(finding, dict) and set(finding) == {"severity", "category", "location", "evidence"},
                "un rilievo qualita richiede severity, category, location ed evidence")
        require(finding["severity"] in quality_severities, "severita qualita non valida")
        require(finding["category"] in quality_categories, "categoria qualita non valida")
        require(isinstance(finding["location"], str) and finding["location"].strip(),
                "location qualita mancante")
        require(isinstance(finding["evidence"], str) and finding["evidence"].strip(),
                "evidenza qualita mancante")
        if finding["severity"] == "blocking":
            has_blocking_quality = True
    verdict = "approve" if (passed and not has_blocking_quality) else "changes"
    require(report["verdict"] == verdict, "verdetto incoerente con gli esiti")
    print(f"{sha}\t{verdict}\t{reviewer}")
except (ValueError, OSError) as exc:
    sys.exit(f"✗ Referto: {exc}")
' "$@" <<< "$REPORT_JSON"
}

_review_apply() {
  require_operator orchestratore || return 1
  local tf br published state owner round sha verdict reviewer details directory report CODE_REPO="" CODE_DIR="" CODE_BASE=""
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
  # Repo fratello (SPEC-015 RF-3): lo SHA rivisto è quello pubblicato nel repo di repo:; il referto resta nell'hub.
  task_code_context "$tf" || return 1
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
  [ -z "${ACTOR_MODEL:-}" ] || fm_set "$tf" review_model "$ACTOR_MODEL"
  [ -z "${ACTOR_TOKENS:-}" ] || _task_add_tokens "$tf" "$ACTOR_TOKENS"
  [ -z "${ACTOR_CACHE_TOKENS:-}" ] || _task_add_cache_tokens "$tf" "$ACTOR_CACHE_TOKENS"
  [ -z "${ACTOR_COST_USD:-}" ] || _task_add_float_field "$tf" cost_usd "$ACTOR_COST_USD" 4
  if [ -n "${ACTOR_CREDITS:-}" ]; then
    _task_add_float_field "$tf" credits "$ACTOR_CREDITS" 2
    [ -n "$(fm_get "$tf" credit_source)" ] || fm_set "$tf" credit_source "${CREDIT_SOURCE:-estimated}"
  fi
  [ -z "${ACTOR_BREAKDOWN:-}" ] || _task_merge_usage_breakdown "$tf" "$ACTOR_BREAKDOWN"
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
  local ID="${1:-}" CANDIDATE="" VERDICT="" REASON="" REPORT_JSON="" ACTOR_MEMBER="" ACTOR_MODEL="" ACTOR_TOKENS="" ACTOR_CACHE_TOKENS="" ACTOR_COST_USD="" ACTOR_CREDITS="" ACTOR_BREAKDOWN="" _u_out="" _u_net="" _u_cache="" _u_cost="" _u_cred="" _u_bd="" _u_mod=""
  [[ "$ID" =~ ^T-[0-9]+-[0-9]+$ ]] || die "Indica un task valido."
  if [ "${2:-}" = --report ]; then
    [ "$#" -ge 3 ] && [ -f "$3" ] || die "Uso: task.sh review T-NNN-NN --report <file JSON> [--member <membro>] [--model <modello>] [--tokens <N>]"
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
  if [ -z "${ACTOR_TOKENS:-}" ]; then
    _u_out="$(_usage_consume_delta "$ID" review)"
    if [ -n "$_u_out" ]; then
      IFS=$'\x1f' read -r _u_net _u_cache _u_cost _u_cred _u_bd _u_mod <<< "$_u_out"
      [ "${_u_net:-0}" -gt 0 ] 2>/dev/null && ACTOR_TOKENS="$_u_net"
      [ "${_u_cache:-0}" -gt 0 ] 2>/dev/null && ACTOR_CACHE_TOKENS="$_u_cache"
      [ -n "${_u_cost:-}" ] && ACTOR_COST_USD="$_u_cost"
      [ -n "${_u_cred:-}" ] && ACTOR_CREDITS="$_u_cred"
      [ -n "${_u_bd:-}" ] && ACTOR_BREAKDOWN="$_u_bd"
      if [ -z "${ACTOR_MODEL:-}" ] && [ -n "${_u_mod:-}" ]; then ACTOR_MODEL="$_u_mod"; fi
    fi
  fi
  if [ -z "${ACTOR_MODEL:-}" ]; then ACTOR_MODEL="$(_detect_runtime_model)"; fi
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

_require_human_test_enabled() (
  REQUIRE_HUMAN_TEST=0
  if [ -f .taskflow ]; then . ./.taskflow; fi
  [ "${REQUIRE_HUMAN_TEST:-0}" = 1 ]
)

_confirm_test_apply() {
  require_operator persona || return 1
  local tf state approved delivered ts
  tf="$(task_file "$ID")" || return 1
  state="$(fm_get "$tf" status)"
  case "$state" in
    in-review|approved) ;;
    *) echo "✗ $ID non è in stato in-review o approved (stato: $state)." >&2; return 1 ;;
  esac
  approved="$(fm_get "$tf" approved_commit)"
  delivered="$(fm_get "$tf" delivered_commit)"
  [ -n "$approved" ] && is_commit_id "$approved" ||
    { echo "✗ $ID non ha uno SHA approvato (approved_commit mancante)." >&2; return 1; }
  if [ -n "$delivered" ] || [ "$state" = in-review ]; then
    [ "$approved" = "$delivered" ] ||
      { echo "✗ $ID: approved_commit non coincide con delivered_commit." >&2; return 1; }
  fi
  ts="$(now)"
  fm_set "$tf" manual_test_commit "$approved"
  fm_set "$tf" manual_test_by "$(me)"
  fm_set "$tf" manual_test_at "$ts"
  log_line "$tf" "confirm-test $approved${NOTE:+ — $NOTE}"
  echo "$tf"
}

cmd_confirm_test() {
  local ID="${1:-}" NOTE="${2:-}"
  [ "$#" -ge 1 ] && [ "$#" -le 2 ] && [[ "$ID" =~ ^T-[0-9]+-[0-9]+$ ]] ||
    die 'Uso: task.sh confirm-test T-NNN-NN ["nota"]'
  case "$NOTE" in *$'\n'*|*$'\r'*) die "La nota deve stare su una riga." ;; esac
  lock; require_base; require_clean
  transact "task($ID): confirm-test" _confirm_test_apply
  local tf approved
  tf="$(task_file "$ID")"; approved="$(fm_get "$tf" approved_commit)"
  ok "$ID: test manuale umano confermato su $approved."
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
  local approved="$1" tree left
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
      left="$(git ls-files --others --exclude-standard)"
      git restore --source="$tree" --staged --worktree -- . ||
        { echo "✗ $ID: ripristino dei file tracciati dopo la verifica non riuscito." >&2; return 1; }
      if git rev-parse -q --verify MERGE_HEAD >/dev/null; then git merge --abort; fi
      echo "✗ $ID: prove mirate fallite o checkout modificato durante la verifica." >&2
      if [ -n "$left" ]; then
        echo "✗ $ID: la verifica ha lasciato file non tracciati (restano nel checkout, rimuovili o ignorali):" >&2
        printf '    %s\n' $left >&2
      fi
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
  if [ "$PUSH_CODE" = 0 ] && git worktree list --porcelain | grep -Fxq "branch refs/heads/$lane"; then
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
  if [ "$PUSH_CODE" = 1 ] && [ "$PUSH_META" = 1 ]; then
    git push -q --atomic "$REMOTE" "$lane_commit:refs/heads/$lane" "$base_commit:refs/heads/$STATE_BRANCH" || return 2
    git merge -q --ff-only "$base_commit" ||
      die "Il remoto è aggiornato. Riallinea il checkout locale di $STATE_BRANCH."
    ok "$ID chiuso: integrato il commit approvato $approved in $lane."
  elif [ "$PUSH_CODE" = 0 ] && [ "$PUSH_META" = 1 ]; then
    git update-ref "refs/heads/$lane" "$lane_commit" "$lane_start" || return 2
    git push -q "$REMOTE" "$base_commit:refs/heads/$STATE_BRANCH" || return 2
    git merge -q --ff-only "$base_commit" ||
      die "Il remoto di stato è aggiornato. Riallinea il checkout locale di $STATE_BRANCH."
    ok "$ID chiuso: integrato il commit approvato $approved in $lane in locale (push del codice disabilitato: PUSH_CODE=0; metadati pushati su $STATE_BRANCH)."
  elif [ "$PUSH_CODE" = 1 ]; then
    git push -q "$REMOTE" "$lane_commit:refs/heads/$lane" || return 2
    git merge -q --ff-only "$base_commit" || die "Codice pubblicato; riallinea il checkout locale di $STATE_BRANCH."
    ok "$ID chiuso: codice integrato in $lane; stato aggiornato solo in locale."
  else
    printf 'update refs/heads/%s %s %s\nupdate refs/heads/%s %s %s\n' \
      "$lane" "$lane_commit" "$lane_start" "$STATE_BRANCH" "$base_commit" "$base_start" |
      git update-ref --stdin || return 2
    git read-tree -u -m "$base_start" "$base_commit" ||
      die "I riferimenti locali sono aggiornati. Riallinea indice e checkout di $STATE_BRANCH."
    ok "$ID chiuso: integrato il commit approvato $approved in $lane.$([ "$PUSH_CODE" = 0 ] && echo ' (push del codice disabilitato: PUSH_CODE=0)')"
  fi
}

# Dopo il merge rimuovi solo il checkout locale collegato al ramo del task (nel repo del codice del task).
_finish_remove_worktree() {
  local branch="${1:-}" paths path status reason
  [ -n "$branch" ] || return 0
  paths="$(code_git worktree list --porcelain | awk -v ref="refs/heads/$branch" '
    /^worktree / { path=substr($0, 10) }
    $0 == "branch " ref { print path }
  ')" || paths=""
  [ -n "$paths" ] || return 0
  while IFS= read -r path; do
    [ -n "$path" ] || continue
    if [ ! -d "$path" ] || [ "$(git -C "$path" symbolic-ref -q HEAD 2>/dev/null || true)" != "refs/heads/$branch" ]; then
      info "Worktree conservata: $path (checkout non accessibile da questa macchina)."
      continue
    fi
    if ! status="$(git -C "$path" status --porcelain)" || [ -n "$status" ]; then
      info "Worktree conservata: $path (contiene modifiche tracciate o file non ignorati)."
      continue
    fi
    if reason="$(code_git worktree remove --force -- "$path" 2>&1)"; then
      ok "Worktree rimossa: $path"
    else
      info "Worktree conservata: $path. $reason"
    fi
  done <<< "$paths"
}

# ---------- pulizia rami dei task (SPEC-023) ----------
# 0 se il commit $1 è antenato di uno dei riferimenti $2… (nel repo del codice del task).
_commit_in_any() {
  local tip="$1" r; shift
  for r in "$@"; do code_git merge-base --is-ancestor "$tip" "$r" 2>/dev/null && return 0; done
  return 1
}
# 0 se il branch locale $1 esiste ed è già antenato del ramo di integrazione $2 (locale o remoto).
_branch_tip_integrated() {
  local br="${1:-}" base="${2:-$(code_base)}" tip
  local lrefs=()
  [ -n "$br" ] || return 1
  case "$br" in "$BASE_BRANCH"|"$STATE_BRANCH"|"$base"|"$(code_base)"|main|master|HEAD|lane/*|release/*) return 1 ;; esac
  if [ "$PUSH_CODE" = 1 ]; then
    code_git fetch -q "$REMOTE" "refs/heads/$base:refs/remotes/$REMOTE/$base" 2>/dev/null || true
    if code_git rev-parse -q --verify "refs/remotes/$REMOTE/$base^{commit}" >/dev/null; then
      lrefs+=("refs/remotes/$REMOTE/$base")
    fi
  fi
  if code_git rev-parse -q --verify "refs/heads/$base^{commit}" >/dev/null; then
    lrefs+=("refs/heads/$base")
  fi
  [ "${#lrefs[@]}" -gt 0 ] || return 1
  tip="$(code_git rev-parse -q --verify "refs/heads/$br^{commit}" 2>/dev/null)" || return 1
  _commit_in_any "$tip" "${lrefs[@]}"
}
# Elimina il branch locale e, con PUSH_CODE=1, quello remoto del task nel repo del codice del task.
# Agisce solo se il tip è già antenato del ramo di integrazione $2 (default: ramo base del codice): niente va perso.
# Un branch già assente non è un errore. Con BRANCH_PRUNE_DRY=1 elenca senza eliminare.
# PRUNED_BRANCHES conta i rami eliminati (o da eliminare in dry-run).
PRUNED_BRANCHES=0
_delete_task_branch() {
  local br="$1" base="${2:-$(code_base)}" tip rtip dry="${BRANCH_PRUNE_DRY:-0}"
  local lrefs=() rrefs=()
  [ -n "$br" ] || return 0
  case "$br" in "$BASE_BRANCH"|"$STATE_BRANCH"|"$base"|"$(code_base)"|main|master|HEAD|lane/*|release/*) return 0 ;; esac
  if [ "$PUSH_CODE" = 1 ]; then
    code_git fetch -q "$REMOTE" "refs/heads/$base:refs/remotes/$REMOTE/$base" 2>/dev/null || true
    if code_git rev-parse -q --verify "refs/remotes/$REMOTE/$base^{commit}" >/dev/null; then
      lrefs+=("refs/remotes/$REMOTE/$base"); rrefs+=("refs/remotes/$REMOTE/$base")
    fi
  fi
  if code_git rev-parse -q --verify "refs/heads/$base^{commit}" >/dev/null; then lrefs+=("refs/heads/$base"); fi
  [ "${#lrefs[@]}" -gt 0 ] || return 0
  if tip="$(code_git rev-parse -q --verify "refs/heads/$br^{commit}")" && _commit_in_any "$tip" "${lrefs[@]}"; then
    PRUNED_BRANCHES=$((PRUNED_BRANCHES + 1))
    if [ "$dry" = 1 ]; then
      echo "  [dry-run] branch locale: $br"
    elif code_git branch -q -d "$br" 2>/dev/null || code_git branch -q -D "$br" 2>/dev/null; then
      # -D solo qui: il tip è già verificato antenato del ramo di integrazione.
      ok "Branch locale eliminato: $br"
    else
      PRUNED_BRANCHES=$((PRUNED_BRANCHES - 1))
      info "Branch locale conservato: $br (in uso in un checkout)."
    fi
  fi
  [ "$PUSH_CODE" = 1 ] && [ "${#rrefs[@]}" -gt 0 ] || return 0
  rtip="$(code_git ls-remote --heads "$REMOTE" "refs/heads/$br" 2>/dev/null | awk 'NR==1 {print $1}')" || rtip=""
  [ -n "$rtip" ] || return 0
  code_git fetch -q "$REMOTE" "refs/heads/$br" 2>/dev/null || true
  code_git cat-file -e "$rtip^{commit}" 2>/dev/null && _commit_in_any "$rtip" "${rrefs[@]}" || return 0
  PRUNED_BRANCHES=$((PRUNED_BRANCHES + 1))
  if [ "$dry" = 1 ]; then
    echo "  [dry-run] branch remoto: $REMOTE/$br"
  elif code_git push -q "$REMOTE" --delete "$br" 2>/dev/null; then
    ok "Branch remoto eliminato: $REMOTE/$br"
  else
    PRUNED_BRANCHES=$((PRUNED_BRANCHES - 1))
    info "Branch remoto conservato: $REMOTE/$br (eliminazione non riuscita)."
  fi
  return 0
}
# prune-branches [--dry-run]: elimina i rami dei task done già integrati; non tocca altri rami.
cmd_prune_branches() {
  local dry=0 a f br primary active="" CODE_REPO="" CODE_DIR="" CODE_BASE=""
  for a in "$@"; do
    case "$a" in --dry-run) dry=1 ;; *) die "Uso: task.sh prune-branches [--dry-run]" ;; esac
  done
  [ "$BRANCHES" = 1 ] || die "prune-branches richiede BRANCHES=1."
  state_view
  # Un ramo condiviso con un task non done resta intatto.
  for f in $(all_tasks); do
    [ "$(fm_get "$f" status)" = done ] && continue
    br="$(fm_get "$f" branch)"; [ -z "$br" ] || active="$active"$'\n'"$br"
  done
  PRUNED_BRANCHES=0
  for f in $(all_tasks); do
    [ "$(fm_get "$f" status)" = done ] || continue
    br="$(fm_get "$f" branch)"; [ -n "$br" ] || continue
    case "$active" in *$'\n'"$br"$'\n'*|*$'\n'"$br") continue ;; esac
    primary="$(task_primary_target "$f" 2>/dev/null || true)"
    [ "$primary" != none ] || continue  # Il ramo standalone è il prodotto della spec.
    task_code_context "$f" || continue
    if [ "$dry" = 0 ] && _branch_tip_integrated "$br" "$primary"; then
      _finish_remove_worktree "$br"
    fi
    BRANCH_PRUNE_DRY="$dry" _delete_task_branch "$br" "$primary"
  done
  if [ "$dry" = 1 ]; then info "Dry-run: $PRUNED_BRANCHES rami verrebbero eliminati."
  else ok "prune-branches: $PRUNED_BRANCHES rami eliminati."; fi
}

# ---------- finish con pull request (SPEC-015 RF-2, FINISH_MODE=pr) ----------
# Il merge dello SHA approvato su BASE_BRANCH va sul ramo integra/<task>, testa di una PR verso BASE_BRANCH.
# Nessun push su BASE_BRANCH: il task resta integrating finché la PR non risulta unita (sync, block-check).

# Provider della PR dal remoto del codice del task: PR_PROVIDER github|gitlab, PR_HOST e PR_PROJECT (gruppo/progetto).
# 1 se sconosciuto.
pr_remote() {
  local url rest
  PR_PROVIDER=""; PR_HOST=""; PR_PROJECT=""
  url="$(code_git config --get "remote.$REMOTE.url" || true)"
  case "$url" in
    *://*) rest="${url#*://}"; rest="${rest#*@}"; PR_HOST="${rest%%/*}"; PR_HOST="${PR_HOST%%:*}"; PR_PROJECT="${rest#*/}" ;;
    *:*) rest="${url#*@}"; PR_HOST="${rest%%:*}"; PR_PROJECT="${rest#*:}" ;;
    *) return 1 ;;
  esac
  PR_PROJECT="${PR_PROJECT%/}"; PR_PROJECT="${PR_PROJECT%.git}"
  PR_HOST="$(printf '%s' "$PR_HOST" | LC_ALL=C tr '[:upper:]' '[:lower:]')"
  [[ "$PR_HOST" =~ ^[a-z0-9.-]+$ ]] && [[ "$PR_PROJECT" =~ ^[A-Za-z0-9_.-]+(/[A-Za-z0-9_.-]+)+$ ]] || return 1
  case "$PR_HOST" in
    github.com|github.*) PR_PROVIDER=github ;;
    gitlab.com|gitlab.*) PR_PROVIDER=gitlab ;;
    *) return 1 ;;
  esac
}
# API REST del provider: gh api (GitHub) o glab api (GitLab).
pr_api() {
  if [ "$PR_PROVIDER" = github ]; then gh api --hostname "$PR_HOST" "$@"; else glab api --hostname "$PR_HOST" "$@"; fi
}
# Legge la risposta JSON dell'API. first: indirizzo della prima PR di un elenco (vuoto se nessuna);
# url: indirizzo della PR; state: merged, closed oppure open.
pr_json() {
  python3 -c '
import json, re, sys
mode = sys.argv[1]
try:
    data = json.load(sys.stdin)
except ValueError:
    sys.exit(1)
if mode == "first":
    if not isinstance(data, list):
        sys.exit(1)
    if not data:
        sys.exit(0)
    data = data[0]
if not isinstance(data, dict):
    sys.exit(1)
if mode == "state":
    state = data.get("state")
    if data.get("merged") is True or data.get("merged_at") or state == "merged":
        print("merged")
    elif state == "closed":
        print("closed")
    elif state in ("open", "opened"):
        print("open")
    else:
        sys.exit(1)
else:
    url = data.get("html_url") or data.get("web_url")
    if not isinstance(url, str) or not re.fullmatch(r"https?://[^\s\x00-\x1f\x7f]+/[0-9]+", url):
        sys.exit(1)
    print(url)
' "$1"
}
# Apre o aggiorna la PR da $1 verso il ramo base del codice del task (code_base) e ne mette l'indirizzo in PR_URL.
# Senza gh/glab, o se l'API non risponde, PR_URL resta vuoto e si stampa l'indirizzo per aprirla a mano.
pr_open() {
  local head="$1" title="$2" body="$3" cli endpoint query new found number base
  PR_URL=""; base="$(code_base)"
  if ! pr_remote; then
    info "Il remoto $REMOTE non è GitHub né GitLab: apri a mano una PR da $head verso $base."
    return 0
  fi
  if [ "$PR_PROVIDER" = github ]; then
    cli=gh; endpoint="repos/$PR_PROJECT/pulls"
    query="?head=${PR_PROJECT%%/*}:$head&base=$base&state=open"
    new="https://$PR_HOST/$PR_PROJECT/compare/$base...$head?expand=1"
  else
    cli=glab; endpoint="projects/${PR_PROJECT//\//%2F}/merge_requests"
    query="?source_branch=$head&target_branch=$base&state=opened"
    new="https://$PR_HOST/$PR_PROJECT/-/merge_requests/new?merge_request%5Bsource_branch%5D=$head&merge_request%5Btarget_branch%5D=$base"
  fi
  if ! command -v "$cli" >/dev/null 2>&1; then
    info "$cli non disponibile: apri la PR a mano: $new"
    return 0
  fi
  if found="$(pr_api "$endpoint$query" | pr_json first)"; then
    if [ -n "$found" ]; then
      number="${found##*/}"
      if [ "$PR_PROVIDER" = github ]; then
        pr_api -X PATCH "$endpoint/$number" -f title="$title" -f body="$body" >/dev/null && PR_URL="$found"
      else
        pr_api -X PUT "$endpoint/$number" -f title="$title" -f description="$body" >/dev/null && PR_URL="$found"
      fi
      if [ -n "$PR_URL" ]; then info "PR aggiornata: $PR_URL"; fi
    else
      if [ "$PR_PROVIDER" = github ]; then
        PR_URL="$(pr_api -X POST "$endpoint" -f title="$title" -f head="$head" -f base="$base" -f body="$body" | pr_json url)" || PR_URL=""
      else
        PR_URL="$(pr_api -X POST "$endpoint" -f source_branch="$head" -f target_branch="$base" -f title="$title" -f description="$body" | pr_json url)" || PR_URL=""
      fi
      if [ -n "$PR_URL" ]; then info "PR aperta: $PR_URL"; fi
    fi
  fi
  [ -z "$PR_URL" ] || return 0
  info "$cli api non è riuscito ad aprire o aggiornare la PR: aprila a mano: $new"
}
# Stato della PR $1 letto dall'API: merged, closed oppure open. Fallisce se non si può sapere.
pr_state() {
  local number="${1##*/}" endpoint
  [[ "$number" =~ ^[0-9]+$ ]] && pr_remote || return 1
  if [ "$PR_PROVIDER" = github ]; then
    command -v gh >/dev/null 2>&1 || return 1
    endpoint="repos/$PR_PROJECT/pulls/$number"
  else
    command -v glab >/dev/null 2>&1 || return 1
    endpoint="projects/${PR_PROJECT//\//%2F}/merge_requests/$number"
  fi
  pr_api "$endpoint" | pr_json state
}

# Merge dello SHA approvato $1 sulla punta $2 in una worktree temporanea del checkout del codice del task, con le
# prove di --verify. STAGED_COMMIT (dichiarata dal chiamante) è il commit risultante: la punta stessa se lo SHA è già
# integrato. Fallisce, senza toccare nessun ramo, su conflitto o prove fallite.
_stage_integration() {
  local approved="$1" integration="$2" stage
  shift 2
  STAGED_COMMIT=""
  stage="$(mktemp -d "${TMPDIR:-/tmp}/taskflow-pr.XXXXXXXX")" || die "$ID: cartella temporanea non disponibile."
  if code_git worktree add -q --detach "$stage/code" "$integration" &&
     (
       cd "$stage/code" &&
         _finish_prepare_merge "$approved" "$@" &&
         { ! git rev-parse -q --verify MERGE_HEAD >/dev/null ||
           git commit -qm "task($ID): integra $approved"; }
     ); then
    STAGED_COMMIT="$(git -C "$stage/code" rev-parse HEAD)"
  fi
  if [ -d "$stage/code" ]; then code_git worktree remove --force "$stage/code" || info "Worktree da ripulire: $stage/code"; fi
  rmdir "$stage" 2>/dev/null || true
  [ -n "$STAGED_COMMIT" ]
}

# Prepara il merge in una worktree temporanea, ripete --verify, pubblica integra/<task>, apre o aggiorna la PR
# e porta il task a integrating sul ramo di stato. Per un repo fratello ramo e PR stanno nel suo remoto.
_finish_pr() {
  local approved="$1" integration="$2" branch="$3" title="$4" commit tip head="$INTEGRATION_PREFIX$ID" base
  local INTEGRATION_APPROVED INTEGRATION_COMMIT PR_URL STAGED_COMMIT=""
  shift 4
  base="$(code_base)"
  _stage_integration "$approved" "$integration" "$@" || die "$ID: integrazione interrotta, nessuna PR aperta o aggiornata."
  commit="$STAGED_COMMIT"
  if ! tip="$(published_commit "$branch")" || [ "$tip" != "$approved" ]; then
    die "$ID: il ramo della consegna è cambiato durante l'integrazione."
  fi
  code_git push -q "$REMOTE" "+$commit:refs/heads/$head" ||
    die "$ID: pubblicazione del ramo di integrazione $head non riuscita."
  ok "Ramo di integrazione $head pubblicato${CODE_REPO:+ nel repo $CODE_REPO}: $commit (merge di $approved su $base)."
  pr_open "$head" "$ID: $title" "Integra in $base il commit approvato $approved del task $ID (ramo $branch). Aperta da task.sh finish con FINISH_MODE=pr."
  INTEGRATION_APPROVED="$approved"; INTEGRATION_COMMIT="$commit"
  transact "task($ID): integrating $approved" _integrating_apply
  if [ -n "$PR_URL" ]; then
    ok "$ID in integrazione: PR $PR_URL verso $base. Quando è unita: task.sh sync."
  else
    ok "$ID in integrazione dal ramo $head: quando è unito in $base, task.sh sync chiude il task."
  fi
}
_integrating_apply() {
  local tf state
  tf="$(task_file "$ID")" || return 1
  state="$(fm_get "$tf" status)"
  { [ "$state" = in-review ] || [ "$state" = integrating ]; } &&
    [ "$(fm_get "$tf" approved_commit)" = "$INTEGRATION_APPROVED" ] ||
    { echo "✗ $ID è cambiato durante l'integrazione (stato: $state)." >&2; return 1; }
  fm_set "$tf" status integrating
  fm_set "$tf" integration_commit "$INTEGRATION_COMMIT"
  fm_set "$tf" pr_url "$PR_URL"
  if [ "${SKIP_HUMAN_TEST:-0}" = 1 ]; then
    log_line "$tf" "skip-human-test: $SKIP_HUMAN_TEST_REASON"
  fi
  log_line "$tf" "integrating $INTEGRATION_APPROVED — ${CODE_REPO:+repo $CODE_REPO, }$INTEGRATION_PREFIX$ID a $INTEGRATION_COMMIT — PR ${PR_URL:-da aprire a mano}"
  echo "$tf"
}

# Repo fratello con FINISH_MODE_<nome>=merge (SPEC-015 RF-3): integra lo SHA approvato nel ramo base del repo
# fratello, poi chiude il task nell'hub. Codice e stato vivono in due repository: prima si pubblica il codice,
# poi lo stato; se lo stato non si registra, un nuovo finish trova lo SHA già integrato e chiude soltanto.
# Restituisce 2 se il push sul ramo base è rifiutato (il chiamante ricontrolla e riprova).
_finish_repo_merge() {
  local approved="$1" integration="$2" branch="$3" tip checkout="" STAGED_COMMIT="" FINISH_APPROVED FINISH_COMMIT
  shift 3
  if [ "$PUSH_CODE" = 0 ]; then
    # Il ramo base del fratello può essere aperto in un suo checkout: si aggiorna insieme al ramo, se è pulito.
    checkout="$(code_git worktree list --porcelain | awk -v ref="refs/heads/$CODE_BASE" '
      /^worktree / { path=substr($0, 10) }
      $0 == "branch " ref { print path }
    ')"
    if [ -n "$checkout" ] && [ -n "$(git -C "$checkout" status --porcelain)" ]; then
      echo "✗ $ID: il checkout $checkout del ramo $CODE_BASE (repo $CODE_REPO) ha modifiche: salvale prima." >&2
      return 1
    fi
  fi
  _stage_integration "$approved" "$integration" "$@" || return 1
  if ! tip="$(published_commit "$branch")" || [ "$tip" != "$approved" ]; then
    echo "✗ $ID: il ramo della consegna è cambiato durante l'integrazione." >&2
    return 1
  fi
  if [ "$STAGED_COMMIT" != "$integration" ]; then
    if [ "$PUSH_CODE" = 1 ]; then
      code_git push -q "$REMOTE" "$STAGED_COMMIT:refs/heads/$CODE_BASE" 2>/dev/null || return 2
    else
      code_git update-ref "refs/heads/$CODE_BASE" "$STAGED_COMMIT" "$integration" || return 2
      if [ -n "$checkout" ]; then
        git -C "$checkout" read-tree -u -m "$integration" "$STAGED_COMMIT" ||
          die "Il ramo $CODE_BASE del repo $CODE_REPO è aggiornato: riallinea indice e checkout di $checkout."
      fi
    fi
  fi
  if [ "$PUSH_CODE" = 1 ]; then
    ok "Integrato il commit approvato $approved in $CODE_BASE del repo $CODE_REPO: $STAGED_COMMIT."
  else
    ok "Integrato il commit approvato $approved in $CODE_BASE del repo $CODE_REPO in locale: $STAGED_COMMIT (push del codice disabilitato: PUSH_CODE=0)."
  fi
  FINISH_APPROVED="$approved"; FINISH_COMMIT="$STAGED_COMMIT"
  transact "task($ID): done, integrato $approved nel repo $CODE_REPO" _finish_repo_apply
  ok "$ID chiuso: integrato il commit approvato $approved nel repo $CODE_REPO."
}
_finish_repo_apply() {
  local tf state
  tf="$(task_file "$ID")" || return 1
  state="$(fm_get "$tf" status)"
  [ "$state" = in-review ] && [ "$(fm_get "$tf" approved_commit)" = "$FINISH_APPROVED" ] ||
    { echo "✗ $ID è cambiato durante l'integrazione (stato: $state)." >&2; return 1; }
  log_line "$tf" "integra $FINISH_APPROVED — repo $CODE_REPO, $CODE_BASE a $FINISH_COMMIT"
  MODE=done; REASON=""
  _release_apply
}

# Esito di un task integrating: merged, closed, open oppure unknown (PR non verificabile).
# Prima Git (commit di integrazione contenuto nel ramo base del codice: merge o fast-forward), poi l'API (anche squash).
integration_outcome() {
  local commit="$1" url="$2" base ref
  base="$(code_base)"
  if [ "$PUSH_CODE" = 1 ]; then
    code_git fetch -q "$REMOTE" "refs/heads/$base:refs/remotes/$REMOTE/$base" 2>/dev/null || { echo unknown; return 0; }
    ref="refs/remotes/$REMOTE/$base"
  else
    ref="refs/heads/$base"
  fi
  if code_git merge-base --is-ancestor "$commit" "$ref" 2>/dev/null; then echo merged; return 0; fi
  if [ -z "$url" ]; then echo open; return 0; fi
  pr_state "$url" || echo unknown
}
# PR unita → task done; PR chiusa senza merge → in-review, con la decisione in postazione.
# Un task di un repo fratello si controlla nel suo repo (ramo base e PR); lo stato si registra nell'hub.
integration_sync() {
  local f id url outcome primary found=0 ID INTEGRATION_OUTCOME INTEGRATION_COMMIT CODE_REPO="" CODE_DIR="" CODE_BASE=""
  for f in $(all_tasks); do
    [ "$(fm_get "$f" status)" = integrating ] || continue
    found=1
    id="$(fm_get "$f" id)"; url="$(fm_get "$f" pr_url)"
    INTEGRATION_COMMIT="$(fm_get "$f" integration_commit)"
    if ! task_code_context "$f"; then info "$id: repo $(fm_get "$f" repo) non disponibile, stato non verificabile."; continue; fi
    primary="$(task_primary_target "$f")" || continue
    [ -z "$primary" ] || CODE_BASE="$primary"
    outcome="$(integration_outcome "$INTEGRATION_COMMIT" "$url")"
    case "$outcome" in
      merged|closed)
        ID="$id"; INTEGRATION_OUTCOME="$outcome"
        if [ "$outcome" = merged ]; then transact "task($id): PR unita, done" _integration_result_apply
        else transact "task($id): PR chiusa senza merge" _integration_result_apply; fi
        [ "$TRANSACTION_CHANGED" = 1 ] || continue
        if [ "$outcome" = merged ]; then
          ok "$id chiuso: integrazione unita in $(code_base)${CODE_REPO:+ del repo $CODE_REPO}."
          _finish_remove_worktree "$(fm_get "$f" branch)"
          _delete_task_branch "$(fm_get "$f" branch)"
        else
          info "$id: PR chiusa senza merge, torna in-review. Decisione: finish $id per riaprirla, oppure una nuova consegna."
        fi ;;
      unknown) info "$id: stato della PR non verificabile ($url)." ;;
      *) info "$id: in attesa del merge in $(code_base)${CODE_REPO:+ del repo $CODE_REPO}${url:+ ($url)}." ;;
    esac
  done
  [ "$found" = 1 ] || info "Nessun task in integrazione."
}
_integration_result_apply() {
  local tf pr
  tf="$(task_file "$ID")" || return 1
  # Un sync concorrente o un nuovo finish ha già cambiato il task: niente da fare.
  [ "$(fm_get "$tf" status)" = integrating ] &&
    [ "$(fm_get "$tf" integration_commit)" = "$INTEGRATION_COMMIT" ] || return 0
  pr="$(fm_get "$tf" pr_url)"
  if [ "$INTEGRATION_OUTCOME" = merged ]; then
    init_backports "$tf" || return 1
    fm_set "$tf" status done
    log_line "$tf" "done: $INTEGRATION_COMMIT unito in $(code_base)${CODE_REPO:+ del repo $CODE_REPO}${pr:+ — PR $pr}"
    echo "$tf"
    close_spec_if_done "$tf"
  else
    fm_set "$tf" status in-review
    log_line "$tf" "PR chiusa senza merge: $pr — decisione: finish di nuovo o nuova consegna"
    echo "$tf"
  fi
}
cmd_sync() {
  require_agentic
  [ "$#" = 0 ] || die "Uso: task.sh sync"
  lock; require_base; require_clean; sync_base
  integration_sync
}

# Applica il diff consegnato, non la storia del ramo primario. Il trailer
# permette il retry se la pubblicazione è riuscita ma non lo stato.
_stage_backport() {
  local base="$1" approved="$2" tip="$3" marker="$4" stage checkout
  STAGED_COMMIT=""
  if [ -n "$(code_git log -1 --format=%H --fixed-strings --grep="$marker" "$tip")" ]; then
    STAGED_COMMIT="$tip"; return 0
  fi
  stage="$(mktemp -d "${TMPDIR:-/tmp}/taskflow-backport.XXXXXXXX")" || return 1
  checkout="$stage/code"
  if ! code_git diff --binary --full-index --no-ext-diff --no-textconv "$base" "$approved" > "$stage/change.patch" ||
     ! code_git worktree add -q --detach "$checkout" "$tip"; then
    rm -f -- "$stage/change.patch"; rmdir "$stage"; return 1
  fi
  if [ ! -s "$stage/change.patch" ] || git -C "$checkout" apply --reverse --check --index "$stage/change.patch" 2>/dev/null; then
    STAGED_COMMIT="$tip"
  elif git -C "$checkout" apply --3way --index "$stage/change.patch"; then
    if git -C "$checkout" diff --cached --quiet ||
       git -C "$checkout" commit -qm "task($ID): backport in $BACKPORT_TARGET" -m "$marker"; then
      STAGED_COMMIT="$(git -C "$checkout" rev-parse HEAD)"
    fi
  else
    echo "✗ $ID: conflitto di backport su $BACKPORT_TARGET; destinazione e metadati invariati." >&2
    echo "  Risolvi nella worktree separata $checkout, committa con trailer '$marker' e integra il risultato; poi rilancia backport." >&2
    return 1
  fi
  code_git worktree remove --force "$checkout" || return 1
  rm -f -- "$stage/change.patch"
  rmdir "$stage" || return 1
  [ -n "$STAGED_COMMIT" ]
}

_backport_record() {
  local tf pending target remaining=""
  tf="$(task_file "$ID")" || return 1
  [ "$(fm_get "$tf" status)" = done ] && [ "$(fm_get "$tf" approved_commit)" = "$BACKPORT_APPROVED" ] ||
    die "$ID: il task è cambiato durante il backport."
  pending="$(fm_get "$tf" backport_pending)"
  case ",$pending," in *",$BACKPORT_TARGET,"*) ;; *) return 0 ;; esac
  while IFS= read -r target; do
    [ -z "$target" ] || [ "$target" = "$BACKPORT_TARGET" ] || remaining="${remaining:+$remaining,}$target"
  done <<< "$(printf '%s\n' "$pending" | tr ',' '\n')"
  fm_set "$tf" backport_pending "$remaining"
  log_line "$tf" "backport su $BACKPORT_TARGET a $STAGED_COMMIT"
  echo "$tf"
  close_spec_if_done "$tf"
}

_backport_pr_record() {
  local tf
  tf="$(task_file "$ID")" || return 1
  [ "$(fm_get "$tf" status)" = done ] && [ "$(fm_get "$tf" approved_commit)" = "$BACKPORT_APPROVED" ] ||
    die "$ID: il task è cambiato durante il backport."
  log_line "$tf" "PR backport su $BACKPORT_TARGET: ${PR_URL:-da aprire a mano} (ramo $BACKPORT_PR_BRANCH a $STAGED_COMMIT)"
  echo "$tf"
}

_backport_one() {
  local tf="$1" BACKPORT_TARGET="$2" BACKPORT_APPROVED base tip marker checkout targets STAGED_COMMIT="" PR_URL="" BACKPORT_PR_BRANCH="" prev_code_base
  valid_spec_branch "$BACKPORT_TARGET" || die "Destinazione backport non valida: $BACKPORT_TARGET"
  targets="$(task_effective_merge_targets "$tf")" || return 1
  case "$targets" in *,*) targets="${targets#*,}" ;; *) targets="" ;; esac
  case ",$targets," in *",$BACKPORT_TARGET,"*) ;; *) die "$BACKPORT_TARGET non è una destinazione secondaria della spec." ;; esac
  if [ -z "$CODE_REPO" ] && [ "$BACKPORT_TARGET" = "$STATE_BRANCH" ]; then
    if state_split; then die "$STATE_BRANCH è il ramo di stato, non una destinazione del codice."; fi
    [ "$PUSH_CODE:$PUSH_META" != 0:1 ] || die "Backport locale su $STATE_BRANCH: separa il ramo di stato per pubblicare solo i metadati."
  fi
  BACKPORT_APPROVED="$(fm_get "$tf" approved_commit)"
  base="$(fm_get "$tf" delivery_base)"
  is_commit_id "$BACKPORT_APPROVED" && is_commit_id "$base" && code_git merge-base --is-ancestor "$base" "$BACKPORT_APPROVED" ||
    die "$ID: base o SHA della consegna approvata non disponibile; nessun backport eseguito."
  tip="$(worktree_spec_base_tip "${CODE_DIR:-$ROOT}" "$BACKPORT_TARGET")" || return 1
  marker="Taskflow-backport: $ID $BACKPORT_APPROVED"
  _stage_backport "$base" "$BACKPORT_APPROVED" "$tip" "$marker" || return 1
  if [ "$STAGED_COMMIT" != "$tip" ]; then
    if [ "$(code_finish_mode)" = pr ] || [ "$BACKPORT_TARGET" = main ]; then
      [ "$PUSH_CODE" = 1 ] || die "$ID: $BACKPORT_TARGET richiede il gate umano/PR (PUSH_CODE=0 non può pubblicare il ramo di PR)."
      BACKPORT_PR_BRANCH="backport/$ID-$(printf '%s' "$BACKPORT_TARGET" | tr '/ ' '--')"
      code_git push -q "$REMOTE" "+$STAGED_COMMIT:refs/heads/$BACKPORT_PR_BRANCH" ||
        die "$ID: pubblicazione del ramo di backport $BACKPORT_PR_BRANCH non riuscita."
      prev_code_base="$CODE_BASE"
      CODE_BASE="$BACKPORT_TARGET"
      pr_open "$BACKPORT_PR_BRANCH" "Backport $ID in $BACKPORT_TARGET: $(fm_get "$tf" title)" \
        "Backport in $BACKPORT_TARGET del commit approvato $BACKPORT_APPROVED del task $ID. Aperta da task.sh backport."
      CODE_BASE="$prev_code_base"
      transact "task($ID): PR backport su $BACKPORT_TARGET" _backport_pr_record
      ok "$ID: PR di backport aperta verso $BACKPORT_TARGET${PR_URL:+ ($PR_URL)}. Dopo il merge, rilancia: task.sh backport $ID --into $BACKPORT_TARGET"
      return 0
    fi
    if [ "$PUSH_CODE" = 1 ]; then
      code_git push -q "$REMOTE" "$STAGED_COMMIT:refs/heads/$BACKPORT_TARGET" ||
        die "$BACKPORT_TARGET è cambiato o il push è stato rifiutato; backport ancora pendente."
    else
      checkout="$(code_git worktree list --porcelain | awk -v ref="refs/heads/$BACKPORT_TARGET" '
        /^worktree / {path=substr($0,10)} $0 == "branch " ref {print path}')"
      if [ -n "$checkout" ]; then
        [ -z "$(git -C "$checkout" status --porcelain)" ] &&
          [ "$(git -C "$checkout" symbolic-ref -q HEAD)" = "refs/heads/$BACKPORT_TARGET" ] &&
          [ "$(git -C "$checkout" rev-parse HEAD)" = "$tip" ] &&
          git -C "$checkout" merge -q --ff-only "$STAGED_COMMIT" || die "Checkout $checkout sporco o cambiato: backport non applicato."
      else
        code_git update-ref "refs/heads/$BACKPORT_TARGET" "$STAGED_COMMIT" "$tip" || die "Il ramo $BACKPORT_TARGET è cambiato."
      fi
    fi
  fi
  transact "task($ID): backport su $BACKPORT_TARGET" _backport_record
  ok "$ID: backport completato su $BACKPORT_TARGET."
}

# Dopo il completamento dei backport, ripulisce eventuali worktree pulite e rami
# locali/remoti residui dei task completati senza backport pendenti della spec/selettore.
_backport_cleanup() {
  local selector="$1" spec_id="" f id br primary active="" spec_has_pending=0
  local CODE_REPO="" CODE_DIR="" CODE_BASE=""
  [ "$BRANCHES" = 1 ] || return 0
  case "$selector" in
    SPEC-*) spec_id="$selector" ;;
    *) spec_id="$(fm_get "$(task_file "$selector")" spec)" ;;
  esac
  for f in $(all_tasks); do
    if [ "$(fm_get "$f" status)" != done ]; then
      br="$(fm_get "$f" branch)"; [ -z "$br" ] || active="$active"$'\n'"$br"
      continue
    fi
    if [ "$(fm_get "$f" spec)" = "$spec_id" ] && [ -n "$(fm_get "$f" backport_pending)" ]; then
      spec_has_pending=1
    fi
  done
  for f in $(all_tasks); do
    [ "$(fm_get "$f" status)" = done ] || continue
    id="$(fm_get "$f" id)"
    if [ "$spec_has_pending" = 0 ]; then
      [ "$(fm_get "$f" spec)" = "$spec_id" ] || continue
    else
      [ "$id" = "$selector" ] || [ "$(fm_get "$f" spec)" = "$selector" ] || continue
    fi
    [ -z "$(fm_get "$f" backport_pending)" ] || continue
    br="$(fm_get "$f" branch)"; [ -n "$br" ] || continue
    case "$active" in *$'\n'"$br"$'\n'*|*$'\n'"$br") continue ;; esac
    primary="$(task_primary_target "$f")" || continue
    [ "$primary" != none ] || continue
    task_code_context "$f" || continue
    if _branch_tip_integrated "$br" "$primary"; then
      _finish_remove_worktree "$br"
    fi
    _delete_task_branch "$br" "$primary"
  done
  return 0
}

cmd_backport() {
  require_agentic
  local selector="${1:-}" mode=all only_target="" tf ID target pending found=0 CODE_REPO="" CODE_DIR="" CODE_BASE=""
  [[ "$selector" =~ ^(SPEC-[0-9]+|T-[0-9]+-[0-9]+)$ ]] ||
    die "Uso: task.sh backport <SPEC-NNN|T-NNN-NN> [--into <ramo> | --all]"
  shift
  case "$#" in
    0) mode=all ;;
    1)
      [ "$1" = --all ] || die "Uso: task.sh backport <SPEC-NNN|T-NNN-NN> [--into <ramo> | --all]"
      mode=all
      ;;
    2)
      [ "$1" = --into ] && [ -n "$2" ] || die "Uso: task.sh backport <SPEC-NNN|T-NNN-NN> [--into <ramo> | --all]"
      valid_spec_branch "$2" || die "Destinazione backport non valida: $2"
      mode=into; only_target="$2"
      ;;
    *)
      die "Uso: task.sh backport <SPEC-NNN|T-NNN-NN> [--into <ramo> | --all]"
      ;;
  esac
  require_operator orchestratore
  lock; require_base; require_clean; sync_base
  case "$selector" in SPEC-*) spec_file "$selector" >/dev/null ;; *) task_file "$selector" >/dev/null ;; esac
  for tf in $(all_tasks); do
    ID="$(fm_get "$tf" id)"
    [ "$ID" = "$selector" ] || [ "$(fm_get "$tf" spec)" = "$selector" ] || continue
    [ "$(fm_get "$tf" status)" = done ] || continue
    pending="$(fm_get "$tf" backport_pending)"
    [ -n "$pending" ] || continue
    task_code_context "$tf" || return 1
    while IFS= read -r target; do
      [ -n "$target" ] || continue
      if [ "$mode" = into ] && [ "$target" != "$only_target" ]; then continue; fi
      _backport_one "$tf" "$target" || return 1
      found=1
    done <<< "$(printf '%s\n' "$pending" | tr ',' '\n')"
  done
  [ "$found" = 1 ] || info "Nessun backport pendente per $selector${only_target:+ verso $only_target}."
  _backport_cleanup "$selector"
}

_finish_standalone_apply() {
  local tf
  tf="$(task_file "$ID")" || return 1
  [ "$(fm_get "$tf" status)" = in-review ] && [ "$(fm_get "$tf" approved_commit)" = "$approved" ] &&
    [ "$(task_primary_target "$tf")" = none ] || die "$ID: la consegna standalone è cambiata."
  [ "$(published_commit "$br")" = "$approved" ] || die "$ID: il ramo standalone pubblicato è cambiato."
  MODE=done; REASON=""
  _release_apply
}

_finish_agentic() {
  local lane integration rc mode primary target STAGED_COMMIT=""
  local tf sf br approved start tip paths try state delivery_base tree manual_test
  local FINISH_AS_ORCHESTRATOR=0 ID="" CODE_REPO="" CODE_DIR="" CODE_BASE=""
  local SKIP_HUMAN_TEST=0 SKIP_HUMAN_TEST_REASON=""
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --skip-human-test)
        [ "$#" -ge 2 ] && [ -n "$(printf '%s' "${2:-}" | tr -d '[:space:]')" ] ||
          die 'Uso: --skip-human-test "<motivo>" (richiede un motivo non vuoto).'
        case "$2" in *$'\n'*|*$'\r'*) die "Il motivo di --skip-human-test deve stare su una riga." ;; esac
        SKIP_HUMAN_TEST=1; SKIP_HUMAN_TEST_REASON="$2"
        shift 2 ;;
      --skip-human-test=*)
        SKIP_HUMAN_TEST_REASON="${1#--skip-human-test=}"
        [ -n "$(printf '%s' "$SKIP_HUMAN_TEST_REASON" | tr -d '[:space:]')" ] ||
          die 'Uso: --skip-human-test "<motivo>" (richiede un motivo non vuoto).'
        case "$SKIP_HUMAN_TEST_REASON" in *$'\n'*|*$'\r'*) die "Il motivo di --skip-human-test deve stare su una riga." ;; esac
        SKIP_HUMAN_TEST=1
        shift ;;
      --verify)
        [ "$#" -gt 1 ] ||
          die 'Uso: task.sh finish T-NNN-NN [--skip-human-test "<motivo>"] [--verify comando argomenti...]'
        shift
        break ;;
      *)
        if [ -z "$ID" ] && [[ "$1" =~ ^T-[0-9]+-[0-9]+$ ]]; then
          ID="$1"; shift
        else
          die 'Uso: task.sh finish T-NNN-NN [--skip-human-test "<motivo>"] [--verify comando argomenti...]'
        fi ;;
    esac
  done
  [[ "$ID" =~ ^T-[0-9]+-[0-9]+$ ]] ||
    die 'Uso: task.sh finish T-NNN-NN [--skip-human-test "<motivo>"] [--verify comando argomenti...]'
  # In un hub con REPOS il ramo base che conta è quello del codice del task: si controlla dopo averlo letto.
  [ -n "$REPOS" ] || [ "$BASE_BRANCH" != main ] || die "L'integrazione verso main spetta a una persona tramite il gate del remoto."
  require_operator orchestratore
  lock; require_base; require_clean
  for try in 1 2 3; do
    sync_base
    require_operator orchestratore
    tf="$(task_file "$ID")"
    # Repo fratello (SPEC-015 RF-3): ramo, SHA, merge o PR nel repo di repo:, con BASE_BRANCH_<nome> e
    # FINISH_MODE_<nome>; i commit di stato restano nell'hub.
    task_code_context "$tf" || exit 1
    primary="$(task_primary_target "$tf")" || return 1
    if [ -n "$primary" ] && [ "$primary" != none ]; then
      valid_spec_branch "$primary" || die "Destinazione non valida: $primary"
      if [ -z "$CODE_REPO" ] && state_split && [ "$primary" = "$STATE_BRANCH" ]; then
        die "$STATE_BRANCH è il ramo di stato, non una destinazione del codice."
      fi
      CODE_BASE="$primary"
    fi
    mode="$(code_finish_mode)"
    [ "$(code_base)" != main ] || die "L'integrazione verso main spetta a una persona tramite il gate del remoto."
    state="$(fm_get "$tf" status)"
    start="$(git rev-parse HEAD)"
    if [ -n "$(operator_identity orchestratore)" ]; then
      [ "$state" = in-review ] || [ "$mode:$state" = pr:integrating ] || die "$ID non è in-review."
      FINISH_AS_ORCHESTRATOR=1
      if [ "$PUSH_META" = 1 ] && { [ "$PUSH_CODE" = 1 ] || state_split; }; then
        [ "$start" = "$(git rev-parse "$REMOTE/$STATE_BRANCH")" ] ||
          die "Il ramo base contiene commit non pubblicati."
      fi
    else
      _assert_mine "$tf" "$ID" "" 1
    fi
    approved="$(fm_get "$tf" approved_commit)"
    [ -n "$approved" ] || die "$ID è in attesa di revisione positiva."
    if [ "$(fm_get "$tf" status)" = in-review ] || [ "$(fm_get "$tf" status)" = integrating ]; then
      [ "$approved" = "$(fm_get "$tf" delivered_commit)" ] ||
        die "$ID: lo SHA approvato non coincide con la consegna registrata."
      verify_approved_report "$tf" "$ID" "$approved" || exit 1
    fi
    if _require_human_test_enabled; then
      manual_test="$(fm_get "$tf" manual_test_commit)"
      if [ "$manual_test" != "$approved" ] && [ "$SKIP_HUMAN_TEST" != 1 ]; then
        die "$ID richiede la conferma del test manuale umano sullo SHA $approved (REQUIRE_HUMAN_TEST=1).
  Esegui: bash tools/task.sh confirm-test $ID [\"nota\"]
  (Oppure, solo su istruzione esplicita dell'utente: bash tools/task.sh finish $ID --skip-human-test \"<motivo>\")"
      fi
    fi
    br="$(fm_get "$tf" branch)"
    if [ "$PUSH_CODE" = 0 ]; then
      tip="$(published_commit "$br")"
    else
      code_git fetch -q "$REMOTE" "refs/heads/$br:refs/remotes/$REMOTE/$br"
      tip="$(code_git rev-parse "refs/remotes/$REMOTE/$br")"
    fi
    [ "$tip" = "$approved" ] || die "$ID: il commit pubblicato è cambiato. Serve una nuova revisione."
    lane="$(task_lane "$tf")" || return 1
    if [ -n "$CODE_REPO" ] && [ -n "$lane" ]; then
      die "$ID: le corsie non sono disponibili per i task di un repo fratello (repo: $CODE_REPO): usa la corsia corrente."
    fi
    if [ -n "$lane" ] && [ -n "$primary" ]; then
      die "$ID: usa merge_into con target corrente, oppure la corsia senza merge_into."
    fi
    integration="$(task_integration_tip "$tf" "$lane")" || return 1
    # Un repo fratello porta solo codice: spec, task e referti stanno nell'hub, non nel suo ramo.
    if [ -z "$CODE_REPO" ]; then
      git diff --quiet "$integration...$approved" -- "$SPECS_DIR" "$TASKS_DIR" reviews .taskflow ||
        die "Il ramo modifica spec, task, referti o configurazione: gestisci questi file dal ramo base."
    fi
    if [ "$primary" = none ]; then
      _stage_integration "$approved" "$approved" "$@" || die "$ID: verifica del ramo standalone fallita."
      transact "task($ID): done standalone su $br" _finish_standalone_apply
      ok "$ID chiuso: il codice resta sul ramo standalone $br."
      return 0
    fi
    delivery_base="$(fm_get "$tf" delivery_base)"
    if [ -n "$delivery_base" ]; then
      is_commit_id "$delivery_base" && code_git merge-base --is-ancestor "$delivery_base" "$integration" ||
        die "$ID: base registrata della consegna non valida."
      if ! code_git diff --quiet "$delivery_base" "$integration" -- . ":(exclude)$SPECS_DIR" ":(exclude)$TASKS_DIR" ':(exclude)reviews'; then
        [ "$#" -gt 0 ] || die "$ID: la base applicativa è cambiata. Usa finish $ID --verify con le prove mirate."
      fi
    elif [ "$FINISH_AS_ORCHESTRATOR" = 1 ]; then
      [ "$#" -gt 0 ] || die "$ID: base della consegna assente. Usa finish $ID --verify con le prove mirate."
    fi
    # FINISH_MODE=pr: nessun push su BASE_BRANCH, il merge va in una PR. Le corsie future restano come sono.
    if [ "$mode" = pr ] && [ -z "$lane" ]; then
      _finish_pr "$approved" "$integration" "$br" "$(fm_get "$tf" title)" "$@"
      return 0
    fi
    # Repo fratello in modalità merge: il codice va nel ramo base del fratello, lo stato done nell'hub.
    if [ -n "$CODE_REPO" ]; then
      rc=0
      _finish_repo_merge "$approved" "$integration" "$br" "$@" || rc=$?
      case "$rc" in
        0) _finish_remove_worktree "$br"; _delete_task_branch "$br"; return 0 ;;
        2) info "Push su $CODE_BASE del repo $CODE_REPO rifiutato, ricontrollo la revisione ($try/3)."; continue ;;
        *) die "$ID: integrazione nel repo $CODE_REPO interrotta." ;;
      esac
    fi
    # Con il ramo di stato separato il codice va in BASE_BRANCH e lo stato done in STATE_BRANCH:
    # due commit pubblicati insieme, come per le corsie.
    target="${primary:-${lane:-$BASE_BRANCH}}"
    if [ -n "$lane" ] || state_split || [ "$target" != "$BASE_BRANCH" ]; then
      rc=0
      _finish_lane "$target" "$integration" "$start" "$approved" "$br" "$@" || rc=$?
      case "$rc" in
        0) _finish_remove_worktree "$br"; _delete_task_branch "$br" "$target"; return 0 ;;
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
    if [ "$PUSH_CODE" = 0 ]; then
      ok "$ID chiuso: integrato il commit approvato $approved in $BASE_BRANCH in locale (push del codice disabilitato: PUSH_CODE=0)."
      _finish_remove_worktree "$br"
      _delete_task_branch "$br"
      return
    fi
    if git push -q "$REMOTE" "HEAD:$BASE_BRANCH"; then
      ok "$ID chiuso: integrato il commit approvato $approved."
      _finish_remove_worktree "$br"
      _delete_task_branch "$br"
      return
    fi
    git reset -q --keep "$start"
    info "Push rifiutato, riallineo e ricontrollo la revisione ($try/3)."
  done
  die "Push su $(code_base) non riuscito."
}
_pause_agentic_apply() {
  local tf published CODE_REPO="" CODE_DIR="" CODE_BASE=""
  tf="$(task_file "$ID")" || return 1
  task_code_context "$tf" || return 1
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
  if [ "$BRANCHES" = 0 ]; then
    id="$(_cur_task_id "$id")"; tf="$(task_file "$id")"
    [ -z "$(task_primary_target "$tf")" ] || die "merge_into richiede la modalità agentica."
    _finish_local "$id" ${files[@]+"${files[@]}"}; return
  fi
  state_view
  id="$(_cur_task_id "$id")"; tf="$(task_file "$id")"; br="$(fm_get "$tf" branch)"
  [ -z "$(task_primary_target "$tf")" ] || die "merge_into richiede la modalità agentica."
  local lane
  lane="$(task_lane "$tf")" || return 1
  [ -z "$lane" ] || die "Le corsie future richiedono la modalità agentica."
  _assert_mine "$tf" "$id"
  [ -n "$br" ] || die "$id non ha un ramo registrato."
  title="$(fm_get "$tf" title)"
  if state_split; then
    # Come nel finish agentico: con lo stato separato il ramo del task porta solo codice.
    # Spec, task (spunte comprese) e referti si scrivono sul ramo di stato.
    local tip_code
    tip_code="$(code_tip)" || exit 1
    if [ -n "$(git status --porcelain -- specs tasks reviews .taskflow 2>/dev/null)" ] ||
       ! git diff --quiet "$tip_code...$br" -- specs tasks reviews .taskflow; then
      die "Il ramo $br modifica spec, task, referti o configurazione: con STATE_BRANCH vanno solo su $STATE_BRANCH.
  Togli le modifiche dal ramo (es. git checkout $tip_code -- tasks specs, poi commit), lancia di nuovo finish,
  e spunta i criteri nel file del task dal checkout di $STATE_BRANCH (commit e push lì)."
    fi
  fi
  info "Salvo${PUSH_CODE:+ $([ "$PUSH_CODE" = 1 ] && echo 'e pusho')} ${br}..."; _save_branch "$br" "$id: $title"
  if [ "$PUSH_CODE" = 1 ]; then git fetch -q "$REMOTE" "$BASE_BRANCH"; fi
  git switch -q "$BASE_BRANCH"; sync_code
  if [ "$PUSH_CODE" = 1 ]; then
    for try in 1 2 3; do
      git merge -q --no-ff -m "Merge $id: $title" "$br" || { git merge --abort 2>/dev/null; git switch -q "$br"; die "Conflitto nel merge con $BASE_BRANCH: sul ramo $br esegui 'git merge $BASE_BRANCH', risolvi, poi rilancia finish."; }
      git push -q "$REMOTE" "$BASE_BRANCH" 2>/dev/null && break
      [ "$try" = 3 ] && die "Push su $BASE_BRANCH non riuscito."
      info "Push rifiutato: riallineo… ($try/3)"; git reset -q --hard "$REMOTE/$BASE_BRANCH"; sync_code
    done
  else
    git merge -q --no-ff -m "Merge $id: $title" "$br" || { git merge --abort 2>/dev/null; git switch -q "$br"; die "Conflitto nel merge con $BASE_BRANCH: sul ramo $br esegui 'git merge $BASE_BRANCH', risolvi, poi rilancia finish."; }
    info "Push del codice disabilitato (PUSH_CODE=0): $BASE_BRANCH aggiornato solo in locale."
  fi
  if state_split; then
    # Il codice è in BASE_BRANCH: lo stato done si registra sul ramo di stato.
    state_view_off
    git switch -q "$STATE_BRANCH" || die "$id integrato in $BASE_BRANCH. Passa a $STATE_BRANCH e chiudi con: task.sh release $id --done"
    sync_base
  fi
  ID="$id"; MODE=done; REASON=""
  if ! state_split && [ "$PUSH_CODE" = 0 ]; then
    PUSH_META=0 transact "task($id): done" _release_apply
  else
    transact "task($id): done" _release_apply
  fi
  _finish_remove_worktree "$br"
  _delete_task_branch "$br"
  if [ "$PUSH_CODE" = 1 ]; then
    ok "$id chiuso: mergiato su $BASE_BRANCH e pushato. Sei su $STATE_BRANCH."
  else
    ok "$id chiuso: mergiato su $BASE_BRANCH in locale (push del codice disabilitato: PUSH_CODE=0). Sei su $STATE_BRANCH."
  fi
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
  state_view
  id="$(_cur_task_id "$id")"; tf="$(task_file "$id")"; br="$(fm_get "$tf" branch)"
  _assert_mine "$tf" "$id"
  [ -n "$br" ] || die "$id non ha un ramo registrato."
  _save_branch "$br" "$id: WIP ($reason)"
  state_view_off
  git switch -q "$STATE_BRANCH"; sync_base
  ID="$id"; MODE=suspend; REASON="$reason"
  transact "task($id): suspend" _release_apply
  ok "$id sospeso, ramo $br salvato. Sei su $STATE_BRANCH."
}

# adopt: collega a un task un ramo nato fuori dal flusso (RF-5). Registra solo il nome nel task:
# il ramo non viene toccato, nessuna storia riscritta.
_adopt_apply() {
  local tf st cur t CODE_REPO="" CODE_DIR="" CODE_BASE="" code_br
  tf="$(task_file "$ID")" || return 1; st="$(fm_get "$tf" status)"; cur="$(fm_get "$tf" branch)"
  [ "$st" != done ] || { echo "✗ $ID è chiuso: crea un task nuovo per questo ramo." >&2; return 1; }
  if [ -n "$cur" ] && [ "$cur" != "$ADOPT_BR" ]; then echo "✗ $ID ha già il ramo $cur." >&2; return 1; fi
  for t in $(all_tasks); do
    [ "$t" = "$tf" ] && continue
    [ "$(fm_get "$t" branch)" = "$ADOPT_BR" ] && { echo "✗ Il ramo $ADOPT_BR è già di $(fm_get "$t" id)." >&2; return 1; }
  done
  [ "$cur" = "$ADOPT_BR" ] && { echo "✗ $ID ha già il ramo $ADOPT_BR: niente da fare." >&2; return 1; }
  task_code_context "$tf" || return 1
  code_br="$(code_base)"
  case "$ADOPT_BR" in "$BASE_BRANCH"|"$STATE_BRANCH"|"$code_br"|main|master|lane/*)
    echo "✗ $ADOPT_BR non è un ramo di task." >&2; return 1 ;; esac
  if [ "$PUSH_CODE" = 1 ]; then
    code_git ls-remote --exit-code --heads "$REMOTE" "$ADOPT_BR" >/dev/null 2>&1 || {
      echo "✗ Il ramo $ADOPT_BR non è su $REMOTE${CODE_REPO:+ del repo $CODE_REPO}: pubblicalo prima, così i colleghi lo vedono." >&2
      return 1
    }
  else
    code_git rev-parse -q --verify "refs/heads/$ADOPT_BR" >/dev/null || {
      echo "✗ Il ramo $ADOPT_BR non esiste${CODE_REPO:+ nel repo $CODE_REPO}." >&2
      return 1
    }
  fi
  fm_set "$tf" branch "$ADOPT_BR"; log_line "$tf" "adopt $ADOPT_BR"
  echo "$tf"
}
cmd_adopt() {
  ADOPT_BR="${1:-}"; ID="${2:-}"
  [ -n "$ADOPT_BR" ] && [ -n "$ID" ] || die "Uso: task.sh adopt <ramo> T-NNN-NN"
  case "$ADOPT_BR" in "$BASE_BRANCH"|"$STATE_BRANCH"|main|master|lane/*) die "$ADOPT_BR non è un ramo di task." ;; esac
  require_base; transact "task($ID): adopt $ADOPT_BR" _adopt_apply
  ok "$ADOPT_BR collegato a $ID (il ramo non è stato modificato)."
}

# Il report usa il ramo base locale. Il TSV facoltativo aggiunge misure
# comunicate dal client e coordinamento, che Git non può misurare.
cmd_retro() {
  local id="" pilot="" snapshot mode=draft
  if [ "$#" -gt 0 ]; then id="$1"; shift; fi
  [[ "$id" =~ ^SPEC-[0-9]+$ ]] ||
    die "Uso: task.sh retro SPEC-NNN [--metrics] [--pilot <file TSV>]"
  if [ "${1:-}" = --metrics ]; then mode=metrics; shift; fi
  if [ "$#" -ne 0 ]; then
    [ "$#" = 2 ] && [ "$1" = --pilot ] || die "Indica un file TSV dopo --pilot."
    case "$2" in /*) pilot="$2" ;; *) pilot="$CALLER_DIR/$2" ;; esac
    [ -f "$pilot" ] || die "File TSV non trovato: $pilot."
  fi
  snapshot="$(git rev-parse --verify "refs/heads/$STATE_BRANCH")" || die "Il ramo locale $STATE_BRANCH non esiste."
  command -v python3 >/dev/null 2>&1 || die "retro richiede python3."
  python3 - "$mode" "$snapshot" "$id" "$pilot" "$SPECS_DIR" "$TASKS_DIR" <<'PYRETRO'
import csv
from collections import defaultdict
from datetime import datetime
import io
import json
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile

mode, snapshot, spec_id, pilot_path, specs_dir, tasks_dir = sys.argv[1:]
UNKNOWN = "n/d"
TIMES = (
    "attivo_s", "attesa_s", "totale_s", "attesa_revisione_s", "attesa_umana_s",
    "rilavorazione_s", "preflight_falliti_s", "sessioni_abbandonate_s",
    "sprecato_s", "coordinamento_s",
)
COUNTS = ("giri_respinti", "preflight_falliti", "sessioni_abbandonate")
FIELDS = TIMES + COUNTS
LOG = re.compile(r"^- (\S+) — .*? — (.*)$")


def git(*args, stderr=None):
    return subprocess.check_output(["git", *args], text=True, stderr=stderr)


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


def initial_level(body):
    header = body.partition("---")[2].partition("---")[0]
    declared = re.search(r"^level:\s*(base|forte)\s*$", header, re.MULTILINE)
    if "\n## Log\n" in body and re.search(r"^.* — risalita livello: base → forte ", body, re.MULTILINE):
        return "base"
    return declared[1] if declared else "forte"


def actual_model(value):
    return value.strip() if value is not None and value.strip() not in ("", "NA", "ND", UNKNOWN) else UNKNOWN


def event_model(event):
    match = re.search(r"(?:^| — )modello=(.+?)(?: — |$)", event)
    return actual_model(match[1] if match else None)


def task_metrics(body):
    _, _, log = body.partition("\n## Log\n")
    metrics = defaultdict(list)
    model_rows = defaultdict(lambda: defaultdict(list))
    level = initial_level(body)
    delivered_group = None
    review_number = 1
    round_levels = {}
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
            delivered = delivered_work = delivered_group = None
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
            token = measure(data.get("token", UNKNOWN))
            metrics["token"].append(token)
            group = level, event_model(event)
            model_rows[group]["token"].append(token)
            if verb == "deliver":
                round_levels.setdefault(str(review_number), level)
                delivered_group = group
                if start is not None or delivered is None:
                    delivered_work = elapsed(start, when)
                    metrics["attivo_s"].append(delivered_work)
                    model_rows[group]["attivo_s"].append(delivered_work)
                delivered, start, approved = when, None, None
            elif len(words) >= 2 and words[1] in ("changes", "approve"):
                round_levels.setdefault(str(review_number), level)
                review_number += 1
                metrics["attesa_revisione_s"].append(elapsed(delivered, when))
                if words[1] == "changes":
                    metrics["giri_respinti"].append(1)
                    model_rows[delivered_group or (level, UNKNOWN)]["giri_respinti"].append(1)
                    metrics["rilavorazione_s"].append(delivered_work)
                    metrics["sprecato_s"].append(excluding_preflight(delivered_work, failed_preflight))
                else:
                    approved = when
                delivered = delivered_work = delivered_group = None
        elif event.startswith("risalita livello: base → forte "):
            level = "forte"
        elif verb in ("suspended", "done"):
            if start is not None:
                if verb == "suspended":
                    work = elapsed(start, when)
                    abandoned = excluding_preflight(work, failed_preflight)
                    metrics["attivo_s"].append(work)
                    model_rows[level, UNKNOWN]["attivo_s"].append(work)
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
            start = delivered = approved = delivered_group = None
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
    return metrics, model_rows, round_levels, level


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
            if task in tasks and record == "totale_task" and row["flusso"] in ("fattoria", "baseline"):
                results[task]["confronti"].append(row)
            if row["flusso"] != "fattoria":
                continue
            if task not in tasks and (task != "NA" or record != "overhead"):
                continue
            if record == "overhead":
                results[task]["coordinamento_s"].append(measure(row["attivo_s"]))
            if task in tasks and record in ("sessione", "overhead"):
                results[task]["sessioni"].append(row)
            if record in ("sessione", "overhead") and row["token"] != "NA":
                results[task]["token"].append(measure(row["token"]))
    return results


def collect_model_rows(summary, groups, pilot_sessions, round_levels, first_level, last_level):
    # Le sessioni del TSV costituiscono la fonte delle misure del client per il task.
    # I verdetti restano quelli registrati nel log Git.
    if pilot_sessions:
        for key, values in groups.items():
            summary[key]["giri_respinti"].extend(values["giri_respinti"])
        for session in pilot_sessions:
            fallback = first_level if first_level == last_level else UNKNOWN
            level = round_levels.get(session.get("giro"), fallback)
            values = summary[level, actual_model(session.get("modello_effettivo"))]
            values["attivo_s"].append(measure(session["attivo_s"]))
            if session["token"] != "NA":
                values["token"].append(measure(session["token"]))
    else:
        for key, values in groups.items():
            for field in ("attivo_s", "token", "giri_respinti"):
                summary[key][field].extend(values[field])


def comparable_times(rows):
    runs = defaultdict(lambda: defaultdict(list))
    for sample in rows:
        evidence = sample.get("evidenza", "")
        base = re.search(r"(?:^|\|)base=([a-fA-F0-9]{40}|[a-fA-F0-9]{64})(?:\||$)", evidence)
        criteria = re.search(r"(?:^|\|)criteri=([^|]+)", evidence)
        context = tuple(sample.get(field) for field in ("fase", "caso", "ambiente", "cache"))
        if not base or not criteria or any(v in (None, "", "NA", "ND", UNKNOWN) for v in context):
            continue
        time = measure(sample["attivo_s"])
        if time is not None:
            runs[(*context, base[1].lower(), tuple(sorted(criteria[1].split(","))))][sample["flusso"]].append(time)
    for flow in runs.values():
        if len(flow["fattoria"]) == len(flow["baseline"]) == 1:
            yield flow["fattoria"][0], flow["baseline"][0]


def row(writer, key, values, level='', model=''):
    durations = [total(values[field]) for field in FIELDS]
    tokens = values["token"]
    observed = [value for value in tokens if value is not None]
    writer.writerow([key, *(UNKNOWN if value is None else value for value in durations),
                     sum(observed) if observed else UNKNOWN, len(observed), len(tokens) - len(observed), level, model])


def label(value):
    return "-".join(re.findall(r"[\w]+", value.casefold()))[:96].rstrip("-")


def recurring_problems(tasks):
    problems = defaultdict(set)
    for task, (path, body) in tasks.items():
        section = ""
        for line_num, line in enumerate(body.splitlines(), 1):
            if line.startswith("## "):
                section = line[3:].strip()
            where = f"[{task}, riga {line_num}](../../{path}#L{line_num})"
            match = LOG.fullmatch(line) if section == "Log" else None
            event = match[2] if match else ""
            missing = re.match(r"preflight ko: manca (.+?)(?: — |$)", event)
            if missing:
                for probe in re.split(r"[\s,]+", missing[1]):
                    if probe:
                        problems["sonda", label(probe)].add(where)
            negative = re.match(r"review changes [a-fA-F0-9]+ — (.+)", event)
            if negative:
                round_match = re.match(r"giro ([0-9]+) —", negative[1])
                evidences = [negative[1]]
                if round_match:
                    round_number = int(round_match[1])
                    review = f"reviews/{task}/round-{round_number}.json"
                    try:
                        data = json.loads(git("show", f"{snapshot}:{review}", stderr=subprocess.DEVNULL))
                    except (ValueError, subprocess.CalledProcessError):
                        continue
                    evidences = [item["evidence"] for item in data.get("criteria", [])
                                 if isinstance(item, dict) and item.get("outcome") != "passato"
                                 and isinstance(item.get("evidence"), str)] if isinstance(data, dict) else []
                    where = f"[{task}, giro {round_number}](../../{review})"
                    if isinstance(data, dict):
                        for qf in data.get("quality_findings", []):
                            if isinstance(qf, dict) and qf.get("severity") == "blocking":
                                qcat = qf.get("category")
                                qkey = label(qcat if isinstance(qcat, str) and qcat.strip() else str(qf.get("evidence") or ""))
                                if qkey:
                                    problems["revisione", qkey].add(where)
                for evidence in evidences:
                    category = re.search(r"\bcategoria=([\w.-]+)", evidence)
                    key = label(category[1] if category else evidence)
                    if key:
                        problems["revisione", key].add(where)
            manual = re.search(r"(?:\bmanuale=([\w.-]+)|passo manuale:\s*(.+))",
                               line if section == "Note" else event)
            if manual:
                key = label(manual[1] or manual[2])
                if key:
                    problems["passo manuale", key].add(where)
    return {name: sorted(evidence) for name, evidence in problems.items() if len(evidence) >= 2}


def reuse_catalog():
    catalog = []
    project = Path.cwd()
    codex = Path(os.environ.get("CODEX_HOME") or Path.home() / ".codex")
    agent_dirs = ("agents", ".codex/agents", ".claude/agents", "scaffold/common/agents")
    for folder in agent_dirs:
        for path in sorted((project / folder).rglob("*")):
            if path.is_file() and path.suffix in (".md", ".toml"):
                name = str(path.relative_to(project))
                if not path.stem.lower().startswith("readme"):
                    catalog.append((name, path.stem, path, 0))
    skill_dirs = ((project / ".codex/skills", "Codex, progetto", 0),
                  (project / ".claude/skills", "Claude, progetto", 0),
                  (codex / "skills", "Codex", 1),
                  (Path.home() / ".claude/skills", "Claude", 1))
    for folder, origin, priority in skill_dirs:
        for path in sorted(folder.glob("*/SKILL.md")):
            name = path.parent.name
            catalog.append((f"{name} (skill {origin})", name, path, priority))
    items = {}
    for display, name, file, priority in catalog:
        try:
            with file.open(encoding="utf-8", errors="replace") as source:
                items[display] = (priority, label(name) + " " + source.read(4096).casefold())
        except OSError:
            continue
    team = project / "team.tsv"
    if team.is_file():
        with team.open(encoding="utf-8", newline="") as source:
            rows = csv.DictReader((line for line in source if line.strip() and not line.startswith("#")), delimiter="\t")
            for item in rows:
                name = item.get("membro")
                if name:
                    text = " ".join(str(item.get(key) or "")
                                    for key in ("membro", "ruolo", "profilo", "skill", "capacità"))
                    items[f"{name} (team.tsv)"] = (0, text.casefold())
    return items


def reuse_matches(key, catalog):
    words = {word for word in key.split("-") if len(word) >= 3}
    ranked = []
    for display, (priority, text) in catalog.items():
        tokens = set(re.findall(r"[\w]+", text.casefold()))
        score = len(words & tokens)
        if score:
            ranked.append((-score, priority, display))
    return [display for _, _, display in sorted(ranked)[:3]]


DRAFT_MARKER = "<!-- taskflow: retrospettiva in bozza -->"


def atomic_text(path, value):
    temporary = None
    try:
        with tempfile.NamedTemporaryFile(mode="w", encoding="utf-8", dir=path.parent, delete=False) as output:
            temporary = Path(output.name)
            output.write(value)
        temporary.chmod(path.stat().st_mode & 0o777 if path.exists() else 0o644)
        temporary.replace(path)
    finally:
        if temporary is not None and temporary.exists():
            temporary.unlink()

def parse_frontmatter_text(body):
    fm = {}
    covers = []
    lines = body.splitlines()
    if not lines or lines[0].strip() != "---":
        return fm, covers
    i = 1
    while i < len(lines) and lines[i].strip() != "---":
        line = lines[i]
        if ":" in line and not line[0].isspace():
            key, val = line.split(":", 1)
            key = key.strip()
            val = val.strip()
            if key not in fm:
                fm[key] = val
            if key == "covers":
                if val:
                    cleaned = val[1:-1] if val.startswith("[") and val.endswith("]") else val
                    for part in re.split(r"[,\s]+", cleaned):
                        tok = part.strip().strip("'\"")
                        if tok and tok not in covers:
                            covers.append(tok)
                else:
                    j = i + 1
                    while j < len(lines) and lines[j].strip() != "---":
                        m = re.match(r"^\s+-\s+(.+?)\s*$", lines[j])
                        if not m:
                            break
                        tok = m.group(1).strip().strip("'\"")
                        if tok and tok not in covers:
                            covers.append(tok)
                        j += 1
                    i = j - 1
        i += 1
    return fm, covers


def sdd_trace_markdown_lines(files, tasks, front_matter):
    req_path = f"{specs_dir}/{spec_id}/requirements.md"
    eng_m = re.search(r"^spec_engine:\s*(\S+)", front_matter, re.MULTILINE)
    if eng_m and eng_m.group(1).strip() == "walden":
        return []
    if req_path in files:
        req_body = git("show", f"{snapshot}:{req_path}")
    elif Path(req_path).is_file():
        req_body = Path(req_path).read_text(encoding="utf-8", errors="replace")
    else:
        return []
    ac_line_re = re.compile(
        r"^(\s*)[-*+]\s+(?:\*\*|`)?(R\d+\.AC\d+)(?:(?:\*\*|`)?\s*[:—–-]|:\*\*)\s*(.*)$"
    )
    round_re = re.compile(r"^reviews/([^/]+)/round-(\d+)\.json$")
    file_set = set(files)
    rev_by_task = defaultdict(list)
    for fpath in files:
        m = round_re.match(fpath)
        if m:
            rev_by_task[m.group(1)].append((int(m.group(2)), 0, fpath))

    req_ids = []
    seen_ac = set()
    in_fence = False
    fence_char = ""
    for line in req_body.splitlines():
        stripped = line.strip()
        fm_fence = re.match(r"^(`{3,}|~{3,})", stripped)
        if fm_fence:
            ch = fm_fence.group(1)[0]
            if not in_fence:
                in_fence = True
                fence_char = ch
            elif ch == fence_char:
                in_fence = False
                fence_char = ""
            continue
        if in_fence or stripped.startswith(">"):
            continue
        m_ac = ac_line_re.match(line)
        if m_ac:
            ac_id = m_ac.group(2)
            if ac_id not in seen_ac:
                seen_ac.add(ac_id)
                req_ids.append(ac_id)

    req_set = set(req_ids)
    ac_tasks = {ac_id: [] for ac_id in req_ids}
    unknown_acs = []
    tasks_without_covers = []

    for tid, (_, body) in sorted(tasks.items()):
        tfm, covers = parse_frontmatter_text(body)
        tstatus = tfm.get("status", "")
        candidates = list(rev_by_task.get(tid, []))
        fm_report = (tfm.get("review_report") or "").strip()
        fm_round_raw = (tfm.get("review_round") or "").strip()
        fm_round = int(fm_round_raw) if fm_round_raw.isdigit() else 0
        if fm_report and fm_report in file_set:
            rm = re.search(r"round-(\d+)\.json$", fm_report)
            rnum = int(rm.group(1)) if rm else fm_round
            candidates.append((rnum, 1, fm_report))
        verdict = None
        r_round = None
        r_report = None
        if candidates:
            candidates.sort(key=lambda item: (item[0], item[1]))
            rnum, _, rpath = candidates[-1]
            r_report = rpath
            r_round = rnum or None
            try:
                rdata = json.loads(git("show", f"{snapshot}:{rpath}", stderr=subprocess.DEVNULL))
                v = rdata.get("verdict") if isinstance(rdata, dict) else None
                verdict = v if v in ("approve", "changes") else "invalid"
                if isinstance(rdata, dict) and isinstance(rdata.get("round"), int):
                    r_round = rdata["round"]
            except (ValueError, subprocess.CalledProcessError):
                verdict = "invalid"
        elif (tfm.get("approved_commit") or "").strip():
            verdict = "approve"
            r_round = fm_round or None

        verified = (tstatus == "done" and verdict == "approve")
        if not covers:
            tasks_without_covers.append(tid)
        for c in covers:
            if c in req_set:
                ac_tasks[c].append({
                    "id": tid,
                    "status": tstatus,
                    "review_verdict": verdict,
                    "review_round": r_round,
                    "review_report": r_report,
                    "verified": verified,
                })
            else:
                unknown_acs.append((tid, c))

    def fmt_rev(t):
        v = t["review_verdict"]
        if not v:
            return "—"
        parts = []
        if t["review_round"] is not None:
            parts.append(f"round {t['review_round']}")
        if t["review_report"]:
            parts.append(f"`{t['review_report']}`")
        elif v == "approve":
            parts.append("inline")
        return f"{v} ({' · '.join(parts)})" if parts else v

    def esc_cell(val):
        return str(val).replace("|", r"\|").replace("\n", " ")

    uncovered_acs = []
    unverified_acs = []
    table = [
        "| AC | Stato AC | Task | Stato task | Referto revisione |",
        "| --- | --- | --- | --- | --- |",
    ]
    if not req_ids:
        table.append("| — | — | — | — | Nessun AC R*.AC* in requirements.md |")
    for ac_id in req_ids:
        covering = ac_tasks[ac_id]
        covered = len(covering) > 0
        verified = covered and all(t["verified"] for t in covering)
        if not covered:
            uncovered_acs.append(ac_id)
        if not verified:
            unverified_acs.append(ac_id)
        st_it = "verificato" if verified else ("coperto" if covered else "scoperto")
        if not covering:
            table.append(f"| {esc_cell(ac_id)} | {st_it} | — | — | — |")
        else:
            for t in covering:
                table.append(
                    f"| {esc_cell(ac_id)} | {st_it} | {esc_cell(t['id'])} | "
                    f"{esc_cell(t['status'] or '—')} | {esc_cell(fmt_rev(t))} |"
                )

    covered_count = len(req_ids) - len(uncovered_acs)
    verified_count = len(req_ids) - len(unverified_acs)
    lines = [
        f"Copertura: **{covered_count}/{len(req_ids)}** AC coperti · "
        f"**{verified_count}/{len(req_ids)}** verificati · "
        f"**{len(uncovered_acs)}** scoperti · "
        f"**{len(unknown_acs)}** riferimenti sconosciuti.",
        "",
        *table,
        "",
    ]
    has_gaps = bool(uncovered_acs or unknown_acs or unverified_acs or tasks_without_covers)
    if not has_gaps and req_ids:
        lines.append("Copertura completa: tutti gli AC risultano coperti e verificati.")
    else:
        lines.append("**Buchi rilevati:**")
        if uncovered_acs:
            lines.append("- AC non coperti (`uncovered_acs`): " + ", ".join(f"`{x}`" for x in uncovered_acs))
        if unknown_acs:
            items = ", ".join(f"`{tid}` → `{ac}`" for tid, ac in unknown_acs)
            lines.append(f"- AC inesistenti in `requirements.md` (`unknown_acs`): {items}")
        if unverified_acs:
            lines.append("- AC non ancora verificati (`unverified_acs`): " + ", ".join(f"`{x}`" for x in unverified_acs))
        if tasks_without_covers:
            lines.append("- Task senza `covers:`: " + ", ".join(f"`{x}`" for x in tasks_without_covers))
        if not req_ids:
            lines.append("- Nessun criterio `R*.AC*` trovato in `requirements.md`.")
    return lines


def draft_report(content, tasks, comparisons, trace_lines=None):
    root = Path("docs/retrospettive")
    draft = root / f"{spec_id}.md"
    if draft.exists() and not draft.read_text(encoding="utf-8").startswith(DRAFT_MARKER):
        raise ValueError(f"{draft} contiene una retrospettiva redatta a mano")
    rows = list(csv.reader(io.StringIO(content), delimiter="\t"))
    metrics = ["| " + " | ".join(cell.replace("|", r"\|") for cell in row) + " |" for row in rows]
    metrics.insert(1, "| " + " | ".join("---" for _ in rows[0]) + " |")
    output = [DRAFT_MARKER, f"# Retrospettiva di {spec_id} (bozza)", "",
              f"Misure dallo snapshot Git {snapshot}. Tempi in secondi.", "", *metrics, ""]
    tot_cred, tot_cost = 0.0, 0.0
    for _t, (_p, _b) in tasks.items():
        mc = re.search(r"(?m)^credits:\s*([0-9]+(?:\.[0-9]+)?)\s*$", _b)
        mu = re.search(r"(?m)^cost_usd:\s*([0-9]+(?:\.[0-9]+)?)\s*$", _b)
        if mc:
            tot_cred += float(mc.group(1))
        if mu:
            tot_cost += float(mu.group(1))
    if tot_cred > 0 or tot_cost > 0:
        cred_fmt = f"{tot_cred:,.2f}".replace(",", "_").replace(".", ",").replace("_", ".")
        cost_fmt = f"${tot_cost:,.2f}".replace(",", "_").replace(".", ",").replace("_", ".")
        output.extend([f"Consumi stimati della spec: **{cred_fmt} AI credits** (costo equivalente **{cost_fmt}**).", ""])
    if trace_lines:
        output.extend(["## Copertura requisiti (trace)", "", *trace_lines, ""])
    output.extend(["## Candidati di miglioramento", ""])
    problems = recurring_problems(tasks)
    catalog = reuse_catalog() if problems else {}
    decisions = Path("docs/decisioni.md")
    recorded = set(re.findall(r"\bretro:SPEC-[0-9]+:[\w-]+",
                   decisions.read_text(encoding="utf-8"))) if decisions.is_file() else set()
    if not problems:
        output.append("I log letti non contengono problemi ricorrenti.")
    for (kind, key), evidence in sorted(problems.items()):
        identifier = f"retro:{spec_id}:{label(kind)}-{key}"
        matches = reuse_matches(key, catalog)
        output.extend([f"### {kind.capitalize()} · {key}", "",
                       f"Riferimento per la decisione: {identifier}.",
                       "Stato: decisione registrata." if identifier in recorded else "Stato: aperta.",
                       "", *[f"- {item}" for item in evidence], ""])
        if matches:
            output.append("Riuso da verificare: " + ", ".join(matches) + ".")
            output.append("Se il riuso non copre il problema, valuta una nuova skill o un nuovo profilo.")
        else:
            output.append("Nessuna corrispondenza tra profili, skill installate e squadra. Valuta una nuova skill o un nuovo profilo.")
        output.append("")
    if comparisons:
        factory = sum(pair[0] for pair in comparisons)
        baseline = sum(pair[1] for pair in comparisons)
        if factory > baseline:
            output.extend(["## Soglia del livello base", "",
                           f"Il lavoro iniziato a livello base ha richiesto {factory} s attivi "
                           f"contro {baseline} s della baseline in {len(comparisons)} confronti comparabili.",
                           "Decisione aperta. Valutare una soglia più selettiva per assegnare il livello base.", ""])
    root.mkdir(parents=True, exist_ok=True)
    atomic_text(draft, "\n".join(output).rstrip() + "\n")
    index = root / "README.md"
    content = index.read_text(encoding="utf-8") if index.exists() else "# Retrospettive\n"
    if f"]({draft.name})" not in content:
        atomic_text(index, content.rstrip() + f"\n\n- [{spec_id}]({draft.name}) · bozza\n")
    print(f"Bozza aggiornata: {draft}")


def report():
    files = git("ls-tree", "-r", "--name-only", snapshot, "--", specs_dir, tasks_dir, "reviews").splitlines()
    spec = next((path for path in files if (path.startswith(f"{specs_dir}/{spec_id}-") or path == f"{specs_dir}/{spec_id}.md") and path.endswith(".md")), None)
    if spec is None:
        raise ValueError(f"spec non trovata: {spec_id}")
    tasks = {}
    for path in files:
        if path.startswith(f"{tasks_dir}/{spec_id}/"):
            match = re.fullmatch(r"(T-[0-9]+-[0-9]+)-.+\.md", path.rsplit("/", 1)[-1])
            if match:
                tasks[match[1]] = (path, git("show", f"{snapshot}:{path}"))
    pilot = pilot_metrics(tasks)
    buffer = io.StringIO() if mode == "draft" else sys.stdout
    writer = csv.writer(buffer, delimiter="\t", lineterminator="\n")
    writer.writerow(["task", *FIELDS, "token", "token_misure", "token_mancanti", "livello", "modello"])
    cycle = defaultdict(list)
    models = defaultdict(lambda: defaultdict(list))
    comparisons = []
    for task, (_, body) in sorted(tasks.items()):
        metrics, groups, round_levels, last_level = task_metrics(body)
        first_level = initial_level(body)
        collect_model_rows(models, groups, pilot[task]["sessioni"], round_levels, first_level, last_level)
        if first_level == "base":
            comparisons.extend(comparable_times(pilot[task]["confronti"]))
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
    for (level, model), values in sorted(models.items()):
        if not any(values.values()):
            continue
        if not values["attivo_s"]:
            values["attivo_s"].append(None)
        for field in TIMES:
            if field != "attivo_s":
                values[field].append(None)
        row(writer, "LIVELLO_MODELLO", values, level, model)
    if mode == "draft":
        trace_lines = sdd_trace_markdown_lines(files, tasks, front_matter)
        draft_report(buffer.getvalue(), tasks, comparisons, trace_lines)


try:
    report()
except (ValueError, OSError, subprocess.CalledProcessError) as error:
    sys.exit(f"retro: {error}")
PYRETRO
}

# Chiusa la spec (ultimo task integrato: done, o ready per una corsia futura) la bozza di retrospettiva
# nasce da sola, in un commit di metadati. Non blocca mai la chiusura già avvenuta.
_retro_apply() {
  if ! ( cmd_retro "$RETRO_SPEC" ) >&2; then
    info "Retrospettiva di $RETRO_SPEC non generata: esegui task.sh retro $RETRO_SPEC." >&2
    return 0
  fi
  git status --porcelain -- docs/retrospettive | awk '{print $2}'
}
retro_alla_chiusura() {
  local arg tid="" sid="" tf sf
  for arg in "$@"; do
    case "$arg" in
      T-[0-9]*-[0-9]*) tid="$arg"; break ;;
      SPEC-[0-9]*) sid="$arg"; break ;;
    esac
  done
  # finish e release senza id risolvono il task corrente e lo lasciano in ID.
  [ -n "$tid" ] || [ -n "$sid" ] || tid="${ID:-}"
  [ -n "$tid" ] || [ -n "$sid" ] || return 0
  command -v python3 >/dev/null 2>&1 || return 0
  if [ -n "$tid" ]; then
    tf="$(task_file "$tid" 2>/dev/null)" || return 0
    RETRO_SPEC="$(fm_get "$tf" spec)"
  else
    RETRO_SPEC="$sid"
  fi
  sf="$(spec_file "$RETRO_SPEC" 2>/dev/null)" || return 0
  case "$(fm_get "$sf" status)" in done|ready) ;; *) return 0 ;; esac
  [ "$(git rev-parse --abbrev-ref HEAD)" = "$STATE_BRANCH" ] || return 0
  [ ! -e "docs/retrospettive/$RETRO_SPEC.md" ] || return 0
  if ! state_split && [ "$PUSH_CODE" = 0 ]; then
    ( PUSH_META=0 transact "retro($RETRO_SPEC): bozza alla chiusura" _retro_apply ) ||
      info "Retrospettiva di $RETRO_SPEC non generata: esegui task.sh retro $RETRO_SPEC."
  else
    ( transact "retro($RETRO_SPEC): bozza alla chiusura" _retro_apply ) ||
      info "Retrospettiva di $RETRO_SPEC non generata: esegui task.sh retro $RETRO_SPEC."
  fi
}

# Brief di un task per worker o revisore: i campi che il flusso conosce, compreso il collegamento
# a una specifica esterna (external_spec:/external_id: di spec e task). Sola lettura: la fonte
# esterna non viene copiata né modificata, l'agente la apre dal percorso o dall'URL indicato.
cmd_brief() {
  local id="${1:-}" role="${2:-worker}" tf sf sid xs xi
  [[ "$id" =~ ^T-[0-9]+-[0-9]+$ ]] && case "$role" in worker|revisore) true ;; *) false ;; esac ||
    die "Uso: task.sh brief T-NNN-NN [worker|revisore]"
  tf="$(task_file "$id")"; sid="$(fm_get "$tf" spec)"; sf="$(spec_file "$sid")"
  echo "Ruolo: $role"
  echo "Task: $id — $(fm_get "$tf" title) (stato: $(fm_get "$tf" status))"
  echo "Spec congelata: $sid — $(fm_get "$sf" title) ($(state_path "$sf")${STATE_VIEW:+ sul ramo $STATE_BRANCH})"
  if spec_is_sdd "$sf"; then
    if [ -f "$SPECS_DIR/$sid/requirements.md" ]; then
      echo "Requisiti SDD: $(state_path "$SPECS_DIR/$sid/requirements.md")${STATE_VIEW:+ sul ramo $STATE_BRANCH}"
    fi
    if [ -f "$SPECS_DIR/$sid/design.md" ]; then
      echo "Design SDD: $(state_path "$SPECS_DIR/$sid/design.md")${STATE_VIEW:+ sul ramo $STATE_BRANCH}"
    fi
  fi
  echo "Ramo: $(fm_get "$tf" branch)"
  echo "File autorizzati: $(awk '/^##[ \t]/{s=($0 ~ /^##[ \t]+File toccati/); next} s && /^- `/{x=$0; sub(/^- `/,"",x); sub(/`.*$/,"",x); printf "%s%s", (n++ ? ", " : ""), x}' "$tf")"
  xs="$(fm_get "$sf" external_spec)"; xi="$(fm_get "$sf" external_id)"
  if [ -n "$xs$xi" ]; then echo "Specifica esterna della spec: ${xi:+$xi }${xs}"; fi
  xs="$(fm_get "$tf" external_spec)"; xi="$(fm_get "$tf" external_id)"
  if [ -n "$xs$xi" ]; then echo "Specifica esterna del task: ${xi:+$xi }${xs}"; fi
  if spec_is_sdd "$sf"; then
    _sdd_brief_covers_py "$tf" "$SPECS_DIR/$sid/requirements.md" "$sid"
  fi
  echo "Criteri:"
  awk '/^##[ \t]/{s=($0 ~ /^##[ \t]+Criteri di accettazione/); next} s && /^[ \t]*[-*+][ \t]+\[[ xX]\]/{print "  " $0}' "$tf"
  if [ "$role" = worker ]; then
    cat <<'EOF'
Autonomia di esecuzione (post-claim):
  - Check iniziale unico (al claim/worktree): verifica subito preflight/requires, fattibilita build e test, policy rami/REQUIRE_HUMAN_TEST ed eventuali ambiguita bloccanti della spec; raccogli in un colpo solo eventuali permessi o chiarimenti necessari.
  - Esecuzione autonoma fino al termine: superato il check iniziale, procedi senza chiedere conferme intermedie per implementazione, test mirati, commit sul ramo task, submit, deliver, revisione indipendente, eventuali giri di correzione su changes-requested (entro il budget) e finish (se REQUIRE_HUMAN_TEST=0).
  - Unici stop ammessi: blocco tecnico/toolchain non risolvibile, ambiguita reale di requisito, esaurimento budget revisione (authorize-review) oppure gate umano finale (REQUIRE_HUMAN_TEST=1).
EOF
  fi
  if [ "$role" = revisore ]; then
    cat <<'EOF'
Checklist qualita (gate di revisione, proporzionata al perimetro del diff):
  - Proporzionalita e semplicita: complessita proporzionata al requisito (niente flag mutabili sparsi, coroutine/stati ridondanti o astrazioni inutili).
  - Nessuna duplicazione introdotta: la logica nuova non duplica estrazioni/calcoli gia presenti nello stesso file o modulo.
  - Nessun dead code: nessun metodo, proprieta, parametro o import inutilizzato introdotto dal task.
  - Coerenza modello di stato / architettura locale: unica fonte di verita coerente con i pattern del repository (niente mix reattivo/imperativo incoerente).
  - Regola blocking vs advisory (quality_findings): usa severity="blocking" (con category in qualita|complessita|duplicazione|dead-code|architettura e location file:righe) solo per rilievi concreti introdotti dal diff del task (richiede verdict="changes" anche se tutti gli AC-* sono passato); usa severity="advisory" per miglioramenti opzionali o codice preesistente fuori scope (mai blocco su codice non toccato dal task).
EOF
  fi
}

usage() { cat <<EOF
Uso: tools/task.sh <comando>

  new-spec "Titolo" [--type <tipo>] [--base <ramo>] [--merge-into <rami|none>] [--legacy] [--walden-feature <slug>] [--wizard]
                                       crea una bozza (tipi: standard, hotfix, standalone, custom)
  new-task SPEC-NNN "Titolo" [--depends T-..,T-..] [--covers "R1.AC1, R1.AC2"] [--walden-task <leaf-id>] [--repo <nome|hub>]
                                       in un hub con REPOS scrive repo: (--repo; dedotto se REPOS ha un solo repo o la spec è repo: hub)
  sync-walden-tasks SPEC-NNN           importa/sincronizza in modo idempotente i leaf task da .walden/specs/<feature>/tasks.md
  validate-spec SPEC-NNN [--json] [--phase requirements|design|tasks]
                                       valida requirements.md (EARS), design.md (5 sezioni + copertura) e covers: dei task
  trace SPEC-NNN [--json|--markdown]   matrice di tracciabilità AC → Task → Stato & Referto di revisione (segnala i buchi)
  approve-phase SPEC-NNN requirements|design|tasks
                                       approva una fase SDD in ordine (solo persona senza /agente)
  freeze SPEC-NNN [--target T] [--skip-sdd-check "<motivo>"] [--skip-walden-check "<motivo>"]
                                       congela la spec (commit su $BASE_BRANCH; push se PUSH=1);
                                       target futura o una versione: crea il ramo di corsia lane/SPEC-NNN-…
  available [--lane L | --all]          task prenotabili adesso (di default solo la corsia corrente)
  claim T-NNN-NN [--no-branch] [--member <membro>] [--estimate <durata>]  prenota (--member: modello nell'owner; --estimate: max 2h)
  finish [T-NNN-NN] [--force]           CHIUDI TUTTO: commit+push, merge su $BASE_BRANCH, push, task done
  finish [T-NNN-NN] -- file…            (BRANCHES=0) committa solo quei file + spunte del task, task done
  pause [T-NNN-NN] "motivo" [--force]   sospendi: salva+pusha il ramo e libera il task
  pause [T-NNN-NN] "motivo" -- file…    (BRANCHES=0) committa quei file come WIP e libera il task
  release T-NNN-NN --done               (basso livello) chiude il task (dopo il merge su $BASE_BRANCH)
  release T-NNN-NN --suspend "motivo"   libera il task, il ramo resta per chi riprende
  lane-sync SPEC-NNN                    integra il ramo base nella corsia della spec
  promote SPEC-NNN --into <ramo>        promuove una corsia pronta in develop o release/*
  prune-branches [--dry-run]            elimina i rami (locali e remoti) dei task done già integrati; --dry-run: solo elenco
  list [stato]  |  mine                 panoramica / i miei task
  board [--json]                        postazione: stato letto dal remoto (sola lettura)
  retro SPEC-NNN [--metrics] [--pilot <TSV>]  bozza di retrospettiva o metriche TSV
  adopt <ramo> T-NNN-NN                 collega a un task un ramo nato fuori dal flusso
  brief T-NNN-NN [worker|revisore]      brief del task: file, criteri, ramo e specifica esterna collegata
  check [--staged | --against <ref>]    validazioni (hook e CI)
  install-hooks [--append | --force]    attiva il pre-commit (--append accoda a un core.hooksPath esistente)

Modalità agentica (AGENTIC=1):
  worktree T-NNN-NN [percorso]          apre il task prenotato in un checkout separato (prima esegue il preflight;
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
  confirm-test T-NNN-NN ["nota"]        conferma il test manuale umano sullo SHA approvato (REQUIRE_HUMAN_TEST=1)
  pause T-NNN-NN "motivo"               dal ramo base, dopo submit
  finish T-NNN-NN [--skip-human-test "motivo"] [--verify comando argomenti...]  integra lo SHA approvato sul ramo base; ripete le prove mirate sul merge
                                        (FINISH_MODE=pr: pubblica il merge su integra/T-NNN-NN e apre o aggiorna la PR
                                        verso il ramo base con gh api/glab api, senza push sul ramo base; task integrating)
  sync                                  PR unita → task done; PR chiusa senza merge → in-review (decisione in postazione)
  backport <SPEC-NNN|T-NNN-NN> [--into <ramo> | --all]  applica le consegne approvate ai rami secondari pendenti

Modalità (.taskflow): PUSH=$PUSH (PUSH_META=$PUSH_META PUSH_CODE=$PUSH_CODE) BRANCHES=$BRANCHES AGENTIC=$AGENTIC MAX_WORKERS=$MAX_WORKERS REQUIRE_HUMAN_TEST=$REQUIRE_HUMAN_TEST SPEC_ENGINE=$SPEC_ENGINE
Rami: stato su STATE_BRANCH=$STATE_BRANCH, codice integrato in BASE_BRANCH=$BASE_BRANCH (STATE_BRANCH vuoto = BASE_BRANCH)
Finish: FINISH_MODE=$FINISH_MODE (merge: push sul ramo base; pr: pull request verso il ramo base)
Hub: REPOS="nome=percorso-o-URL ..." (repo: <nome> nel task; BASE_BRANCH_<nome>, FINISH_MODE_<nome>; repo: hub nella spec)
     dalla worktree di un repo fratello: bash <hub>/tools/task.sh submit; deliver, review, finish e sync dall'hub
Rami: BRANCH_TEMPLATE=$BRANCH_TEMPLATE (segnaposto {prefix} {id} {slug} {spec} {date}; il task si ritrova dal campo branch:)
Owner: \$TASKFLOW_ME oppure persona/agente@macchina (TASKFLOW_PERSON, TASKFLOW_AGENT, TASKFLOW_MACHINE)
EOF
}

cmd="${1:-help}"; shift || true
validate_worker_cap
case "$PUSH" in 0|1) ;; *) die "PUSH deve essere 0 o 1 (valore: '$PUSH')." ;; esac
case "$PUSH_META" in 0|1) ;; *) die "PUSH_META deve essere 0 o 1 (valore: '$PUSH_META')." ;; esac
case "$PUSH_CODE" in 0|1) ;; *) die "PUSH_CODE deve essere 0 o 1 (valore: '$PUSH_CODE')." ;; esac
case "$FINISH_MODE" in merge|pr) ;; *) die "FINISH_MODE deve essere merge o pr (valore: '$FINISH_MODE')." ;; esac
if [ "$FINISH_MODE" = pr ]; then
  [ "$AGENTIC" = 1 ] || die "FINISH_MODE=pr richiede AGENTIC=1: la PR integra lo SHA approvato dalla revisione."
  [ "$PUSH_META" = 1 ] && [ "$PUSH_CODE" = 1 ] || die "FINISH_MODE=pr richiede PUSH_META=1 e PUSH_CODE=1: la PR vive sul remoto."
  state_split || die "FINISH_MODE=pr richiede STATE_BRANCH diverso da BASE_BRANCH (es. taskflow/state) per non pushare sul ramo base"
fi
# REPOS e impostazioni per repo (SPEC-015 RF-3): check le elenca tutte, gli altri comandi si fermano.
if [ "$cmd" != check ]; then
  case "$REQUIRE_HUMAN_TEST" in 0|1) ;; *) die "REQUIRE_HUMAN_TEST deve essere 0 o 1 (valore: '$REQUIRE_HUMAN_TEST')." ;; esac
  case "$SPEC_ENGINE" in sdd|walden|legacy) ;; *) die "SPEC_ENGINE deve essere sdd, walden o legacy (valore: '$SPEC_ENGINE')." ;; esac
  msg="$(repos_errors)"; [ -z "$msg" ] || die "${msg%%$'\n'*}"
fi
if [ "$AGENTIC" = 1 ]; then
  [ "$BRANCHES" = 1 ] || die "AGENTIC=1 richiede BRANCHES=1."
  case "$PUSH" in 0|1) ;; *) die "AGENTIC=1 richiede PUSH=0 o PUSH=1." ;; esac
fi
if state_split && [ "$cmd" != check ]; then
  if msg="$(state_branch_error)"; then die "$msg"; fi
  [ "$BRANCHES" = 1 ] || die "STATE_BRANCH richiede BRANCHES=1: con un checkout condiviso stato e codice stanno sullo stesso ramo."
  # I comandi in lettura vedono lo stato del ramo di stato anche da worktree e rami di task.
  case "$cmd" in list|available|mine|brief|who-can|validate-spec|trace) state_view ;; esac
fi
[ "$cmd" != submit ] || state_view submit
case "$cmd" in
  check|check-update|help|-h|--help) ;;
  *)
    case " $* " in
      *" --json "*) ;;
      *) _check_factory_update ;;
    esac
    ;;
esac
_want_subcmd_help() {
  local a
  for a in "$@"; do
    case "$a" in --) return 1 ;; -h|--help) return 0 ;; esac
  done
  return 1
}
_subcmd_usage() {
  case "$1" in
    new-spec) echo 'Uso: task.sh new-spec "Titolo" [--type standard|hotfix|standalone|custom] [--base <ramo>] [--merge-into <rami|none>] [--legacy] [--walden-feature <slug>] [--wizard]' ;;
    new-task) echo 'Uso: task.sh new-task SPEC-NNN "Titolo" [--depends T-..,T-..] [--covers "R1.AC1, R1.AC2"] [--walden-task <leaf-id>] [--repo <nome|hub>]' ;;
    approve-phase) echo 'Uso: task.sh approve-phase SPEC-NNN requirements|design|tasks' ;;
    freeze) echo 'Uso: task.sh freeze SPEC-NNN [--target corrente|futura|<versione>] [--skip-sdd-check "<motivo>"] [--skip-walden-check "<motivo>"]' ;;
    validate-spec) echo 'Uso: task.sh validate-spec SPEC-NNN [--json]' ;;
    trace) echo 'Uso: task.sh trace SPEC-NNN [--json|--markdown]' ;;
    sync-walden-tasks) echo 'Uso: task.sh sync-walden-tasks SPEC-NNN' ;;
    claim) echo 'Uso: task.sh claim T-NNN-NN [--member <membro>] [--no-branch]' ;;
    worktree) echo 'Uso: task.sh worktree T-NNN-NN [<percorso>] [--skip-preflight "<motivo>"]' ;;
    preflight) echo 'Uso: task.sh preflight T-NNN-NN' ;;
    submit) echo 'Uso: task.sh submit T-NNN-NN [-- <file...>]' ;;
    deliver) echo 'Uso: task.sh deliver T-NNN-NN <SHA completo> <owner> "nota" [--member <membro>] [--model <modello>] [--tokens <N>]' ;;
    review) echo 'Uso: task.sh review T-NNN-NN --report <file JSON> [--member <membro>] [--model <modello>] [--tokens <N>]' ;;
    authorize-review) echo 'Uso: task.sh authorize-review T-NNN-NN "<motivo>"' ;;
    confirm-test) echo 'Uso: task.sh confirm-test T-NNN-NN [<SHA>]' ;;
    finish) echo 'Uso: task.sh finish T-NNN-NN [--skip-human-test "<motivo>"] [-- <file...>]' ;;
    pause) echo 'Uso: task.sh pause T-NNN-NN "<nota>"' ;;
    release) echo 'Uso: task.sh release T-NNN-NN [--done | --todo] [--force]' ;;
    check) echo 'Uso: task.sh check [--staged | --against <ref>] [--spec SPEC-NNN | --task T-NNN-NN]' ;;
    board) echo 'Uso: task.sh board [--json] [--local]' ;;
    list) echo 'Uso: task.sh list [--spec SPEC-NNN] [--status <stato>]' ;;
    available) echo 'Uso: task.sh available' ;;
    mine) echo 'Uso: task.sh mine' ;;
    brief) echo 'Uso: task.sh brief T-NNN-NN [worker|revisore]' ;;
    adopt) echo 'Uso: task.sh adopt T-NNN-NN <ramo>' ;;
    who-can) echo 'Uso: task.sh who-can T-NNN-NN' ;;
    sync) echo 'Uso: task.sh sync' ;;
    backport) echo 'Uso: task.sh backport T-NNN-NN <ramo>' ;;
    promote) echo 'Uso: task.sh promote SPEC-NNN' ;;
    lane-sync) echo 'Uso: task.sh lane-sync SPEC-NNN' ;;
    prune-branches) echo 'Uso: task.sh prune-branches [--dry-run]' ;;
    retro) echo 'Uso: task.sh retro SPEC-NNN' ;;
    block-check) echo 'Uso: task.sh block-check T-NNN-NN [--status | --abandon | --env <env> -- <cmd>]' ;;
    install-hooks) echo 'Uso: task.sh install-hooks [--force | --append]' ;;
    check-update) echo 'Uso: task.sh check-update' ;;
    *) return 1 ;;
  esac
}
if _want_subcmd_help "$@" && _subcmd_usage "$cmd"; then
  exit 0
fi
case "$cmd" in
  check-update) _check_factory_update ;;
  block-check)
    cmd_block_check "$@"
    # --status e --abandon non chiudono nulla: restano senza scritture.
    case " $* " in *" --status "*|*" --abandon "*) ;; *) retro_alla_chiusura "$@" ;; esac ;;
  new-spec) cmd_new_spec "$@";; new-task) cmd_new_task "$@";; sync-walden-tasks) cmd_sync_walden_tasks "$@";; validate-spec) cmd_validate_spec "$@";; trace) cmd_trace "$@";; approve-phase) cmd_approve_phase "$@";; freeze) cmd_freeze "$@";;
  claim) cmd_claim "$@";; finish) cmd_finish "$@"; _walden_after_finish "$@"; _sdd_finish_trace_summary "$@"; retro_alla_chiusura "$@";; pause) cmd_pause "$@";; release) cmd_release "$@"; retro_alla_chiusura "$@";; list) cmd_list "$@";; available) cmd_available "$@";;
  lane-sync) cmd_lane_sync "$@";;
  promote) cmd_promote "$@";;
  sync) cmd_sync "$@";; backport) cmd_backport "$@" && retro_alla_chiusura "$@";;
  prune-branches) cmd_prune_branches "$@";;
  worktree) cmd_worktree "$@";; preflight) cmd_preflight "$@";; submit) cmd_submit "$@";; deliver) cmd_deliver "$@";; review) cmd_review "$@";; authorize-review) cmd_authorize_review "$@";; confirm-test) cmd_confirm_test "$@";;
  retro) cmd_retro "$@";;
  board) cmd_board "$@";; who-can) cmd_who_can "$@";; adopt) cmd_adopt "$@";; brief) cmd_brief "$@";; mine) cmd_mine;; check) cmd_check "$@";; install-hooks) cmd_install_hooks "$@";; *) usage;;
esac
~~~~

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
    "quality_findings": {
      "type": "array",
      "items": {
        "type": "object",
        "additionalProperties": false,
        "required": ["severity", "category", "location", "evidence"],
        "properties": {
          "severity": { "enum": ["blocking", "advisory"] },
          "category": { "enum": ["qualita", "complessita", "duplicazione", "dead-code", "architettura"] },
          "location": { "type": "string", "pattern": "\\S" },
          "evidence": { "type": "string", "pattern": "\\S" }
        }
      }
    },
    "verdict": { "enum": ["approve", "changes"] }
  },
  "if": { "properties": { "verdict": { "const": "approve" } } },
  "then": {
    "properties": {
      "criteria": { "items": { "properties": { "outcome": { "const": "passato" } } } },
      "quality_findings": { "items": { "properties": { "severity": { "const": "advisory" } } } }
    }
  },
  "else": {
    "anyOf": [
      {
        "properties": {
          "criteria": { "contains": { "properties": { "outcome": { "enum": ["fallito", "non verificabile"] } } } }
        },
        "required": ["criteria"]
      },
      {
        "properties": {
          "quality_findings": { "contains": { "properties": { "severity": { "const": "blocking" } } } }
        },
        "required": ["quality_findings"]
      }
    ]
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
  printf '%s\n' 'Uso: task-herdr.sh <checkout> <nome-sessione> {<client> [--model <modello>] | --member <membro>} [prompt | --brief <file>] [--direct] [--no-board]'
  printf '%s\n' "Client: $(client_names) (mappa in tools/clients.sh; i propri in tools/clients.local.sh)"
}
# Mappa dei client (SPEC-014 RF-3): client_lookup dà comando, flag del modello e ripiego.
CLIENTS_LIB="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)/clients.sh"
[ -r "$CLIENTS_LIB" ] || die "Manca clients.sh accanto al launcher: aggiorna con install.sh --update."
. "$CLIENTS_LIB"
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

BOARD=1; MODE=herdr; MODEL=""; MEMBER=""; PROMPT=""; PROMPT_SET=0
while [ "$#" -gt 0 ]; do
  case "$1" in
    --direct) MODE=direct; shift ;;
    --no-board) BOARD=0; shift ;;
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
client_lookup "$KIND" ||
  die "Agente sconosciuto o mancante${KIND:+: $KIND}. Client noti: $(client_names). Per un client nuovo aggiungi client_define in tools/clients.local.sh."
CLIENT="$CLIENT_CMD"; MODEL_FLAG="$CLIENT_MODEL_FLAG"

# Apre la postazione se non è già attiva. Un problema qui non blocca l'agente.
if [ "$BOARD" = 1 ]; then
  HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
  PROJECT="$(git -C "$CHECKOUT" rev-parse --show-toplevel)"
  COMMON="$(git -C "$CHECKOUT" rev-parse --path-format=absolute --git-common-dir)"
  if [ "$(basename "$COMMON")" = .git ]; then PROJECT="$(dirname "$COMMON")"; fi
  if [ -f "$HERE/avvia.sh" ]; then
    if ! (cd "$PROJECT" && bash "$HERE/avvia.sh" --port "${TASKFLOW_BOARD_PORT:-4790}" --stato) | grep -Fq 'Postazione attiva'; then
      (cd "$PROJECT" && bash "$HERE/avvia.sh" --port "${TASKFLOW_BOARD_PORT:-4790}" "$PROJECT") ||
        printf '%s\n' "Postazione non aperta: l'agente parte comunque. Usa --no-board per saltarla." >&2
    fi
  else
    printf '%s\n' 'Postazione non aperta: manca avvia.sh accanto al launcher.' >&2
  fi
fi

MODEL_ARGS=()
if [ -n "$MODEL" ]; then MODEL_ARGS=("$MODEL_FLAG" "$MODEL"); fi

if [ "$MODE" = direct ]; then
  if [ -n "$CLIENT_FALLBACK" ] && ! command -v "$CLIENT" >/dev/null; then CLIENT="$CLIENT_FALLBACK"; fi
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
external_spec:
external_id:
walden_feature:
---

# {{ID}} — {{TITLE}}

> In modalità Spec-Driven (`SPEC_ENGINE=sdd`), questo file è il manifest operativo della spec:
> requisiti in notazione EARS e design tecnico vivono in `specs/{{ID}}/requirements.md` e `specs/{{ID}}/design.md`.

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

Con `external_spec:` (percorso o URL della specifica di origine: un ADR, un ticket, `.walden/specs/…`) ed
`external_id:` la spec può limitarsi ai criteri di accettazione e alla tabella dei task e rimandare all'esterno per il
resto. Il flusso mostra il collegamento a worker, revisore e postazione, ma non copia né modifica la fonte esterna.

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
covers:
level: forte
requires:
external_spec:
external_id:
walden_feature:
walden_task:
created_at: {{DATE}}
---

# {{ID}} — {{TITLE}}

## Obiettivo
Una frase: cosa esiste/funziona alla fine di questo task.

## File toccati
Atomico: 1–2 file applicativi logici (≤ 10–15 min), disgiunti dagli altri task paralleli; test nuovi in file dedicati.
- `path/del/file`

## Ambiente richiesto
Senza `requires:` il task chiede solo git e shell. Altrimenti una riga per capacità, con il motivo:
- `android-emulator`: es. i test strumentali girano su un AVD.

## Verifica preliminare fattibilità
Gate obbligatorio pre-implementazione: prima di scrivere codice o consumare token, il worker verifica che build e suite di test richieste dal task siano effettivamente eseguibili nell'ambiente corrente. Se manca la toolchain o un prerequisito bloccante (es. Xcode non aggiornato o SDK assente), si ferma subito e segnala il blocco senza modificare file.

## Livello del modello
- `forte`: perché serve un modello forte (es. area nuova, scelte di progetto). Scrivi `level: base` se il lavoro è
  meccanico e i criteri bastano a guidarlo: costa meno token.

## Criteri di accettazione
- [ ] AC-1: Comportamento osservabile da verificare.
- [ ] AC-2: Build e test passano, nessuna regressione (soluzione semplice, senza duplicazione o dead code nel diff).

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
# su develop e limita merge/push sul ramo di release alla persona abilitata. La CI verifica, non concede accessi.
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

## Questionario iniziale

Per una nuova installazione agentica, dal clone che distribuisce il flusso lancia
`bash install.sh --wizard /percorso/del/progetto` (oppure `bash tools/init-wizard.sh /percorso/del/progetto`).
Il questionario imposta come default lo **Spec-Driven Development nativo** (`SPEC_ENGINE=sdd`, zero dipendenze
esterne; opzionali `--spec-engine walden` o `--spec-engine legacy`), configura repository singolo, ramo base
protetto o hub con repository fratelli, e concorda rami, CI, squadra, client e modelli per livello. Usa `--dry-run`
per vedere `.taskflow` e `team.tsv` senza scriverli; con `--answers <file>` puoi ripetere una configurazione già
discussa. Su progetti esistenti privi di `SPEC_ENGINE`, `install.sh --upgrade` mantiene `legacy` e propone
l’attivazione opt-in di `sdd` (o `walden`).
Una persona approva l’installazione e la squadra prima della scrittura; il wizard non fa commit né push.
Poi esegui `bash tools/task.sh check` nella radice del progetto prima di aprire la prima spec.

Un collega che si unisce a un progetto già configurato **non riesegue `install.sh`**: aggiorna il ramo base (`git pull`), esegue `bash tools/task.sh install-hooks` e `bash tools/task.sh check`, verifica gli eventuali percorsi dei repo fratelli in `.taskflow` (`REPOS`) e avvia `bash tools/avvia.sh`. Il prompt pronto è nel `README.md`, sezione «Per la tua AI».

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
 1. SPEC (draft, SDD)   task.sh new-spec "Titolo"
    con SPEC_ENGINE=sdd (default): crea manifest specs/SPEC-NNN-*.md +
    specs/SPEC-NNN/requirements.md (EARS: R1.AC1 + Acceptance check:) + design.md (5 sezioni)
    approvazione umana per fase: task.sh approve-phase SPEC-NNN requirements|design
 2. TASK                task.sh new-task SPEC-NNN "Titolo" [--depends T-..] [--covers "R1.AC1, R1.AC2"] [--repo <nome|hub>]
    atomici e autonomi: 1 task = 1 ramo = 1 PR, criteri verificabili (vedi «Task atomici e parallelizzabili»)
    validazione + approvazione: task.sh validate-spec SPEC-NNN [--json] ; task.sh approve-phase SPEC-NNN tasks
    → commit + push della spec in draft, revisione dei colleghi
 3. FREEZE              task.sh freeze SPEC-NNN             (push su develop)
    in SDD verifica validate-spec, fasi approvate e copertura AC (bypass: --skip-sdd-check "<motivo>")
    da qui la spec NON si modifica: hook e CI lo bloccano.
    Cambiano i requisiti? → nuova spec con `amends: SPEC-NNN`.
 4. PRENOTA             task.sh available ; task.sh claim T-NNN-NN
    push immediato su develop = lock. Se un collega l'ha preso un attimo prima,
    il push viene rifiutato e lo script si ferma: scegline un altro.
    Crea e ti sposta sul ramo task/…
 5. SVILUPPA            commit sul ramo quando vuoi (tracciabilità: task.sh trace SPEC-NNN)
 6. RILASCIA            un solo comando, da qualunque punto del ramo task:
    a) finito:   task.sh finish            (commit + push + merge su develop + push + task done)
    b) ti fermi: task.sh pause "motivo"    (salva+pusha il ramo, libera il task)
       il task torna prenotabile; chi lo riprende con `claim` ritrova il tuo ramo.
    Quando tutti i task sono done la spec passa da sola a `done` e la bozza di retrospettiva
    include il riepilogo `trace` (copertura AC → Task → Referto).
```

## Spec-Driven Development nativo (`SPEC_ENGINE=sdd`, default) e adapter Walden

In `.taskflow`, `SPEC_ENGINE` seleziona il motore delle specifiche:

- **`SPEC_ENGINE=sdd` (default per i nuovi progetti):** Spec-Driven Development nativo in puro Markdown + Git,
  senza dipendenze esterne.
  - `task.sh new-spec "Titolo"` genera il manifest `specs/SPEC-NNN-<slug>.md` (stato, politica rami, target,
    stato fasi `phase_requirements`, `phase_design`, `phase_tasks`), `specs/SPEC-NNN/requirements.md` e
    `specs/SPEC-NNN/design.md`.
  - **`requirements.md` in notazione EARS:** usa ID stabili (`R1`, `R1.AC1`, `NFR1`, `C1`), enunciati EARS
    (`The system SHALL`, `WHEN ..., the system SHALL`, `WHILE ..., the system SHALL`, `WHERE ..., the system SHALL`,
    `IF ..., THEN the system SHALL`), una riga `Acceptance check:` per ogni `R*.AC*` e la sezione *Fuori scopo*.
  - **`design.md` canonico:** 5 sezioni (*Architettura*, *Alternative considerate*, *Rischi e tradeoff*,
    *Piano di verifica*, *Copertura requisiti*).
  - **Validazione, approvazione fasi e gate di `freeze`:**
    - `task.sh validate-spec SPEC-NNN [--json] [--phase requirements|design|tasks]` verifica presenza, notazione EARS,
      `Acceptance check:`, unicità degli ID, sezioni di `design.md` e mappatura `covers:` dei task.
    - `task.sh approve-phase SPEC-NNN requirements|design|tasks` è un'operazione umana (identità persona senza `/agente`)
      che sigilla progressivamente le fasi nel manifest della spec.
    - `task.sh freeze SPEC-NNN` esegue la validazione SDD, verifica le 3 fasi approvate e che ogni `R*.AC*` sia coperto
      da almeno un task (bypass esplicito registrato nel log: `--skip-sdd-check "<motivo>"`).
  - **Tracciabilità nativa:** `task.sh trace SPEC-NNN [--json|--markdown]` produce la matrice
    `R*.AC* → Task (T-NNN-NN) → Stato & Referto di revisione`, segnalando eventuali buchi (AC scoperti, task senza
    `covers:`, AC non verificati). `task.sh brief` include automaticamente `requirements.md`, `design.md` e gli AC
    coperti dal task; `finish` sull'ultimo task include il riepilogo `trace` in `docs/retrospettive/SPEC-NNN.md`.
- **Continuità integrale dei task atomici autonomi:** in tutti i motori i task restano file autonomi
  `tasks/SPEC-NNN/T-NNN-NN-*.md` con claim Git, worktree, `repo:`, `depends_on:`, `level:`, `requires:`, `skills:`,
  `estimate:`, `covers:` (lista ID `R*.AC*` passata via `new-task --covers "R1.AC1, R1.AC2"`), revisione indipendente
  e `finish`.
- **Adapter opzionale Walden (`SPEC_ENGINE=walden` o `new-spec --walden-feature <slug>`):** per progetti che usano già
  la CLI `walden` (`>= v0.10.4`), rilevata dalla sonda `tools/probes/walden.sh` (in `PATH` o `$HOME/.local/bin/walden`).
  - `new-spec` collega/inizializza `.walden/specs/<slug>/` (`walden_feature:` + `external_spec:`);
  - `task.sh sync-walden-tasks SPEC-NNN` importa in modo idempotente i leaf task di Walden in task autonomi
    `tasks/SPEC-NNN/T-NNN-NN-*.md` preservando i campi operativi (`repo:`, `depends_on:`, `level:`, ecc.), e
    `task.sh new-task SPEC-NNN "Titolo" --walden-task <leaf-id>` permette di collegare un singolo task;
  - `freeze` valida via `walden status --json` + `walden validate --all --json` (bypass `--skip-walden-check "<motivo>"`);
  - `finish` integra evidenze e verifica via CLI Walden (`walden task complete`/`verify`/`trace`/`release check`).
  - **Vincoli di sicurezza:** la factory **non installa né scarica mai** automaticamente la CLI `walden`, e **non modifica
    mai a mano** i file sotto `.walden/` (tutto passa dalla CLI `walden`).
- **Fallback `SPEC_ENGINE=legacy`:** spec a file singolo `specs/SPEC-NNN-*.md` (usabile anche su singola spec con
  `new-spec --legacy`). Sui progetti esistenti privi di `SPEC_ENGINE` in `.taskflow` vale `legacy` per piena
  retrocompatibilità; `install.sh --upgrade` mantiene `legacy` e propone l'attivazione opt-in di `sdd` o `walden`.

## Evolutive per una versione futura

In modalità agentica, congela con `bash tools/task.sh freeze SPEC-NNN --target futura`
quando l’analisi è pronta e la versione è ancora da decidere. Per una versione
già identificata usa il suo nome come target. Dal ramo base, `available --lane futura`
mostra i task parcheggiati. Quando decidi di svilupparli, prenotazione e revisione
seguono il flusso agentico. `finish` integra il codice approvato in `lane/…` e
aggiorna lo stato dei task su `develop`. Chiusi tutti i task, la spec è `ready`.

Quando la versione è decisa, l’orchestratore esegue
`bash tools/task.sh lane-sync SPEC-NNN` dal ramo base aggiornato. Se il merge
segnala conflitti, risolvili sulla corsia e ripeti il controllo. Una persona
abilitata esegue `bash tools/task.sh promote SPEC-NNN --into develop` (oppure
`--into release/<versione>`). Con tutti i task chiusi e la corsia allineata,
il comando integra l’intera evolutiva in un merge e registra la spec come
`done` con target `corrente`. La promozione verso un ramo `release/…` lascia
il codice su quel ramo e aggiorna in `develop` lo stato della spec.

## Task atomici e parallelizzabili
Un task piccolo si prenota, si sviluppa e si rivede in fretta, e non blocca i colleghi.
- **Dimensione**: 1–2 file applicativi logici per task, con effort breve (≤ 10–15 minuti dove possibile).
  Se servono più file o più tempo, spezza il lavoro in più task.
- **File disgiunti**: progetta i task di una spec in modo che gli elenchi di "File toccati" non si sovrappongano,
  così colleghi e agenti lavorano in parallelo senza conflitti. Se due task devono toccare lo stesso file,
  dichiara la dipendenza con `--depends` e integrali in sequenza.
- **Test in file dedicati**: metti i test nuovi in un file proprio (es. `tests/test-<tema>.sh`) invece di
  accodarli sempre alla stessa suite monolitica: è il punto in cui i task paralleli confliggono più spesso.

## Stati
| Spec | significato | Task | significato |
|---|---|---|---|
| `draft` | in scrittura, modificabile | `todo` | libero |
| `frozen` | congelata, task prenotabili | `in-progress` | prenotato (owner, branch, claimed_at) |
| `done` | tutti i task chiusi | `suspended` | lasciato a metà, libero, il ramo esiste |
| | | `done` | chiuso |

Il blocco `## Log` di ogni task tiene la storia di claim / sospensioni / chiusure.

## Tre configurazioni: dove vive lo stato e dove si integra il codice

Il default non cambia. Le altre due si attivano solo in `.taskflow` (SPEC-015).

### 1. Mono-repo (default)
Stato e codice sullo stesso repo; `claim`, `deliver` e `finish` fanno push su `develop`.
```
BASE_BRANCH=develop
REMOTE=origin
BRANCH_PREFIX=task/
PUSH=1
BRANCHES=1
AGENTIC=1
```

### 2. Ramo base protetto (solo PR approvate)
`develop` accetta soltanto pull request. Lo stato del flusso (claim, consegne, referti, chiusure) va su un ramo
separato, `STATE_BRANCH`, che nessuna protezione blocca; il codice arriva su `develop` con una PR aperta da `finish`.
Installazione: `bash install.sh --agentic --state-branch taskflow/state --finish-mode pr --base develop /percorso`.
```
BASE_BRANCH=develop
STATE_BRANCH=taskflow/state
FINISH_MODE=pr
PUSH=1
BRANCHES=1
AGENTIC=1
```
- `STATE_BRANCH` deve essere diverso dal ramo base (evita `main`, `master`, `lane/`). Il primo comando di stato lo crea
  dal ramo base; finché non esiste `check` lo segnala.
- `finish` non pusha su `develop`: pubblica il ramo `integra/…` con lo SHA approvato e apre la PR via `gh`/`glab`.
  Senza `gh`/`glab` stampa l'URL da aprire a mano. Il task passa a `integrating` con il link della PR.
- PR unita → `task.sh sync` (o `board`/`block-check`) porta il task a `done` sul ramo di stato.
  PR chiusa senza merge → il task torna `in-review` con una decisione in postazione.
- Il merge della PR resta una decisione umana o della CI del progetto.

### 3. Hub con repository fratelli
Spec, task, referti e postazione stanno in un repo hub; il codice sta in uno o più repo fratelli.
```
BASE_BRANCH=develop
AGENTIC=1
REPOS="mobile=../app-mobile web=git@github.com:org/web.git"
BASE_BRANCH_mobile=main
FINISH_MODE_mobile=pr
FINISH_MODE_web=pr
```
- `REPOS` è `nome=percorso-o-URL`; il nome ha lettere, cifre e `_`, e non può essere `hub`. Richiede `AGENTIC=1`.
- Ogni task dichiara `repo: <nome>` nel front matter. Una spec con `repo: hub` indica che i suoi task senza `repo:`
  sono dell'hub. In un hub, un task senza `repo:` è segnalato da `check`.
- `new-task SPEC-NNN "Titolo" --repo <nome|hub>` scrive `repo:` alla creazione. Senza `--repo` il repository è dedotto
  se `REPOS` ne dichiara uno solo o se la spec è `repo: hub` (il task resta dell'hub, nessun campo); con più
  repository `new-task` si ferma con un errore che li elenca, prima di creare file o commit. `--repo` senza `REPOS`
  è un errore. Con `--walden-task` vale la stessa regola e un `repo:` già presente non viene sovrascritto.
- `BASE_BRANCH_<nome>` e `FINISH_MODE_<nome>` valgono per quel repo; senza, valgono `BASE_BRANCH` e `FINISH_MODE`.
- `worktree` apre il checkout del repo del task (clone locale se manca); `submit`, `deliver`, `review` e `finish`
  operano su rami e SHA di quel repo. Dallo stesso fratello si lancia sempre `tools/task.sh` dell'hub.
- `list`, `board` e `board --json` hanno la colonna/campo `repo`.
- Le configurazioni si combinano: un hub con `STATE_BRANCH` e `FINISH_MODE=pr`.

## Knowledge Graph multi-repo opt-in e documentazione as-is compatta

Nei progetti hub multi-repo (`REPOS` configurato), eseguire Graphify solo sui `.md` dell'hub produce grafi frammentati con molti componenti sconnessi. Per una navigazione cross-repo efficace a consumo minimo di token:

- **Scelta esplicita opt-in (mai automatica):** la generazione dei **grafi AST locali** (`graphify-out/`, 0 token LLM) nei sottorepository di codice avviene solo su richiesta esplicita dell'utente — via prompt interattivo in `init-wizard.sh` o `install.sh --upgrade`, flag non interattivo `--with-subrepo-graphs`, oppure azione dedicata nella dashboard (`board-view.py`). I repo remoti non ancora clonati localmente vengono saltati con avviso; `graphify-out/` va mantenuto nel `.gitignore` locale per non sporcare il checkout.
- **Filtro con `.graphifyignore`:** sia nell'hub sia nei sottorepository usa `.graphifyignore` per escludere artefatti di build, archivi storici, file generati e `graphify-out/`, riducendo rumore e componenti sconnessi.
- **Documentazione as-is compatta verificata dal codice e grafo unificato nell'hub:** mantieni nell'hub una documentazione *as-is* compatta per ogni sottorepository, verificata direttamente dal codice sorgente (architettura, moduli, interfacce, dipendenze). Il grafo unificato nell'hub collega questi documenti ai sottorepo e riduce il consumo di token nelle lavorazioni successive.
- **Regole di verità:** il codice del sottorepository è fonte di verità per la documentazione *as-is*. L'aggiornamento documentale **non riscrive mai automaticamente le specifiche approvate o congelate**: eventuali divergenze tra codice e spec approvate/congelate vanno solo segnalate (per aprire eventualmente una nuova spec con `amends:`).
- **Flusso branch per l'intervento documentale:** l'aggiornamento della documentazione *as-is* segue sempre il flusso **`develop → develop`**, senza propagazione automatica su `release`/`master`.

## Comandi utili
```bash
tools/task.sh install-hooks                              # una volta per clone: attiva il pre-commit
tools/task.sh validate-spec SPEC-NNN [--json]            # valida requirements.md (EARS), design.md e covers:
tools/task.sh approve-phase SPEC-NNN requirements|design|tasks  # approvazione umana fase SDD
tools/task.sh trace SPEC-NNN [--json|--markdown]         # matrice AC → Task → Stato & Referto
tools/task.sh sync-walden-tasks SPEC-NNN                 # (opzionale) sincronizza leaf task da Walden
tools/task.sh list [stato]                               # panoramica
tools/task.sh mine                                       # i miei task in corso
tools/task.sh check                                      # validazioni (le fa anche la CI)
```

## Regole
- Non modificare a mano `status/owner/claimed_at/branch`: usa lo script.
- Non lavorare su un task che `list` mostra in-progress di un altro. `--force` solo se concordato (es. collega assente).
- Un task tocca solo i file elencati in "File toccati"; se serve altro, parlane o apri un task nuovo.
- Task atomici: 1–2 file applicativi logici, ≤ 10–15 minuti, file disgiunti dai task paralleli, test nuovi in file dedicati.
- Ogni commit sul ramo: `T-NNN-NN: descrizione`.
~~~~

### `AGENTIC.md`
~~~~markdown
# Flusso agentico con collaboratori remoti

Per una nuova installazione, usa `install.sh --agentic`. Per un progetto già configurato,
usa `install.sh --update --agentic`. Commit e push dell'aggiornamento sul ramo di integrazione
lo rendono disponibile agli altri cloni. La modalità richiede `PUSH=1`, `BRANCHES=1` e
l'accesso Git in scrittura al ramo di integrazione per chi prenota, registra i verdetti o integra.

Un collega che si unisce a un progetto già configurato non riesegue `install.sh`: aggiorna il ramo base
(`git pull`), esegue `bash tools/task.sh install-hooks` e `bash tools/task.sh check`, verifica gli eventuali
percorsi dei repo fratelli in `.taskflow` (`REPOS`) e avvia `bash tools/avvia.sh`; poi decide se aggiungere il proprio
membro in `team.tsv` prima di congelare o prenotare.

## Riprendere da Git

Apri il repository al ramo di integrazione e allinea il clone quando lavori con un
remoto. Il file del task sul ramo di integrazione registra owner, ramo, stato,
`delivered_commit`, `approved_commit`, `review_round`, referto e log.
`TASKFLOW_ME` identifica l’operatore. I permessi si assegnano nel remoto Git
o tramite la separazione fra checkout di controllo e checkout di lavoro.

| Ruolo | Da leggere all’avvio | Risultato da lasciare |
|---|---|---|
| Specialista | `AGENTS.md`, `.taskflow`, spec pertinenti in `specs/`, `docs/decisioni.md` e, per un’evolutiva, `docs/retrospettive/README.md` e le schede collegate | Con `SPEC_ENGINE=sdd` (default): `specs/SPEC-NNN/requirements.md` (notazione EARS `R1.AC1` + `Acceptance check:`), `specs/SPEC-NNN/design.md` (5 sezioni), task atomici autonomi in `tasks/SPEC-NNN/T-NNN-NN-*.md` con `covers:` e criteri osservabili; verifica con `task.sh validate-spec SPEC-NNN [--json]` e `task.sh trace SPEC-NNN`. Prima del freeze collega ogni lezione pertinente a un criterio, al piano di test o a una decisione, citando la scheda e la sua evidenza. |
| Orchestratore | `bash tools/task.sh available`, `list` e `list in-review`, file dei task sotto `tasks/`, referti sotto `reviews/<task>/` e decisioni versionate | Ricostruisci dipendenze, prenotazioni, consegne e giri consumati. Prepara il brief, registra consegna e referto sul ramo base e integra lo SHA approvato. |
| Worker | Brief, spec congelata, file del task e worktree assegnata; gate preliminare obbligatorio di fattibilità build/test nell’ambiente corrente | Commit sul ramo del task, SHA completo pubblicato, esito delle prove mirate e verifiche rinviate al blocco (oppure segnalazione immediata del blocco se build/test non sono eseguibili). |
| Revisore | Brief, spec congelata, file del task, diff e worktree separata allo SHA consegnato | Referto JSON per criterio con evidenze indipendenti. Il profilo `agents/reviewer.md` nel sorgente della skill descrive la sequenza di verifica. |

Un progetto appena installato non ha `docs/decisioni.md` né `docs/retrospettive/`:
se mancano, saltali, non crearli di tua iniziativa e registra l’assenza nel brief
dell’evolutiva. Li crea una persona, o `bash tools/task.sh retro SPEC-NNN`
quando prepara la prima retrospettiva.
Se un progetto nuovo è ancora privo di retrospettive, registralo nel brief
dell’evolutiva. L’approvazione delle fasi SDD (`task.sh approve-phase SPEC-NNN requirements|design|tasks`,
che richiede un’identità persona senza `/agente`), il freeze (con eventuale bypass
`--skip-sdd-check "<motivo>"`), la decisione su un giro oltre il budget, la verifica
manuale con autorizzazione a merge/push quando è attivo `REQUIRE_HUMAN_TEST=1`
e il merge su `main` spettano a una persona abilitata. Un profilo di ruolo descrive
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
Specifica esterna collegata (external_spec / external_id di spec e task, se presenti):
Criteri (ID, comportamento atteso, evidenza richiesta):
Verifiche del task (criterio, comando, ambiente, risultato atteso):
Verifiche di blocco (ID del task dedicato, comando o pipeline, stato):
Retrospettive pertinenti (scheda e criterio, prova o decisione aggiornata):
Esito del passaggio e prossimo passo:
```

L’orchestratore può compilare file, criteri, ramo e collegamento con
`bash tools/task.sh brief T-NNN-NN [worker|revisore]`.
In modalità `SPEC_ENGINE=sdd`, `brief` include automaticamente i percorsi
`specs/SPEC-NNN/requirements.md` e `specs/SPEC-NNN/design.md`, gli AC dichiarati
in `covers:` con testo EARS e `Acceptance check:` e i comandi di verifica.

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

## Preparare la retrospettiva del giro

Quando una spec si chiude (`finish` dell’ultimo task: stato `done`, oppure
`ready` su una corsia futura), il flusso genera automaticamente la bozza
in `docs/retrospettive/SPEC-NNN.md` (includendo il riepilogo di tracciabilità
`task.sh trace SPEC-NNN` per le spec SDD) e aggiorna l’indice
`docs/retrospettive/README.md`, senza comandi in più. L’operazione è
idempotente e non sovrascrive una scheda già rivista a mano. Finché una
persona non conferma o scarta le proposte registrandole in
`docs/decisioni.md`, la postazione mostra `retrospettiva da rivedere: SPEC-NNN`
tra le *decisioni*.

Puoi comunque eseguire `bash tools/task.sh retro SPEC-NNN` a mano per
rigenerare la bozza, `--metrics` per leggere i tempi in TSV e
`--pilot <file TSV>` per aggiungere le misure del client.
La bozza cita i preflight falliti, le categorie di revisione e i passi
manuali ripetuti. In ogni rilievo del referto, il revisore aggiunge
`categoria=nome` al campo `evidence`. La stessa categoria aiuta a
raggruppare descrizioni diverse dello stesso problema. Registra i passi
manuali con `manuale=nome` nel log o nelle note del task. I candidati propongono prima il riuso di risorse pertinenti.
Registra una decisione in `docs/decisioni.md` (se il file manca, crealo con un
titolo e una riga di spiegazione) citando il riferimento
riportato nella bozza. Per conservare una scheda curata a mano rimuovi il
commento iniziale che la identifica come bozza generata.

### Squadra multi-client, variante a un solo client e modelli

I preset `--team kmp|godot|web|generic` configurano una squadra multi-client
come standard. Chi usa un solo abbonamento può installare la variante
`bash /percorso/agentic-dev-workflow/install.sh --agentic --team <stack> --client claude /percorso/progetto`:
tutti i membri usano `claude` con modello calibrato per ruolo (forte per
specialista e revisore, medio `base, forte` per i worker, leggero solo `base`
per i task meccanici), così i modelli più costosi si riservano ad analisi,
scomposizione e revisione. Anche con un solo client, il revisore usa sempre
un’identità distinta dall’owner e una sessione nuova per ogni giro.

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
   `bash tools/task.sh worktree <task>` apre `../<repo>.worktrees/<task>`.
   Per usare un’altra cartella, passa il percorso dopo l’ID. Fornisce al worker il brief
   con SHA di partenza e file autorizzati. **Avvia sempre il worker (e successivamente il
   revisore) come subagente asincrono (`subagent` con `async: true` / `pi-subagents`)
   oppure tramite sessione Herdr dedicata (`tools/task-herdr.sh`)**: la finestra di
   conversazione principale deve restare **sempre libera** per dare riscontro immediato
   all’utente senza finire in coda. Per ogni task apre una sessione nuova.
2. Nella worktree, **prima di scrivere codice o consumare token**, il worker esegue
   il **check iniziale unico (front-load di permessi e verifiche)**: verifica
   `preflight`/`requires`, che build e suite di test richieste siano effettivamente
   eseguibili nell’ambiente corrente, la policy dei rami / `REQUIRE_HUMAN_TEST` ed
   eventuali ambiguità bloccanti della spec. Se manca la toolchain, un permesso o un
   prerequisito bloccante (es. Xcode non aggiornato), si ferma subito all’inizio e
   raccoglie in un colpo solo ciò che serve senza modificare file.
   **Autonomia fino al termine (post-claim)**: una volta che la spec è congelata e
   il check iniziale del task è superato, il flusso procede **in piena autonomia senza
   chiedere conferme intermedie all’utente** su implementazione, esecuzione test,
   commit dei file autorizzati, `bash tools/task.sh submit <task>`, `deliver`,
   revisione indipendente, eventuali giri di correzione su `changes-requested`
   (entro il budget giri) e `finish` (quando `REQUIRE_HUMAN_TEST=0`). Le uniche
   interruzioni ammesse durante il task sono: blocco tecnico/toolchain non risolvibile,
   ambiguità reale di requisito, esaurimento del budget di revisione
   (`authorize-review`) oppure il gate umano finale (`REQUIRE_HUMAN_TEST=1`).
   Restituisce SHA completo e nota. I metadati in `specs/`, `tasks/` e
   `.taskflow` si gestiscono dal ramo di integrazione.
3. Dal ramo base l’orchestratore registra la consegna e libera lo slot del worker.

   ```bash
   bash tools/task.sh deliver <task> <SHA> <owner> "Comandi eseguiti ed esiti"
   ```

4. L’orchestratore prepara una nuova sessione di revisione in un checkout separato
   allo SHA esatto e dà al revisore un’identità distinta dall’owner. Il revisore
   consulta spec, criteri e diff dalla base indicata, leggendo per intero i file
   modificati e ispezionando tutti gli helper, classi base ed extension chiamati
   anche sulle righe non toccate dal diff. Riesegue le prove pertinenti
   in uno spazio di verifica temporaneo con il sorgente in sola lettura.
   Restituisce il referto, indicando per ogni criterio `passato`, `fallito` o
   `non verificabile`, con comando ed esito, evidenza osservata o motivo del blocco;
   sui criteri UI dichiara esplicitamente se la verifica è stata solo statica/build
   oppure eseguita anche a runtime.
   Usa gli ID esistenti, oppure `AC-1`, `AC-2` e così via nell’ordine dei criteri
   per i task storici privi di ID. Usa lo schema `review-report.schema.json`
   nel progetto installato oppure `scaffold/common/review-report.schema.json`
   nel repository della skill. Il referto contiene `task`, `round`, `sha`, `reviewer`,
   `criteria` (con `id`, `outcome`, `evidence`), l’array opzionale `quality_findings`
   (oggetti con `severity` in `blocking|advisory`, `category` in
   `qualita|complessita|duplicazione|dead-code|architettura`, `location` `file[:righe]`
   ed `evidence`) e `verdict`.
   **Gate di qualità del codice**: sul perimetro del diff verifica sempre
   (1) proporzionalità e semplicità (niente flag mutabili sparsi, stati/coroutine
   ridondanti o astrazioni inutili), (2) nessuna duplicazione introdotta,
   (3) nessun dead code, (4) coerenza del modello di stato e dell’architettura
   locale (unica fonte di verità, niente mix reattivo/imperativo incoerente).
   Usa `severity: "blocking"` solo per rilievi concreti introdotti dal diff del task
   e `severity: "advisory"` per suggerimenti opzionali o debito preesistente fuori
   scope (mai bloccare su codice non toccato dal task).
   Usa `approve` solo se tutti i criteri sono `passato` **e** non esistono
   `quality_findings` con `severity: "blocking"`; altrimenti usa `changes`
   (anche quando tutti gli `AC-*` funzionali sono `passato` ma esiste almeno un
   rilievo di qualità `blocking`).
5. L’orchestratore importa il referto dal ramo base con
   `bash tools/task.sh review <task> --report <file-json>`.
   Se il task è `changes-requested`, una correzione richiede un nuovo `claim`
   e una nuova consegna. A budget esaurito, serve una decisione umana da
   registrare con `authorize-review <task> "decisione"`.
6. **Separazione tra deliver + review (agente) e verifica manuale + merge/push (umano)**:
   con `REQUIRE_HUMAN_TEST=1` in `.taskflow`, l’agente si ferma dopo
   *deliver + review* (consegna, revisione indipendente e registrazione del referto
   approvato). La **verifica manuale** e l’**autorizzazione a merge/push** spettano
   all’umano: prima dell’integrazione, una persona verifica il risultato e registra
   la conferma sul commit approvato con
   `bash tools/task.sh confirm-test <task> [nota]` (o dal pulsante dedicato in
   postazione). Solo dopo questa conferma — oppure quando `REQUIRE_HUMAN_TEST=0` —
   l’orchestratore integra sul ramo base con `bash tools/task.sh finish <task>`,
   con l’identità dell’owner richiesta dal comando. Il bypass
   `bash tools/task.sh finish <task> --skip-human-test "<motivo>"` è consentito
   **solo su istruzione esplicita dell’utente** e viene registrato nel log del task.
   Se la punta del ramo è cambiata dopo l’approvazione, prepara una nuova consegna
   e revisione (e una nuova conferma del test manuale se richiesta).
   A integrazione riuscita, `finish` rimuove la worktree locale del task se è
   pulita e accessibile. Se contiene modifiche o file locali, stampa il percorso
   e la conserva. Esegui `git worktree prune` solo dalla macchina che vede
   i percorsi effettivi delle worktree.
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

## Tre configurazioni: mono-repo, ramo protetto e hub con fratelli

Con `AGENTIC=1`, `.taskflow` sceglie dove vive lo stato del flusso e come si integra il codice (SPEC-015):

1. **Mono-repo (default):** stato e codice sullo stesso repo; `claim`, `deliver`, `review` e `finish` scrivono su `BASE_BRANCH` (`develop`).
2. **Ramo base protetto (`STATE_BRANCH` + `FINISH_MODE=pr`):** se `develop` accetta solo PR approvate, lo stato del flusso vive su `STATE_BRANCH` (es. `taskflow/state`, creato al primo comando di stato) e `finish` pubblica il ramo `integra/<ID>`, apre la PR via `gh`/`glab` e porta il task in `integrating`. A PR unita, `bash tools/task.sh sync` (o `board`/`block-check`) chiude il task in `done` sul ramo di stato e rimuove la worktree.
   ```bash
   # .taskflow (ramo base protetto)
   BASE_BRANCH=develop
   STATE_BRANCH=taskflow/state
   FINISH_MODE=pr
   PUSH=1
   BRANCHES=1
   AGENTIC=1
   ```
3. **Hub con repository fratelli (`REPOS`):** spec, task, referti e postazione stanno nell'hub; il codice sta nei repo dichiarati in `REPOS`. Ogni task dichiara `repo: <nome>` (`new-task --repo <nome|hub>` lo scrive alla creazione; una spec con `repo: hub` vale per i task dell'hub); `worktree` apre il checkout del fratello e dalla worktree si invoca sempre `tools/task.sh` dell'hub. Per integrare su `main`/`master` occorre `FINISH_MODE_<nome>=pr`.
   ```bash
   # .taskflow (hub + fratelli)
   BASE_BRANCH=develop
   AGENTIC=1
   REPOS="mobile=../app-mobile web=git@github.com:org/web.git"
   BASE_BRANCH_mobile=main
   FINISH_MODE_mobile=pr
   ```

Vedi anche la guida in [`WORKFLOW.md`](WORKFLOW.md#tre-configurazioni-dove-vive-lo-stato-e-dove-si-integra-il-codice) e il [collaudo reale](docs/collaudi/SPEC-015.md) nel repository della skill.

## Adottare il flusso in un progetto esistente

Il default non cambia: ogni adattamento è una riga o un file esplicito, e `bash tools/task.sh check` lo controlla.
Gli esempi sono stati eseguiti su un progetto di prova con `install.sh` di questa versione. `install.sh` sta nel repo
del flusso, non nel progetto: nei comandi sotto `/percorso/agentic-dev-workflow/install.sh` è il suo percorso, e il
progetto da adottare è la cartella corrente (`.`).

### Hook già configurati

`install.sh` legge `core.hooksPath` prima di cambiarlo. Se è vuoto o già `tools/hooks`, lo imposta. Se punta altrove
(`.githooks`, Husky, Lefthook…) non lo tocca e stampa la riga da aggiungere al pre-commit esistente:

```bash
bash /percorso/agentic-dev-workflow/install.sh --ci none .
# ⚠ core.hooksPath è già ".githooks": non lo cambio, per non disattivare i hook esistenti.
#   Aggiungi questa riga al pre-commit già in uso in .githooks:
#     bash tools/hooks/pre-commit || exit $?
#   Oppure rilancia con --hooks-path tools/hooks per forzare il cambio.
```

Per forzare il cambio, con una scelta esplicita: `bash /percorso/agentic-dev-workflow/install.sh --hooks-path tools/hooks .`.
Il percorso degli hook sta in `git config core.hooksPath`, non in `.taskflow`.

### Convenzioni dei rami

In `.taskflow` la riga `BRANCH_TEMPLATE` decide il nome del ramo al claim. Segnaposto: `{prefix}`, `{id}`, `{slug}`,
`{spec}`, `{date}`. Il default è `{prefix}{id}-{slug}`. Il template deve contenere `{id}` o `{slug}`, altrimenti `check`
lo rifiuta.

```bash
# .taskflow
BRANCH_TEMPLATE='feat/{id}-{slug}'
```

Con questa riga, `bash tools/task.sh claim T-000-01` crea `feat/T-000-01-checkout-carta`. Il task ritrova il suo ramo dal
campo `branch:` del file del task, non dal nome del ramo.

Il ramo di release si sceglie con l'installer, che lo scrive nella CI:
`bash /percorso/agentic-dev-workflow/install.sh --ci github --release-branch master .` fa partire la CI su
`[develop, master]`. Senza l'opzione, il nome viene da `origin/HEAD`, poi da `main` o `master` se esistono.

### Client aggiuntivi

I client noti sono `claude`, `codex`, `cursor` e `grok`, nella mappa `tools/clients.sh`. Un client del progetto va in
`tools/clients.local.sh`, che `install.sh --update` non tocca mai. Ogni voce ha nome, comando, flag del modello, modo del
prompt (oggi solo `arg`) e, facoltativo, un comando di ripiego:

```bash
# tools/clients.local.sh
client_define aider aider-cli --model arg
```

L'esempio usa `aider-cli` come comando fittizio: sostituiscilo con il comando reale del client. Poi il nome va in `team.tsv`
nella colonna `client` della riga del membro, oppure si passa come agente:

```bash
bash tools/task-herdr.sh "$PWD" revisore --member revisore --brief brief.txt --direct
bash tools/avvia.sh --ruolo revisore --agente aider --direct --brief brief.txt
```

`task.sh check` rifiuta un client assente dalla mappa e indica dove aggiungerlo. `-` o vuoto significa nessun client agente.
Il launcher passa il nome del client a Herdr con `--kind`: Herdr deve riconoscerlo. Prova prima con `--direct`.
Il profilo di ruolo non viene generato dal launcher. Per Claude Code e Codex i profili stanno in `.claude/agents/` e
`.codex/agents/`, se lo stack li installa; per un altro client va scritto nel formato di quel client.

### Motore delle specifiche (`SPEC_ENGINE=sdd|walden|legacy`) e adapter Walden

- **Default nuovi progetti (`SPEC_ENGINE=sdd`):** Spec-Driven Development nativo in puro Markdown + Git, senza
  dipendenze esterne. `new-spec` crea il manifest `specs/SPEC-NNN-<slug>.md`, `specs/SPEC-NNN/requirements.md`
  (notazione EARS con ID `R1.AC1` e `Acceptance check:`) e `specs/SPEC-NNN/design.md`. I task restano integralmente
  **task atomici autonomi** (`tasks/SPEC-NNN/T-NNN-NN-*.md` con `--covers "R1.AC1, R1.AC2"`, claim Git, worktree,
  revisione indipendente e `finish`). Prima del freeze si esegue `task.sh validate-spec SPEC-NNN [--json]` e una
  persona approva le fasi con `task.sh approve-phase SPEC-NNN requirements|design|tasks`; `freeze` verifica
  validazione, fasi approvate e copertura AC (bypass `--skip-sdd-check "<motivo>"`). La matrice completa è sempre
  leggibile con `task.sh trace SPEC-NNN [--json|--markdown]`.
- **Adapter opzionale Walden (`SPEC_ENGINE=walden` o `new-spec --walden-feature <slug>`):** per chi usa già la CLI
  `walden` (`>= v0.10.4`), rilevata dalla sonda `tools/probes/walden.sh`. `new-spec` collega `.walden/specs/<slug>/`,
  `task.sh sync-walden-tasks SPEC-NNN` importa in modo idempotente i leaf task di Walden in task autonomi Taskflow
  (oppure `new-task --walden-task <leaf-id>`), `freeze` valida via `walden status --json` + `walden validate --all --json`
  (`--skip-walden-check "<motivo>"`), e `finish` aggiorna/verifica le evidenze tramite CLI Walden. La CLI `walden`
  **non viene mai installata o scaricata automaticamente** e i file sotto `.walden/` **non vanno mai modificati a mano**.
- **Fallback `SPEC_ENGINE=legacy`:** progetti esistenti privi di `SPEC_ENGINE` restano in modalità `legacy` senza
  migrazioni forzate; `install.sh --upgrade` mantiene `legacy` e propone l’attivazione opt-in di `sdd` (o `walden`).

### Spec esterne collegate

Spec e task accettano due campi facoltativi nel front matter, `external_spec` (percorso o URL della fonte) ed
`external_id`. Li scrivi nella spec del flusso e nel task del flusso, non nella fonte esterna: il flusso non copia né
modifica la fonte. Esempio nella spec `SPEC-000` e nel task `T-000-01`, con un ID proprio per il task:

```yaml
# specs/SPEC-000-pagamenti.md
external_spec: .walden/specs/pagamenti.md
external_id: WAL-12

# tasks/SPEC-000/T-000-01-checkout-carta.md
external_id: WAL-12-b
```

Il brief mostra i collegamenti della spec e del task:

```bash
bash tools/task.sh brief T-000-01 worker
# Specifica esterna della spec: WAL-12 .walden/specs/pagamenti.md
# Specifica esterna del task: WAL-12-b
```

### CLAUDE.md

Con `--no-claude-md`, `install.sh` non crea né modifica `CLAUDE.md`, per chi non usa Claude Code. Un `AGENTS.md` esistente
riceve comunque la sezione del flusso, una sola volta: `bash /percorso/agentic-dev-workflow/install.sh --no-claude-md .`.

### Verifica dell'adozione

```bash
bash tools/task.sh check    # validazioni, anche team.tsv e BRANCH_TEMPLATE
bash tools/task.sh mine     # i tuoi task in corso
```
~~~~

### `AGENTS.md`
```markdown
# Flusso di sviluppo

Leggi [WORKFLOW.md](WORKFLOW.md) e la configurazione in `.taskflow`. Se `AGENTIC=1`,
usa il [flusso agentico](AGENTIC.md) e applica il ruolo assegnato dall'orchestratore.
Prima di modificare codice, verifica task, spec congelata e worktree. Registra
consegne e verdetti con gli strumenti del repository.

Il motore predefinito delle specifiche per i nuovi progetti è **Spec-Driven Development
nativo** (`SPEC_ENGINE=sdd`, puro Markdown + Git, zero dipendenze esterne): ogni spec
usa `specs/SPEC-NNN/requirements.md` (notazione EARS `R1.AC1` + `Acceptance check:`) e
`specs/SPEC-NNN/design.md`, validati con `bash tools/task.sh validate-spec SPEC-NNN [--json]`
e sigillati per fase da una persona con `bash tools/task.sh approve-phase SPEC-NNN requirements|design|tasks`
prima di `freeze` (bypass esplicito `--skip-sdd-check "<motivo>"`). I task restano
**task atomici autonomi** (`tasks/SPEC-NNN/T-NNN-NN-*.md`) con `covers:` tracciati via
`bash tools/task.sh trace SPEC-NNN [--json|--markdown]`. In alternativa sono supportati
l'**adapter opzionale Walden** (`SPEC_ENGINE=walden` o `--walden-feature <slug>`,
`sync-walden-tasks`, `new-task --walden-task`, sonda `tools/probes/walden.sh`: CLI mai
installata automaticamente e file `.walden/` mai modificati a mano) e il fallback
`SPEC_ENGINE=legacy` (default retrocompatibile sui progetti esistenti, anche in `--upgrade` opt-in).

Per riprendere una fase agentica, usa la sezione del tuo ruolo e il brief
portabile in [AGENTIC.md](AGENTIC.md). Verifica task, checkout, SHA e prove
assegnate dai file versionati e dal registro Git. Quando prepari un’evolutiva,
parti dall’indice in `docs/retrospettive/README.md` e collega le lezioni
pertinenti a criteri, test o decisioni.

Quando in `.taskflow` è attivo `REQUIRE_HUMAN_TEST=1`, le responsabilità sono
separate: l'agente esegue *deliver + review* (implementazione, consegna e
revisione indipendente), mentre la *verifica manuale* e l'*autorizzazione a
merge/push* spettano all'umano tramite `bash tools/task.sh confirm-test <task>`
prima di `finish`. Il bypass `--skip-human-test` è consentito solo su istruzione
esplicita dell'utente.

**Delega sempre a subagenti asincroni (o Herdr) — finestra principale sempre libera:**
quando prendi in carico un task (implementazione, revisione o analisi), avvia **sempre**
un subagente asincrono (`subagent` con `async: true` / `pi-subagents`) oppure una
sessione dedicata con **Herdr** (`tools/task-herdr.sh`) nella worktree del task. Non
eseguire lavori lunghi nella finestra di conversazione principale: la sessione principale
deve restare **sempre libera e reattiva** affinché eventuali riscontri o richieste
immediate dell'utente non finiscano mai in coda.

**Autonomia del task dopo il check iniziale:** una volta approvata e congelata la
spec e preso in carico un task, concentra tutti i check e gli eventuali permessi o
chiarimenti bloccanti **all'inizio** (preflight, fattibilità build/test, policy rami);
superato il check iniziale, conduci il task in autonomia fino al termine senza
richieste intermedie all'utente (fermandoti solo per blocchi reali, escalation a
budget esaurito o gate finale `REQUIRE_HUMAN_TEST=1`).
```

### `CLAUDE.md (generico)`
```markdown
# Istruzioni per agenti AI (Claude Code, ecc.)

Il flusso di lavoro è in `WORKFLOW.md` ed è vincolante anche per te.
Con `AGENTIC=1` in `.taskflow`, segui le istruzioni di `AGENTIC.md` per il tuo ruolo.
**Regola obbligatoria (subagenti asincroni):** per ogni task preso in carico (implementazione, revisione o analisi) fai partire **sempre** un nuovo **subagente asincrono** (`async: true` / `pi-subagents`) oppure una sessione dedicata **Herdr** (`tools/task-herdr.sh`) nella worktree del task. La finestra di conversazione principale deve rimanere **sempre libera** così che eventuali riscontri immediati dell'utente non vadano mai in coda.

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
**Regola obbligatoria (subagenti asincroni):** per ogni task preso in carico (implementazione, revisione o analisi) fai partire **sempre** un nuovo **subagente asincrono** (`async: true` / `pi-subagents`) oppure una sessione dedicata **Herdr** (`tools/task-herdr.sh`) nella worktree del task. La finestra di conversazione principale deve rimanere **sempre libera** così che eventuali riscontri immediati dell'utente non vadano mai in coda.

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
