#!/usr/bin/env bash
# T-048-16 (SPEC-048, R6.AC3): distribuzione dell'Impact Explorer con install.sh e --upgrade.
# - AC-1: in repository Git temporanei, installazione da zero e aggiornamento di un'installazione precedente con
#   configurazione personalizzata; confronto byte a byte di moduli e strumenti con lo scaffold; dati e motore invariati.
# - AC-2: la pagina installata si apre con la dashboard reale (mono-repo e hub; spec legacy, SDD e Walden locale)
#   senza AI, grafi, CLI Walden né rete; task-auto non viene installato.
# Autonomo e veloce: server HTTP reale su 127.0.0.1 (porta effimera), nessun browser. Compatibile con bash 3.2.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd -P)"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/test-impact-install.XXXXXXXX")"
SERVER_PID=""
cleanup() { [ -z "$SERVER_PID" ] || kill "$SERVER_PID" 2>/dev/null || true; rm -rf "$TMP"; }
trap cleanup EXIT

export PYTHONDONTWRITEBYTECODE=1 GIT_TERMINAL_PROMPT=0 TASKFLOW_ME="ada@mac"
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null
export HOME="$TMP/home"; mkdir -p "$HOME"
# Nessuna AI né CLI Walden: chiavi rimosse e PATH senza walden/graphify.
unset ANTHROPIC_API_KEY OPENAI_API_KEY GEMINI_API_KEY GOOGLE_API_KEY OPENROUTER_API_KEY || true
PATH="$(python3 - "$PATH" <<'PY'
import os, sys
keep = [d for d in sys.argv[1].split(os.pathsep)
        if d and not any(os.access(os.path.join(d, n), os.X_OK) for n in ("walden", "graphify"))]
print(os.pathsep.join(keep))
PY
)"
export PATH
command -v walden >/dev/null 2>&1 && { echo "FAIL: walden nel PATH"; exit 1; }

INSTALL="$ROOT/install.sh"
SCAFFOLD_TOOLS="$ROOT/scaffold/common/tools"
FAILS=0
ok()   { echo "  ok   $*"; }
fail() { echo "  FAIL $*"; FAILS=$((FAILS + 1)); }
assert_eq() { if [ "$2" = "$3" ]; then ok "$1"; else fail "$1 (atteso='$3', ottenuto='$2')"; fi; }
assert_file() { if [ -f "$2" ]; then ok "$1"; else fail "$1 (assente: $2)"; fi; }
assert_absent() { if [ ! -e "$2" ]; then ok "$1"; else fail "$1 (presente: $2)"; fi; }
assert_same() { if cmp -s "$2" "$3"; then ok "$1"; else fail "$1 ($2 diverge da $3)"; fi; }

mk_repo() {
  mkdir -p "$1"
  git init -q -b develop "$1"
  git -C "$1" config user.name Test
  git -C "$1" config user.email test@example.invalid
  git -C "$1" config commit.gpgsign false
  git -C "$1" commit -qm init --allow-empty
}
commit_all() { git -C "$1" add -A && git -C "$1" commit -q --no-verify -m "$2"; }  # fixture: l'hook non è oggetto della prova
# Digest di contenuto e permessi di tutti i file, .git escluso, con eventuali percorsi esclusi.
digest() { python3 - "$@" <<'PY'
import hashlib, os, sys
root, skip = sys.argv[1], set(sys.argv[2:])
out = []
for base, dirs, files in os.walk(root):
    dirs[:] = sorted(d for d in dirs if d != ".git")
    for name in sorted(files):
        path = os.path.join(base, name)
        rel = os.path.relpath(path, root)
        if rel in skip:
            continue
        out.append("%s %o %s" % (rel, os.stat(path).st_mode & 0o777, hashlib.sha256(open(path, "rb").read()).hexdigest()))
print(hashlib.sha256("\n".join(out).encode()).hexdigest())
PY
}
modules_of() { (cd "$1" && ls impact_*.py 2>/dev/null | sort | tr '\n' ' '); }
no_bytecode() { [ -z "$(find "$1" \( -name __pycache__ -o -name '*.pyc' \) -print -quit)" ]; }

