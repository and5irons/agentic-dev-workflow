#!/usr/bin/env bash
# SPEC-041 RF-2 (T-041-03): verifica profili agente (reviewer, ios-dev, mobile-dev + Codex)
# e guide (AGENTIC.md, AGENTS.md + scaffold/common/) su ispezione helper UI,
# distinzione verifica statica/build vs runtime e separazione deliver+review vs test manuale umano.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd -P)"
T="$(mktemp -d "${TMPDIR:-/tmp}/test-agent-profiles-ui-review.XXXXXXXX")"
trap 'rm -rf "$T"' EXIT

PASS=0
FAIL=0

ok() {
  PASS=$((PASS + 1))
  echo "  ok   $*"
}

fail() {
  FAIL=$((FAIL + 1))
  echo "  FAIL $*" >&2
}

require_regex() {
  local file="$1"
  local pattern="$2"
  local desc="$3"
  local rel="${file#"$ROOT"/}"
  if tr '\n' ' ' < "$file" | grep -Eiq -- "$pattern"; then
    ok "$rel: $desc"
  else
    fail "$rel: manca '$desc' (pattern: $pattern)"
  fi
}

echo "SPEC-041 T-041-03: profili agente e guide UI/test manuale"

# 1. AC-1: lettura integrale dei file modificati + ispezione helper, classi base ed extension
#    anche su righe non toccate dal diff (Markdown e TOML Codex).
AGENT_FILES=(
  "$ROOT/agents/reviewer.md"
  "$ROOT/scaffold/common/agents/ios-dev.md"
  "$ROOT/scaffold/common/agents/mobile-dev.md"
  "$ROOT/scaffold/common/agents/codex/ios-dev.toml"
  "$ROOT/scaffold/common/agents/codex/mobile-dev.toml"
)

for f in "${AGENT_FILES[@]}"; do
  if [ ! -f "$f" ]; then
    fail "file mancante: ${f#"$ROOT"/}"
    continue
  fi
  require_regex "$f" 'legg[ie] per intero' "obbligo lettura integrale dei file modificati"
  require_regex "$f" 'helper, classi base ed extension' "ispezione helper, classi base ed extension"
  require_regex "$f" 'righe non toccate dal diff' "ispezione righe non toccate dal diff"
  require_regex "$f" 'doppio scaling' "esempio doppio scaling"
  require_regex "$f" 'doppio binding' "esempio doppio binding"
  require_regex "$f" 'lifecycle' "esempio lifecycle"
done

# Rigenerazione Codex TOML coerente con build-codex.py
cp -R "$ROOT/scaffold/common/agents" "$T/agents"
python3 "$T/agents/build-codex.py" >/dev/null
for name in ios-dev mobile-dev; do
  if cmp -s "$T/agents/codex/${name}.toml" "$ROOT/scaffold/common/agents/codex/${name}.toml"; then
    ok "codex/${name}.toml allineato a build-codex.py"
  else
    fail "codex/${name}.toml diverge dall'output di build-codex.py"
  fi
done

# 2. AC-2: dichiarazione esplicita verifica solo statica/build vs anche a runtime sui criteri UI
for f in "${AGENT_FILES[@]}" "$ROOT/AGENTIC.md" "$ROOT/scaffold/common/AGENTIC.md"; do
  require_regex "$f" 'criteri UI' "riferimento ai criteri UI"
  require_regex "$f" 'solo statica/build' "menzione verifica solo statica/build"
  require_regex "$f" 'anche a runtime' "menzione verifica anche a runtime"
done

# 3. AC-3: allineamento AGENTIC.md e separazione deliver+review vs verifica manuale + merge/push
if cmp -s "$ROOT/AGENTIC.md" "$ROOT/scaffold/common/AGENTIC.md"; then
  ok "AGENTIC.md e scaffold/common/AGENTIC.md sono identici"
else
  fail "AGENTIC.md e scaffold/common/AGENTIC.md differiscono"
fi

GUIDE_FILES=(
  "$ROOT/AGENTIC.md"
  "$ROOT/scaffold/common/AGENTIC.md"
  "$ROOT/AGENTS.md"
  "$ROOT/scaffold/common/AGENTS.md"
)

for f in "${GUIDE_FILES[@]}"; do
  if [ ! -f "$f" ]; then
    fail "file mancante: ${f#"$ROOT"/}"
    continue
  fi
  require_regex "$f" 'REQUIRE_HUMAN_TEST=1' "menzione REQUIRE_HUMAN_TEST=1"
  require_regex "$f" 'deliver \+ review' "responsabilità agente deliver + review"
  require_regex "$f" 'verifica manuale' "responsabilità umana verifica manuale"
  require_regex "$f" 'autorizzazione a' "autorizzazione umana a merge/push"
  require_regex "$f" 'merge/push' "riferimento esplicito a merge/push"
  require_regex "$f" 'task\.sh confirm-test' "comando task.sh confirm-test"
  require_regex "$f" '--skip-human-test' "bypass --skip-human-test"
  require_regex "$f" 'istruzione esplicita dell.utente' "bypass solo su istruzione esplicita dell'utente"
done

# Verifica che AGENTIC.md riporti anche il controllo helper/extension nella fase di revisione
for f in "$ROOT/AGENTIC.md" "$ROOT/scaffold/common/AGENTIC.md"; do
  require_regex "$f" 'helper, classi base ed extension' "revisione helper/extension in AGENTIC.md"
  require_regex "$f" 'righe non toccate dal diff' "righe non toccate dal diff in AGENTIC.md"
done

echo "Risultato: $PASS ok, $FAIL falliti"
[ "$FAIL" -eq 0 ]
