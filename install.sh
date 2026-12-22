#!/usr/bin/env bash
# install.sh — installa il flusso Spec → Freeze → Task in un repository git.
#
#   ./install.sh [opzioni] [cartella-del-progetto]      (default: cartella corrente)
#
#   --wizard <target> [--answers <file>] [--dry-run]  configurazione guidata
#   --stack godot|generic    template e CLAUDE.md adatti al progetto (default: generic)
#   --base  <ramo>           ramo di integrazione (default: develop)
#   --ci    github|gitlab|none   workflow di controllo (default: github)
#   --local                  commit locali (PUSH=0); senza --agentic usa un checkout condiviso
#   --agentic                abilita worktree e revisione indipendente (BRANCHES=1)
#   --spec-engine sdd|walden|legacy  motore delle specifiche (default nuovi progetti: sdd; in --upgrade: opt-in)
#   --team  kmp|ios|godot|web|generic  squadra proposta per la tecnologia in team.tsv, da confermare (senza: nessuna squadra)
#   --client claude          con --team: tutti i membri su un solo client (specialista e revisore opus, worker sonnet,
#                            un worker haiku solo base); senza --client la squadra resta quella del preset
#   --update                 aggiorna gli strumenti; con --local --agentic attiva le worktree locali
#   --upgrade                sinonimo di --update; segnala anche lo stato del Knowledge Graph (graphify-out/graph.json)
#   --with-graphify          se manca graphify-out/graph.json ed esiste graphify nel PATH, lo crea eseguendo graphify (mai bloccante)
#   --with-subrepo-graphs    (opt-in, multi-repo) genera i grafi AST locali (0 token LLM) nei sottorepository locali in REPOS
#   --force                  sovrascrive anche i file già presenti
#   --hooks-path <percorso>  forza core.hooksPath (senza: non tocca un hook già configurato altrove)
#   --release-branch <nome>  ramo di release nella CI (default: origin/HEAD, poi main o master)
#   --no-claude-md           non crea né modifica CLAUDE.md (per chi non usa Claude Code); AGENTS.md riceve comunque la sezione
#                            (--claude-md è accettato: CLAUDE.md è già il default)
#   --state-branch <nome>    stato del flusso (spec, task, referti) su un ramo separato dal ramo base
#   --finish-mode merge|pr   finish: merge con push sul ramo base (default) o pull request (richiede --agentic e --state-branch, non --local)
#
# Non fa commit e non fa push: li fai tu. Compatibile con bash 3.2 (macOS).
set -euo pipefail

INSTALL_ROOT="$(cd "$(dirname "$0")" && pwd)"
if [ "${1:-}" = --wizard ]; then
  shift
  exec bash "$INSTALL_ROOT/tools/init-wizard.sh" "$@"
fi
SRC="$INSTALL_ROOT/scaffold"
TEAM=""; CLIENT=""; STACK=generic; BASE=develop; CI=github; UPDATE=0; FORCE=0; LOCAL=0; AGENTIC=0; TARGET=""
HOOKS_PATH=""; RELEASE_BRANCH=""; NO_CLAUDE_MD=0; STATE_BRANCH=""; FINISH_MODE=""; WITH_GRAPHIFY=0; WITH_SUBREPO_GRAPHS=0
SPEC_ENGINE_ARG=""; SPEC_ENGINE_EFF=""

