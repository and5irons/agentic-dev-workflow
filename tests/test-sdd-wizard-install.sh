#!/usr/bin/env bash
# Suite isolata per SPEC-042 (T-042-05):
# Wizard e install.sh: default SPEC_ENGINE=sdd, opzione walden/legacy,
# sonda walden senza mai installazione automatica, --init-walden e --upgrade opt-in.
# Compatibile con bash 3.2 (macOS).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd -P)"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/test-sdd-wizard-install.XXXXXXXX")"
trap 'rm -rf "$TMP"' EXIT

export GIT_TERMINAL_PROMPT=0
export TASKFLOW_ME="andrea@mac"

WIZARD="$ROOT/tools/init-wizard.sh"
SCAFFOLD_WIZARD="$ROOT/scaffold/common/tools/init-wizard.sh"
INSTALL="$ROOT/install.sh"

# HOME isolata per non leggere un eventuale $HOME/.local/bin/walden dell'host.
ISOLATED_HOME="$TMP/home"
mkdir -p "$ISOLATED_HOME"
export HOME="$ISOLATED_HOME"

# Costruisce un PATH pulito con i soli comandi base di sistema (senza walden né go dell'host).
CLEAN_BIN="$TMP/clean-bin"
mkdir -p "$CLEAN_BIN"
for tool in bash sh git python3 sed grep awk cat cp mkdir touch chmod rm mv dirname basename head tail tr cut sort uniq env uname date id hostname mktemp cmp diff ln ls find xargs readlink wc paste tee sleep expr test printf true false rmdir stat od tput perl flock timeout; do
  found="$(command -v "$tool" 2>/dev/null || true)"
  case "$found" in /*) ln -sf "$found" "$CLEAN_BIN/$tool" ;; esac
done
export PATH="$CLEAN_BIN"

RESULTS="$TMP/results.log"
: > "$RESULTS"
ok()   { echo "OK"   >> "$RESULTS"; echo "  ok   $*"; }
fail() { echo "FAIL" >> "$RESULTS"; echo "  FAIL $*"; }
assert_eq() {
  if [ "$2" = "$3" ]; then ok "$1"; else fail "$1 (atteso='$3', ottenuto='$2')"; fi
}
assert_contains() {
  if printf '%s' "$2" | grep -qF -- "$3"; then ok "$1"; else fail "$1 (manca '$3')"; fi
}
assert_not_contains() {
  if ! printf '%s' "$2" | grep -qF -- "$3"; then ok "$1"; else fail "$1 (trovato inatteso '$3')"; fi
}
assert_file() {
  if [ -f "$2" ]; then ok "$1"; else fail "$1 (file assente: $2)"; fi
}
assert_exec() {
  if [ -x "$2" ]; then ok "$1"; else fail "$1 (non eseguibile: $2)"; fi
}
assert_not_exists() {
  if [ ! -e "$2" ]; then ok "$1"; else fail "$1 (non dovrebbe esistere: $2)"; fi
}
as_exit() { if "$@" >/dev/null 2>&1; then echo 0; else echo 1; fi; }

mk_repo() {
  local dir="$1"
  mkdir -p "$dir"
  git init -q "$dir"
  git -C "$dir" symbolic-ref HEAD refs/heads/develop
  git -C "$dir" config user.name Test
  git -C "$dir" config user.email test@example.invalid
  git -C "$dir" config commit.gpgsign false
  git -C "$dir" commit -qm init --allow-empty
}

read_spec_engine() {
  bash -c 'SPEC_ENGINE=""; . "$1" >/dev/null 2>&1; printf "%s" "$SPEC_ENGINE"' _ "$1/.taskflow"
}

# Stub `go` che fallisce e logga qualunque chiamata (dimostra che `go install` non viene mai invocato).
GO_BIN="$TMP/go-bin"
GO_LOG="$TMP/go.log"
mkdir -p "$GO_BIN"
: > "$GO_LOG"
cat > "$GO_BIN/go" <<'GOSTUB'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "${GO_LOG:?}"
exit 99
GOSTUB
chmod +x "$GO_BIN/go"
export GO_LOG

# Generatore di stub `walden` configurabile via WSTUB_VERSION e WSTUB_LOG.
write_walden_stub() {
  local dest="$1"
  mkdir -p "$(dirname "$dest")"
  cat > "$dest" <<'WSTUB'
#!/usr/bin/env bash
set -euo pipefail
if [ -n "${WSTUB_LOG:-}" ]; then
  printf '%s %s\n' "$(pwd -P)" "$*" >> "$WSTUB_LOG"
fi
cmd="${1:-}"; shift || true
case "$cmd" in
  version)
    ver="${WSTUB_VERSION:-v0.16.1}"
    printf '{"schema_version":"v0beta1","command":"version","ok":true,"result":{"summary":"walden %s","exit_code":0}}\n' "$ver"
    ;;
  repo)
    sub="${1:-}"
    if [ "$sub" = init ]; then
      mkdir -p .walden/specs
      printf '{"ok":true,"command":"repo-init","result":{"summary":"walden repo initialized","exit_code":0}}\n'
      exit 0
    fi
    echo "unknown repo subcommand: $sub" >&2
    exit 2
    ;;
  *)
    echo "unknown command: $cmd" >&2
    exit 1
    ;;
esac
WSTUB
  chmod +x "$dest"
}

WALDEN_BIN="$TMP/walden-bin"
write_walden_stub "$WALDEN_BIN/walden"

# Risposte base per init-wizard.sh
cat > "$TMP/base.env" <<'ANSWERS'
STRUCTURE=mono-repo
CI=none
PUSH=0
TEAM=generic
PERSON=ada@mac
CONFIRMED_BY=Ada
CONFIRM=yes
ANSWERS

echo "=== 1. AC-4: parità scaffold, sintassi bash 3.2 e validazione argomenti ==="
assert_eq "tools/init-wizard.sh identico a scaffold/common/tools/init-wizard.sh" "$(as_exit diff -q "$WIZARD" "$SCAFFOLD_WIZARD")" 0
assert_eq "bash -n install.sh" "$(as_exit bash -n "$INSTALL")" 0
assert_eq "bash -n tools/init-wizard.sh" "$(as_exit bash -n "$WIZARD")" 0

bad_repo="$TMP/bad-arg"
mk_repo "$bad_repo"
assert_eq "install.sh rifiuta --spec-engine invalido" "$(as_exit bash "$INSTALL" --local --ci none --spec-engine boh "$bad_repo")" 1
assert_eq "install.sh rifiuta --spec-engine= invalido" "$(as_exit bash "$INSTALL" --local --ci none --spec-engine= "$bad_repo")" 1
assert_eq "init-wizard.sh rifiuta --spec-engine invalido" "$(as_exit bash "$WIZARD" "$bad_repo" --answers "$TMP/base.env" --spec-engine boh)" 1

echo "=== 2. AC-1: nuovo progetto default sdd e --spec-engine legacy ==="
r_def="$TMP/install-default"
mk_repo "$r_def"
bash "$INSTALL" --local --agentic --ci none "$r_def" >/dev/null
assert_eq "install.sh default scrive SPEC_ENGINE=sdd" "$(read_spec_engine "$r_def")" "sdd"
assert_file "install.sh default copia specs/_TEMPLATE_REQUIREMENTS.md" "$r_def/specs/_TEMPLATE_REQUIREMENTS.md"
assert_file "install.sh default copia specs/_TEMPLATE_DESIGN.md" "$r_def/specs/_TEMPLATE_DESIGN.md"
assert_exec "install.sh default copia tools/probes/walden.sh eseguibile" "$r_def/tools/probes/walden.sh"
assert_eq "install.sh _TEMPLATE_REQUIREMENTS.md coincide con scaffold" "$(as_exit cmp -s "$ROOT/scaffold/common/specs/_TEMPLATE_REQUIREMENTS.md" "$r_def/specs/_TEMPLATE_REQUIREMENTS.md")" 0
assert_eq "install.sh _TEMPLATE_DESIGN.md coincide con scaffold" "$(as_exit cmp -s "$ROOT/scaffold/common/specs/_TEMPLATE_DESIGN.md" "$r_def/specs/_TEMPLATE_DESIGN.md")" 0
assert_eq "install.sh default supera task.sh check" "$(cd "$r_def" && as_exit bash tools/task.sh check)" 0

r_godot="$TMP/install-godot"
mk_repo "$r_godot"
bash "$INSTALL" --local --stack godot --ci none "$r_godot" >/dev/null
assert_eq "install.sh --stack godot default SPEC_ENGINE=sdd" "$(read_spec_engine "$r_godot")" "sdd"
assert_file "install.sh --stack godot copia specs/_TEMPLATE_REQUIREMENTS.md" "$r_godot/specs/_TEMPLATE_REQUIREMENTS.md"
assert_file "install.sh --stack godot copia specs/_TEMPLATE_DESIGN.md" "$r_godot/specs/_TEMPLATE_DESIGN.md"

r_leg1="$TMP/install-legacy-space"
mk_repo "$r_leg1"
bash "$INSTALL" --local --agentic --ci none --spec-engine legacy "$r_leg1" >/dev/null
assert_eq "install.sh --spec-engine legacy scrive SPEC_ENGINE=legacy" "$(read_spec_engine "$r_leg1")" "legacy"
assert_file "install.sh legacy copia comunque _TEMPLATE_REQUIREMENTS.md" "$r_leg1/specs/_TEMPLATE_REQUIREMENTS.md"
assert_file "install.sh legacy copia comunque _TEMPLATE_DESIGN.md" "$r_leg1/specs/_TEMPLATE_DESIGN.md"
assert_exec "install.sh legacy copia comunque tools/probes/walden.sh" "$r_leg1/tools/probes/walden.sh"
assert_eq "install.sh legacy supera task.sh check" "$(cd "$r_leg1" && as_exit bash tools/task.sh check)" 0

r_leg2="$TMP/install-legacy-eq"
mk_repo "$r_leg2"
bash "$INSTALL" --local --agentic --ci none --spec-engine=legacy "$r_leg2" >/dev/null
assert_eq "install.sh --spec-engine=legacy scrive SPEC_ENGINE=legacy" "$(read_spec_engine "$r_leg2")" "legacy"

w_def="$TMP/wizard-default"
mk_repo "$w_def"
bash "$WIZARD" "$w_def" --answers "$TMP/base.env" >/dev/null
assert_eq "init-wizard.sh default scrive SPEC_ENGINE=sdd" "$(read_spec_engine "$w_def")" "sdd"
assert_file "init-wizard.sh default copia specs/_TEMPLATE_REQUIREMENTS.md" "$w_def/specs/_TEMPLATE_REQUIREMENTS.md"
assert_file "init-wizard.sh default copia specs/_TEMPLATE_DESIGN.md" "$w_def/specs/_TEMPLATE_DESIGN.md"
assert_exec "init-wizard.sh default copia tools/probes/walden.sh" "$w_def/tools/probes/walden.sh"
assert_eq "init-wizard.sh default supera task.sh check" "$(cd "$w_def" && as_exit bash tools/task.sh check)" 0

w_leg="$TMP/wizard-legacy"
mk_repo "$w_leg"
bash "$WIZARD" "$w_leg" --answers "$TMP/base.env" --spec-engine=legacy >/dev/null
assert_eq "init-wizard.sh --spec-engine=legacy scrive SPEC_ENGINE=legacy" "$(read_spec_engine "$w_leg")" "legacy"
assert_eq "init-wizard.sh legacy supera task.sh check" "$(cd "$w_leg" && as_exit bash tools/task.sh check)" 0

w_leg_ans="$TMP/wizard-legacy-ans"
mk_repo "$w_leg_ans"
printf 'SPEC_ENGINE=legacy\n' > "$TMP/legacy.env"
cat "$TMP/base.env" >> "$TMP/legacy.env"
bash "$WIZARD" "$w_leg_ans" --answers "$TMP/legacy.env" >/dev/null
assert_eq "init-wizard.sh SPEC_ENGINE=legacy via --answers" "$(read_spec_engine "$w_leg_ans")" "legacy"

echo "=== 3. AC-2: --spec-engine walden senza CLI (con e senza go), mai installazione automatica ==="
: > "$GO_LOG"
r_w_go="$TMP/install-walden-nocl-with-go"
mk_repo "$r_w_go"
out_ig="$(PATH="$GO_BIN:$CLEAN_BIN" bash "$INSTALL" --local --agentic --ci none --spec-engine walden "$r_w_go" 2>&1)"
assert_eq "install.sh walden senza CLI (con go): exit 0 non bloccante" "$?" 0
assert_eq "install.sh walden senza CLI (con go): SPEC_ENGINE=walden" "$(read_spec_engine "$r_w_go")" "walden"
assert_contains "install.sh con go stampa go install@v0.10.4" "$out_ig" "go install github.com/andrearaponi/walden/cmd/walden@v0.10.4"
assert_not_contains "install.sh con go NON stampa anche il link GitHub (unica istruzione)" "$out_ig" "https://github.com/andrearaponi/walden"
assert_eq "install.sh NON invoca mai go install" "$(wc -l < "$GO_LOG" | tr -d ' ')" "0"

r_w_nogo="$TMP/install-walden-nocl-no-go"
mk_repo "$r_w_nogo"
out_in="$(PATH="$CLEAN_BIN" bash "$INSTALL" --local --agentic --ci none --spec-engine=walden "$r_w_nogo" 2>&1)"
assert_eq "install.sh walden senza CLI (senza go): exit 0 non bloccante" "$?" 0
assert_contains "install.sh senza go stampa link https://github.com/andrearaponi/walden" "$out_in" "https://github.com/andrearaponi/walden"
assert_not_contains "install.sh senza go NON stampa go install (unica istruzione)" "$out_in" "go install github.com/andrearaponi/walden/cmd/walden@v0.10.4"

w_w_go="$TMP/wizard-walden-nocl-with-go"
mk_repo "$w_w_go"
out_wg="$(PATH="$GO_BIN:$CLEAN_BIN" bash "$WIZARD" "$w_w_go" --answers "$TMP/base.env" --spec-engine walden 2>&1)"
assert_eq "init-wizard.sh walden senza CLI (con go): exit 0" "$?" 0
assert_eq "init-wizard.sh walden senza CLI: SPEC_ENGINE=walden" "$(read_spec_engine "$w_w_go")" "walden"
assert_contains "init-wizard.sh con go stampa go install@v0.10.4" "$out_wg" "go install github.com/andrearaponi/walden/cmd/walden@v0.10.4"
assert_not_contains "init-wizard.sh con go NON stampa link GitHub (unica istruzione)" "$out_wg" "https://github.com/andrearaponi/walden"
assert_eq "init-wizard.sh NON invoca mai go install" "$(wc -l < "$GO_LOG" | tr -d ' ')" "0"

w_w_nogo="$TMP/wizard-walden-nocl-no-go"
mk_repo "$w_w_nogo"
out_wn="$(PATH="$CLEAN_BIN" bash "$WIZARD" "$w_w_nogo" --answers "$TMP/base.env" --spec-engine=walden 2>&1)"
assert_eq "init-wizard.sh walden senza CLI (senza go): exit 0" "$?" 0
assert_contains "init-wizard.sh senza go stampa link https://github.com/andrearaponi/walden" "$out_wn" "https://github.com/andrearaponi/walden"
assert_not_contains "init-wizard.sh senza go NON stampa go install (unica istruzione)" "$out_wn" "go install github.com/andrearaponi/walden/cmd/walden@v0.10.4"

echo "=== 4. AC-2: fallback interattivo a sdd o legacy quando walden manca o è incompatibile ==="
# 4a. install.sh interattivo via PTY con stub incompatibile v0.10.3 (< v0.10.4) -> fallback a sdd
r_fb_sdd="$TMP/install-walden-fallback-sdd"
mk_repo "$r_fb_sdd"
out_fb_sdd="$(python3 - "$INSTALL" "$r_fb_sdd" "$WALDEN_BIN:$CLEAN_BIN" <<'PY'
import os, pty, select, subprocess, sys, time

install_sh, repo, path_env = sys.argv[1:4]
master, slave = pty.openpty()
env = dict(os.environ, PATH=path_env, WSTUB_VERSION='v0.10.3')
env.pop('TASKFLOW_NONINTERACTIVE', None)
proc = subprocess.Popen(
    ['bash', install_sh, '--local', '--agentic', '--ci', 'none', '--spec-engine', 'walden', repo],
    stdin=slave, stdout=slave, stderr=slave, env=env, close_fds=True,
)
os.close(slave)
buf = b''
sent = False
deadline = time.monotonic() + 30
while time.monotonic() < deadline:
    r, _, _ = select.select([master], [], [], 0.2)
    if r:
        try:
            chunk = os.read(master, 4096)
        except OSError:
            break
        if not chunk:
            break
        buf += chunk
        if not sent and b'[sdd]:' in buf:
            os.write(master, b'sdd\n')
            sent = True
    if proc.poll() is not None and not r:
        break
os.close(master)
rc = proc.wait(timeout=10)
text = buf.decode('utf-8', 'replace')
sys.stdout.write(text)
assert rc == 0, f'exit={rc}\n{text}'
assert sent, f'prompt fallback non comparso:\n{text}'
PY
)"
assert_contains "install.sh PTY incompatibile v0.10.3 segnala versione non compatibile" "$out_fb_sdd" "v0.10.3"
assert_contains "install.sh PTY senza go stampa link GitHub" "$out_fb_sdd" "https://github.com/andrearaponi/walden"
assert_eq "install.sh PTY fallback sdd scrive SPEC_ENGINE=sdd" "$(read_spec_engine "$r_fb_sdd")" "sdd"
assert_eq "install.sh PTY fallback sdd supera task.sh check" "$(cd "$r_fb_sdd" && as_exit bash tools/task.sh check)" 0

# 4b. init-wizard.sh interattivo senza walden -> fallback a legacy
w_fb_leg="$TMP/wizard-walden-fallback-legacy"
mk_repo "$w_fb_leg"
# Prima domanda è il fallback (legacy), poi 26 Invii (default) + yes per CONFIRM.
python3 -c 'print("legacy\n" + "\n" * 26 + "yes")' > "$TMP/in-fb-leg"
PATH="$GO_BIN:$CLEAN_BIN" bash "$WIZARD" "$w_fb_leg" --spec-engine walden < "$TMP/in-fb-leg" > "$TMP/wfb.out" 2> "$TMP/wfb.err"
assert_contains "wizard interattivo fallback stampa go install (con go)" "$(cat "$TMP/wfb.err")" "go install github.com/andrearaponi/walden/cmd/walden@v0.10.4"
assert_contains "wizard interattivo propone fallback (sdd/legacy)" "$(cat "$TMP/wfb.err")" "(sdd/legacy)"
assert_eq "wizard interattivo fallback legacy scrive SPEC_ENGINE=legacy" "$(read_spec_engine "$w_fb_leg")" "legacy"
assert_eq "wizard interattivo fallback legacy supera task.sh check" "$(cd "$w_fb_leg" && as_exit bash tools/task.sh check)" 0

echo "=== 5. AC-2: --spec-engine walden con CLI compatibile (>= v0.10.4), proposta walden repo init e --init-walden ==="
WLOG="$TMP/walden.log"
: > "$WLOG"

# 5a. install.sh con stub compatibile
r_w_ok="$TMP/install-walden-ok"
mk_repo "$r_w_ok"
out_wok="$(PATH="$WALDEN_BIN:$CLEAN_BIN" WSTUB_LOG="$WLOG" bash "$INSTALL" --local --agentic --ci none --spec-engine walden "$r_w_ok" 2>&1)"
assert_eq "install.sh walden con stub compatibile: exit 0" "$?" 0
assert_eq "install.sh walden con stub: SPEC_ENGINE=walden" "$(read_spec_engine "$r_w_ok")" "walden"
assert_contains "install.sh walden segnala walden repo init se .walden/ manca" "$out_wok" "walden repo init"
assert_not_exists "install.sh NON crea .walden/ senza consenso" "$r_w_ok/.walden"

# 5b. init-wizard.sh con stub compatibile SENZA --init-walden: segnala proposta ma non esegue repo init
w_w_noinit="$TMP/wizard-walden-noinit"
mk_repo "$w_w_noinit"
: > "$WLOG"
out_wno="$(PATH="$WALDEN_BIN:$CLEAN_BIN" WSTUB_LOG="$WLOG" bash "$WIZARD" "$w_w_noinit" --answers "$TMP/base.env" --spec-engine walden 2>&1)"
assert_eq "wizard walden senza --init-walden: exit 0" "$?" 0
assert_eq "wizard walden senza --init-walden: SPEC_ENGINE=walden" "$(read_spec_engine "$w_w_noinit")" "walden"
assert_contains "wizard walden senza --init-walden propone walden repo init" "$out_wno" "walden repo init"
assert_not_exists "wizard walden senza --init-walden NON crea .walden/" "$w_w_noinit/.walden"
assert_not_contains "wizard walden senza --init-walden NON invoca repo init" "$(cat "$WLOG")" "repo init"

# 5c. init-wizard.sh con stub compatibile CON --init-walden: esegue walden repo init e crea .walden/
w_w_init="$TMP/wizard-walden-init"
mk_repo "$w_w_init"
: > "$WLOG"
out_wi="$(PATH="$WALDEN_BIN:$CLEAN_BIN" WSTUB_LOG="$WLOG" bash "$WIZARD" "$w_w_init" --answers "$TMP/base.env" --spec-engine walden --init-walden 2>&1)"
assert_eq "wizard walden --init-walden: exit 0" "$?" 0
assert_eq "wizard walden --init-walden: SPEC_ENGINE=walden" "$(read_spec_engine "$w_w_init")" "walden"
assert_eq "wizard walden --init-walden crea .walden/" "$([ -d "$w_w_init/.walden" ] && echo 1 || echo 0)" "1"
assert_contains "wizard walden --init-walden invoca walden repo init nel target" "$(cat "$WLOG")" "$(cd "$w_w_init" && pwd -P) repo init"
assert_eq "wizard walden --init-walden supera task.sh check" "$(cd "$w_w_init" && PATH="$WALDEN_BIN:$CLEAN_BIN" as_exit bash tools/task.sh check)" 0

# 5d. init-wizard.sh con walden in $HOME/.local/bin/walden (assente dal PATH) + --init-walden
HOME_LOCAL="$TMP/home-local"
write_walden_stub "$HOME_LOCAL/.local/bin/walden"
w_w_home="$TMP/wizard-walden-home-local"
mk_repo "$w_w_home"
: > "$WLOG"
HOME="$HOME_LOCAL" PATH="$CLEAN_BIN" WSTUB_LOG="$WLOG" bash "$WIZARD" "$w_w_home" --answers "$TMP/base.env" --spec-engine walden --init-walden >/dev/null 2>&1
assert_eq "wizard trova walden in \$HOME/.local/bin/walden ed esegue repo init" "$([ -d "$w_w_home/.walden" ] && echo 1 || echo 0)" "1"

# 5e. init-wizard.sh interattivo con stub compatibile propone esplicitamente walden repo init e 'y' la esegue
w_w_int="$TMP/wizard-walden-interactive-init"
mk_repo "$w_w_int"
: > "$WLOG"
# 26 Invii (default) + yes (CONFIRM) + y (walden repo init)
python3 -c 'print("\n" * 26 + "yes\ny")' > "$TMP/in-walden-init"
PATH="$WALDEN_BIN:$CLEAN_BIN" WSTUB_LOG="$WLOG" bash "$WIZARD" "$w_w_int" --spec-engine walden < "$TMP/in-walden-init" > "$TMP/wi.out" 2> "$TMP/wi.err"
assert_contains "wizard interattivo propone esplicitamente walden repo init" "$(cat "$TMP/wi.err")" "walden repo init"
assert_eq "wizard interattivo risposta 'y' crea .walden/" "$([ -d "$w_w_int/.walden" ] && echo 1 || echo 0)" "1"

echo "=== 6. AC-3: install.sh --upgrade e --update su progetto legacy senza SPEC_ENGINE ==="
mk_legacy_project() {
  local dir="$1"
  mk_repo "$dir"
  bash "$INSTALL" --local --agentic --ci none "$dir" >/dev/null
  # Simula progetto pre-SPEC-042: nessuna chiave SPEC_ENGINE in .taskflow e vecchi template SDD assenti/obsoleti
  grep -v '^SPEC_ENGINE=' "$dir/.taskflow" > "$dir/.taskflow.tmp" && mv "$dir/.taskflow.tmp" "$dir/.taskflow"
  rm -f "$dir/specs/_TEMPLATE_REQUIREMENTS.md" "$dir/specs/_TEMPLATE_DESIGN.md" "$dir/tools/probes/walden.sh"
  cat > "$dir/specs/SPEC-000-storica.md" <<'SPEC'
---
id: SPEC-000
title: Spec storica legacy
status: draft
author: andrea@mac
created_at: 2026-12-01T10:00Z
frozen_at:
amends:
target: corrente
lane_branch:
external_spec:
external_id:
---

# SPEC-000 — Spec storica legacy

## 1. Requisito funzionale
- Comportamento storico senza cartella specs/SPEC-000/.
SPEC
  git -C "$dir" add -A && git -C "$dir" commit -qm "legacy repo"
}

# 6a. --upgrade non interattivo senza --spec-engine: resta legacy, aggiorna template SDD e sonda walden
leg_up="$TMP/legacy-upgrade-default"
mk_legacy_project "$leg_up"
out_up="$(bash "$INSTALL" --upgrade "$leg_up" < /dev/null 2>&1)"
assert_eq "--upgrade progetto legacy: exit 0" "$?" 0
assert_eq "--upgrade senza --spec-engine NON scrive SPEC_ENGINE in .taskflow" "$(grep -c '^SPEC_ENGINE=' "$leg_up/.taskflow" || true)" "0"
assert_contains "--upgrade segnala mantenimento modalità legacy" "$out_up" "legacy"
assert_file "--upgrade copia specs/_TEMPLATE_REQUIREMENTS.md" "$leg_up/specs/_TEMPLATE_REQUIREMENTS.md"
assert_file "--upgrade copia specs/_TEMPLATE_DESIGN.md" "$leg_up/specs/_TEMPLATE_DESIGN.md"
assert_exec "--upgrade copia tools/probes/walden.sh eseguibile" "$leg_up/tools/probes/walden.sh"
assert_eq "--upgrade _TEMPLATE_REQUIREMENTS.md aggiornato allo scaffold" "$(as_exit cmp -s "$ROOT/scaffold/common/specs/_TEMPLATE_REQUIREMENTS.md" "$leg_up/specs/_TEMPLATE_REQUIREMENTS.md")" 0
assert_eq "--upgrade _TEMPLATE_DESIGN.md aggiornato allo scaffold" "$(as_exit cmp -s "$ROOT/scaffold/common/specs/_TEMPLATE_DESIGN.md" "$leg_up/specs/_TEMPLATE_DESIGN.md")" 0
assert_eq "--upgrade progetto legacy supera task.sh check" "$(cd "$leg_up" && as_exit bash tools/task.sh check)" 0

# 6b. --update (sinonimo) su progetto legacy con template obsoleto: resta legacy e aggiorna template
printf 'obsoleto\n' > "$leg_up/specs/_TEMPLATE_REQUIREMENTS.md"
bash "$INSTALL" --update "$leg_up" < /dev/null >/dev/null 2>&1
assert_eq "--update senza --spec-engine resta legacy" "$(grep -c '^SPEC_ENGINE=' "$leg_up/.taskflow" || true)" "0"
assert_eq "--update sovrascrive template SDD obsoleto" "$(as_exit cmp -s "$ROOT/scaffold/common/specs/_TEMPLATE_REQUIREMENTS.md" "$leg_up/specs/_TEMPLATE_REQUIREMENTS.md")" 0

# 6c. --upgrade --spec-engine sdd: attiva esplicitamente SPEC_ENGINE=sdd
leg_sdd="$TMP/legacy-upgrade-sdd"
mk_legacy_project "$leg_sdd"
bash "$INSTALL" --upgrade --spec-engine sdd "$leg_sdd" < /dev/null >/dev/null 2>&1
assert_eq "--upgrade --spec-engine sdd scrive SPEC_ENGINE=sdd" "$(read_spec_engine "$leg_sdd")" "sdd"
assert_file "--upgrade --spec-engine sdd aggiorna _TEMPLATE_REQUIREMENTS.md" "$leg_sdd/specs/_TEMPLATE_REQUIREMENTS.md"
assert_file "--upgrade --spec-engine sdd aggiorna _TEMPLATE_DESIGN.md" "$leg_sdd/specs/_TEMPLATE_DESIGN.md"
assert_eq "--upgrade --spec-engine sdd supera task.sh check con spec storica" "$(cd "$leg_sdd" && as_exit bash tools/task.sh check)" 0

# 6d. --upgrade --spec-engine=walden con stub compatibile
leg_wal="$TMP/legacy-upgrade-walden"
mk_legacy_project "$leg_wal"
PATH="$WALDEN_BIN:$CLEAN_BIN" bash "$INSTALL" --upgrade --spec-engine=walden "$leg_wal" < /dev/null >/dev/null 2>&1
assert_eq "--upgrade --spec-engine=walden scrive SPEC_ENGINE=walden" "$(read_spec_engine "$leg_wal")" "walden"
assert_eq "--upgrade --spec-engine=walden supera task.sh check" "$(cd "$leg_wal" && PATH="$WALDEN_BIN:$CLEAN_BIN" as_exit bash tools/task.sh check)" 0

# 6e. --upgrade interattivo via PTY su progetto legacy: default Invio resta legacy; risposta 'sdd' attiva SPEC_ENGINE=sdd
run_upgrade_legacy_pty() {
  local repo="$1" reply="$2"
  python3 - "$INSTALL" "$repo" "$CLEAN_BIN" "$reply" <<'PY'
import os, pty, select, subprocess, sys, time

install_sh, repo, path_env, reply = sys.argv[1:5]
master, slave = pty.openpty()
env = dict(os.environ, PATH=path_env)
env.pop('TASKFLOW_NONINTERACTIVE', None)
proc = subprocess.Popen(
    ['bash', install_sh, '--upgrade', repo],
    stdin=slave, stdout=slave, stderr=slave, env=env, close_fds=True,
)
os.close(slave)
buf = b''
sent = False
deadline = time.monotonic() + 30
while time.monotonic() < deadline:
    r, _, _ = select.select([master], [], [], 0.2)
    if r:
        try:
            chunk = os.read(master, 4096)
        except OSError:
            break
        if not chunk:
            break
        buf += chunk
        if not sent and b'(default: legacy):' in buf:
            os.write(master, (reply + '\n').encode())
            sent = True
    if proc.poll() is not None and not r:
        break
os.close(master)
rc = proc.wait(timeout=10)
text = buf.decode('utf-8', 'replace')
sys.stdout.write(text)
assert rc == 0, f'exit={rc}\n{text}'
assert sent, f'prompt opt-in SPEC_ENGINE non comparso:\n{text}'
PY
}

leg_tty_keep="$TMP/legacy-upgrade-tty-keep"
mk_legacy_project "$leg_tty_keep"
run_upgrade_legacy_pty "$leg_tty_keep" "" >/dev/null
assert_eq "--upgrade PTY default Invio resta legacy (nessun SPEC_ENGINE)" "$(grep -c '^SPEC_ENGINE=' "$leg_tty_keep/.taskflow" || true)" "0"

leg_tty_sdd="$TMP/legacy-upgrade-tty-sdd"
mk_legacy_project "$leg_tty_sdd"
run_upgrade_legacy_pty "$leg_tty_sdd" "sdd" >/dev/null
assert_eq "--upgrade PTY risposta 'sdd' attiva SPEC_ENGINE=sdd" "$(read_spec_engine "$leg_tty_sdd")" "sdd"

echo "=== 7. Controllo sul repository reale ==="
assert_eq "bash tools/task.sh check sul repository reale" "$(cd "$ROOT" && as_exit bash tools/task.sh check)" 0

echo
fails="$(grep -c '^FAIL$' "$RESULTS" || true)"
total="$(wc -l < "$RESULTS" | tr -d ' ')"
echo "Totale: $total, falliti: $fails"
[ "$fails" = 0 ]
