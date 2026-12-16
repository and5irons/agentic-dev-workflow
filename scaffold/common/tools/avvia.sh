#!/usr/bin/env bash
# Avvia e controlla la postazione locale dalla cartella del progetto.
set -euo pipefail

die() { printf '✗ %s\n' "$*" >&2; exit 1; }
usage() {
  printf '%s\n' 'Uso: avvia.sh [--port N] [--every N] [--allow-freeze | --readonly] [cartella ...] | avvia.sh [--port N] --stato|--stop'
  printf '%s\n' '     avvia.sh [--port N] [--every N] [cartella ...] --ruolo <nome> {--member <membro> | --agente <client> [--model <modello>]} [--brief <file>] [--direct] [--checkout <cartella>]'
}

mode=start
port=4790
every=15
policy=""
folders=()
role=""; agent=""; role_args=(); checkout=""
while [ "$#" -gt 0 ]; do
  case "$1" in
    --help|-h) usage; exit 0 ;;
    --stato|--stop)
      [ "$mode" = start ] || die "Scegli una sola azione."
      mode="$1" ;;
    --allow-freeze|--readonly)
      [ -z "$policy" ] || die "Scegli una sola modalità tra --allow-freeze e --readonly."
      policy="$1" ;;
    --port)
      [ "$#" -ge 2 ] || die "Manca la porta."
      port="$2"; shift ;;
    --every)
      [ "$#" -ge 2 ] || die "Manca il valore di --every."
      every="$2"; shift ;;
    --ruolo|--member|--agente|--model|--brief|--checkout)
      [ "$#" -ge 2 ] && [ -n "$2" ] && [[ "$2" != --* ]] || die "Manca il valore di $1."
      case "$1" in
        --ruolo) role="$2" ;;
        --checkout) checkout="$2" ;;
        --agente) agent="$2" ;;
        *) role_args+=("$1" "$2") ;;
      esac
      shift ;;
    --direct) role_args+=(--direct) ;;
    --) shift; for folder in "$@"; do folders+=("$folder"); done; break ;;
    -*) usage >&2; die "Opzione sconosciuta: $1" ;;
    *) folders+=("$1") ;;
  esac
  shift
