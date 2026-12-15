#!/usr/bin/env bash
# SPEC-019 / T-019-01: completed_at in board --json e ordinamento decrescente dei fatti in board-view.py.
# Autonomo: crea un repository temporaneo in modalità locale (PUSH=0, BRANCHES=0).
set -euo pipefail

HERE="$(cd "$(dirname "$0")/.." && pwd)"
T="$(mktemp -d)"
trap '[ -n "${KEEP:-}" ] || rm -rf "$T"' EXIT
REPO="$T/repo"
mkdir "$REPO"; cd "$REPO"
git init -q -b develop
git config user.name "Collaudo done-order"
git config user.email done-order@example.invalid
bash "$HERE/install.sh" --local --ci none --spec-engine legacy "$REPO" >/dev/null
git add .
git commit -qm init

tf() { TASKFLOW_ME=worker@fixture bash tools/task.sh "$@"; }
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
taskfile() { ls tasks/SPEC-000/"$1"-*.md; }
id() { printf 'T-000-%02d' "$1"; }
commit_all() { git add -A; git diff --cached --quiet || git commit -q --no-verify -m "$1"; }
json_task_field() { # id campo, JSON su stdin → valore
  python3 -c '
import json, sys
data = json.load(sys.stdin)
for t in data["tasks"]:
    if t["id"] == sys.argv[1]:
        print(t[sys.argv[2]]); break
else:
    sys.exit("task assente")
' "$1" "$2"
}
set_fm() { # file campo valore: sostituisce o aggiunge un campo del front matter
  if grep -q "^$2:" "$1"; then sed -i.bak "s/^$2:.*/$2: $3/" "$1"; rm -f "$1.bak"
  else awk -v k="$2" -v v="$3" '/^---/{n++; if(n==2) print k ": " v} {print}' "$1" > "$T/tmpf" && cat "$T/tmpf" > "$1"; fi
}
set_log() { # file, righe di log su stdin: sostituisce il contenuto di ## Log
  awk '/^## Log/ {print; exit} {print}' "$1" > "$T/tmpf"
  cat >> "$T/tmpf"
  cat "$T/tmpf" > "$1"
}

tf new-spec "Ordine fatti" >/dev/null
for n in 1 2 3 4 5 6 7; do tf new-task SPEC-000 "Task $n" >/dev/null; done
git add specs tasks
git commit -qm spec
tf freeze SPEC-000 >/dev/null

# 1: done con voce finish → completed_at = timestamp della voce finish (non dell'ultima voce)
f="$(taskfile "$(id 1)")"; set_fm "$f" status done; set_fm "$f" claimed_at 2026-12-01T08:00Z
set_log "$f" <<'LOG'
- 2026-12-01T08:00Z — a@b — claim (era todo)
- 2026-12-05T12:30Z — a@b — finish abc1234
- 2026-12-09T09:00Z — a@b — nota successiva
LOG
# 2: done con voce "done: ..." (chiusura FINISH_MODE=pr), preferita all'ultima voce
f="$(taskfile "$(id 2)")"; set_fm "$f" status done; set_fm "$f" claimed_at 2026-12-02T08:00Z
set_log "$f" <<'LOG'
- 2026-12-02T08:00Z — a@b — claim (era todo)
- 2026-12-07T15:45Z — a@b — done: abc1234 unito in develop
- 2026-12-08T10:00Z — a@b — nota successiva
LOG
# 3: done senza voce finish/done → ultima voce timestampata del log
f="$(taskfile "$(id 3)")"; set_fm "$f" status done; set_fm "$f" claimed_at 2026-12-03T08:00Z
set_log "$f" <<'LOG'
- 2026-12-03T08:00Z — a@b — claim (era todo)
- 2026-12-06T11:11Z — a@b — review approved abc1234
LOG
# 4: done con log senza voci timestampate → claimed_at
f="$(taskfile "$(id 4)")"; set_fm "$f" status done; set_fm "$f" claimed_at 2026-12-04T07:07Z
set_log "$f" <<'LOG'
nessuna voce datata
LOG
# 5: done senza log né claimed_at → vuoto
f="$(taskfile "$(id 5)")"; set_fm "$f" status done
set_log "$f" <<'LOG'
LOG
# 6: in-progress con log di chiusura → vuoto (solo i task done)
f="$(taskfile "$(id 6)")"; set_fm "$f" status in-progress; set_fm "$f" claimed_at 2026-12-04T07:07Z
set_log "$f" <<'LOG'
- 2026-12-04T07:07Z — a@b — claim (era todo)
- 2026-12-04T08:00Z — a@b — finish abc1234
LOG
# 7: todo → vuoto
commit_all "fixture"

