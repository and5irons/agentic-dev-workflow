#!/usr/bin/env bash
# SPEC-045 / T-045-01: cambio tab istantaneo client-side in BOARD_JS e Cache stale-while-revalidate.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd -P)"

cmp -s "$ROOT/tools/board-view.py" "$ROOT/scaffold/common/tools/board-view.py" || {
  echo "ERRORE: tools/board-view.py e scaffold/common/tools/board-view.py differiscono" >&2; exit 1;
}
PYTHONDONTWRITEBYTECODE=1 python3 -m py_compile "$ROOT/tools/board-view.py"

PYTHONDONTWRITEBYTECODE=1 python3 - "$ROOT/tools/board-view.py" <<'PY'
import importlib.util, sys, time

spec = importlib.util.spec_from_file_location("board_view", sys.argv[1])
bv = importlib.util.module_from_spec(spec)
spec.loader.exec_module(bv)

# 1. BOARD_JS include cambio tab client-side senza ricaricamento pagina
assert ".portal-nav a.ptab-btn" in bv.BOARD_JS
assert "portal-active-" in bv.BOARD_JS
assert "history.replaceState" in bv.BOARD_JS

# 2. Cache.get() stale-while-revalidate: non blocca mai su refresh lento quando esiste uno snapshot
calls = {"n": 0}
orig_read = bv.read_board

def slow_read(folder):
    calls["n"] += 1
    n = calls["n"]
    if n >= 2:
        time.sleep(0.35)
    return {"folder": folder, "data": {"schema": 1, "tasks": [], "specs": [], "rev": n}}

bv.read_board = slow_read
try:
    cache = bv.Cache(["/tmp/demo"], every=0.05, auto_graphify=False)
    v1 = cache.get()
    assert v1[0]["data"]["rev"] == 1

    # Attende scadenza TTL
    time.sleep(0.08)

    # Seconda get(): deve rispondere immediatamente (< 0.1s) con stale e avviare refresh in bg
    t0 = time.monotonic()
    v2 = cache.get()
    elapsed = time.monotonic() - t0
    assert elapsed < 0.1, f"Cache.get() bloccante: impiegati {elapsed:.3f}s"
    assert v2[0]["data"]["rev"] == 1

    # Attende completamento thread in background
    time.sleep(0.45)
    v3 = cache.get()
    assert v3[0]["data"]["rev"] == 2, f"Refresh in background non completato: {v3}"
finally:
    bv.read_board = orig_read

print("PASS: cambio tab client-side + Cache stale-while-revalidate non bloccante")
PY