while [ $# -gt 0 ]; do
  case "$1" in
    --stack) STACK="${2:-}"; shift ;;
    --team)  TEAM="${2:-}"; [ -n "$TEAM" ] || { echo "✗ --team: kmp, ios, godot, web oppure generic" >&2; exit 1; }; shift ;;
    --client) CLIENT="${2:-}"; [ -n "$CLIENT" ] || { echo "✗ --client: claude" >&2; exit 1; }; shift ;;
    --base)  BASE="${2:-}"; shift ;;
    --ci)    CI="${2:-}"; shift ;;
    --spec-engine) SPEC_ENGINE_ARG="${2:-}"; [ -n "$SPEC_ENGINE_ARG" ] || { echo "✗ --spec-engine: sdd, walden oppure legacy" >&2; exit 1; }; shift ;;
    --spec-engine=*) SPEC_ENGINE_ARG="${1#--spec-engine=}"; [ -n "$SPEC_ENGINE_ARG" ] || { echo "✗ --spec-engine: sdd, walden oppure legacy" >&2; exit 1; } ;;
    --update|--upgrade) UPDATE=1 ;;
    --with-graphify) WITH_GRAPHIFY=1 ;;
    --with-subrepo-graphs) WITH_SUBREPO_GRAPHS=1 ;;
    --local) LOCAL=1 ;;
    --agentic) AGENTIC=1 ;;
    --force) FORCE=1 ;;
    --hooks-path) HOOKS_PATH="${2:-}"; [ -n "$HOOKS_PATH" ] || { echo "✗ --hooks-path: percorso richiesto" >&2; exit 1; }; shift ;;
    --release-branch) RELEASE_BRANCH="${2:-}"; [ -n "$RELEASE_BRANCH" ] || { echo "✗ --release-branch: nome richiesto" >&2; exit 1; }; shift ;;
    --no-claude-md) NO_CLAUDE_MD=1 ;;
    --claude-md) ;; # compatibilità: CLAUDE.md è già creato di default
    --state-branch) STATE_BRANCH="${2:-}"; [ -n "$STATE_BRANCH" ] || { echo "✗ --state-branch: nome richiesto" >&2; exit 1; }; shift ;;
    --finish-mode) FINISH_MODE="${2:-}"; [ -n "$FINISH_MODE" ] || { echo "✗ --finish-mode: merge oppure pr" >&2; exit 1; }; shift ;;
    -h|--help) sed -n '2,26p' "$0"; exit 0 ;;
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
case "$SPEC_ENGINE_ARG" in ""|sdd|walden|legacy) ;; *) die "--spec-engine: sdd, walden oppure legacy" ;; esac
case "$TEAM" in ""|kmp|ios|godot|web|generic) ;; *) die "--team: kmp, ios, godot, web oppure generic" ;; esac
case "$CLIENT" in ""|claude) ;; *) die "--client: client sconosciuto '$CLIENT' (supportato: claude)" ;; esac
[ -z "$CLIENT" ] || [ -n "$TEAM" ] || die "--client richiede --team kmp|ios|godot|web|generic"
if [ -n "$RELEASE_BRANCH" ]; then git check-ref-format --branch "$RELEASE_BRANCH" >/dev/null 2>&1 || die "--release-branch: nome di ramo non valido"; fi
if [ -n "$STATE_BRANCH" ]; then
  git check-ref-format --branch "$STATE_BRANCH" >/dev/null 2>&1 || die "--state-branch: nome di ramo non valido"
  case "$STATE_BRANCH" in main|master|lane/*) die "--state-branch: evita main, master e lane/" ;; esac
  [ "$LOCAL:$AGENTIC" != 1:0 ] || die "--state-branch richiede i rami: non si combina con --local senza --agentic"
fi
case "$FINISH_MODE" in ""|merge|pr) ;; *) die "--finish-mode: merge oppure pr" ;; esac
[ "$FINISH_MODE:$LOCAL" != pr:1 ] || die "--finish-mode pr richiede il remoto: non si combina con --local"
[ -d "$SRC" ] || die "Cartella scaffold/ non trovata accanto a install.sh"

TARGET="${TARGET:-$PWD}"
[ -d "$TARGET" ] || die "Cartella inesistente: $TARGET"
TARGET="$(cd "$TARGET" && pwd)"
git -C "$TARGET" rev-parse --show-toplevel >/dev/null 2>&1 || die "$TARGET non è un repository git (esegui prima: git init)"
ROOT="$(git -C "$TARGET" rev-parse --show-toplevel)"
cd "$ROOT"

# Ramo di release: da --release-branch, poi origin/HEAD, poi main o master (diverso dal ramo di integrazione).
detect_release_branch() {
  local ref name
  ref="$(git symbolic-ref -q refs/remotes/origin/HEAD 2>/dev/null || true)"
  name="${ref#refs/remotes/origin/}"
  if [ -n "$name" ] && [ "$name" != "$BASE" ]; then echo "$name"; return 0; fi
  for name in main master; do
    [ "$name" != "$BASE" ] || continue
    if git rev-parse --verify -q "$name" >/dev/null 2>&1 || git rev-parse --verify -q "origin/$name" >/dev/null 2>&1; then
      echo "$name"; return 0
    fi
  done
  echo main
}
RELEASE="${RELEASE_BRANCH:-$(detect_release_branch)}"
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
put "$SRC/common/tools/VERSION" tools/VERSION always
put "$SRC/common/review-report.schema.json" review-report.schema.json always
put "$SRC/common/tools/task-herdr.sh" tools/task-herdr.sh always
put "$SRC/common/tools/clients.sh" tools/clients.sh always
put "$SRC/common/tools/board-view.py" tools/board-view.py always
put "$SRC/common/tools/avvia.sh" tools/avvia.sh always
# Moduli dell'Impact Explorer (SPEC-048): accanto a board-view.py, aggiornati come il motore; senza di loro la dashboard
# omette il pulsante (nessuna migrazione, nessuna nuova chiave). Non sono eseguibili: li importa la dashboard.
for module in "$SRC"/common/tools/impact_*.py; do
  put "$module" "tools/${module#"$SRC/common/tools/"}" always
done
# Sonde dell'ambiente (SPEC-003): il catalogo di base si aggiorna sempre; tools/probes.local/ è del progetto.
for probe in "$SRC"/common/tools/probes/*.sh "$SRC"/common/tools/probes/param/*.sh; do
  put "$probe" "tools/probes/${probe#"$SRC/common/tools/probes/"}" always
done
chmod +x tools/probes/*.sh tools/probes/param/*.sh
put "$SRC/common/tools/hooks/pre-commit" tools/hooks/pre-commit always
put "$SRC/common/WORKFLOW.md" WORKFLOW.md "$([ "$UPDATE" = 1 ] && echo always)"
put "$SRC/common/AGENTIC.md" AGENTIC.md always
chmod +x tools/task.sh tools/task-herdr.sh tools/board-view.py tools/avvia.sh tools/hooks/pre-commit
[ -e AGENTS.md ] || put "$SRC/common/AGENTS.md" AGENTS.md

set_taskflow_option() {
  local key="$1" value="$2"
  if grep -q "^$key=" .taskflow; then
    sed -i.bak "s/^$key=.*/$key=$(printf '%s' "$value" | sed 's/[\/&|]/\\&/g')/" .taskflow && rm -f .taskflow.bak
  else
    printf '\n%s=%s\n' "$key" "$value" >> .taskflow
  fi
}
# Ramo di stato (SPEC-015 RF-1): il primo comando di stato lo crea dal ramo base.
enable_state_branch() {
  [ -n "$STATE_BRANCH" ] || return 0
  local base
  base="$(sed -n 's/^BASE_BRANCH=//p' .taskflow | tail -1)"
  [ "$STATE_BRANCH" != "${base:-develop}" ] || die "--state-branch deve essere diverso dal ramo base (${base:-develop})"
  if grep -q '^BRANCHES=0' .taskflow; then die "--state-branch richiede BRANCHES=1"; fi
  set_taskflow_option STATE_BRANCH "$STATE_BRANCH"
  ok ".taskflow: STATE_BRANCH=$STATE_BRANCH (stato separato da ${base:-develop}: lo crea il primo comando di stato)"
}
# Finish con pull request (SPEC-015 RF-2): la PR integra lo SHA approvato, quindi serve la modalità agentica col remoto.
enable_finish_mode() {
  [ -n "$FINISH_MODE" ] || return 0
  if [ "$FINISH_MODE" = pr ]; then
    grep -q '^AGENTIC=1' .taskflow || die "--finish-mode pr richiede la modalità agentica (--agentic)"
    if grep -q '^PUSH=0' .taskflow; then die "--finish-mode pr richiede PUSH=1: la PR vive sul remoto"; fi
    local base state
    base="$(sed -n 's/^BASE_BRANCH=//p' .taskflow | tail -1)"
    state="$(sed -n 's/^STATE_BRANCH=//p' .taskflow | tail -1)"
    [ -n "$state" ] && [ "$state" != "${base:-develop}" ] ||
      die "--finish-mode pr richiede --state-branch diverso dal ramo base (${base:-develop}, es. taskflow/state) per non pushare sul ramo base"
  fi
  set_taskflow_option FINISH_MODE "$FINISH_MODE"
  ok ".taskflow: FINISH_MODE=$FINISH_MODE"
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
  elif [ "$TEAM" = ios ]; then
    put "$SRC/common/agents/ios-dev.md" .claude/agents/ios-dev.md
    put "$SRC/common/agents/codex/ios-dev.toml" .codex/agents/ios-dev.toml
  fi
}
# Knowledge Graph (SPEC-037 RF-3, SPEC-040 RF-1/RF-3): segnala lo stato di graphify-out/graph.json;
# con --with-graphify crea il grafo dell'hub; nei progetti multi-repo i grafi AST dei sottorepo sono opt-in separati.
# Non fa mai fallire l'installazione: graphify assente o in errore produce solo un avviso.
GRAPHIFY_URL="https://github.com/Graphify-Labs/graphify"
read_taskflow_repos() {
  [ -f "$ROOT/.taskflow" ] || return 0
  bash -c 'REPOS=""; . "$1" >/dev/null 2>&1 || exit 0; printf "%s\n" "$REPOS"' _ "$ROOT/.taskflow"
}
repo_is_url() {
  case "$1" in *://*) return 0 ;; [A-Za-z]:[\\/]*) return 1 ;; *:*) case "${1%%:*}" in ""|*/*) return 1 ;; esac; return 0 ;; esac
  return 1
}
hub_main_checkout() {
  local project
  project="$(git -C "$ROOT" worktree list --porcelain 2>/dev/null | sed -n '1s/^worktree //p')"
  printf '%s\n' "${project:-$ROOT}"
}
# Copia il template .graphifyignore se manca (non invasivo: non sovrascrive file esistenti).
ensure_graphifyignore() {
  local repo_dir="${1:-$ROOT}" label="${2:-}" prefix=""
  [ -z "$label" ] || prefix="[$label] "
  [ -f "$SRC/common/.graphifyignore" ] || return 0
  if [ -e "$repo_dir/.graphifyignore" ]; then
    return 0
  fi
  if [ ! -w "$repo_dir" ]; then
    echo "⚠ ${prefix}Impossibile creare .graphifyignore in $repo_dir: copialo manualmente da scaffold/common/.graphifyignore." >&2
    return 0
  fi
  if cp "$SRC/common/.graphifyignore" "$repo_dir/.graphifyignore" 2>/dev/null; then
    chmod u+w "$repo_dir/.graphifyignore" 2>/dev/null || true
    ok "${prefix}.graphifyignore copiato dal template"
  else
    echo "⚠ ${prefix}Impossibile scrivere $repo_dir/.graphifyignore." >&2
  fi
  return 0
}
# Verifica che graphify-out/ sia ignorato da Git nel repository indicato (SPEC-038 RF-2, SPEC-040 RF-1).
ensure_graphify_gitignore() {
  local repo_dir="${1:-$ROOT}" label="${2:-}" prefix=""
  [ -z "$label" ] || prefix="[$label] "
  git -C "$repo_dir" rev-parse --show-toplevel >/dev/null 2>&1 || return 0
  if git -C "$repo_dir" check-ignore -q graphify-out 2>/dev/null ||
     git -C "$repo_dir" check-ignore -q graphify-out/ 2>/dev/null; then
    return 0
  fi
  local ignore="$repo_dir/.gitignore"
  if [ -f "$ignore" ] && grep -qxE '/?graphify-out/?' "$ignore"; then
    return 0
  fi
  if [ -e "$ignore" ] && [ ! -w "$ignore" ]; then
    echo "⚠ ${prefix}.gitignore non è scrivibile: aggiungi manualmente 'graphify-out/' a $ignore per evitare che graphify-out/ sporchi git status." >&2
    return 0
  fi
  if [ ! -e "$ignore" ] && [ ! -w "$repo_dir" ]; then
    echo "⚠ ${prefix}Impossibile creare .gitignore in $repo_dir: aggiungi manualmente 'graphify-out/' per evitare che graphify-out/ sporchi git status." >&2
    return 0
  fi
  if (
    if [ -s "$ignore" ] && [ -n "$(tail -c 1 "$ignore" 2>/dev/null || true)" ]; then
      printf '\n' >> "$ignore"
    fi
    printf 'graphify-out/\n' >> "$ignore"
  ) 2>/dev/null; then
    ok "${prefix}.gitignore: aggiunto graphify-out/"
  else
    echo "⚠ ${prefix}Impossibile scrivere $ignore: aggiungi manualmente 'graphify-out/' per evitare che graphify-out/ sporchi git status." >&2
  fi
  return 0
}
graphify_state() {
  local repos_val scope=""
  repos_val="$(read_taskflow_repos)"
  [ -z "$repos_val" ] || scope=" (hub)"
  if [ -f graphify-out/graph.json ]; then
    ok "Knowledge Graph${scope}: graphify-out/graph.json esiste già (aggiornalo con: graphify update .)"
  elif command -v graphify >/dev/null 2>&1; then
    if [ "$WITH_GRAPHIFY" = 1 ]; then
      ensure_graphifyignore "$ROOT" "${scope:+hub}"
      info "Knowledge Graph${scope} assente: eseguo graphify update . in $ROOT"
      if (cd "$ROOT" && graphify update .); then ok "Knowledge Graph${scope}: graphify update . eseguito"
      else echo "⚠ graphify update . è terminato con errore: l'installazione prosegue; riprova con: graphify update ." >&2; fi
    else
      info "Knowledge Graph${scope} assente: crealo con «graphify update .» (o dalla dashboard, pulsante «Crea grafo»), oppure rilancia con --with-graphify."
    fi
  elif [ "$WITH_GRAPHIFY" = 1 ]; then
    echo "⚠ graphify non è installato: Knowledge Graph${scope} non creato (non è bloccante). Installalo da $GRAPHIFY_URL e poi esegui: graphify" >&2
  else
    info "Knowledge Graph${scope} assente: per crearlo installa graphify ($GRAPHIFY_URL) ed esegui graphify, oppure usa la dashboard."
  fi
  return 0
}
# Grafi AST locali nei sottorepository configurati in REPOS (SPEC-040 RF-1): opt-in esplicito, mai automatico.
graphify_subrepos_state() {
  local repos_val hub_root entry_list w name src sub_dir cloned_dir reply run_subrepos=0
  repos_val="$(read_taskflow_repos)"
  if [ -z "$repos_val" ]; then
    if [ "$WITH_SUBREPO_GRAPHS" = 1 ]; then
      info "Grafi AST sottorepository: nessun sottorepository configurato in REPOS."
    fi
    return 0
  fi

  if ! command -v graphify >/dev/null 2>&1; then
    if [ "$WITH_SUBREPO_GRAPHS" = 1 ]; then
      echo "⚠ graphify non è installato: grafi AST dei sottorepository non creati (non è bloccante). Installalo da $GRAPHIFY_URL e poi esegui: graphify update ." >&2
    else
      info "Grafi AST sottorepository (multi-repo, opt-in separato dal grafo dell'hub): installa graphify ($GRAPHIFY_URL) e rilancia con --with-subrepo-graphs."
    fi
    return 0
  fi

  if [ "$WITH_SUBREPO_GRAPHS" = 1 ]; then
    run_subrepos=1
  elif [ -t 0 ] && [ "${TASKFLOW_NONINTERACTIVE:-0}" != 1 ]; then
    printf 'Progetto multi-repo (REPOS configurato): generare anche i grafi AST locali (graphify update ., 0 token LLM) nei sottorepository locali raggiungibili, separatamente dal grafo dell'\''hub? [y/N]: ' >&2
    reply=""
    if IFS= read -r reply; then
      case "$reply" in
        y|Y|yes|YES|Yes|s|S|si|SI|Si|sì|SÌ|Sì) run_subrepos=1 ;;
      esac
    fi
  else
    info "Grafi AST sottorepository (multi-repo): opt-in non attivo, nessun grafo generato nei sottorepo (scelta separata dal grafo dell'hub). Usa --with-subrepo-graphs per generarli (0 token LLM)."
    return 0
  fi

  if [ "$run_subrepos" != 1 ]; then
    info "Grafi AST sottorepository: saltati su scelta dell'utente (opt-in)."
    return 0
  fi

  hub_root="$(hub_main_checkout)"
  entry_list="$(set -f; for w in $repos_val; do printf '%s\n' "$w"; done)"
  while IFS= read -r w; do
    [ -n "$w" ] || continue
    name="${w%%=*}"
    src="${w#*=}"
    if [ "$w" = "$name" ] || [ -z "$src" ]; then
      echo "⚠ REPOS: voce non valida '$w' — saltata." >&2
      continue
    fi
    if repo_is_url "$src"; then
      cloned_dir="${hub_root}.worktrees/.repos/$name"
      if [ -d "$cloned_dir" ] && git -C "$cloned_dir" rev-parse --show-toplevel >/dev/null 2>&1; then
        sub_dir="$(cd "$cloned_dir" && pwd -P)"
      else
        echo "⚠ Sottorepo '$name' ($src): URL remoto non clonato localmente — saltato senza clonare." >&2
        continue
      fi
    else
      case "$src" in
        /*|[A-Za-z]:[\\/]*) sub_dir="$src" ;;
        *) sub_dir="$hub_root/$src" ;;
      esac
      if [ ! -d "$sub_dir" ]; then
        echo "⚠ Sottorepo '$name' ($src): percorso locale assente ($sub_dir) — saltato." >&2
        continue
      fi
      sub_dir="$(cd "$sub_dir" && pwd -P)"
      if ! git -C "$sub_dir" rev-parse --show-toplevel >/dev/null 2>&1; then
        echo "⚠ Sottorepo '$name' ($src): $sub_dir non è un repository git — saltato." >&2
        continue
      fi
    fi

    ensure_graphifyignore "$sub_dir" "$name"
    ensure_graphify_gitignore "$sub_dir" "$name"
    info "[$name] Genero/aggiorno grafo AST locale (0 token LLM): graphify update . in $sub_dir"
    if (cd "$sub_dir" && graphify update .); then
      ok "[$name] Grafo AST locale: graphify update . eseguito"
    else
      echo "⚠ [$name] graphify update . è terminato con errore: proseguo comunque." >&2
    fi
  done <<EOF
$entry_list
EOF
  return 0
}

# Motore delle specifiche (SPEC-042 RF-5): default sdd sui nuovi progetti;
# walden opzionale (mai installato/scaricato automaticamente); legacy retrocompatibile in --upgrade.
walden_install_hint() {
  if command -v go >/dev/null 2>&1; then
    printf '%s\n' 'go install github.com/andrearaponi/walden/cmd/walden@v0.10.4'
  else
    printf '%s\n' 'https://github.com/andrearaponi/walden'
  fi
}
WALDEN_PROBE_OUT=""
check_walden_probe() {
  local probe="$SRC/common/tools/probes/walden.sh"
  [ -f "$probe" ] || probe="tools/probes/walden.sh"
  WALDEN_PROBE_OUT="$(bash "$probe" 2>&1)" && return 0
  return 1
}
read_taskflow_spec_engine() {
  [ -f .taskflow ] || return 0
  bash -c 'SPEC_ENGINE=""; . ./.taskflow >/dev/null 2>&1 || exit 0; printf "%s\n" "$SPEC_ENGINE"'
}
resolve_walden_engine() {
  [ "$SPEC_ENGINE_EFF" = walden ] || return 0
  if check_walden_probe; then
    ok "Walden rilevato: ${WALDEN_PROBE_OUT#ok: }"
    if [ ! -d .walden ]; then
      info "Directory .walden/ assente nel progetto: inizializzala con 'walden repo init'."
    fi
    return 0
  fi
  echo "⚠ CLI walden non disponibile o non compatibile (${WALDEN_PROBE_OUT})." >&2
  echo "  Nessuna installazione automatica eseguita. Installa manualmente:" >&2
  echo "    $(walden_install_hint)" >&2
  if [ -t 0 ] && [ "${TASKFLOW_NONINTERACTIVE:-0}" != 1 ]; then
    printf 'Scegli un motore di fallback (sdd/legacy) [sdd]: ' >&2
    local reply=""
    if IFS= read -r reply; then
      case "$reply" in
        ""|sdd) SPEC_ENGINE_EFF=sdd; info "Fallback selezionato: SPEC_ENGINE=sdd" ;;
        legacy) SPEC_ENGINE_EFF=legacy; info "Fallback selezionato: SPEC_ENGINE=legacy" ;;
        walden) SPEC_ENGINE_EFF=walden; info "Mantengo SPEC_ENGINE=walden (installa manualmente la CLI prima di usare le spec Walden)." ;;
        *) die "Fallback non valido '$reply': scegli sdd oppure legacy" ;;
      esac
    else
      SPEC_ENGINE_EFF=sdd; info "Fallback selezionato: SPEC_ENGINE=sdd"
    fi
  else
    echo "  In alternativa rilancia con --spec-engine sdd (default nativo) oppure --spec-engine legacy." >&2
  fi
}
configure_spec_engine_upgrade() {
  local cur=""
  cur="$(read_taskflow_spec_engine)"
  if [ -n "$SPEC_ENGINE_ARG" ]; then
    SPEC_ENGINE_EFF="$SPEC_ENGINE_ARG"
    resolve_walden_engine
    if [ -f .taskflow ]; then
      set_taskflow_option SPEC_ENGINE "$SPEC_ENGINE_EFF"
      ok ".taskflow: SPEC_ENGINE=$SPEC_ENGINE_EFF"
    fi
    return 0
  fi
  if [ -n "$cur" ]; then
    return 0
  fi
  if [ -f .taskflow ] && [ -t 0 ] && [ "${TASKFLOW_NONINTERACTIVE:-0}" != 1 ]; then
    printf 'SPEC_ENGINE non è configurato in .taskflow (modalità legacy attuale). Attivare Spec-Driven nativo (sdd), walden o restare in legacy? [legacy/sdd/walden] (default: legacy): ' >&2
    local reply=""
    if IFS= read -r reply; then
      case "$reply" in
        ""|legacy|n|N|no|NO|No)
          info "SPEC_ENGINE non impostato: il progetto resta in modalità legacy."
          ;;
        sdd|y|Y|yes|YES|Yes|s|S|si|SI|Si|sì|SÌ|Sì)
          SPEC_ENGINE_EFF=sdd
          set_taskflow_option SPEC_ENGINE sdd
          ok ".taskflow: SPEC_ENGINE=sdd (attivato su conferma opt-in)"
          ;;
        walden)
          SPEC_ENGINE_EFF=walden
          resolve_walden_engine
          set_taskflow_option SPEC_ENGINE "$SPEC_ENGINE_EFF"
          ok ".taskflow: SPEC_ENGINE=$SPEC_ENGINE_EFF (attivato su conferma opt-in)"
          ;;
        *)
          info "Scelta '$reply' non riconosciuta: il progetto resta in modalità legacy."
          ;;
      esac
    else
      info "SPEC_ENGINE non impostato: il progetto resta in modalità legacy."
    fi
  else
    info "SPEC_ENGINE non configurato in .taskflow: il progetto resta in modalità legacy (compatibilità retroattiva). Per attivare Spec-Driven nativo rilancia con --upgrade --spec-engine sdd (o --spec-engine walden)."
  fi
}

if [ "$UPDATE" = 1 ]; then
  # Aggiorna sempre i template SDD (non distruttivo sui documenti delle spec esistenti).
  put "$SRC/common/specs/_TEMPLATE_REQUIREMENTS.md" specs/_TEMPLATE_REQUIREMENTS.md always
  put "$SRC/common/specs/_TEMPLATE_DESIGN.md" specs/_TEMPLATE_DESIGN.md always
  # In aggiornamento la squadra si aggiunge solo se la chiedi con --team.
  install_team
  enable_agentic
  enable_state_branch
  enable_finish_mode
  configure_spec_engine_upgrade
  ensure_graphify_gitignore
  bash tools/task.sh check || true
  graphify_state
  graphify_subrepos_state
  ok "Aggiornato. Controlla con: git diff tools/ WORKFLOW.md"
  exit 0
fi

# --- 2. configurazione
SPEC_ENGINE_EFF="${SPEC_ENGINE_ARG:-sdd}"
resolve_walden_engine
if [ ! -e .taskflow ] || [ "$FORCE" = 1 ]; then
  P=1; B=1
  if [ "$LOCAL" = 1 ]; then P=0; B="$AGENTIC"; fi
  sed -e "s/^BASE_BRANCH=.*/BASE_BRANCH=$BASE/" -e "s/^PUSH=.*/PUSH=$P/" -e "s/^BRANCHES=.*/BRANCHES=$B/" -e "s/^SPEC_ENGINE=.*/SPEC_ENGINE=$SPEC_ENGINE_EFF/" "$SRC/common/.taskflow" > .taskflow
  ok ".taskflow (base: $BASE, spec-engine: $SPEC_ENGINE_EFF$([ "$LOCAL" = 1 ] && echo ', modalità locale'))"
