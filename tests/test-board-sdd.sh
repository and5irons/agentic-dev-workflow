#!/usr/bin/env bash
# Suite isolata per SPEC-042 (T-042-06):
# - AC-1: task.sh board --json espone spec_engine e oggetto normalizzato sdd per spec sdd/walden
#         (fasi, ready_to_freeze, trace) con degradazione pulita se walden manca o fallisce; legacy invariato.
# - AC-2: board-view.py mostra stepper compatto (Req · Des · Tasks) e badge copertura AC (evidenziando holes > 0).
# - AC-3: dialog dettaglio spec + endpoint GET /spec-doc in sola lettura per requirements.md, design.md
#         (+ tasks.md per walden) con validazione rigorosa del percorso (nessun path traversal o symlink esterni).
# - AC-4: parità root <-> scaffold/common per task.sh e board-view.py, sintassi bash 3.2 e py_compile.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd -P)"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/test-board-sdd.XXXXXXXX")"
trap 'rm -rf "$TMP"' EXIT

export GIT_TERMINAL_PROMPT=0
export TASKFLOW_ME="andrea@mac"

ISOLATED_HOME="$TMP/home"
mkdir -p "$ISOLATED_HOME"
export HOME="$ISOLATED_HOME"

BASE_PATH_NO_WALDEN="$(python3 - "$PATH" <<'PY'
import os, sys
parts = []
for d in sys.argv[1].split(os.pathsep):
    if not d:
        continue
    if os.path.isfile(os.path.join(d, "walden")) and os.access(os.path.join(d, "walden"), os.X_OK):
        continue
    parts.append(d)
print(os.pathsep.join(parts))
PY
)"
export PATH="$BASE_PATH_NO_WALDEN"

RESULTS="$TMP/results.log"
: > "$RESULTS"
ok()   { echo "OK"   >> "$RESULTS"; echo "  ok   $*"; }
fail() { echo "FAIL" >> "$RESULTS"; echo "  FAIL $*"; }
assert_eq() {
  if [ "$2" = "$3" ]; then ok "$1"; else fail "$1 (atteso='$3', ottenuto='$2')"; fi
}
as_exit() { if "$@" >/dev/null 2>&1; then echo 0; else echo 1; fi; }

init_repo_base() {
  local dir="$1"
  mkdir -p "$dir"
  git init -q "$dir"
  git -C "$dir" symbolic-ref HEAD refs/heads/develop
  git -C "$dir" config user.name Test
  git -C "$dir" config user.email test@example.invalid
  git -C "$dir" config commit.gpgsign false
  mkdir -p "$dir/tools" "$dir/specs" "$dir/tasks" "$dir/reviews"
  cp "$ROOT/tools/task.sh" "$dir/tools/task.sh"
  cp "$ROOT/tools/board-view.py" "$dir/tools/board-view.py"
  chmod +x "$dir/tools/task.sh" "$dir/tools/board-view.py"
  cp "$ROOT/specs/_TEMPLATE.md" "$dir/specs/_TEMPLATE.md"
  cp "$ROOT/specs/_TEMPLATE_REQUIREMENTS.md" "$dir/specs/_TEMPLATE_REQUIREMENTS.md"
  cp "$ROOT/specs/_TEMPLATE_DESIGN.md" "$dir/specs/_TEMPLATE_DESIGN.md"
  cp "$ROOT/tasks/_TEMPLATE.md" "$dir/tasks/_TEMPLATE.md"
  touch "$dir/tasks/.gitkeep"
}

