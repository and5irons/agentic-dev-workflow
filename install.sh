#!/usr/bin/env bash
# install.sh — installa il flusso Spec → Freeze → Task in un repository git.
#
#   ./install.sh [opzioni] [cartella-del-progetto]      (default: cartella corrente)
#
#   --stack godot|generic    template e CLAUDE.md adatti al progetto (default: generic)
#   --base  <ramo>           ramo di integrazione (default: develop)
#   --ci    github|gitlab|none   workflow di controllo (default: github)
#   --local                  commit locali (PUSH=0); senza --agentic usa un checkout condiviso
#   --agentic                abilita worktree e revisione indipendente (BRANCHES=1)
#   --team  kmp|godot|web|generic  squadra proposta per la tecnologia in team.tsv, da confermare (senza: nessuna squadra)
#   --client claude          con --team: tutti i membri su un solo client (specialista e revisore opus, worker sonnet,
#                            un worker haiku solo base); senza --client la squadra resta quella del preset
#   --update                 aggiorna gli strumenti; con --local --agentic attiva le worktree locali
#   --force                  sovrascrive anche i file già presenti
#
# Non fa commit e non fa push: li fai tu. Compatibile con bash 3.2 (macOS).
set -euo pipefail

SRC="$(cd "$(dirname "$0")" && pwd)/scaffold"
TEAM=""; CLIENT=""; STACK=generic; BASE=develop; CI=github; UPDATE=0; FORCE=0; LOCAL=0; AGENTIC=0; TARGET=""

while [ $# -gt 0 ]; do
  case "$1" in
    --stack) STACK="${2:-}"; shift ;;
    --team)  TEAM="${2:-}"; [ -n "$TEAM" ] || { echo "✗ --team: kmp, godot, web oppure generic" >&2; exit 1; }; shift ;;
    --client) CLIENT="${2:-}"; [ -n "$CLIENT" ] || { echo "✗ --client: claude" >&2; exit 1; }; shift ;;
    --base)  BASE="${2:-}"; shift ;;
    --ci)    CI="${2:-}"; shift ;;
    --update) UPDATE=1 ;;
    --local) LOCAL=1 ;;
    --agentic) AGENTIC=1 ;;
    --force) FORCE=1 ;;
    -h|--help) sed -n '2,15p' "$0"; exit 0 ;;
    -*) echo "✗ Opzione sconosciuta: $1" >&2; exit 1 ;;
    *) TARGET="$1" ;;
  esac
  shift
done

die() { echo "✗ $*" >&2; exit 1; }
ok()  { echo "✓ $*"; }
info(){ echo "→ $*"; }

case "$STACK" in godot|generic) ;; *) die "--stack: godot oppure generic" ;; esac
case "$CI" in github|gitlab|none) ;; *) die "--ci: github, gitlab oppure none" ;; esac
case "$TEAM" in ""|kmp|godot|web|generic) ;; *) die "--team: kmp, godot, web oppure generic" ;; esac
case "$CLIENT" in ""|claude) ;; *) die "--client: client sconosciuto '$CLIENT' (supportato: claude)" ;; esac
[ -z "$CLIENT" ] || [ -n "$TEAM" ] || die "--client richiede --team kmp|godot|web|generic"
[ -d "$SRC" ] || die "Cartella scaffold/ non trovata accanto a install.sh"

TARGET="${TARGET:-$PWD}"
[ -d "$TARGET" ] || die "Cartella inesistente: $TARGET"
TARGET="$(cd "$TARGET" && pwd)"
git -C "$TARGET" rev-parse --show-toplevel >/dev/null 2>&1 || die "$TARGET non è un repository git (esegui prima: git init)"
ROOT="$(git -C "$TARGET" rev-parse --show-toplevel)"
cd "$ROOT"
if [ "$AGENTIC:$UPDATE" = 1:1 ] && [ ! -f .taskflow ]; then
  die "Manca .taskflow: usa --agentic senza --update per la prima installazione."
fi
if [ "$AGENTIC" = 1 ] && [ -e .taskflow ] && [ "$LOCAL:$UPDATE" != 1:1 ] &&
   { [ "$UPDATE" = 1 ] || [ "$FORCE" = 0 ]; }; then
  bash -c '
    PUSH=1; BRANCHES=1; . ./.taskflow
    case "$PUSH:$BRANCHES:$1" in 0:1:*|1:1:0) exit 0 ;; esac
    exit 1
  ' _ "$LOCAL" || die "Configurazione incompatibile: usa --update --local --agentic per attivare le worktree locali."
fi