else
  info "Esiste già, lo lascio: .taskflow"
  if [ -n "$SPEC_ENGINE_ARG" ]; then
    set_taskflow_option SPEC_ENGINE "$SPEC_ENGINE_EFF"
    ok ".taskflow: SPEC_ENGINE=$SPEC_ENGINE_EFF"
  fi
fi
enable_agentic
enable_state_branch
enable_finish_mode

install_team

# --- 3. template (quelli dello stack se non generico)
if [ "$STACK" = generic ]; then
  put "$SRC/common/specs/_TEMPLATE.md" specs/_TEMPLATE.md
  put "$SRC/common/tasks/_TEMPLATE.md" tasks/_TEMPLATE.md
else
  put "$SRC/stacks/$STACK/specs/_TEMPLATE.md" specs/_TEMPLATE.md
  put "$SRC/stacks/$STACK/tasks/_TEMPLATE.md" tasks/_TEMPLATE.md
fi
put "$SRC/common/specs/_TEMPLATE_REQUIREMENTS.md" specs/_TEMPLATE_REQUIREMENTS.md
put "$SRC/common/specs/_TEMPLATE_DESIGN.md" specs/_TEMPLATE_DESIGN.md

# --- 4. CI
case "$CI" in
  github) put "$SRC/ci/github/.github/workflows/taskflow.yml" .github/workflows/taskflow.yml ;;
  gitlab) put "$SRC/ci/gitlab/.gitlab-ci.yml" .gitlab-ci.yml ;;