write_walden_stub() {
  local dest="$1"
  mkdir -p "$(dirname "$dest")"
  cat > "$dest" <<'STUB'
#!/usr/bin/env bash
set -euo pipefail
cmd="${1:-}"; shift || true
if [ "${WSTUB_FAIL:-0}" = 1 ]; then
  echo "walden fatal error: crashed" >&2
  exit 2
fi
if [ "${WSTUB_BAD_JSON:-0}" = 1 ]; then
  echo "NOT VALID JSON {"
  exit 0
fi
case "$cmd" in
  version)
    ver="${WSTUB_VERSION:-v0.16.1}"
    printf '{"schema_version":"v0beta1","command":"version","ok":true,"result":{"summary":"walden %s","exit_code":0}}\n' "$ver"
    ;;
  feature)
    sub="${1:-}"; feat="${2:-}"
    mkdir -p ".walden/specs/$feat"
    cat > ".walden/specs/$feat/requirements.md" <<EOF
---
status: draft
---
# $feat requirements
- **R1.AC1**: The system SHALL process checkout.
- **R1.AC2**: WHEN payment fails, the system SHALL rollback.
- **R2.AC1**: The system SHALL emit an audit event.
EOF
    cat > ".walden/specs/$feat/design.md" <<EOF
---
status: draft
---
# $feat design
Architettura Walden per $feat.
EOF
    cat > ".walden/specs/$feat/tasks.md" <<EOF
---
status: draft
---
# Implementation Plan
- [ ] 1.1 Implementa checkout
EOF
    printf '{"ok":true,"command":"feature-init","result":{"summary":"initialized %s","exit_code":0}}\n' "$feat"
    ;;
  status)
    feat="${1:-}"
    req_st="${WSTUB_REQ_STATUS:-approved}"; req_fr="${WSTUB_REQ_FRESH:-true}"
    des_st="${WSTUB_DES_STATUS:-approved}"; des_fr="${WSTUB_DES_FRESH:-true}"
    tsk_st="${WSTUB_TSK_STATUS:-approved}"; tsk_fr="${WSTUB_TSK_FRESH:-true}"
    printf '{"ok":true,"command":"status","result":{"summary":"status %s","documents":[{"name":"requirements.md","status":"%s","fresh":%s},{"name":"design.md","status":"%s","fresh":%s},{"name":"tasks.md","status":"%s","fresh":%s}],"exit_code":0}}\n' \
      "$feat" "$req_st" "$req_fr" "$des_st" "$des_fr" "$tsk_st" "$tsk_fr"
    ;;
  trace)
    feat="${1:-}"
    if [ "${WSTUB_TRACE_FAIL:-0}" = 1 ]; then
      echo 'unknown command "trace"' >&2
      exit 1
    fi
    holes_json="${WSTUB_HOLES_JSON:-[]}"
    printf '{"ok":true,"command":"trace","result":{"summary":"trace %s","trace":{"feature":"%s","statements":[{"id":"R1.AC1"},{"id":"R1.AC2"},{"id":"R2.AC1"}],"holes":%s},"exit_code":0}}\n' \
      "$feat" "$feat" "$holes_json"
    ;;
  *)
    echo "unknown command $cmd" >&2
    exit 1
    ;;
esac
STUB
  chmod +x "$dest"
}

echo "=== 1. AC-4: Parità root <-> scaffold/common, sintassi e sicurezza CSP ==="
assert_eq "tools/task.sh identico a scaffold/common" "$(as_exit diff -q "$ROOT/tools/task.sh" "$ROOT/scaffold/common/tools/task.sh")" 0
assert_eq "tools/board-view.py identico a scaffold/common" "$(as_exit diff -q "$ROOT/tools/board-view.py" "$ROOT/scaffold/common/tools/board-view.py")" 0
assert_eq "bash -n tools/task.sh" "$(as_exit bash -n "$ROOT/tools/task.sh")" 0
assert_eq "py_compile tools/board-view.py" "$(PYTHONPYCACHEPREFIX="$TMP/pycache" as_exit python3 -m py_compile "$ROOT/tools/board-view.py")" 0
if grep -qiE '<script[^>]*>[^<]' "$ROOT/tools/board-view.py"; then
  fail "board-view.py non deve contenere script inline"
else
  ok "board-view.py privo di script inline"
fi

