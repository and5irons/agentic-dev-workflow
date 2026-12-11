#!/usr/bin/env bash
# SPEC-040 RF-3 e RF-4 (T-040-03): verifica la documentazione del flusso
# Knowledge Graph multi-repo opt-in e documentazione as-is compatta.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORKFLOW="$ROOT/WORKFLOW.md"
SCAFFOLD_WORKFLOW="$ROOT/scaffold/common/WORKFLOW.md"
README="$ROOT/README.md"

fail() {
  echo "ERRORE: $*" >&2
  exit 1
}

require_grep() {
  local file="$1"
  local pattern="$2"
  local desc="$3"
  if ! grep -Eq -- "$pattern" "$file"; then
    fail "$(basename "$file"): manca '$desc' (pattern: $pattern)"
  fi
}

# 1. WORKFLOW.md e scaffold/common/WORKFLOW.md devono essere allineati
cmp -s "$WORKFLOW" "$SCAFFOLD_WORKFLOW" || fail "WORKFLOW.md e scaffold/common/WORKFLOW.md differiscono"

# 2. Verifica tutte le regole chiave in WORKFLOW.md, scaffold/common/WORKFLOW.md e README.md
for doc in "$WORKFLOW" "$SCAFFOLD_WORKFLOW" "$README"; do
  [[ -f "$doc" ]] || fail "File mancante: $doc"

  require_grep "$doc" '^## Knowledge Graph multi-repo opt-in e documentazione as-is compatta$' \
    "titolo sezione Knowledge Graph multi-repo"

  # Opt-in esplicito (mai automatico), grafi AST locali, graphify-out/, 0 token LLM, --with-subrepo-graphs
  require_grep "$doc" 'opt-in' "scelta opt-in"
  require_grep "$doc" 'mai automatic' "divieto generazione automatica"
  require_grep "$doc" 'grafi AST locali' "grafi AST locali"
  require_grep "$doc" 'graphify-out/' "directory graphify-out/"
  require_grep "$doc" '0 token LLM' "costo 0 token LLM"
  require_grep "$doc" '--with-subrepo-graphs' "flag --with-subrepo-graphs"
  require_grep "$doc" '\.gitignore' "gestione .gitignore per graphify-out/"

  # .graphifyignore per artefatti di build / archivi / componenti sconnessi
  require_grep "$doc" '\.graphifyignore' "uso di .graphifyignore"
  require_grep "$doc" 'artefatti di build' "esclusione artefatti di build"
  require_grep "$doc" 'archivi' "esclusione archivi"
  require_grep "$doc" 'componenti sconnessi' "riduzione componenti sconnessi"

  # Documentazione as-is compatta verificata dal codice + grafo unificato nell'hub + riduzione token
  require_grep "$doc" 'as-is.*compatta' "documentazione as-is compatta"
  require_grep "$doc" 'verificata.*codice' "documentazione verificata dal codice"
  require_grep "$doc" 'grafo unificato' "grafo unificato nell'hub"
  require_grep "$doc" 'consumo di token' "riduzione consumo di token"

  # Regole di verità: codice fonte di verità, nessuna riscrittura automatica spec approvate/congelate, divergenze solo segnalate
  require_grep "$doc" 'fonte di verità' "codice come fonte di verità"
  require_grep "$doc" '(non riscrive mai automaticamente|senza mai riscrivere automaticamente).*specifiche approvate o congelate' \
    "divieto riscrittura automatica spec approvate/congelate"
  require_grep "$doc" 'divergenze.*solo segnalate' "divergenze solo segnalate"

  # Flusso branch: develop → develop, nessuna propagazione automatica su release/master
  require_grep "$doc" 'develop → develop' "flusso branch develop → develop"
  require_grep "$doc" 'senza propagazione automatica su `release`/`master`' \
    "nessuna propagazione automatica su release/master"
done

# 3. README rimanda alla sezione dedicata in scaffold/common/WORKFLOW.md
require_grep "$README" 'scaffold/common/WORKFLOW\.md#knowledge-graph-multi-repo-opt-in-e-documentazione-as-is-compatta' \
  "link da README.md alla sezione in WORKFLOW.md"

echo "test-doc-graphify-multirepo: ok"