esac
if [ "$CI" = github ] && [ -f .github/workflows/taskflow.yml ] && { [ "$BASE" != develop ] || [ "$RELEASE" != main ]; }; then
  sed -i.bak "s|\[develop, main\]|[$BASE, $RELEASE]|" .github/workflows/taskflow.yml && rm -f .github/workflows/taskflow.yml.bak
fi

# --- 5. CLAUDE.md e AGENTS.md (la sezione del flusso una sola volta, col marcatore)
MARK="<!-- taskflow -->"
# CLAUDE.md si crea sempre, come prima di SPEC-014; con --no-claude-md non si tocca. Se esiste, riceve la sezione.
if [ "$NO_CLAUDE_MD" = 1 ]; then
  info "CLAUDE.md non toccato (--no-claude-md)"
elif [ -f CLAUDE.md ] && ! grep -q "$MARK" CLAUDE.md; then
  { echo; echo "$MARK"; cat "$SRC/stacks/$STACK/CLAUDE.md"; } >> CLAUDE.md; ok "CLAUDE.md (sezione aggiunta)"
elif [ -f CLAUDE.md ]; then
  info "CLAUDE.md contiene già la sezione del flusso"
else
  { echo "$MARK"; cat "$SRC/stacks/$STACK/CLAUDE.md"; } > CLAUDE.md; ok "CLAUDE.md"