echo "=== 2. AC-1: board --json su repo legacy (default senza SPEC_ENGINE) ==="
REPO_LEG="$TMP/repo-legacy"
init_repo_base "$REPO_LEG"
cat > "$REPO_LEG/.taskflow" <<'EOF'
BASE_BRANCH=develop
REMOTE=origin
BRANCH_PREFIX=task/
PUSH=0
BRANCHES=0
AGENTIC=0
EOF
git -C "$REPO_LEG" add -A && git -C "$REPO_LEG" commit -qm init
(cd "$REPO_LEG" && bash tools/task.sh new-spec "Spec Storica" >/dev/null)
git -C "$REPO_LEG" add -A && git -C "$REPO_LEG" commit -qm "legacy spec"

LEG_JSON="$(cd "$REPO_LEG" && bash tools/task.sh board --json)"
BOARD_JSON="$LEG_JSON" python3 - <<'PY'
import json, os
d = json.loads(os.environ["BOARD_JSON"])
assert d["spec_engine"] == "legacy", d.get("spec_engine")
assert len(d["specs"]) == 1
assert "sdd" not in d["specs"][0], d["specs"][0]
PY
ok "repo legacy: spec_engine='legacy' e nessun oggetto sdd sulle spec legacy"

echo "=== 3. AC-1: board --json su repo SDD nativo (fasi, buchi, ready_to_freeze, verified_ac, spec mista legacy) ==="
REPO_SDD="$TMP/repo-sdd"
init_repo_base "$REPO_SDD"
cat > "$REPO_SDD/.taskflow" <<'EOF'
BASE_BRANCH=develop
REMOTE=origin
BRANCH_PREFIX=task/
PUSH=0
BRANCHES=0
AGENTIC=0
SPEC_ENGINE=sdd
EOF
git -C "$REPO_SDD" add -A && git -C "$REPO_SDD" commit -qm init

(cd "$REPO_SDD" && bash tools/task.sh new-spec "Ordini Atomici" >/dev/null)
cat > "$REPO_SDD/specs/SPEC-000/requirements.md" <<'EOF'
# SPEC-000 — Ordini Atomici · Requisiti

## Requisiti funzionali
- **R1.AC1**: The system SHALL persist every order atomically.
  - Acceptance check: `echo ok-1`
- **R1.AC2**: WHEN a payload is invalid, the system SHALL return HTTP 400.
  - Acceptance check: `echo ok-2`

## Fuori scopo
- Pagamenti esterni
EOF
cat > "$REPO_SDD/specs/SPEC-000/design.md" <<'EOF'
# SPEC-000 — Ordini Atomici · Design

## Architettura
Servizio ordini con transazione singola.

## Alternative considerate
Event sourcing scartato.

## Rischi e tradeoff
Lock breve su tabella ordini.

## Piano di verifica
Test unitari e integrazione.

## Copertura requisiti
| Requisito | Componente | Verifica |
|---|---|---|
| R1.AC1 | OrderStore | test atomico |
| R1.AC2 | Validator | test 400 |
EOF
(cd "$REPO_SDD" && bash tools/task.sh new-task SPEC-000 "Persisti ordine" --covers "R1.AC1" >/dev/null)
(cd "$REPO_SDD" && bash tools/task.sh new-spec "Spec Legacy Affiancata" --legacy >/dev/null)
git -C "$REPO_SDD" add -A && git -C "$REPO_SDD" commit -qm "sdd draft with hole"

SDD_DRAFT_JSON="$(cd "$REPO_SDD" && bash tools/task.sh board --json)"
BOARD_JSON="$SDD_DRAFT_JSON" python3 - <<'PY'
import json, os
d = json.loads(os.environ["BOARD_JSON"])
assert d["spec_engine"] == "sdd", d.get("spec_engine")
by_id = {s["id"]: s for s in d["specs"]}
s0 = by_id["SPEC-000"]["sdd"]
assert s0["engine"] == "sdd", s0
assert s0.get("feature") is None, s0
assert s0["phases"] == {"requirements": "draft", "design": "draft", "tasks": "draft"}, s0["phases"]
assert s0["ready_to_freeze"] is False, s0
assert s0["trace"] == {"total_ac": 2, "covered_ac": 1, "verified_ac": 0, "holes": 1}, s0["trace"]
assert "sdd" not in by_id["SPEC-001"], by_id["SPEC-001"]
PY
ok "SDD bozza con buco AC: phases=draft, holes=1, ready_to_freeze=false, spec legacy esclusa"