J="$T/board.json"
tf board --json > "$J"
python3 -c 'import json,sys; json.load(open(sys.argv[1]))' "$J" || fail "board --json non è JSON valido"
check_completed() { local got; got="$(json_task_field "$(id "$1")" completed_at < "$J")"; [ "$got" = "$2" ] || fail "completed_at di $(id "$1"): '$got' (atteso '$2')"; }
check_completed 1 2026-12-05T12:30Z
check_completed 2 2026-12-07T15:45Z
check_completed 3 2026-12-06T11:11Z
check_completed 4 2026-12-04T07:07Z
check_completed 5 ""
check_completed 6 ""
check_completed 7 ""
tf board >/dev/null 2>&1 || fail "board testuale"

# Ordinamento dei fatti in board-view.py (rendering lato server, nessuno script)
BV="$HERE/tools/board-view.py"
python3 -m py_compile "$BV" || fail "py_compile board-view.py"
rm -rf "$HERE/tools/__pycache__" 2>/dev/null || true
cmp -s "$HERE/tools/board-view.py" "$HERE/scaffold/common/tools/board-view.py" || fail "board-view.py diverge dallo scaffold"
cmp -s "$HERE/tools/task.sh" "$HERE/scaffold/common/tools/task.sh" || fail "task.sh diverge dallo scaffold"
TZ=UTC BV="$BV" BOARD_JSON="$J" python3 - <<'PY' || fail "ordinamento fatti board-view.py"
import importlib.util, json, os, re, sys
sys.dont_write_bytecode = True
spec = importlib.util.spec_from_file_location("board_view", os.environ["BV"])
bv = importlib.util.module_from_spec(spec); spec.loader.exec_module(bv)
def check(cond, msg):
    if not cond: sys.exit("FAIL: " + msg)
def fatti_ids(data):
    page = bv.render_page([{"folder": "/x/prog", "data": data}], 20)
    start = page.index("Fatti")
    section = page[start:page.index("</section>", start)]
    return re.findall(r"T-\d+-\d+", section)

# JSON reale di board --json: i task done in ordine di completed_at decrescente
data = json.load(open(os.environ["BOARD_JSON"]))
data["source"] = data.get("source") or {}
check(data["sections"]["fatti"] != [], "sezione fatti vuota")
got = fatti_ids(data)
# T-000-02 (12-07) > T-000-03 (12-06) > T-000-01 (12-05) > T-000-04 (claimed_at 12-04) > T-000-05 (senza data)
check(got == ["T-000-02", "T-000-03", "T-000-01", "T-000-04", "T-000-05"], "ordine fatti: %r" % got)

# Fallback e parità con dati sintetici
def task(tid, **kw):
    return dict({"id": tid, "title": "titolo", "section": "fatti", "status": "done", "owner": "o"}, **kw)
tasks = [
    task("T-9-01", completed_at="2026-12-01T10:00Z"),
    task("T-9-02", completed_at="", claimed_at="2026-12-03T10:00Z"),          # fallback claimed_at
    task("T-9-03", completed_at="2026-12-02T10:00Z", claimed_at="2026-12-09T10:00Z"),  # completed_at prevale
    task("T-9-04", completed_at="2026-12-01T10:00Z"),                         # parità con T-9-01 → id decrescente
    task("T-9-05"),                                                           # senza data
    task("T-9-10"),                                                           # senza data, id numericamente maggiore
    task("T-9-06", completed_at="ieri"),                                      # data illeggibile = senza data
]
ids = [t["id"] for t in tasks]
data = {"source": {}, "sections": {"fatti": ids}, "tasks": tasks}
got = fatti_ids(data)
expected = ["T-9-02", "T-9-03", "T-9-04", "T-9-01", "T-9-10", "T-9-06", "T-9-05"]
# T-9-02 (12-03) > T-9-03 (12-02) > T-9-04 = T-9-01 (12-01, id desc) > senza data per id desc
check(got == expected, "ordine sintetico: %r" % got)
# Fusi diversi: l'istante conta, non il testo
tasks = [task("T-8-01", completed_at="2026-12-10T10:30+01:00"), task("T-8-02", completed_at="2026-12-10T09:45Z")]
data = {"source": {}, "sections": {"fatti": ["T-8-02", "T-8-01"]}, "tasks": tasks}
check(fatti_ids(data) == ["T-8-02", "T-8-01"], "ordine per istante: %r" % fatti_ids(data))
# Le altre sezioni non cambiano ordine
tasks = [task("T-7-01", section="lavorabili", status="todo", completed_at="2026-12-01T10:00Z"),
         task("T-7-02", section="lavorabili", status="todo", completed_at="2026-12-09T10:00Z")]
page = bv.render_page([{"folder": "/x/prog", "data": {"source": {}, "sections": {"lavorabili": ["T-7-01", "T-7-02"]}, "tasks": tasks}}], 20)
check(page.index("T-7-01") < page.index("T-7-02"), "lavorabili deve mantenere l'ordine originale")
# CSP: nessuno script inline introdotto (solo /board.js esterno)
check('<script src="/board.js" defer></script>' in page, "deve includere /board.js")
check("<script" not in page.replace('<script src="/board.js" defer></script>', ""), "la pagina non deve contenere script inline")
PY

echo "OK: test-board-done-order"