fi
# AGENTS.md esistente riceve la stessa sezione una sola volta. Quello appena copiato dallo scaffold è già a posto.
if [ -f AGENTS.md ] && ! grep -q "$MARK" AGENTS.md && ! cmp -s "$SRC/common/AGENTS.md" AGENTS.md; then
  { echo; echo "$MARK"; cat "$SRC/stacks/$STACK/CLAUDE.md"; } >> AGENTS.md; ok "AGENTS.md (sezione aggiunta)"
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
HOOKS_CUR="$(git config --get core.hooksPath || true)"
if [ -n "$HOOKS_PATH" ]; then
  git config core.hooksPath "$HOOKS_PATH"; ok "Hook attivi (core.hooksPath=$HOOKS_PATH, forzato con --hooks-path)"
elif [ -z "$HOOKS_CUR" ] || [ "$HOOKS_CUR" = tools/hooks ]; then
  git config core.hooksPath tools/hooks; ok "Hook attivi (core.hooksPath=tools/hooks)"
else
  echo "⚠ core.hooksPath è già \"$HOOKS_CUR\": non lo cambio, per non disattivare i hook esistenti." >&2
  echo "  Aggiungi questa riga al pre-commit già in uso in $HOOKS_CUR:" >&2
  echo "    bash tools/hooks/pre-commit || exit \$?" >&2
  echo "  Oppure rilancia con --hooks-path tools/hooks per forzare il cambio." >&2
