#!/usr/bin/env bash
# SPEC-037 RF-3: rilevamento e creazione iniziale di Graphify in init-wizard.sh e install.sh --upgrade.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
WIZARD="$ROOT/tools/init-wizard.sh"
cmp "$WIZARD" "$ROOT/scaffold/common/tools/init-wizard.sh"
for script in "$WIZARD" "$ROOT/install.sh"; do bash -n "$script"; done

# PATH ristretto: i comandi di sistema ci sono, graphify no (salvo il mock).
BIN="$TMP/bin"; NOGRAPH="$TMP/nograph"; mkdir -p "$BIN" "$NOGRAPH"
for tool in bash git python3 sed grep awk cat cp mkdir touch chmod rm mv dirname basename head tail tr cut sort env uname date id hostname mktemp cmp ln ls find xargs readlink wc paste tee sleep expr test printf true false rmdir stat od tput perl flock timeout python; do
  found="$(command -v "$tool" 2>/dev/null || true)"
  case "$found" in /*) ln -sf "$found" "$NOGRAPH/$tool" ;; esac
done
cat > "$BIN/graphify" <<'MOCK'
#!/usr/bin/env bash
echo "$PWD ${*:-}" >> "${GRAPHIFY_LOG:?}"
mkdir -p graphify-out && echo '{"nodes":[],"links":[]}' > graphify-out/graph.json
MOCK
chmod +x "$BIN/graphify"
export GRAPHIFY_LOG="$TMP/graphify.log"
base_path="$NOGRAPH"
with_mock="$BIN:$NOGRAPH"
! PATH="$base_path" command -v graphify >/dev/null

repo() {
  git init -q "$1"
  git -C "$1" symbolic-ref HEAD refs/heads/develop
  git -C "$1" -c user.name=Test -c user.email=test@example.invalid -c commit.gpgsign=false commit -qm init --allow-empty
}
log_lines() { [[ -f "$GRAPHIFY_LOG" ]] && wc -l < "$GRAPHIFY_LOG" | tr -d ' ' || echo 0; }

# --- install.sh --upgrade
up="$TMP/up"; repo "$up"
PATH="$base_path" bash "$ROOT/install.sh" --agentic --ci none "$up" > "$TMP/out" 2>&1 || { cat "$TMP/out"; exit 1; }
grep -Fq 'Knowledge Graph assente' "$TMP/out"                     # prima installazione: stato segnalato
grep -Fq 'https://github.com/Graphify-Labs/graphify' "$TMP/out"   # riferimento per installarlo

# senza graphify nel PATH: upgrade ok, nessun fallimento, anche con --with-graphify
PATH="$base_path" bash "$ROOT/install.sh" --upgrade "$up" > "$TMP/out" 2>&1
grep -Fq 'Knowledge Graph assente' "$TMP/out"
PATH="$base_path" bash "$ROOT/install.sh" --upgrade --with-graphify "$up" > "$TMP/out" 2>&1
grep -Fq 'graphify non è installato' "$TMP/out"
grep -Fq 'https://github.com/Graphify-Labs/graphify' "$TMP/out"
[[ ! -e "$up/graphify-out" ]]

# con graphify nel PATH ma senza --with-graphify: solo suggerimento
PATH="$with_mock" bash "$ROOT/install.sh" --upgrade "$up" > "$TMP/out" 2>&1
grep -Fq 'Knowledge Graph assente: crealo con «graphify update .»' "$TMP/out"
[[ ! -e "$up/graphify-out" && "$(log_lines)" = 0 ]]

# con --with-graphify: graphify gira nel target e crea il grafo
PATH="$with_mock" bash "$ROOT/install.sh" --upgrade --with-graphify "$up" > "$TMP/out" 2>&1
grep -Fq 'graphify update . eseguito' "$TMP/out"
[[ -f "$up/graphify-out/graph.json" && "$(log_lines)" = 1 ]]
grep -Fq "$(cd "$up" && pwd -P)" "$GRAPHIFY_LOG"

# grafo presente: lo segnala con graphify update . e non rilancia graphify
PATH="$with_mock" bash "$ROOT/install.sh" --upgrade --with-graphify "$up" > "$TMP/out" 2>&1
grep -Fq 'esiste già (aggiornalo con: graphify update .)' "$TMP/out"
[[ "$(log_lines)" = 1 ]]

# graphify che fallisce non rompe l'upgrade
fail="$TMP/failbin"; mkdir -p "$fail"; printf '#!/bin/sh\nexit 3\n' > "$fail/graphify"; chmod +x "$fail/graphify"
fup="$TMP/fup"; repo "$fup"; PATH="$base_path" bash "$ROOT/install.sh" --agentic --ci none "$fup" > /dev/null 2>&1 || true
PATH="$fail:$NOGRAPH" bash "$ROOT/install.sh" --upgrade --with-graphify "$fup" > "$TMP/out" 2>&1
grep -Fq 'graphify update . è terminato con errore' "$TMP/out"

# --- init-wizard.sh
cat > "$TMP/wiz.env" <<'ANSWERS'
STRUCTURE=mono-repo
CI=none
PUSH=0
TEAM=generic
PERSON=ada@mac
CONFIRMED_BY=Ada
CONFIRM=yes
ANSWERS

# senza graphify: --with-graphify non fallisce e avvisa
w1="$TMP/w1"; repo "$w1"
PATH="$base_path" bash "$WIZARD" "$w1" --answers "$TMP/wiz.env" --with-graphify > "$TMP/out" 2> "$TMP/err" || { cat "$TMP/out" "$TMP/err"; exit 1; }
grep -Fq 'graphify non è installato' "$TMP/out"
grep -Fq 'https://github.com/Graphify-Labs/graphify' "$TMP/out"
[[ -f "$w1/.taskflow" && ! -e "$w1/graphify-out" ]]

# senza graphify e senza flag: avviso non bloccante nell'anteprima
w2="$TMP/w2"; repo "$w2"
PATH="$base_path" bash "$WIZARD" "$w2" --answers "$TMP/wiz.env" --dry-run > "$TMP/out"
grep -Fq 'graphify non è installato' "$TMP/out"

# con mock e --with-graphify: grafo creato nel target
w3="$TMP/w3"; repo "$w3"
PATH="$with_mock" bash "$WIZARD" "$w3" --answers "$TMP/wiz.env" --with-graphify > "$TMP/out" 2>&1
[[ -f "$w3/graphify-out/graph.json" ]]
[[ "$(log_lines)" = 2 ]]

# con mock senza flag in modalità --answers: non crea nulla
w4="$TMP/w4"; repo "$w4"
PATH="$with_mock" bash "$WIZARD" "$w4" --answers "$TMP/wiz.env" > "$TMP/out" 2>&1
[[ ! -e "$w4/graphify-out" && "$(log_lines)" = 2 ]]

# interattivo: con mock propone il grafo; "yes" lo crea, "no" no
python3 -c 'print("\n" * 26 + "yes\nyes")' > "$TMP/yes"
python3 -c 'print("\n" * 26 + "yes\nno")' > "$TMP/no"
w5="$TMP/w5"; repo "$w5"
PATH="$with_mock" bash "$WIZARD" "$w5" < "$TMP/no" > "$TMP/out" 2> "$TMP/prompts" || { cat "$TMP/out" "$TMP/prompts"; exit 1; }
grep -Fq 'Creare ora il Knowledge Graph' "$TMP/prompts"
[[ -f "$w5/.taskflow" && ! -e "$w5/graphify-out" ]]
w6="$TMP/w6"; repo "$w6"
PATH="$with_mock" bash "$WIZARD" "$w6" < "$TMP/yes" > "$TMP/out" 2> "$TMP/prompts" || { cat "$TMP/out" "$TMP/prompts"; exit 1; }
[[ -f "$w6/graphify-out/graph.json" && "$(log_lines)" = 3 ]]

# interattivo senza graphify: nessuna domanda e nessun fallimento
w7="$TMP/w7"; repo "$w7"
PATH="$base_path" bash "$WIZARD" "$w7" < "$TMP/yes" > "$TMP/out" 2> "$TMP/prompts"
! grep -Fq 'Creare ora il Knowledge Graph' "$TMP/prompts"
[[ -f "$w7/.taskflow" ]]

echo "test-graphify-init: ok"
