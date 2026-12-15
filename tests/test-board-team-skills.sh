#!/usr/bin/env bash
# SPEC-029 / T-029-01: board --json espone il blocco team (team.tsv) e le skill dei task.
# Autonomo: crea un repository temporaneo in modalità locale (PUSH=0, BRANCHES=0).
set -euo pipefail

HERE="$(cd "$(dirname "$0")/.." && pwd)"
T="$(mktemp -d)"
trap '[ -n "${KEEP:-}" ] || rm -rf "$T"' EXIT
REPO="$T/repo"
mkdir "$REPO"; cd "$REPO"
git init -q -b develop
git config user.name "Collaudo team skills"
git config user.email teamskills@example.invalid
bash "$HERE/install.sh" --local --ci none --spec-engine legacy "$REPO" >/dev/null
git add .
git commit -qm init

tf() { TASKFLOW_ME=worker@fixture bash tools/task.sh "$@"; }
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
taskfile() { ls tasks/SPEC-000/"$1"-*.md; }
# Valuta un'espressione Python su `d` (il JSON di board --json); stampa True/False e fallisce se non vero.
check_json() { # descrizione espressione
  bash tools/task.sh board --json | python3 -c '
import json, sys
d = json.load(sys.stdin)
t = {x["id"]: x for x in d["tasks"]}
sys.exit(0 if eval(sys.argv[1]) else 1)
' "$2" || fail "$1 ($2)"
}