echo "=== 1. Factory: sorgente, scaffold e installer coerenti ==="
SRC_MODULES="$(modules_of "$ROOT/tools")"
assert_eq "moduli impact_* di tools/ e scaffold/common/tools/ coincidono" "$(modules_of "$SCAFFOLD_TOOLS")" "$SRC_MODULES"
EXPECTED_MODULES="impact_controls.py impact_diff.py impact_evidence.py impact_export.py impact_history.py impact_links.py impact_page.py impact_scene.py impact_snapshot.py impact_sources.py impact_summary.py impact_symbols.py "
assert_eq "elenco atteso dei moduli impact_*" "$SRC_MODULES" "$EXPECTED_MODULES"
for f in board-view.py $SRC_MODULES; do assert_same "scaffold identico a tools/$f" "$ROOT/tools/$f" "$SCAFFOLD_TOOLS/$f"; done
assert_eq "bash -n install.sh" "$(bash -n "$INSTALL" && echo 0 || echo 1)" 0
assert_absent "task-auto.sh non è nello scaffold" "$SCAFFOLD_TOOLS/task-auto.sh"
if grep -q "task-auto" "$INSTALL"; then fail "install.sh non deve citare task-auto"; else ok "install.sh non cita task-auto"; fi

check_install() { # check_install <etichetta> <repo>: moduli, dashboard e motore uguali allo scaffold; niente task-auto
  local label="$1" repo="$2" f
  assert_eq "$label: stessi moduli impact_* dello scaffold" "$(modules_of "$repo/tools")" "$SRC_MODULES"
  for f in board-view.py task.sh $SRC_MODULES; do assert_same "$label: tools/$f identico allo scaffold" "$SCAFFOLD_TOOLS/$f" "$repo/tools/$f"; done
  assert_absent "$label: task-auto.sh non installato" "$repo/tools/task-auto.sh"
  if no_bytecode "$repo"; then ok "$label: nessun bytecode"; else fail "$label: bytecode presente"; fi
  assert_eq "$label: task.sh check" "$(cd "$repo" && bash tools/task.sh check >/dev/null 2>&1 && echo 0 || echo 1)" 0
}

echo "=== 2. AC-1: installazione da zero (mono-repo, motore SDD di default) ==="
FRESH="$TMP/fresh"
mk_repo "$FRESH"
bash "$INSTALL" --local --ci none "$FRESH" >/dev/null
check_install "install" "$FRESH"
assert_eq "install: SPEC_ENGINE=sdd di default" "$(sed -n 's/^SPEC_ENGINE=//p' "$FRESH/.taskflow")" sdd
# Idempotenza: una seconda installazione non cambia nulla.
before="$(digest "$FRESH")"
bash "$INSTALL" --update --local --ci none "$FRESH" >/dev/null
assert_eq "install: --update immediato non cambia nulla" "$(digest "$FRESH")" "$before"

echo "=== 3. AC-1: aggiornamento di un'installazione precedente con configurazione personalizzata ==="
OLD="$TMP/old"
mk_repo "$OLD"
bash "$INSTALL" --local --ci none --spec-engine legacy --team generic "$OLD" >/dev/null 2>&1  # team.tsv da confermare: lo fa la persona subito sotto
# Simula la versione precedente: nessun modulo Explorer, dashboard e VERSION vecchie.
rm -f "$OLD"/tools/impact_*.py
printf '# dashboard della versione precedente\n' >> "$OLD/tools/board-view.py"
printf '0.7.5\n' > "$OLD/tools/VERSION"
# Configurazione e dati personalizzati del progetto (non gestiti dall'installer).
printf 'MAX_WORKERS=7\nHUMAN_ID="ada@mac"\nIGNORE_BRANCHES="vecchio release"\n' >> "$OLD/.taskflow"
python3 - "$OLD/team.tsv" <<'PY'
import re, sys
text = open(sys.argv[1], encoding="utf-8").read()
text = re.sub(r"^# confermato:.*$", "# confermato: ada 2026-12-06", text, flags=re.M).replace("tu@macchina", "ada@mac")
open(sys.argv[1], "w", encoding="utf-8").write(text.replace("\topus\t", "\tsonnet\t"))
PY
TEAM_CUSTOM="$(cat "$OLD/team.tsv")"
mkdir -p "$OLD/tools/probes.local"
printf '#!/usr/bin/env bash\necho locale\n' > "$OLD/tools/probes.local/mia.sh"
printf '#!/usr/bin/env bash\necho mio\n' > "$OLD/tools/mio-script.sh"
(cd "$OLD" && bash tools/task.sh new-spec "Spec storica" --legacy >/dev/null)
printf '\n## Appunti\nDati del progetto.\n' >> "$OLD"/specs/SPEC-000-*.md
commit_all "$OLD" "installazione precedente"
assert_eq "precedente: nessun modulo impact_*" "$(modules_of "$OLD/tools")" ""
PRESERVED=".taskflow team.tsv tools/probes.local/mia.sh tools/mio-script.sh"
managed_skip() { # tutto ciò che l'upgrade può riscrivere: motore e documenti gestiti
  (cd "$1" && { ls tools/impact_*.py 2>/dev/null; echo tools/board-view.py; echo tools/VERSION; }) | tr '\n' ' '
}
# shellcheck disable=SC2046
data_before="$(digest "$OLD" $(managed_skip "$OLD") tools/task.sh tools/task-herdr.sh tools/clients.sh tools/avvia.sh tools/hooks/pre-commit AGENTIC.md WORKFLOW.md review-report.schema.json $(cd "$OLD" && ls tools/probes/ tools/probes/param/ 2>/dev/null | grep '\.sh$' | sed 's#^#tools/probes/#') )"
taskflow_before="$(cat "$OLD/.taskflow")"
bash "$INSTALL" --upgrade --local --ci none "$OLD" >/dev/null
check_install "upgrade" "$OLD"
assert_eq "upgrade: VERSION aggiornata dallo scaffold" "$(cat "$OLD/tools/VERSION")" "$(cat "$SCAFFOLD_TOOLS/VERSION")"
assert_eq "upgrade: .taskflow personalizzato invariato" "$(cat "$OLD/.taskflow")" "$taskflow_before"
assert_eq "upgrade: motore legacy preservato (nessuna migrazione a SDD)" "$(sed -n 's/^SPEC_ENGINE=//p' "$OLD/.taskflow")" legacy
for keep in $PRESERVED; do assert_file "upgrade: preservato $keep" "$OLD/$keep"; done
assert_eq "upgrade: MAX_WORKERS e HUMAN_ID preservati" "$(grep -c -E '^(MAX_WORKERS=7|HUMAN_ID="ada@mac")$' "$OLD/.taskflow")" 2
assert_eq "upgrade: team.tsv personalizzato intatto" "$(cat "$OLD/team.tsv")" "$TEAM_CUSTOM"
assert_eq "upgrade: spec e task del progetto invariati" "$(git -C "$OLD" status --porcelain -- specs tasks reviews | wc -l | tr -d ' ')" 0
data_after="$(digest "$OLD" $(managed_skip "$OLD") tools/task.sh tools/task-herdr.sh tools/clients.sh tools/avvia.sh tools/hooks/pre-commit AGENTIC.md WORKFLOW.md review-report.schema.json $(cd "$OLD" && ls tools/probes/ tools/probes/param/ 2>/dev/null | grep '\.sh$' | sed 's#^#tools/probes/#') )"
assert_eq "upgrade: dati e configurazione del progetto invariati (digest)" "$data_after" "$data_before"