# Aggiungi copertura mancante, approva tutte le fasi e marca T-000-01 done + review approve
(cd "$REPO_SDD" && bash tools/task.sh new-task SPEC-000 "Valida payload" --covers "R1.AC2" >/dev/null)
(cd "$REPO_SDD" && bash tools/task.sh approve-phase SPEC-000 requirements >/dev/null)
(cd "$REPO_SDD" && bash tools/task.sh approve-phase SPEC-000 design >/dev/null)
(cd "$REPO_SDD" && bash tools/task.sh approve-phase SPEC-000 tasks >/dev/null)
t1_file="$(find "$REPO_SDD/tasks/SPEC-000" -name 'T-000-01-*.md' | head -1)"
python3 - "$t1_file" <<'PY'
from pathlib import Path
import sys
p = Path(sys.argv[1])
txt = p.read_text(encoding="utf-8")
txt = txt.replace("status: todo", "status: done", 1)
txt = txt.replace("review_round:", "review_round: 1", 1)
p.write_text(txt, encoding="utf-8")
PY
mkdir -p "$REPO_SDD/reviews/T-000-01"
cat > "$REPO_SDD/reviews/T-000-01/round-1.json" <<'EOF'
{"task":"T-000-01","round":1,"sha":"0000000000000000000000000000000000000001","reviewer":"rev@mac","criteria":[],"verdict":"approve"}
EOF
git -C "$REPO_SDD" add -A && git -C "$REPO_SDD" commit -qm "sdd approved and verified"

SDD_READY_JSON="$(cd "$REPO_SDD" && bash tools/task.sh board --json)"
BOARD_JSON="$SDD_READY_JSON" python3 - <<'PY'
import json, os
d = json.loads(os.environ["BOARD_JSON"])
s0 = next(s for s in d["specs"] if s["id"] == "SPEC-000")["sdd"]
assert s0["phases"] == {"requirements": "approved", "design": "approved", "tasks": "approved"}, s0["phases"]
assert s0["ready_to_freeze"] is True, s0
assert s0["trace"] == {"total_ac": 2, "covered_ac": 2, "verified_ac": 1, "holes": 0}, s0["trace"]
PY
ok "SDD pronto al freeze: phases=approved, covered=2/2, verified=1, holes=0, ready_to_freeze=true"

echo "=== 4. AC-1: board --json su repo Walden (stub + stale/holes + degradazione pulita senza CLI o errore) ==="
STUB_BIN="$TMP/stub-bin"
write_walden_stub "$STUB_BIN/walden"

REPO_WAL="$TMP/repo-walden"
init_repo_base "$REPO_WAL"
cat > "$REPO_WAL/.taskflow" <<'EOF'
BASE_BRANCH=develop
REMOTE=origin
BRANCH_PREFIX=task/
PUSH=0
BRANCHES=0
AGENTIC=0
SPEC_ENGINE=walden
EOF
git -C "$REPO_WAL" add -A && git -C "$REPO_WAL" commit -qm init
(cd "$REPO_WAL" && PATH="$STUB_BIN:$BASE_PATH_NO_WALDEN" bash tools/task.sh new-spec "Checkout Flow" --walden-feature checkout-flow >/dev/null)
git -C "$REPO_WAL" add -A && git -C "$REPO_WAL" commit -qm "walden spec"

