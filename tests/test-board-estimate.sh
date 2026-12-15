#!/usr/bin/env bash
# SPEC-018 / T-018-01: campo estimate nei task, claim --estimate, check e board (testo e --json).
# Autonomo: crea un repository temporaneo in modalità locale (PUSH=0, BRANCHES=0).
set -euo pipefail

HERE="$(cd "$(dirname "$0")/.." && pwd)"
T="$(mktemp -d)"
trap '[ -n "${KEEP:-}" ] || rm -rf "$T"' EXIT
REPO="$T/repo"
mkdir "$REPO"; cd "$REPO"
git init -q -b develop
git config user.name "Collaudo estimate"
git config user.email estimate@example.invalid
bash "$HERE/install.sh" --local --ci none --spec-engine legacy "$REPO" >/dev/null
git add .
git commit -qm init

tf() { TASKFLOW_ME=worker@fixture bash tools/task.sh "$@"; }
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
rejects() { if "$@" >"$T/rejected" 2>&1; then fail "doveva fallire: $*"; fi; }
fmget() { awk -v k="$2" '/^---/{n++; next} n==1 && index($0,k":")==1 {sub("^"k":[ ]*",""); print; exit}' "$1"; }
taskfile() { ls tasks/SPEC-000/"$1"-*.md; }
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

tf new-spec "Stime" >/dev/null
for n in 1 2 3 4 5 6 7 8 9 10 11; do tf new-task SPEC-000 "Task $n" >/dev/null; done
git add specs tasks
git commit -qm spec
tf freeze SPEC-000 >/dev/null

commit_all() { git add -A; git diff --cached --quiet || git commit -q --no-verify -m "$1"; }
id() { printf 'T-000-%02d' "$1"; }

# AC-1: formati validi, normalizzati
claim_est() { tf claim "$1" --estimate "$2" >/dev/null || fail "claim $1 --estimate $2 doveva riuscire"; }
claim_est "$(id 1)" 15m;   [ "$(fmget "$(taskfile "$(id 1)")" estimate)" = 15m ]   || fail "15m"
claim_est "$(id 2)" 30m;   [ "$(fmget "$(taskfile "$(id 2)")" estimate)" = 30m ]   || fail "30m"
claim_est "$(id 3)" 1h;    [ "$(fmget "$(taskfile "$(id 3)")" estimate)" = 1h ]    || fail "1h"
claim_est "$(id 4)" 1h30m; [ "$(fmget "$(taskfile "$(id 4)")" estimate)" = 1h30m ] || fail "1h30m"
claim_est "$(id 5)" 2h;    [ "$(fmget "$(taskfile "$(id 5)")" estimate)" = 2h ]    || fail "2h"
claim_est "$(id 6)" 20;    [ "$(fmget "$(taskfile "$(id 6)")" estimate)" = 20m ]  || fail "20 → 20m"
claim_est "$(id 7)" 120;   [ "$(fmget "$(taskfile "$(id 7)")" estimate)" = 2h ]    || fail "120 → 2h"
for n in 1 2 3 4 5 6 7; do
  [ "$(fmget "$(taskfile "$(id $n)")" status)" = in-progress ] || fail "$(id $n) non prenotato"
done

# AC-1: formati non validi e > 2h rifiutati, il task resta prenotabile e senza estimate
for bad in abc 0 0m 1.5h 1h2 -5 "" 90x 1h30; do
  rejects tf claim "$(id 8)" --estimate "$bad"
  grep -Fq "non valido" "$T/rejected" || fail "messaggio per '$bad': $(cat "$T/rejected")"
done
for big in 121 121m 2h1m 3h 150 24h; do
  rejects tf claim "$(id 8)" --estimate "$big"
  grep -Fq "spezza il task in sotto-task" "$T/rejected" || fail "messaggio > 2h per '$big': $(cat "$T/rejected")"
done
rejects tf claim "$(id 8)" --estimate
[ "$(fmget "$(taskfile "$(id 8)")" status)" = todo ] || fail "$(id 8) non doveva essere prenotato"
[ -z "$(fmget "$(taskfile "$(id 8)")" estimate)" ] || fail "estimate non doveva essere scritto"

# AC-1: senza --estimate il campo resta vuoto; uno già presente viene preservato
tf claim "$(id 8)" >/dev/null
[ -z "$(fmget "$(taskfile "$(id 8)")" estimate)" ] || fail "senza --estimate il campo deve restare vuoto"
tf release "$(id 4)" --suspend "prova" >/dev/null 2>&1 || fail "release $(id 4)"
tf claim "$(id 4)" >/dev/null
[ "$(fmget "$(taskfile "$(id 4)")" estimate)" = 1h30m ] || fail "estimate già presente non preservato"
tf release "$(id 4)" --suspend "prova" >/dev/null 2>&1 || fail "release $(id 4)"
tf claim "$(id 4)" --estimate=45m >/dev/null
[ "$(fmget "$(taskfile "$(id 4)")" estimate)" = 45m ] || fail "--estimate=45m non aggiorna"