echo "=== 4. AC-2: pagina installata, mono-repo e hub, spec legacy/SDD/Walden locale, senza AI né grafi ==="
# mono-repo con motore legacy: $OLD (SPEC-000 legacy). mono-repo SDD con spec SDD e Walden locale (senza CLI): $FRESH.
(cd "$FRESH" && bash tools/task.sh new-spec "Spec nativa" >/dev/null)
printf -- '---\nid: SPEC-001\ntitle: Spec Walden locale\nstatus: draft\nfrozen_at: \nwalden_feature: walden-locale\n---\n## Obiettivo\nSpec con documenti Walden locali.\n' > "$FRESH/specs/SPEC-001.md"
mkdir -p "$FRESH/.walden/specs/walden-locale"
printf '# Requisiti\n\n- **R1.AC1**: The system SHALL funzionare.\n  - Acceptance check: pagina aperta.\n' > "$FRESH/.walden/specs/walden-locale/requirements.md"
printf '# Design\n\nDocumento locale.\n' > "$FRESH/.walden/specs/walden-locale/design.md"
commit_all "$FRESH" "spec sdd e walden locale"
# hub: installazione agentica dedicata con REPOS verso un repository fratello locale e una spec propria.
SIB="$TMP/sib"; mk_repo "$SIB"; printf 'x = 1\n' > "$SIB/codice.py"; commit_all "$SIB" "codice"
HUB="$TMP/hub"; mk_repo "$HUB"
bash "$INSTALL" --local --agentic --ci none "$HUB" >/dev/null
printf 'REPOS="sib=../sib"\n' >> "$HUB/.taskflow"
(cd "$HUB" && bash tools/task.sh new-spec "Spec hub" >/dev/null)
commit_all "$HUB" "hub con spec"
check_install "hub" "$HUB"
DASH_BEFORE_OLD="$(digest "$OLD")"; DASH_BEFORE_FRESH="$(digest "$FRESH")"; DASH_BEFORE_HUB="$(digest "$HUB")"

python3 -B - "$OLD" "$FRESH" "$HUB" <<'PY'
import json, re, subprocess, sys, time, urllib.error, urllib.request

folders = sys.argv[1:]
# (indice progetto, ID spec): legacy mono, SDD e Walden locale, hub.
expected = [(0, 'SPEC-000'), (1, 'SPEC-000'), (1, 'SPEC-001'), (2, 'SPEC-000')]
proc = subprocess.Popen([sys.executable, '-B', f'{folders[0]}/tools/board-view.py', '--port', '0', '--readonly',
                         '--no-auto-graphify', *folders], stdout=subprocess.PIPE, text=True)