done
[[ "$port" =~ ^[0-9]{1,5}$ ]] || die "Porta non valida."
port=$((10#$port))
[ "$port" -le 65535 ] || die "Porta non valida."
[[ "$every" =~ ^[0-9]{1,4}$ ]] || die "--every deve essere un intero tra 1 e 3600."
every=$((10#$every))
[ "$every" -ge 1 ] && [ "$every" -le 3600 ] || die "--every deve essere un intero tra 1 e 3600."
if [ -n "$role" ]; then
  [ "$mode" = start ] || die "--ruolo non si usa con $mode."
  [ -n "$agent" ] || [[ " ${role_args[*]-} " == *" --member "* ]] || die "Con --ruolo indica --member oppure --agente."
elif [ "${#role_args[@]}" -gt 0 ] || [ -n "$agent$checkout" ]; then
  die "Queste opzioni servono con --ruolo."
fi

command -v git >/dev/null || die "Serve Git."
root="$(git rev-parse --show-toplevel 2>/dev/null)" || die "Avvia il comando da un repository Git."
common="$(git rev-parse --git-common-dir)"
common="$(cd "$common" && pwd -P)"
state="$common/taskflow-board/$port"
log="$state/board.log"
pid_file="$state/pid"
signature_file="$state/process"
url_file="$state/url"
policy_file="$state/policy"
every_file="$state/every"

# Abbina PID, data di avvio e comando. Un PID riciclato non identifica la postazione.
process_signature() { LC_ALL=C ps -ww -p "$1" -o lstart= -o command=; }
# Rileva best-effort PID e comando del processo in ascolto su una porta TCP locale.
port_owner_info() {
  local p="$1" info=""
  if command -v lsof >/dev/null 2>&1; then
    info="$(lsof -nP -iTCP:"$p" -sTCP:LISTEN 2>/dev/null | awk 'NR==2 {print "PID " $2 " (" $1 ")"}' || true)"
  fi
  if [ -z "$info" ] && command -v ss >/dev/null 2>&1; then
    info="$(ss -ltnp "sport = :$p" 2>/dev/null | awk 'NR>1 && out=="" && $NF ~ /pid=/ {
      line = $NF; cmd = ""; pid = ""
      if (match(line, /"[^"]+"/)) cmd = substr(line, RSTART+1, RLENGTH-2)
      if (match(line, /pid=[0-9]+/)) pid = substr(line, RSTART+4, RLENGTH-4)
      if (pid != "") out = (cmd != "" ? "PID " pid " (" cmd ")" : "PID " pid)
    } END { if (out != "") print out }' || true)"
  fi
  printf '%s' "$info"
}
read_running() {
  [ -s "$pid_file" ] && [ -s "$signature_file" ] && [ -s "$url_file" ] || return 1
  read -r pid < "$pid_file" || return 1
  [[ "$pid" =~ ^[1-9][0-9]*$ ]] || return 1
  [ "$(process_signature "$pid" 2>/dev/null)" = "$(cat "$signature_file")" ] || return 1
  read -r url < "$url_file"
}

if [ "$mode" = --stato ]; then
  if read_running; then printf 'Postazione attiva: %s\n' "$url"
  else printf 'Postazione ferma (porta %s).\n' "$port"; fi
  exit 0
fi

mkdir -p "$state"
locked=0
for ((attempt=0; attempt<50; attempt++)); do
  if mkdir "$state/lock" 2>/dev/null; then locked=1; break; fi
  sleep 0.1
done
[ "$locked" = 1 ] || die "Postazione in aggiornamento. Riprova."
pending_pid=""
release_lock() {
  if [ -n "$pending_pid" ]; then
    kill "$pending_pid" 2>/dev/null || true
    rm -f -- "$pid_file" "$signature_file" "$url_file" "$state/projects" "$policy_file" "$every_file"
  fi
  rmdir "$state/lock"
}
trap release_lock EXIT
trap 'exit 1' HUP INT TERM

if [ "$mode" = --stop ]; then
  if read_running; then
    kill "$pid" || die "Impossibile fermare il processo $pid."
    for ((attempt=0; attempt<50; attempt++)); do
      if ! read_running; then break; fi
      sleep 0.1
    done
    if read_running; then die "La postazione risponde ancora al PID $pid."; fi
    rm -f -- "$pid_file" "$signature_file" "$url_file" "$state/projects" "$policy_file" "$every_file"
    printf 'Postazione fermata.\n'
  else
    printf 'Postazione già ferma.\n'
  fi
  exit 0
fi

command -v python3 >/dev/null || die "Serve Python 3."

check_project() (
  cd "$1"
  [ -f .taskflow ] && [ -f tools/task.sh ] || die "Taskflow manca in $1."
  REMOTE=origin; PUSH=1
  . ./.taskflow
  if [ "$PUSH" = 1 ]; then
    GIT_TERMINAL_PROMPT=0 git ls-remote "$REMOTE" HEAD >/dev/null ||
      die "Remoto $REMOTE irraggiungibile in $1."
  fi
  bash tools/task.sh check
)

[ "${#folders[@]}" -ne 0 ] || folders=("$root")
projects=()
for folder in "${folders[@]}"; do
  project="$(git -C "$folder" rev-parse --show-toplevel)" || die "Repository non valido: $folder."
  project="$(cd "$project" && pwd -P)"
  check_project "$project" || die "Prerequisiti non soddisfatti in $project."
  projects+=("$project")
done

if read_running; then
  cmp -s "$state/projects" <(printf '%s\0' "${projects[@]}") ||
    die "Questa porta mostra altri progetti. Usa --stop o scegli un'altra porta."
  if [ -n "$policy" ]; then
    [ -f "$policy_file" ] && grep -Fxq -- "$policy" "$policy_file" ||
      die "La postazione è già attiva con una modalità diversa. Usa --stop prima di cambiarla."
  fi
  if [ -f "$every_file" ] && ! grep -Fxq -- "$every" "$every_file"; then
    die "La postazione è già attiva sulla porta $port con --every diverso. Fermala con avvia.sh --stop e riavviala."
  fi
else
  board="$root/tools/board-view.py"
  [ -f "$board" ] || die "Aggiorna l'installazione: manca tools/board-view.py."
  effective_policy="${policy:---readonly}"
  rm -f -- "$pid_file" "$signature_file" "$url_file" "$state/projects" "$policy_file" "$every_file"
  : > "$log"
  nohup python3 "$board" --managed-restart "$effective_policy" --port "$port" --every "$every" "${projects[@]}" > "$log" 2>&1 < /dev/null &
  pid=$!
  pending_pid="$pid"
  url=""
  for ((attempt=0; attempt<50; attempt++)); do
    if IFS= read -r url < "$log" && [[ "$url" =~ ^http://127\.0\.0\.1:[0-9]+/$ ]]; then break; fi
    url=""
    kill -0 "$pid" 2>/dev/null || break
    sleep 0.1
  done
  if [ -z "$url" ]; then
    if ! kill -0 "$pid" 2>/dev/null; then
      wait "$pid" 2>/dev/null || true
      pending_pid=""
    fi
    owner=""
    if [ "$port" -gt 0 ]; then
      owner="$(port_owner_info "$port")"
    fi
    if [ "$port" -gt 0 ] && { [ -n "$owner" ] || grep -Eiq 'Address already in use|EADDRINUSE|Errno (48|98)|gi[aà] in uso' "$log" 2>/dev/null; }; then
      next_port=$((port < 65535 ? port + 1 : 4791))
      if [ -n "$owner" ]; then
        printf '✗ Porta %s già occupata da %s.\n' "$port" "$owner" >&2
      else
        printf '✗ Porta %s già occupata (Address already in use).\n' "$port" >&2
      fi
      printf '  Suggerimento: usa un'\''altra porta con --port <N> (es. --port %s) oppure verifica/ferma il processo esistente.\n' "$next_port" >&2
      printf '  Log completo: %s\n' "$log" >&2
      exit 1
    fi
    die "Avvio della postazione fallito. Consulta $log."
  fi
  process_signature "$pid" > "$signature_file" || die "La postazione si è chiusa. Consulta $log."
  printf '%s\n' "$url" > "$url_file"
  printf '%s\0' "${projects[@]}" > "$state/projects"
  printf '%s\n' "$effective_policy" > "$policy_file"
  printf '%s\n' "$every" > "$every_file"
  printf '%s\n' "$pid" > "$pid_file"
  pending_pid=""
fi

release_lock
trap - EXIT
trap - HUP INT TERM

printf 'Postazione: %s\n' "$url"
if [ -z "${SSH_CONNECTION:-}${SSH_TTY:-}" ]; then
  if [ "$(uname -s)" = Darwin ] && command -v open >/dev/null && open "$url"; then
    opened=1
  elif [ -n "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ] && command -v xdg-open >/dev/null && xdg-open "$url"; then
    opened=1
  fi
fi
if [ "${opened:-0}" = 0 ]; then
  actual_port="${url#http://127.0.0.1:}"; actual_port="${actual_port%/}"
  host="$(hostname -f 2>/dev/null || hostname)"
  printf 'Tunnel da un altro computer: ssh -N -L %q %q\n' \
    "$actual_port:127.0.0.1:$actual_port" "$(id -un)@$host"
fi
printf 'Passi successivi: usa bash tools/task.sh available per i task lavorabili e bash tools/task.sh board per le decisioni.\n'
here_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
if [ -f "$here_dir/task.sh" ]; then
  bash "$here_dir/task.sh" check-update || true
fi
if [ -n "$role" ]; then
  launcher="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)/task-herdr.sh"
  [ -f "$launcher" ] || die "Manca task-herdr.sh accanto ad avvia.sh."
  # La postazione è già aperta: il launcher non deve riaprirla.
  exec bash "$launcher" "${checkout:-$root}" "$role" ${agent:+"$agent"} ${role_args[@]+"${role_args[@]}"} --no-board
fi