# copia un file; non sovrascrive se esiste (salvo --force o $3=always)
put() { # put <origine> <destinazione-relativa> [always]
  local from="$1" to="$2" mode="${3:-}"
  mkdir -p "$(dirname "$to")"
  if [ -e "$to" ] && [ "$FORCE" = 0 ] && [ "$mode" != always ]; then
    info "Esiste già, lo lascio: $to"; return 0
  fi
  cp -f "$from" "$to"; chmod u+w "$to"; ok "$to"
}

# --- 1. strumenti (sempre aggiornati: sono il motore, non contenuto del progetto)
put "$SRC/common/tools/task.sh" tools/task.sh always
put "$SRC/common/review-report.schema.json" review-report.schema.json always
put "$SRC/common/tools/task-herdr.sh" tools/task-herdr.sh always
put "$SRC/common/tools/board-view.py" tools/board-view.py always
# Sonde dell'ambiente (SPEC-003): il catalogo di base si aggiorna sempre; tools/probes.local/ è del progetto.
for probe in "$SRC"/common/tools/probes/*.sh "$SRC"/common/tools/probes/param/*.sh; do
  put "$probe" "tools/probes/${probe#"$SRC/common/tools/probes/"}" always
done
chmod +x tools/probes/*.sh tools/probes/param/*.sh
put "$SRC/common/tools/hooks/pre-commit" tools/hooks/pre-commit always
put "$SRC/common/WORKFLOW.md" WORKFLOW.md "$([ "$UPDATE" = 1 ] && echo always)"
put "$SRC/common/AGENTIC.md" AGENTIC.md always
chmod +x tools/task.sh tools/task-herdr.sh tools/board-view.py tools/hooks/pre-commit
[ -e AGENTS.md ] || put "$SRC/common/AGENTS.md" AGENTS.md

set_taskflow_option() {
  local key="$1" value="$2"
  if grep -q "^$key=" .taskflow; then
    sed -i.bak "s/^$key=.*/$key=$value/" .taskflow && rm -f .taskflow.bak
  else
    printf '\n%s=%s\n' "$key" "$value" >> .taskflow
  fi
}
enable_agentic() {
  [ "$AGENTIC" = 1 ] || return 0
  if [ "$LOCAL" = 1 ]; then
    set_taskflow_option PUSH 0
    set_taskflow_option BRANCHES 1
  fi
  set_taskflow_option AGENTIC 1
}
# Squadra con un solo client (SPEC-013 RF-3): stesso preset, client e modelli per ruolo; il worker haiku solo base
# è un membro in più. Le righe commento e l'intestazione passano invariate.
team_on_one_client() { # team_on_one_client <origine> <destinazione>
  awk -F'\t' -v OFS='\t' -v client="$CLIENT" '
    /^#/ || NF == 0 || $1 == "membro" { print; next }
    $3 == "specialista" || $3 == "revisore" { $5 = client; $6 = "opus"; $7 = "high" }
    $3 == "worker" { $5 = client; $6 = "sonnet"; $7 = "medium" }
    { print }
    END { printf "sviluppatore-leggero\ttu@macchina\tworker\t-\t%s\thaiku\tlow\t-\tgit\tbase\n", client }
  ' "$1" > "$2"
}
# Squadra proposta per la tecnologia (SPEC-003 RF-4): scritta da confermare, mai sovrascritta.
TEAM_WRITTEN=0
install_team() {
  [ -n "$TEAM" ] || return 0
  local from="$SRC/stacks/$TEAM/team.tsv"
  [ "$TEAM" != generic ] || from="$SRC/common/team.tsv"
  if [ -e team.tsv ] && [ "$FORCE" = 0 ]; then info "Esiste già, lo lascio: team.tsv"
  else
    if [ -n "$CLIENT" ]; then team_on_one_client "$from" team.tsv; else cp -f "$from" team.tsv; fi
    chmod u+w team.tsv; TEAM_WRITTEN=1
    ok "team.tsv: squadra proposta per $TEAM — rivedila e confermala (riga '# confermato:'), finché non lo fai check fallisce"
  fi
  # Profili agente dello stack: Markdown per Claude Code, TOML generato per Codex.
  if [ "$TEAM" = kmp ]; then
    put "$SRC/common/agents/mobile-dev.md" .claude/agents/mobile-dev.md
    put "$SRC/common/agents/codex/mobile-dev.toml" .codex/agents/mobile-dev.toml
  fi
}
if [ "$UPDATE" = 1 ]; then
  # In aggiornamento la squadra si aggiunge solo se la chiedi con --team.
  install_team
  enable_agentic
  bash tools/task.sh check || true
  ok "Aggiornato. Controlla con: git diff tools/ WORKFLOW.md"
  exit 0
fi