try:
    url = proc.stdout.readline().strip()
    assert url.startswith('http://127.0.0.1:'), url

    def get(path):
        try:
            with urllib.request.urlopen(url.rstrip('/') + path, timeout=30) as r:
                return r.status, r.read().decode('utf-8')
        except urllib.error.HTTPError as e:
            return e.code, e.read().decode('utf-8')

    # Avvio: la home risponde per tutti e tre i progetti, senza errori di lettura dello stato.
    status, home = get('/')
    assert status == 200, status
    for folder in folders:
        assert folder.rsplit('/', 1)[-1] in home, folder
    assert 'Walden · walden-locale' in home, 'spec Walden locale non riconosciuta'
    links = re.findall(r'href="(/impact\?project=(\d+)&amp;spec=(SPEC-\d+)&amp;tab=specs)"', home)
    assert sorted({(int(p), s) for _, p, s in links}) == expected, links
    for _, index, spec in sorted({(l[1], l[1], l[2]) for l in links}):
        status, page = get(f'/impact?project={index}&spec={spec}')
        assert status == 200, (index, spec, status, page[:200])
        assert re.search(r'<title>Impact Explorer — ' + spec, page), (index, spec)
        assert not re.search(r'https?://', re.sub(r'<svg.*?</svg>', '', page, flags=re.S)), 'riferimento di rete'
        assert 'non è disponibile' not in page
    # Nessuna scrittura: lo stato resta consultabile e una richiesta errata è confinata.
    assert get('/impact?project=0&spec=SPEC-999')[0] == 404
    assert get('/state-hash')[0] == 200
    print('  ok   dashboard installata: home e pagina Impact Explorer per legacy, SDD, Walden locale e hub')
finally:
    proc.terminate()
    proc.wait(timeout=10)
PY
assert_eq "pagina: mono-repo legacy invariato dopo l'uso" "$(digest "$OLD")" "$DASH_BEFORE_OLD"
assert_eq "pagina: mono-repo SDD/Walden invariato dopo l'uso" "$(digest "$FRESH")" "$DASH_BEFORE_FRESH"
assert_eq "pagina: hub invariato dopo l'uso" "$(digest "$HUB")" "$DASH_BEFORE_HUB"
assert_eq "pagina: nessun grafo generato" "$(find "$OLD" "$FRESH" "$HUB" -name graphify-out -print | wc -l | tr -d ' ')" 0
for repo in "$OLD" "$FRESH" "$HUB"; do
  if no_bytecode "$repo"; then ok "pagina: nessun bytecode in $(basename "$repo")"; else fail "pagina: bytecode in $(basename "$repo")"; fi
  assert_absent "pagina: task-auto.sh non installato in $(basename "$repo")" "$repo/tools/task-auto.sh"
done

echo "=== 5. Aggiornamento opzionale: la dashboard della versione precedente resta utilizzabile senza moduli ==="
NOMOD="$TMP/nomod"
mk_repo "$NOMOD"
bash "$INSTALL" --local --ci none --spec-engine legacy "$NOMOD" >/dev/null
(cd "$NOMOD" && bash tools/task.sh new-spec "Spec storica" --legacy >/dev/null)
commit_all "$NOMOD" "spec"
rm -f "$NOMOD"/tools/impact_*.py
python3 -B - "$NOMOD" <<'PY'
import subprocess, sys, urllib.error, urllib.request
folder = sys.argv[1]
proc = subprocess.Popen([sys.executable, '-B', f'{folder}/tools/board-view.py', '--port', '0', '--readonly',
                         '--no-auto-graphify', folder], stdout=subprocess.PIPE, text=True)
try:
    url = proc.stdout.readline().strip()
    def get(path):
        try:
            with urllib.request.urlopen(url.rstrip('/') + path, timeout=30) as r:
                return r.status, r.read().decode('utf-8')
        except urllib.error.HTTPError as e:
            return e.code, e.read().decode('utf-8')
    status, home = get('/')
    assert status == 200 and 'SPEC-000' in home and 'Impact Explorer 3D' not in home
    assert get('/impact?project=0&spec=SPEC-000')[0] in (404, 503)
    assert get('/state-hash')[0] == 200
    print('  ok   senza moduli: home 200, nessun pulsante, /impact rifiutata senza errori')
finally:
    proc.terminate()
    proc.wait(timeout=10)
PY

if [ "$FAILS" -ne 0 ]; then echo "FAIL: $FAILS verifiche non superate"; exit 1; fi
echo "OK: test-impact-install"
