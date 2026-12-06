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
# TASKFLOW_ME=<nome> distingue gli owner quando condividono la stessa identità git.
set -euo pipefail

ROOT="$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "✗ Non sei in un repository git" >&2; exit 1; }
cd "$ROOT"

BASE_BRANCH=develop; REMOTE=origin; BRANCH_PREFIX=task/; PUSH=1; BRANCHES=1; AGENTIC=0; MAX_WORKERS=2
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
      trap '[ "$BASH_SUBSHELL" -ne 0 ] || rmdir "$LOCKDIR" 2>/dev/null || true' EXIT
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
  lock
  if [ "$PUSH" = 0 ]; then
    files="$($apply)" || exit 1
    # shellcheck disable=SC2086
    commit_transition "$msg" $files
    return 0
  fi
  for try in 1 2 3; do
    sync_base
    files="$($apply)" || exit 1
    # shellcheck disable=SC2086
    commit_transition "$msg" $files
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
  if [ "$AGENTIC" = 1 ]; then require_worker_slot || return 1; fi
  fm_set "$tf" status in-progress; fm_set "$tf" owner "$(me)"; fm_set "$tf" claimed_at "$(now)"
  fm_set "$tf" branch "$BRANCH_PREFIX$(basename "$tf" .md)"
  if [ "$AGENTIC" = 1 ]; then fm_set "$tf" approved_commit ""; fi
  log_line "$tf" "claim${st:+ (era $st)}"
  echo "$tf"
}
cmd_claim() {
  ID="${1:-}"; [ -n "$ID" ] || die "Uso: task.sh claim T-NNN-NN [--no-branch]"
  # Anche il controllo dell'indice va serializzato con il commit del collega.
  lock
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
  local tf="$1" id="$2" expected_branch="${3:-}" st owner br tmp; tmp="$(mktemp)"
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
  [ "$st" = in-progress ] || die "$id non è in-progress (stato: $st): niente da chiudere o sospendere."
  [ "$owner" = "$(me)" ] || [ "${FORCE:-0}" = 1 ] || die "$id è di $owner, non tuo. Usa --force solo se concordato."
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
cmd_worktree() {
  require_agentic
  local id="${1:-}" path="${2:-}" tf br published=""
  [ -n "$id" ] && [ -n "$path" ] || die "Uso: task.sh worktree T-NNN-NN <percorso>"
  lock; require_base; require_clean; sync_base
  tf="$(task_file "$id")"; _assert_mine "$tf" "$id"; br="$(fm_get "$tf" branch)"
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
    git worktree add -b "$br" "$path" HEAD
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
  lock; require_base; require_clean
  transact "task($ID): review $VERDICT" _review_apply
  ok "$ID: revisione $VERDICT registrata."
}
_finish_agentic() {
  local tf sf br approved start tip paths try
  ID="${1:-}"; [ -n "$ID" ] && [ "$#" = 1 ] || die "Uso: task.sh finish T-NNN-NN (dal ramo base)"
  lock; require_base; require_clean
  for try in 1 2 3; do
    sync_base
    tf="$(task_file "$ID")"; _assert_mine "$tf" "$ID"
    approved="$(fm_get "$tf" approved_commit)"
    [ -n "$approved" ] || die "$ID è in attesa di revisione positiva."
    br="$(fm_get "$tf" branch)"
    if [ "$PUSH" = 0 ]; then
      tip="$(published_commit "$br")"
    else
      git fetch -q "$REMOTE" "refs/heads/$br:refs/remotes/$REMOTE/$br"
      tip="$(git rev-parse "refs/remotes/$REMOTE/$br")"
    fi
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
  check [--staged | --against <ref>]    validazioni (hook e CI)
  install-hooks                         attiva il pre-commit del repo

Modalità agentica (AGENTIC=1):
  worktree T-NNN-NN <percorso>          apre il task prenotato in un checkout separato
  submit [T-NNN-NN]                     consegna il commit dalla worktree (push se PUSH=1)
  review T-NNN-NN <SHA> approve|changes "verifiche o rilievi"   registra il verdetto dal ramo base
  pause T-NNN-NN "motivo"               dal ramo base, dopo submit
  finish T-NNN-NN                       dal ramo base, integra il commit approvato

Modalità (.taskflow): PUSH=$PUSH BRANCHES=$BRANCHES AGENTIC=$AGENTIC MAX_WORKERS=$MAX_WORKERS
Owner: \$TASKFLOW_ME oppure git user.name
EOF
}

cmd="${1:-help}"; shift || true
validate_worker_cap
if [ "$AGENTIC" = 1 ]; then
  [ "$BRANCHES" = 1 ] || die "AGENTIC=1 richiede BRANCHES=1."
  case "$PUSH" in 0|1) ;; *) die "AGENTIC=1 richiede PUSH=0 o PUSH=1." ;; esac
fi
case "$cmd" in
  new-spec) cmd_new_spec "$@";; new-task) cmd_new_task "$@";; freeze) cmd_freeze "$@";;
  claim) cmd_claim "$@";; finish) cmd_finish "$@";; pause) cmd_pause "$@";; release) cmd_release "$@";; list) cmd_list "$@";; available) cmd_available;;
  worktree) cmd_worktree "$@";; submit) cmd_submit "$@";; review) cmd_review "$@";;
  mine) cmd_mine;; check) cmd_check "$@";; install-hooks) cmd_install_hooks;; *) usage;;
esac