fi
if [ -n "$STATE_BRANCH" ]; then
  # Il ramo di stato nasce al primo comando di stato: fino ad allora check lo segnala come mancante, ed è voluto.
  if ! check_out="$(bash tools/task.sh check 2>&1)"; then
    printf '%s\n' "$check_out" >&2
    if [ "$TEAM_WRITTEN" = 0 ] && printf '%s\n' "$check_out" | grep '^✗' | grep -vq "Ramo di stato $STATE_BRANCH mancante"; then exit 1; fi
    info "check segnala il ramo di stato $STATE_BRANCH finché il primo comando di stato non lo crea dal ramo base."
    [ "$TEAM_WRITTEN" = 0 ] || info "check fallisce finché non confermi team.tsv: è voluto, la squadra proposta va rivista da una persona."
  else
    printf '%s\n' "$check_out"
  fi
elif ! bash tools/task.sh check; then
  [ "$TEAM_WRITTEN" = 1 ] || exit 1
  info "check fallisce finché non confermi team.tsv: è voluto, la squadra proposta va rivista da una persona."
fi
[ -n "$TEAM" ] || [ "$AGENTIC" != 1 ] ||
  info "Nessuna squadra: per proporne una per la tecnologia del progetto usa install.sh --update --team kmp|ios|godot|web|generic."

ensure_graphify_gitignore
graphify_state
graphify_subrepos_state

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