# AC-1: check
tf check >/dev/null 2>&1 || fail "check doveva passare con estimate validi"
f9="$(taskfile "$(id 9)")"
set_estimate() { awk -v v="$2" '/^---/{n++; if(n==2) print "estimate: " v} {print}' "$1" > "$T/tmpf" && cat "$T/tmpf" > "$1"; }
set_estimate "$f9" 3h
rejects tf check
grep -Fq "spezza il task in sotto-task" "$T/rejected" || fail "check > 2h: $(cat "$T/rejected")"
grep -Fq "$(id 9)" "$T/rejected" || fail "check deve citare il task"
sed -i.bak 's/^estimate: 3h/estimate: boh/' "$f9"; rm -f "$f9.bak"
rejects tf check
grep -Fq "non valido" "$T/rejected" || fail "check formato: $(cat "$T/rejected")"
sed -i.bak 's/^status: todo/status: done/' "$f9"; rm -f "$f9.bak"
grep -q '^status: done' "$f9" || fail "preparazione task done"
sed -i.bak 's/^estimate: boh/estimate: 2h/' "$f9"; rm -f "$f9.bak"
tf check >/dev/null 2>&1 || fail "check: estimate 2h valido"
# Un task done con estimate invalido non fa fallire il check
sed -i.bak 's/^estimate: 2h/estimate: 9h/' "$f9"; rm -f "$f9.bak"
tf check >/dev/null 2>&1 || fail "check non deve controllare i task done"
sed -i.bak '/^estimate:/d' "$f9"; rm -f "$f9.bak"
tf check >/dev/null 2>&1 || fail "task senza estimate deve restare valido"
git checkout -q -- "$f9"

# AC-2: board --json
commit_all "stime"
J="$T/board.json"
tf board --json > "$J"
python3 -c 'import json,sys; json.load(open(sys.argv[1]))' "$J" || fail "board --json non è JSON valido"
claimed="$(json_task_field "$(id 1)" claimed_at < "$J")"
[ -n "$claimed" ] || fail "claimed_at vuoto"
[ "$(fmget "$(taskfile "$(id 1)")" claimed_at)" = "$claimed" ] || fail "claimed_at diverso dal front matter"
[ "$(json_task_field "$(id 1)" estimate < "$J")" = 15m ] || fail "json estimate 15m"
[ "$(json_task_field "$(id 4)" estimate < "$J")" = 45m ] || fail "json estimate 45m"
[ "$(json_task_field "$(id 6)" estimate < "$J")" = 20m ] || fail "json estimate 20m"
[ "$(json_task_field "$(id 5)" estimate < "$J")" = 2h ] || fail "json estimate 2h"
[ -z "$(json_task_field "$(id 8)" estimate < "$J")" ] || fail "json estimate senza stima deve essere vuoto"
[ -z "$(json_task_field "$(id 8)" estimated_end < "$J")" ] || fail "json estimated_end senza stima deve essere vuoto"
[ -z "$(json_task_field "$(id 9)" estimated_end < "$J")" ] || fail "json estimated_end di task non prenotato"
[ -z "$(json_task_field "$(id 9)" claimed_at < "$J")" ] || fail "json claimed_at di task non prenotato"

# estimated_end = claimed_at + estimate (ISO UTC AAAA-MM-GGTHH:MMZ), anche oltre mezzanotte e anno bisestile
expected_end() { python3 - "$1" "$2" <<'PY'
import sys, datetime
c = datetime.datetime.strptime(sys.argv[1], "%Y-%m-%dT%H:%MZ")
print((c + datetime.timedelta(minutes=int(sys.argv[2]))).strftime("%Y-%m-%dT%H:%MZ"))
PY
}
for pair in "1 15" "4 45" "5 120" "6 20"; do
  set -- $pair
  c="$(json_task_field "$(id "$1")" claimed_at < "$J")"
  end="$(json_task_field "$(id "$1")" estimated_end < "$J")"
  [ "$end" = "$(expected_end "$c" "$2")" ] || fail "estimated_end di $(id "$1"): $end (claimed_at $c, stima $2m)"
  printf '%s' "$end" | grep -Eq '^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}Z$' || fail "formato estimated_end: $end"
