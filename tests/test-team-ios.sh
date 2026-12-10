#!/usr/bin/env bash
# Suite isolata per SPEC-031 (T-031-01): preset --team ios e profilo agente ios-dev.
set -euo pipefail

HERE="$(cd "$(dirname "$0")/.." && pwd -P)"
T="$(mktemp -d "${TMPDIR:-/tmp}/test-team-ios.XXXXXXXX")"
trap 'rm -rf "$T"' EXIT

PASS=0; FAIL=0
ok() { PASS=$((PASS + 1)); echo "  ok   $*"; }
fail() { FAIL=$((FAIL + 1)); echo "  FAIL $*"; }

echo "Preset squadra iOS e profilo ios-dev"

# 1. File scaffold e parità Codex TOML + init-wizard
for f in scaffold/stacks/ios/team.tsv scaffold/common/agents/ios-dev.md scaffold/common/agents/codex/ios-dev.toml; do
  [ -f "$HERE/$f" ] && ok "esiste $f" || fail "manca $f"
done

if diff -q "$HERE/tools/init-wizard.sh" "$HERE/scaffold/common/tools/init-wizard.sh" >/dev/null; then
  ok "tools/init-wizard.sh coincide con scaffold/common/tools/init-wizard.sh"
else
  fail "tools/init-wizard.sh diverge dallo scaffold"
fi

# Verifica sezioni richieste in ios-dev.md
for kw in "SwiftUI" "UIKit" "MVVM" "KMP" ".yml" "dispositivi medici" "VoiceOver" "44×44 pt"; do
  if grep -qF "$kw" "$HERE/scaffold/common/agents/ios-dev.md"; then
    ok "ios-dev.md contiene '$kw'"
  else
    fail "ios-dev.md non contiene '$kw'"
  fi
done

# Rigenerazione build-codex.py identica a scaffold/common/agents/codex/ios-dev.toml
cp -R "$HERE/scaffold/common/agents" "$T/agents"
python3 "$T/agents/build-codex.py" >/dev/null
if cmp -s "$T/agents/codex/ios-dev.toml" "$HERE/scaffold/common/agents/codex/ios-dev.toml"; then
  ok "codex/ios-dev.toml identico all'output di build-codex.py"
else
  fail "codex/ios-dev.toml diverge da build-codex.py"
fi

# 2. install.sh --team ios
P1="$T/proj-ios"
mkdir -p "$P1"
git -C "$P1" init -q -b develop
bash "$HERE/install.sh" --agentic --local --team ios --ci none "$P1" >/dev/null

cmp -s "$HERE/scaffold/common/agents/ios-dev.md" "$P1/.claude/agents/ios-dev.md" \
  && ok "install --team ios copia .claude/agents/ios-dev.md" \
  || fail ".claude/agents/ios-dev.md mancante o diverso"

cmp -s "$HERE/scaffold/common/agents/codex/ios-dev.toml" "$P1/.codex/agents/ios-dev.toml" \
  && ok "install --team ios copia .codex/agents/ios-dev.toml" \
  || fail ".codex/agents/ios-dev.toml mancante o diverso"

grep -q $'\tios-dev\t' "$P1/team.tsv" \
  && ok "team.tsv usa profilo ios-dev" \
  || fail "team.tsv non usa ios-dev"

# Conferma team.tsv e verifica task.sh check
sed -i.bak 's/^# confermato:.*/# confermato: valerio 2026-12-10/; s/tu@macchina/valerio@mac/g' "$P1/team.tsv" && rm -f "$P1/team.tsv.bak"
if (cd "$P1" && bash tools/task.sh check >/dev/null); then
  ok "team.tsv iOS confermato supera task.sh check"
else
  fail "task.sh check fallito dopo conferma team.tsv iOS"
fi

# 3. install.sh --team ios --client claude
P2="$T/proj-ios-claude"
mkdir -p "$P2"
git -C "$P2" init -q -b develop
bash "$HERE/install.sh" --agentic --local --team ios --client claude --ci none "$P2" >/dev/null
non_claude="$(awk -F'\t' '!/^#/ && NF>=6 && $5 != "claude" && $5 != "client" {print $1":"$5}' "$P2/team.tsv")"
if [ -z "$non_claude" ]; then
  ok "install --team ios --client claude imposta tutti i membri su claude"
else
  fail "membri non claude trovati: $non_claude"
fi

# 4. init-wizard.sh include il preset ios
grep -q "'ios'" "$HERE/tools/init-wizard.sh" \
  && ok "init-wizard.sh include il preset ios" \
  || fail "init-wizard.sh non include ios"

echo "Risultato: $PASS ok, $FAIL falliti"
[ "$FAIL" = 0 ]