WAL_STALE_JSON="$(cd "$REPO_WAL" && PATH="$STUB_BIN:$BASE_PATH_NO_WALDEN" \
  WSTUB_REQ_STATUS=approved WSTUB_REQ_FRESH=true \
  WSTUB_DES_STATUS=approved WSTUB_DES_FRESH=false \
  WSTUB_TSK_STATUS=draft WSTUB_TSK_FRESH=true \
  WSTUB_HOLES_JSON='[{"statement":"R2.AC1"}]' \
  bash tools/task.sh board --json)"
BOARD_JSON="$WAL_STALE_JSON" python3 - <<'PY'
import json, os
d = json.loads(os.environ["BOARD_JSON"])
assert d["spec_engine"] == "walden", d.get("spec_engine")
s0 = d["specs"][0]["sdd"]
assert s0["engine"] == "walden", s0
assert s0["feature"] == "checkout-flow", s0
assert s0["phases"] == {"requirements": "approved", "design": "stale", "tasks": "draft"}, s0["phases"]
assert s0["ready_to_freeze"] is False, s0
assert s0["trace"] == {"total_ac": 3, "covered_ac": 2, "verified_ac": 0, "holes": 1}, s0["trace"]
PY
ok "Walden via stub (stale + 1 hole): phases normalizzate, holes=1, ready_to_freeze=false"

WAL_READY_JSON="$(cd "$REPO_WAL" && PATH="$STUB_BIN:$BASE_PATH_NO_WALDEN" \
  WSTUB_REQ_STATUS=approved WSTUB_REQ_FRESH=true \
  WSTUB_DES_STATUS=approved WSTUB_DES_FRESH=true \
  WSTUB_TSK_STATUS=approved WSTUB_TSK_FRESH=true \
  WSTUB_HOLES_JSON='[]' \
  bash tools/task.sh board --json)"
BOARD_JSON="$WAL_READY_JSON" python3 - <<'PY'
import json, os
d = json.loads(os.environ["BOARD_JSON"])
s0 = d["specs"][0]["sdd"]
assert s0["phases"] == {"requirements": "approved", "design": "approved", "tasks": "approved"}, s0["phases"]
assert s0["ready_to_freeze"] is True, s0
assert s0["trace"] == {"total_ac": 3, "covered_ac": 3, "verified_ac": 0, "holes": 0}, s0["trace"]
PY
ok "Walden via stub (tutto approved/fresh, 0 holes): ready_to_freeze=true"

# Degradazione pulita: CLI walden assente dal PATH
WAL_NOCLI_JSON="$(cd "$REPO_WAL" && PATH="$BASE_PATH_NO_WALDEN" bash tools/task.sh board --json)"
BOARD_JSON="$WAL_NOCLI_JSON" python3 - <<'PY'
import json, os
d = json.loads(os.environ["BOARD_JSON"])
assert d["spec_engine"] == "walden"
s0 = d["specs"][0]["sdd"]
assert s0["engine"] == "walden" and s0["feature"] == "checkout-flow"
assert s0["phases"] == {"requirements": "draft", "design": "draft", "tasks": "draft"}, s0["phases"]
assert s0["ready_to_freeze"] is False, s0
assert s0["trace"]["total_ac"] == 3, s0["trace"]
PY
ok "Walden senza CLI nel PATH: degradazione pulita senza fallire board --json"

# Degradazione pulita: CLI walden ritorna errore o JSON corrotto
WAL_ERR_JSON="$(cd "$REPO_WAL" && PATH="$STUB_BIN:$BASE_PATH_NO_WALDEN" WSTUB_FAIL=1 bash tools/task.sh board --json)"
WAL_BAD_JSON="$(cd "$REPO_WAL" && PATH="$STUB_BIN:$BASE_PATH_NO_WALDEN" WSTUB_BAD_JSON=1 bash tools/task.sh board --json)"
BOARD_ERR="$WAL_ERR_JSON" BOARD_BAD="$WAL_BAD_JSON" python3 - <<'PY'
import json, os
for name in ("BOARD_ERR", "BOARD_BAD"):
    d = json.loads(os.environ[name])
    s0 = d["specs"][0]["sdd"]
    assert s0["engine"] == "walden" and s0["ready_to_freeze"] is False, (name, s0)