done
f1="$(taskfile "$(id 1)")"
for case in "2026-12-31T23:50Z 30 2027-01-01T00:20Z" "2028-02-28T23:30Z 90 2028-02-29T01:00Z" "2026-12-10T10:13Z 1h30m 2026-12-10T11:43Z" "2026-12-10T10:13+01:00 15m 2026-12-10T09:28Z"; do
  set -- $case
  fm="$T/f1.bak"; cp "$f1" "$fm"
  sed -i.bak "s/^claimed_at: .*/claimed_at: $1/; s/^estimate: .*/estimate: $2/" "$f1"; rm -f "$f1.bak"
  commit_all "caso $1"
  tf board --json > "$J"
  [ "$(json_task_field "$(id 1)" estimated_end < "$J")" = "$3" ] || fail "estimated_end per $case: $(json_task_field "$(id 1)" estimated_end < "$J")"
done
# estimate invalido o oltre 2h nel file: estimate e estimated_end vuoti
sed -i.bak "s/^estimate: .*/estimate: 3h/" "$f1"; rm -f "$f1.bak"
commit_all "oltre 2h"
tf board --json > "$J"
[ -z "$(json_task_field "$(id 1)" estimated_end < "$J")" ] || fail "estimated_end con estimate > 2h deve essere vuoto"
sed -i.bak "s/^estimate: .*/estimate: boh/" "$f1"; rm -f "$f1.bak"
commit_all "invalido"
tf board --json > "$J"
[ -z "$(json_task_field "$(id 1)" estimated_end < "$J")" ] || fail "estimated_end con estimate invalido deve essere vuoto"
[ -z "$(json_task_field "$(id 1)" estimate < "$J")" ] || fail "estimate invalido deve essere vuoto nel JSON"
# claimed_at illeggibile: estimated_end vuoto
sed -i.bak "s/^estimate: .*/estimate: 30m/; s/^claimed_at: .*/claimed_at: ieri/" "$f1"; rm -f "$f1.bak"
commit_all "claimed_at illeggibile"
tf board --json > "$J"
[ "$(json_task_field "$(id 1)" estimate < "$J")" = 30m ] || fail "estimate con claimed_at illeggibile"
[ -z "$(json_task_field "$(id 1)" estimated_end < "$J")" ] || fail "estimated_end con claimed_at illeggibile deve essere vuoto"
cp "$fm" "$f1"
commit_all "ripristino"

# AC-2: board testuale, sezione in_corso
sed -i.bak "s/^claimed_at: .*/claimed_at: 2026-12-10T10:13Z/; s/^estimate: .*/estimate: 1h30m/" "$f1"; rm -f "$f1.bak"
commit_all "orari fissi"
TXT="$T/board.txt"
tf board > "$TXT"
in_corso="$(awk '/^in_corso$/{s=1; next} /^$/{s=0} s' "$TXT")"
line1="$(printf '%s\n' "$in_corso" | grep "^  $(id 1) ")" || fail "task 1 assente da in_corso"
case "$line1" in *"preso 2026-12-10T10:13Z"*"stima 1h30m"*"fine ~2026-12-10T11:43Z"*) ;; *) fail "riga testuale con stima: $line1" ;; esac
line8="$(printf '%s\n' "$in_corso" | grep "^  $(id 8) ")" || fail "task 8 assente da in_corso"
case "$line8" in *"preso "*) ;; *) fail "riga testuale senza stima: $line8" ;; esac
case "$line8" in *"stima"*|*"fine ~"*) fail "senza stima la riga non deve mostrare stima/fine: $line8" ;; esac
lavorabili="$(awk '/^lavorabili$/{s=1; next} /^$/{s=0} s' "$TXT")"
case "$lavorabili" in *"preso "*) fail "preso/stima solo in in_corso" ;; esac

# Retrocompatibilità: stato senza nessun estimate
for n in 1 2 3 4 5 6 7 8; do sed -i.bak '/^estimate:/d' "$(taskfile "$(id $n)")"; rm -f "$(taskfile "$(id $n)").bak"; done
commit_all "senza stime"
tf check >/dev/null 2>&1 || fail "check senza estimate"
tf board --json > "$J"
python3 -c 'import json,sys; json.load(open(sys.argv[1]))' "$J" || fail "board --json senza estimate"
[ -z "$(json_task_field "$(id 1)" estimate < "$J")" ] || fail "estimate vuoto senza campo"
tf board >/dev/null 2>&1 || fail "board testuale senza estimate"

# SPEC-018 / T-018-02: board-view.py (rendering lato server, ora locale della macchina; TZ fissato per il test)
BV="$HERE/tools/board-view.py"
python3 -m py_compile "$BV" || fail "py_compile board-view.py"
rm -rf "$HERE/tools/__pycache__" 2>/dev/null || true
cmp -s "$HERE/tools/board-view.py" "$HERE/scaffold/common/tools/board-view.py" || fail "board-view.py diverge dallo scaffold"
TZ=UTC BV="$BV" python3 - <<'PY' || fail "rendering board-view.py"
import datetime, importlib.util, os, sys
sys.dont_write_bytecode = True
spec = importlib.util.spec_from_file_location("board_view", os.environ["BV"])
bv = importlib.util.module_from_spec(spec); spec.loader.exec_module(bv)
utc = datetime.timezone.utc
dirty = ("undefined", "NaN", "None", "null")
def line(task, now):
    task = dict({"id": "T-9-01", "title": "Titolo", "section": "in_corso", "owner": "a@b"}, **task)
    return bv.task_line(task, now)