tf new-spec "Team" >/dev/null
for n in 1 2 3; do tf new-task SPEC-000 "Task $n" >/dev/null; done
# T-000-01: skills nel front matter, senza owner. T-000-02: skills + owner di un membro. T-000-03: nulla.
sed -i.bak 's/^created_at:/skills: walden, graphify\ncreated_at:/' "$(taskfile T-000-01)"
sed -i.bak 's/^owner:.*/owner: andrea\/sviluppatore@mac/; s/^created_at:/skills: graphify, walden\ncreated_at:/' "$(taskfile T-000-02)"
rm -f tasks/SPEC-000/*.bak
git add specs tasks
git commit -qm spec
tf freeze SPEC-000 >/dev/null

# 1) senza team.tsv
[ ! -e team.tsv ] || fail "team.tsv non doveva esistere senza --team"
check_json "team assente" 'd["team"] == {"present": False, "confirmed": False, "confirmed_by": "", "preset": "", "members": []}'
check_json "skills task con front matter" 't["T-000-01"]["skills"] == ["walden", "graphify"]'
check_json "skills task senza campo" 't["T-000-03"]["skills"] == []'
# senza team.tsv l'owner non aggiunge nulla
check_json "skills senza team" 't["T-000-02"]["skills"] == ["graphify", "walden"]'

# 2) team.tsv confermato, preset kmp, skill dei membri
write_team() { # riga di conferma
  {
    printf '# Squadra del progetto (SPEC-003 RF-4), preset "kmp". È una proposta.\n'
    printf '# preset: kmp\n'
    printf '# confermato:%s\n' "$1"
    printf 'membro\tpersona@macchina\truolo\tprofilo\tclient\tmodello\teffort\tskill\tcapacità\tlivelli\n'
    printf 'specialista\tandrea@mac\tspecialista\t-\tclaude\topus\thigh\t-\tgit\tforte\n'
    printf 'sviluppatore\tandrea@mac\tworker\tmobile-dev\tclaude\tsonnet\tmedium\twalden, irt-android-kmp-cmp-dev, graphify\tgit, jdk17\tbase, forte\n'
    printf 'revisore\tandrea@mac\trevisore\tmobile-dev\tcodex\tdefault\thigh\tgraphify\tgit\tforte\n'
  } > team.tsv
  git add team.tsv; git commit -q --no-verify -m "team"
}
write_team " andrea 2026-12-10"
check_json "team presente e confermato" 'd["team"]["present"] is True and d["team"]["confirmed"] is True and d["team"]["confirmed_by"] == "andrea 2026-12-10" and d["team"]["preset"] == "kmp"'
check_json "membri" '[m["member"] for m in d["team"]["members"]] == ["specialista", "sviluppatore", "revisore"]'
check_json "campi del membro" '(lambda m: m["person_machine"] == "andrea@mac" and m["role"] == "worker" and m["profile"] == "mobile-dev" and m["client"] == "claude" and m["model"] == "sonnet" and m["effort"] == "medium" and m["skills"] == ["walden", "irt-android-kmp-cmp-dev", "graphify"] and m["capabilities"] == ["git", "jdk17"] and m["levels"] == ["base", "forte"])(d["team"]["members"][1])'
check_json "skill '-' escluse" 'd["team"]["members"][0]["skills"] == []'
check_json "skills task senza owner" 't["T-000-01"]["skills"] == ["walden", "graphify"]'
check_json "merge skill del membro senza duplicati" 't["T-000-02"]["skills"] == ["graphify", "walden", "irt-android-kmp-cmp-dev"]'
check_json "task senza skills né owner" 't["T-000-03"]["skills"] == []'

# 2b) owner persona/agente@macchina: agente = modello sanitizzato (o client se il modello è default/-)
{
  printf 'membro\tpersona@macchina\truolo\tprofilo\tclient\tmodello\teffort\tskill\tcapacità\tlivelli\n'
  printf 'copilot\tada@mac\tworker\t-\tcopilot\tgithub-copilot/claude-sonnet-4.5\tmedium\tgraphify, skill-copilot\tgit\tbase, forte\n'
  printf 'codexer\tada@mac\tworker\t-\tcodex\tdefault\tmedium\tskill-codex, walden\tgit\tbase, forte\n'
  printf 'altro\tbob@mac\tworker\t-\tcodex\tdefault\tmedium\tskill-altro\tgit\tbase, forte\n'
} > team.tsv
git add team.tsv; git commit -q --no-verify -m "team modelli"
set_owner() { sed -i.bak "s|^owner:.*|owner: $2|" "$(taskfile "$1")"; rm -f "$(taskfile "$1")".bak; git add tasks; git commit -qm "owner $2" --no-verify; }
set_owner T-000-02 'ada/github-copilot-claude-sonnet-4.5@mac'
check_json "owner persona/modello@macchina" 't["T-000-02"]["skills"] == ["graphify", "walden", "skill-copilot"]'
set_owner T-000-02 'ada/codex@mac'
check_json "owner persona/client@macchina con modello default" 't["T-000-02"]["skills"] == ["graphify", "walden", "skill-codex"]'
set_owner T-000-02 'ada/copilot@mac'
check_json "owner persona/membro@macchina" 't["T-000-02"]["skills"] == ["graphify", "walden", "skill-copilot"]'
set_owner T-000-02 'ada/altro-modello@mac'
check_json "owner con agente sconosciuto" 't["T-000-02"]["skills"] == ["graphify", "walden"]'
set_owner T-000-02 'bob/github-copilot-claude-sonnet-4.5@mac'
check_json "owner di un'altra persona" 't["T-000-02"]["skills"] == ["graphify", "walden"]'

# 3) team.tsv in bozza
write_team ""
check_json "team in bozza" 'd["team"]["present"] is True and d["team"]["confirmed"] is False and d["team"]["confirmed_by"] == "" and len(d["team"]["members"]) == 3'

# 4) T-029-02: rendering HTML di board-view.py (box Agenti e squadra, pill skill, escaping, CSP)
BV="$HERE/tools/board-view.py"
python3 -m py_compile "$BV" || fail "py_compile board-view.py"
diff -u "$BV" "$HERE/scaffold/common/tools/board-view.py" >/dev/null || fail "board-view.py diverge dallo scaffold"
if grep -qiE '<script[^>]*>[^<]' "$BV"; then fail "board-view.py contiene script inline"; fi
render_board() { # JSON del board su stdin, pagina HTML su stdout
  BV="$BV" python3 -c '
import importlib.util, json, os, sys
sys.dont_write_bytecode = True
spec = importlib.util.spec_from_file_location("board_view", os.environ["BV"])
bv = importlib.util.module_from_spec(spec); spec.loader.exec_module(bv)
d = json.load(sys.stdin)
print(bv.render_page([{"folder": "/x/prog", "data": d}], 20, None))
'
}
check_html() { # descrizione, file, pattern grep -E che deve comparire
  grep -Eq -- "$3" "$2" || fail "$1 ($3)"
}
check_no_html() { # descrizione, file, pattern grep -E che NON deve comparire
  ! grep -Eq -- "$3" "$2" || fail "$1 ($3)"
}
# bozza (team.tsv corrente, task con skills)
bash tools/task.sh board --json | render_board > "$T/draft.html"
check_html "box Agenti e squadra" "$T/draft.html" 'Agenti e squadra'
check_html "stato in bozza" "$T/draft.html" 'preset kmp · in bozza'
check_html "pill skill sul task" "$T/draft.html" 'T-000-01.*skill walden'
check_html "pill skill del membro" "$T/draft.html" 'skill graphify'
check_html "client/modello del membro" "$T/draft.html" 'codex/default'
check_no_html "nessun script inline" "$T/draft.html" '<script[^>]*>[^<]'
# confermato, membri kmp
write_team " andrea 2026-12-10"
bash tools/task.sh board --json | render_board > "$T/confirmed.html"
check_html "stato confermata" "$T/confirmed.html" 'preset kmp · confermata da andrea 2026-12-10'
check_html "membro e ruolo" "$T/confirmed.html" 'sviluppatore'
check_html "profilo" "$T/confirmed.html" 'profilo mobile-dev'
check_html "client/modello" "$T/confirmed.html" 'claude/sonnet'
check_html "livelli" "$T/confirmed.html" 'livello base'
check_html "capacità" "$T/confirmed.html" 'cap jdk17'
check_html "skill del membro" "$T/confirmed.html" 'skill irt-android-kmp-cmp-dev'
check_no_html "profilo '-' non mostrato" "$T/confirmed.html" 'profilo -<'
check_no_html "nessun script inline" "$T/confirmed.html" '<script[^>]*>[^<]'
# team.tsv assente
git rm -q team.tsv; git commit -q --no-verify -m "senza team"
bash tools/task.sh board --json | render_board > "$T/absent.html"
check_html "box senza team.tsv" "$T/absent.html" 'Agenti e squadra'
check_html "avviso pulito" "$T/absent.html" 'Nessun team.tsv configurato'
check_html "pill skill dei task anche senza team" "$T/absent.html" 'T-000-01.*skill walden'
# team o skills mancanti dal JSON, e XSS
BV="$BV" python3 - <<'PY' || fail "rendering robusto/XSS di board-view.py"
import importlib.util, os, sys
sys.dont_write_bytecode = True
spec = importlib.util.spec_from_file_location("board_view", os.environ["BV"])
bv = importlib.util.module_from_spec(spec); spec.loader.exec_module(bv)
def check(cond, msg):
    if not cond: sys.exit("FAIL: " + msg)
X = '<script>alert(1)</script>'
def page(team, skills):
    t = {"id": "T-1-01", "title": "t", "spec": "SPEC-1", "section": "in_corso", "owner": "a/b@c", "branch": ""}
    if skills is not None: t["skills"] = skills
    d = {"source": {}, "sections": {"in_corso": ["T-1-01"]}, "tasks": [t], "specs": []}
    if team is not None: d["team"] = team
    return bv.render_page([{"folder": "/x/p", "data": d}], 20, None)
for team, skills in ((None, None), ({}, []), (None, ["ok"])):
    p = page(team, skills)
    check("Agenti e squadra" in p and "Nessun team.tsv configurato" in p, "team mancante: avviso")
check("skill ok" in p, "skill del task")
member = {"member": X, "person_machine": X, "role": X, "profile": X, "client": X, "model": X,
          "skills": [X], "capabilities": [X], "levels": [X]}
p = page({"present": True, "confirmed": False, "confirmed_by": X, "preset": X, "members": [member]}, [X])
check("<script" not in p.replace('<script src="/board.js" defer></script>', "").lower(), "XSS: script non escapato")
check(p.count("&lt;script&gt;alert(1)&lt;/script&gt;") >= 8, "XSS: valori escapati")
PY

# 5) sintassi, identità con lo scaffold, check
bash -n "$HERE/tools/task.sh" || fail "bash -n tools/task.sh"
diff -u "$HERE/tools/task.sh" "$HERE/scaffold/common/tools/task.sh" >/dev/null || fail "tools/task.sh e scaffold/common/tools/task.sh differiscono"
( cd "$HERE" && bash tools/task.sh check >/dev/null ) || fail "task.sh check fallisce nel repository"

echo "OK: test-board-team-skills"