PY
ok "Walden CLI in errore / JSON invalido: degradazione pulita"

echo "=== 5. AC-2 & AC-3: board-view.py stepper, badge copertura AC, dialog sola lettura e sicurezza path traversal ==="
OUTSIDE_SECRET="$TMP/outside-secret.txt"
printf 'TOP_SECRET_OUTSIDE_PROJECT_ROOT\n' > "$OUTSIDE_SECRET"
OUTSIDE_DIR="$TMP/outside-dir"
mkdir -p "$OUTSIDE_DIR"
printf 'TOP_SECRET_FROM_EXTERNAL_DIR\n' > "$OUTSIDE_DIR/requirements.md"

PYTHONDONTWRITEBYTECODE=1 python3 - "$ROOT/tools/board-view.py" "$REPO_SDD" "$REPO_WAL" "$OUTSIDE_SECRET" "$OUTSIDE_DIR" "$STUB_BIN:$BASE_PATH_NO_WALDEN" <<'PY'
import http.client
import importlib.util
import os
import sys
import threading

bv_path, repo_sdd, repo_wal, outside_secret, outside_dir, wal_path = sys.argv[1:7]
spec = importlib.util.spec_from_file_location("board_view", bv_path)
bv = importlib.util.module_from_spec(spec)
spec.loader.exec_module(bv)

# 5a. read_board + render_page su repo SDD (ready) e Walden (con stub stale + hole)
entry_sdd = bv.read_board(repo_sdd)
assert "error" not in entry_sdd, entry_sdd
assert "requirements.md" in entry_sdd["sdd_documents"]["SPEC-000"]
assert "design.md" in entry_sdd["sdd_documents"]["SPEC-000"]
assert "tasks.md" not in entry_sdd["sdd_documents"]["SPEC-000"]

old_path = os.environ["PATH"]
try:
    os.environ["PATH"] = wal_path
    os.environ["WSTUB_REQ_STATUS"] = "approved"
    os.environ["WSTUB_REQ_FRESH"] = "true"
    os.environ["WSTUB_DES_STATUS"] = "approved"
    os.environ["WSTUB_DES_FRESH"] = "false"
    os.environ["WSTUB_TSK_STATUS"] = "draft"
    os.environ["WSTUB_TSK_FRESH"] = "true"
    os.environ["WSTUB_HOLES_JSON"] = '[{"statement":"R2.AC1"}]'
    entry_wal = bv.read_board(repo_wal)
finally:
    os.environ["PATH"] = old_path
    for k in ("WSTUB_REQ_STATUS", "WSTUB_REQ_FRESH", "WSTUB_DES_STATUS", "WSTUB_DES_FRESH",
              "WSTUB_TSK_STATUS", "WSTUB_TSK_FRESH", "WSTUB_HOLES_JSON"):
        os.environ.pop(k, None)

assert "error" not in entry_wal, entry_wal
assert set(entry_wal["sdd_documents"]["SPEC-000"].keys()) == {"requirements.md", "design.md", "tasks.md"}

page = bv.render_page([entry_sdd, entry_wal], 15)
assert "<form" not in page, "UI di default deve restare 100% sola lettura"
assert "<script" not in page.replace('<script src="/board.js" defer></script>', "").lower()

# Stepper Req · Des · Tasks e stati visivi (approved, stale, draft)
assert "sdd-stepper" in page
assert "✓ Req" in page and "✓ Des" in page and "✓ Tasks" in page
assert "⚠ Des" in page and "○ Tasks" in page
assert 'class="sdd-step sdd-approved"' in page
assert 'class="sdd-step sdd-stale"' in page
assert 'class="sdd-step sdd-draft"' in page

# Badge copertura AC (covered/total + evidenza buchi holes > 0)
assert "AC 2/2" in page
assert "sdd-trace-holes" in page and "AC 2/3 · 1 buco" in page