def check(cond, msg):
    if not cond: sys.exit("FAIL: " + msg)

# Con stima, fine nel futuro: preso, stima, fine, nessuno stile di superamento
now = datetime.datetime(2026, 12, 10, 11, 0, tzinfo=utc)
h = line({"claimed_at": "2026-12-10T10:13Z", "estimate": "1h30m", "estimated_end": "2026-12-10T11:43Z"}, now)
check("preso" in h and "10/12 10:13" in h, "data/ora di presa in carico: " + h)
check("stima 1h30m" in h, "macrostima: " + h)
check("fine ~11:43" in h, "fine stimata: " + h)
check("late" not in h and "superata" not in h, "fine futura non deve essere evidenziata: " + h)
# Fine stimata superata: stile dedicato
now = datetime.datetime(2026, 12, 10, 12, 0, tzinfo=utc)
h = line({"claimed_at": "2026-12-10T10:13Z", "estimate": "1h30m", "estimated_end": "2026-12-10T11:43Z"}, now)
check('class="late mono"' in h and "superata" in h and "fine ~11:43" in h, "fine superata: " + h)
# Fine in un altro giorno: mostra anche la data
h = line({"claimed_at": "2026-12-10T23:50Z", "estimate": "30m", "estimated_end": "2026-12-11T00:20Z"}, now)
check("fine ~11/12 00:20" in h, "fine oltre mezzanotte: " + h)
# Senza stima (assente, vuota, None, spazi, estimated_end vuoto): solo presa in carico, niente segnaposti
for extra in ({}, {"estimate": ""}, {"estimate": None, "estimated_end": None}, {"estimate": "  ", "estimated_end": ""}):
    h = line(dict({"claimed_at": "2026-12-10T10:13Z"}, **extra), now)
    check("preso" in h and "10/12 10:13" in h, "presa in carico senza stima %r: %s" % (extra, h))
    check("stima" not in h and "fine ~" not in h and "late" not in h, "senza stima nulla da mostrare %r: %s" % (extra, h))
    check(not any(d in h for d in dirty), "segnaposto sporco %r: %s" % (extra, h))
# Stima valida ma estimated_end vuoto: stima senza fine
h = line({"claimed_at": "2026-12-10T10:13Z", "estimate": "20m", "estimated_end": ""}, now)
check("stima 20m" in h and "fine ~" not in h, "stima senza fine: " + h)
# claimed_at assente, vuoto, None o illeggibile: nessun errore né segnaposto
for claimed in ({}, {"claimed_at": ""}, {"claimed_at": None}, {"claimed_at": "ieri"}):
    h = line(dict(claimed, estimate="15m", estimated_end="garbage"), now)
    check(not any(d in h for d in dirty), "segnaposto sporco %r: %s" % (claimed, h))
    check("fine ~" not in h, "fine illeggibile non va mostrata %r: %s" % (claimed, h))
# Solo in_corso: gli altri stati non mostrano il blocco
h = line({"section": "lavorabili", "claimed_at": "2026-12-10T10:13Z", "estimate": "15m"}, now)
check("preso" not in h and "stima" not in h, "solo in_corso mostra gli orari: " + h)
# Ora locale: con TZ=Europe/Rome +1 d'inverno
os.environ["TZ"] = "Europe/Rome"
import time; time.tzset()
h = line({"claimed_at": "2026-12-10T10:13Z", "estimate": "15m", "estimated_end": "2026-12-10T10:28Z"}, now)
check("10/12 11:13" in h and "fine ~11:28" in h, "ora locale: " + h)
# Pagina intera con dati di board --json
entry = {"folder": "/x/prog", "data": {"source": {}, "sections": {"in_corso": ["T-9-01", "T-9-02"]},
         "tasks": [{"id": "T-9-01", "title": "A", "section": "in_corso", "owner": "o", "claimed_at": "2026-12-10T10:13Z",
                    "estimate": "15m", "estimated_end": "2026-12-10T10:28Z"},
                   {"id": "T-9-02", "title": "B", "section": "in_corso", "owner": "o", "claimed_at": "2026-12-10T10:13Z", "estimate": ""}]}}
page = bv.render_page([entry], 20)
check("stima 15m" in page and page.count("preso <time") == 2, "pagina completa")
check(not any(d in page for d in dirty), "segnaposto sporchi nella pagina")
PY

echo "OK: test-board-estimate"