# --- 2. configurazione
if [ ! -e .taskflow ] || [ "$FORCE" = 1 ]; then
  P=1; B=1
  if [ "$LOCAL" = 1 ]; then P=0; B="$AGENTIC"; fi
  sed -e "s/^BASE_BRANCH=.*/BASE_BRANCH=$BASE/" -e "s/^PUSH=.*/PUSH=$P/" -e "s/^BRANCHES=.*/BRANCHES=$B/" "$SRC/common/.taskflow" > .taskflow
  ok ".taskflow (base: $BASE$([ "$LOCAL" = 1 ] && echo ', modalità locale'))"
else
  info "Esiste già, lo lascio: .taskflow"
fi
enable_agentic

install_team

# --- 3. template (quelli dello stack se non generico)
if [ "$STACK" = generic ]; then
  put "$SRC/common/specs/_TEMPLATE.md" specs/_TEMPLATE.md
  put "$SRC/common/tasks/_TEMPLATE.md" tasks/_TEMPLATE.md
else
  put "$SRC/stacks/$STACK/specs/_TEMPLATE.md" specs/_TEMPLATE.md
  put "$SRC/stacks/$STACK/tasks/_TEMPLATE.md" tasks/_TEMPLATE.md
fi

# --- 4. CI
case "$CI" in
  github) put "$SRC/ci/github/.github/workflows/taskflow.yml" .github/workflows/taskflow.yml ;;
  gitlab) put "$SRC/ci/gitlab/.gitlab-ci.yml" .gitlab-ci.yml ;;
esac
if [ "$CI" = github ] && [ -f .github/workflows/taskflow.yml ] && [ "$BASE" != develop ]; then
  sed -i.bak "s/\[develop, main\]/[$BASE, main]/" .github/workflows/taskflow.yml && rm -f .github/workflows/taskflow.yml.bak
fi

# --- 5. CLAUDE.md (se esiste, aggiunge la sezione una sola volta)
MARK="<!-- taskflow -->"
if [ -f CLAUDE.md ] && ! grep -q "$MARK" CLAUDE.md; then
  { echo; echo "$MARK"; cat "$SRC/stacks/$STACK/CLAUDE.md"; } >> CLAUDE.md; ok "CLAUDE.md (sezione aggiunta)"
elif [ ! -f CLAUDE.md ]; then
  { echo "$MARK"; cat "$SRC/stacks/$STACK/CLAUDE.md"; } > CLAUDE.md; ok "CLAUDE.md"
else
  info "CLAUDE.md contiene già la sezione del flusso"
fi

# --- 6. .gitattributes: fine riga LF per gli script (team misto Windows/Mac/Linux)
touch .gitattributes
for line in '*.sh text eol=lf' 'tools/hooks/* text eol=lf'; do
  grep -qxF "$line" .gitattributes || { echo "$line" >> .gitattributes; ok ".gitattributes: $line"; }
done

# --- 7. cartelle e extra di stack
mkdir -p specs tasks
[ -e tasks/.gitkeep ] || touch tasks/.gitkeep
if [ "$STACK" = godot ]; then
  for d in specs tasks tools; do [ -e "$d/.gdignore" ] || { touch "$d/.gdignore"; ok "$d/.gdignore"; }; done
  touch .gitignore
  grep -qxF '.godot/' .gitignore || { echo '.godot/' >> .gitignore; ok ".gitignore: .godot/"; }
fi

# --- 8. hook e verifica
git config core.hooksPath tools/hooks; ok "Hook attivi (core.hooksPath=tools/hooks)"
if ! bash tools/task.sh check; then
  [ "$TEAM_WRITTEN" = 1 ] || exit 1
  info "check fallisce finché non confermi team.tsv: è voluto, la squadra proposta va rivista da una persona."
fi
[ -n "$TEAM" ] || [ "$AGENTIC" != 1 ] ||
  info "Nessuna squadra: per proporne una per la tecnologia del progetto usa install.sh --update --team kmp|godot|web|generic."

echo
if ! git rev-parse --verify -q "$BASE" >/dev/null 2>&1 && ! git rev-parse --verify -q "origin/$BASE" >/dev/null 2>&1; then
  info "Il ramo '$BASE' non esiste ancora: crealo e pushalo (git switch -c $BASE && git push -u origin $BASE)."
fi
cat <<EOF
Fatto. Prossimi passi (nessun commit è stato fatto):
  1. git add -A && git commit -m "chore: flusso spec/task" && git push
  2. bash tools/task.sh new-spec "Titolo"      → compila la spec, poi new-task, poi freeze
  3. ogni collega, una volta per clone:  bash tools/task.sh install-hooks
EOF