# Dialog dettaglio in sola lettura con documenti canonici SDD e Walden
assert 'id="spec-detail-0-SPEC-000"' in page
assert "The system SHALL persist every order atomically." in page
assert "Servizio ordini con transazione singola." in page
assert 'id="spec-detail-1-SPEC-000"' in page
assert "The system SHALL process checkout." in page
assert "Architettura Walden per checkout-flow." in page
assert "1.1 Implementa checkout" in page

# Spec legacy SPEC-001 non deve avere dialog dettaglio SDD
assert 'id="spec-detail-0-SPEC-001"' not in page

# state_hash cambia se cambia lo stato fasi/trace SDD
h1 = bv.compute_state_hash([entry_sdd])
entry_sdd_mod = bv.read_board(repo_sdd)
entry_sdd_mod["data"]["specs"][0]["sdd"]["phases"]["design"] = "draft"
assert bv.compute_state_hash([entry_sdd_mod]) != h1

# 5b. Sicurezza path traversal e symlink esterni su safe_resolve_spec_doc / safe_read_spec_doc
for bad_doc in ("../.taskflow", "../../etc/passwd", "requirements.md/../../.taskflow", "tasks.md", "/etc/passwd", ".."):
    p, err = bv.safe_resolve_spec_doc(repo_sdd, "sdd", "SPEC-000", bad_doc)
    assert p is None and err == "invalid", (bad_doc, p, err)

for bad_spec in ("../specs", "SPEC-000/..", "..", "SPEC-000/../.taskflow"):
    p, err = bv.safe_resolve_spec_doc(repo_sdd, "sdd", bad_spec, "requirements.md")
    assert p is None and err == "invalid", (bad_spec, p, err)

for bad_feat in ("../secret", "a/b", "..", "/tmp", "BAD_UPPER"):
    p, err = bv.safe_resolve_spec_doc(repo_wal, "walden", "SPEC-000", "requirements.md", bad_feat)
    assert p is None and err == "invalid", (bad_feat, p, err)

# Symlink esterno su requirements.md -> outside_secret
req_path = os.path.join(repo_sdd, "specs", "SPEC-000", "requirements.md")
orig_req = open(req_path, encoding="utf-8").read()
des_path = os.path.join(repo_sdd, "specs", "SPEC-000", "design.md")
orig_des = open(des_path, encoding="utf-8").read()
try:
    os.unlink(req_path)
    os.symlink(outside_secret, req_path)
    p, err = bv.safe_resolve_spec_doc(repo_sdd, "sdd", "SPEC-000", "requirements.md")
    assert p is None and err == "unsafe", (p, err)
    txt, err = bv.safe_read_spec_doc(repo_sdd, "sdd", "SPEC-000", "requirements.md",
                                     commit=entry_sdd["data"]["source"]["commit"])
    assert txt is None and err == "unsafe", (txt, err)

    # Symlink interno che esce da specs/SPEC-000 verso ../../.taskflow
    os.unlink(des_path)
    os.symlink(os.path.join(repo_sdd, ".taskflow"), des_path)
    p, err = bv.safe_resolve_spec_doc(repo_sdd, "sdd", "SPEC-000", "design.md")
    assert p is None and err == "unsafe", (p, err)

    # Verifica che render_page non faccia mai trapelare il contenuto esterno
    entry_evil = bv.read_board(repo_sdd)
    evil_html = bv.render_page([entry_evil], 15)
    assert "TOP_SECRET_OUTSIDE_PROJECT_ROOT" not in evil_html
    assert "Documento bloccato dalla validazione di sicurezza del percorso." in evil_html
finally:
    if os.path.lexists(req_path):
        os.unlink(req_path)
    with open(req_path, "w", encoding="utf-8") as fh:
        fh.write(orig_req)
    if os.path.lexists(des_path):
        os.unlink(des_path)
    with open(des_path, "w", encoding="utf-8") as fh:
        fh.write(orig_des)

