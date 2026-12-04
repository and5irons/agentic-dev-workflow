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
