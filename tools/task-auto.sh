#!/usr/bin/env bash
# PROTOTIPO: esegue un brief con un modello in modalità non interattiva e decide con una verifica.
# Non tocca task.sh: consegna (deliver) e revisione restano come prima. Compatibile con bash 3.2.
#   task-auto.sh <checkout> --brief <file> --verify "<comando>" [--auto]
#   task-auto.sh --demo [--auto]
#   task-auto.sh --list
# Ordine dei modelli: TASKFLOW_AUTO_MODELS (default: agy grok codex).
# --auto: il modello approva da sé ogni uso degli strumenti (agy in sandbox, grok NO). Senza, le modifiche possono essere negate.
set -u
die() { printf '✗ %s\n' "$*" >&2; exit 2; }

CHECKOUT=""; BRIEF=""; VERIFY=""; AUTO=0; DEMO=0; LIST=0
while [ "$#" -gt 0 ]; do
  case "$1" in
    --brief)  [ "$#" -ge 2 ] || die 'Manca il file dopo --brief'; BRIEF="$2"; shift 2 ;;
    --verify) [ "$#" -ge 2 ] || die 'Manca il comando dopo --verify'; VERIFY="$2"; shift 2 ;;
    --auto)   AUTO=1; shift ;;
    --demo)   DEMO=1; shift ;;
    --list)   LIST=1; shift ;;
    -*)       die "Opzione sconosciuta: $1" ;;
    *)        [ -z "$CHECKOUT" ] || die 'Un solo checkout'; CHECKOUT="$1"; shift ;;
  esac
done

MODELS="${TASKFLOW_AUTO_MODELS:-agy grok codex}"
if [ "$LIST" = 1 ]; then
  for MODEL in $MODELS; do
    if command -v "$MODEL" >/dev/null 2>&1; then
      printf '%s: disponibile\n' "$MODEL"
    else
      printf '%s: mancante\n' "$MODEL"
    fi
  done
  exit 0
fi

if [ "$DEMO" = 1 ]; then
  DIR="$(mktemp -d)" || die 'mktemp fallito'
  CHECKOUT="$DIR/repo"; BRIEF="$DIR/brief.txt"
  git init -q "$CHECKOUT" && git -C "$CHECKOUT" checkout -q -b task/demo &&
    git -C "$CHECKOUT" commit -q --allow-empty -m inizio || die 'Demo non creata'
  echo 'Crea nella cartella corrente il file ciao.txt che contiene solo la parola ciao.' > "$BRIEF"
  VERIFY='grep -qx ciao ciao.txt'
  echo "Demo in $CHECKOUT"
fi

[ -n "$CHECKOUT" ] && [ -r "$BRIEF" ] && [ -n "$VERIFY" ] || die 'Uso: task-auto.sh <checkout> --brief <file> --verify "<comando>" [--auto]'
BRIEF_TEXT="$(cat "$BRIEF")"
cd "$CHECKOUT" 2>/dev/null || die "Checkout non disponibile: $CHECKOUT"
BRANCH="$(git symbolic-ref --short HEAD 2>/dev/null)" || die 'Serve un checkout Git su un ramo'
case "$BRANCH" in task/*) ;; *) die "Lavoro solo su rami task/* (ora: $BRANCH)" ;; esac
[ -z "$(git status --porcelain)" ] || die 'Il checkout ha modifiche non salvate: non parto'

run_model() {
  case "$1" in
    agy)
      command -v agy >/dev/null || return 127
      if [ "$AUTO" = 1 ]; then
        agy --print-timeout 120m --sandbox --dangerously-skip-permissions -p "$BRIEF_TEXT"
      else
        agy --print-timeout 120m -p "$BRIEF_TEXT"
      fi ;;
    grok)
      command -v grok >/dev/null || return 127
      if [ "$AUTO" = 1 ]; then
        grok --no-auto-update --always-approve -p "$BRIEF_TEXT"
      else
        grok --no-auto-update -p "$BRIEF_TEXT"
      fi ;;
    codex)
      command -v codex >/dev/null || return 127
      # Scrive solo nella cartella di lavoro (sandbox di Codex), anche senza --auto.
      codex exec --sandbox workspace-write "$BRIEF_TEXT" </dev/null ;;
    *) echo "Modello non ancora supportato: $1" >&2; return 127 ;;
  esac
}

START="$(git rev-parse HEAD)"
for MODEL in $MODELS; do
  command -v "$MODEL" >/dev/null || { echo "– $MODEL non installato o non nel PATH: salto"; continue; }
  echo "▶ $MODEL"
  run_model "$MODEL"; RC=$?
  if [ "$RC" -ne 0 ]; then
    echo "✗ $MODEL terminato con errore $RC"
  elif [ -z "$(git status --porcelain)" ] && [ "$(git rev-parse HEAD)" = "$START" ]; then
    echo "✗ $MODEL non ha modificato nulla"
  elif bash -c "$VERIFY"; then
    if [ -n "$(git status --porcelain)" ]; then
      git add -A && git commit -q -m "task-auto: lavoro di $MODEL" || die 'Verifica superata ma commit fallito: modifiche lasciate nel checkout'
    fi
    echo "✓ Verifica superata con $MODEL: $(git rev-parse HEAD) pronto per la revisione"
    exit 0
  else
    echo "✗ Verifica fallita con $MODEL"
  fi
  # Il tentativo fallito si conserva, poi si riparte puliti.
  STAMP="$(date +%Y%m%d-%H%M%S)-$MODEL"
  if [ "$(git rev-parse HEAD)" != "$START" ]; then
    git branch "scarti/$STAMP" && git reset -q --hard "$START" || die 'Non riesco a ripristinare i commit'
    echo "  commit conservati in scarti/$STAMP"
  fi
  if [ -n "$(git status --porcelain)" ]; then
    git stash push -q -u -m "scarto $STAMP ($BRANCH)" || die 'Non riesco a mettere da parte le modifiche'
    echo "  modifiche conservate in git stash"
  fi
done
echo '✗ Nessun modello ha superato la verifica: il task passa a Claude.'
exit 1
