#!/usr/bin/env bash
# Avvia una nuova sessione in un checkout già preparato da Taskflow o Git.
set -euo pipefail

die() { printf '✗ %s\n' "$*" >&2; exit 1; }
usage() {
  printf '%s\n' 'Uso: task-herdr.sh <checkout> <nome-sessione> codex|claude|cursor|grok [prompt | --brief <file>] [--model <modello>] [--direct]'
}
if [ "${1:-}" = --help ]; then usage; exit 0; fi
if [ "$#" -lt 3 ]; then usage >&2; exit 1; fi

CHECKOUT="$(cd -- "$1" && pwd -P)" || die "Checkout non disponibile: $1"
NAME="$2"; KIND="$3"; shift 3
case "$KIND" in
  codex|claude) CLIENT="$KIND"; MODEL_FLAG=--model ;;
  cursor) CLIENT=cursor-agent; MODEL_FLAG=--model ;;
  grok) CLIENT=grok; MODEL_FLAG=-m ;;
  *) die "Agente sconosciuto: $KIND" ;;
esac
[[ "$NAME" =~ ^[a-z][a-z0-9_-]{0,31}$ ]] || die 'Usa un nome minuscolo di 1–32 caratteri, iniziando con una lettera.'
[ "$(git -C "$CHECKOUT" rev-parse --is-inside-work-tree 2>/dev/null)" = true ] || die "Serve un checkout Git: $CHECKOUT"

MODE=herdr; MODEL=""; PROMPT=""; PROMPT_SET=0
while [ "$#" -gt 0 ]; do
  case "$1" in
    --direct) MODE=direct; shift ;;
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