# Symlink esterno su cartella feature Walden
evil_wal_dir = os.path.join(repo_wal, ".walden", "specs", "evil-link")
os.symlink(outside_dir, evil_wal_dir)
try:
    p, err = bv.safe_resolve_spec_doc(repo_wal, "walden", "SPEC-000", "requirements.md", "evil-link")
    assert p is None and err == "unsafe", (p, err)
    txt, err = bv.safe_read_spec_doc(repo_wal, "walden", "SPEC-000", "requirements.md", "evil-link")
    assert txt is None and err == "unsafe", (txt, err)
finally:
    os.unlink(evil_wal_dir)

# 5c. Test HTTP end-to-end su GET /spec-doc (lettura valida + rifiuto path traversal e symlink esterno)
cache = bv.Cache([repo_sdd, repo_wal], 60, auto_graphify=False)
handler = bv.make_handler(cache, 60, readonly=True)
server = bv.ThreadingHTTPServer(("127.0.0.1", 0), handler)
port = server.server_address[1]
t = threading.Thread(target=server.serve_forever, daemon=True)
t.start()

def get(path):
    c = http.client.HTTPConnection("127.0.0.1", port, timeout=10)
    try:
        c.request("GET", path)
        r = c.getresponse()
        return r.status, dict(r.getheaders()), r.read().decode("utf-8")
    finally:
        c.close()

try:
    code, headers, body = get("/spec-doc?project=0&spec=SPEC-000&doc=requirements.md")
    assert code == 200 and "persist every order atomically" in body, (code, body)
    assert headers.get("X-Content-Type-Options") == "nosniff"
    assert "default-src 'none'" in headers.get("Content-Security-Policy", "")

    code, _, body = get("/spec-doc?project=0&spec=SPEC-000&doc=design.md")
    assert code == 200 and "Servizio ordini con transazione singola" in body, (code, body)

    # tasks.md consentito per Walden, rifiutato per SDD
    assert get("/spec-doc?project=0&spec=SPEC-000&doc=tasks.md")[0] == 400
    code, _, body = get("/spec-doc?project=1&spec=SPEC-000&doc=tasks.md")
    assert code == 200 and "1.1 Implementa checkout" in body, (code, body)

    # Spec legacy non espone documenti SDD
    assert get("/spec-doc?project=0&spec=SPEC-001&doc=requirements.md")[0] == 404

    # Tentativi path traversal rifiutati con 400
    for attack in (
        "/spec-doc?project=0&spec=SPEC-000&doc=../.taskflow",
        "/spec-doc?project=0&spec=SPEC-000&doc=../../etc/passwd",
        "/spec-doc?project=0&spec=../SPEC-000&doc=requirements.md",
        "/spec-doc?project=0&spec=..&doc=requirements.md",
        "/spec-doc?project=../0&spec=SPEC-000&doc=requirements.md",
    ):
        c, _, b = get(attack)
        assert c == 400 and "BASE_BRANCH" not in b and "TOP_SECRET" not in b, (attack, c, b)

    # Symlink esterno su design.md -> HTTP 403 senza leak
    os.unlink(des_path)
    os.symlink(outside_secret, des_path)
    try:
        c, _, b = get("/spec-doc?project=0&spec=SPEC-000&doc=design.md")
        assert c == 403 and "TOP_SECRET_OUTSIDE_PROJECT_ROOT" not in b, (c, b)
    finally:
        os.unlink(des_path)
        with open(des_path, "w", encoding="utf-8") as fh:
            fh.write(orig_des)
finally:
    server.shutdown()
    server.server_close()

print("OK: unit + HTTP test board-view.py SDD/Walden e sicurezza path traversal")
PY
ok "board-view.py stepper, badge copertura AC, dialog sola lettura e sicurezza HTTP /spec-doc"

fails="$(grep -c '^FAIL$' "$RESULTS" || true)"
oks="$(grep -c '^OK$' "$RESULTS" || true)"
echo ""
echo "Risultato test-board-sdd: $oks ok, $fails falliti"
[ "$fails" -eq 0 ]
