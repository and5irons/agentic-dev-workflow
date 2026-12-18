#!/usr/bin/env bash
# SPEC-044 / T-044-02: tab dedicato Consumi in board-view.py (Spec -> Task, modello, agente/macchina).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd -P)"

cmp -s "$ROOT/tools/board-view.py" "$ROOT/scaffold/common/tools/board-view.py" || {
  echo "ERRORE: tools/board-view.py e scaffold/common/tools/board-view.py differiscono" >&2; exit 1;
}
PYTHONDONTWRITEBYTECODE=1 python3 -m py_compile "$ROOT/tools/board-view.py"

PYTHONDONTWRITEBYTECODE=1 python3 - "$ROOT/tools/board-view.py" <<'PY'
import importlib.util, sys

spec = importlib.util.spec_from_file_location("board_view", sys.argv[1])
bv = importlib.util.module_from_spec(spec)
spec.loader.exec_module(bv)

assert "consumi" in bv.PORTAL_TABS

data = {
    "schema": 1,
    "factory_version": "0.7.1",
    "source": {"ref": "origin/develop", "kind": "remote", "commit": "abc", "commit_time": "2026-12-16T09:00Z"},
    "fetched_at": "2026-12-16T09:00Z",
    "offline": False,
    "layers": {},
    "workers": {"agentic": True, "active": 0, "max": 100, "full": False},
    "repos": [],
    "specs": [
        {"id": "SPEC-002", "title": "Feature Alpha", "status": "done", "lane": "corrente", "tasks_total": 3, "tasks_done": 3},
        {"id": "SPEC-001", "title": "Storica senza misure", "status": "done", "lane": "corrente", "tasks_total": 1, "tasks_done": 1},
    ],
    "tasks": [
        {
            "id": "T-002-01", "spec": "SPEC-002", "title": "Modulo core", "status": "done", "section": "fatti",
            "owner": "Andrea/worker@andferriw2", "reviewer": "bob/rev@mac-b",
            "model": "gemini-4-neon", "review_model": "claude-opus-5.5", "tokens": 4000, "cache_tokens": 120000,
            "cost_usd": 0.40, "credits": 40.0, "credit_source": "estimated",
            "usage_breakdown": [
                {"role": "worker", "model": "gemini-4-neon", "tokens": 3000, "cache_tokens": 100000, "cost_usd": 0.30, "credits": 30.0, "runs": 2, "failed_runs": 1},
                {"role": "review", "model": "claude-opus-5.5", "tokens": 1000, "cache_tokens": 20000, "cost_usd": 0.10, "credits": 10.0, "runs": 1, "failed_runs": 0},
            ],
        },
        {
            "id": "T-002-02", "spec": "SPEC-002", "title": "UI schermata", "status": "done", "section": "fatti",
            "owner": "andrea/worker@macOS", "reviewer": "bob/rev@mac-b",
            "model": "gemini-4-neon", "review_model": "gemini-4-neon", "tokens": 6000, "cost_usd": 0.60, "credits": 60.0,
        },
        {
            "id": "T-002-03", "spec": "SPEC-002", "title": "Doc senza stima crediti", "status": "done", "section": "fatti",
            "owner": "carlo/worker@win-collega", "model": "gpt-5.4", "review_model": "", "tokens": 500, "cost_usd": None, "credits": None,
        },
        {
            "id": "T-001-01", "spec": "SPEC-001", "title": "Legacy", "status": "done", "section": "fatti",
            "owner": "alice/worker@mac-a", "model": "", "review_model": "", "tokens": None,
        },
    ],
    "sections": {"fatti": ["T-002-01", "T-002-02", "T-002-03", "T-001-01"]},
    "decisions": [],
    "attention": [],
    "non_collegati": [],
}

html_page = bv.render_page([{"folder": "/tmp/demo", "data": data}], every=20, query={"tab": ["consumi"]})

assert "portal-active-consumi" in html_page, "Tab consumi non attivato"
assert "panel-consumi" in html_page, "Panel consumi assente"
assert "Riepilogo consumi" in html_page
assert "AI credits (stima)" in html_page, "Etichetta AI credits (stima) assente"
assert "Senza stima crediti: <b>2</b>" in html_page, "Segnalazione task senza stima crediti assente"
assert "10.500" in html_page, "Totale 10.500 token per SPEC-002 assente"
assert "4.000" in html_page and "6.000" in html_page, "Dettaglio token singoli task assente"
assert "40%" in html_page and "60%" in html_page, "Percentuali proporzionali assenti"
assert "carlo/worker@win-collega" in html_page, "Identità agente/macchina assente"
assert "Andrea/worker@andferriw2" in html_page, "Identità owner assente"
assert "andrea/worker@mac" in html_page, "Normalizzazione macOS -> mac assente"
assert "Per persona:" in html_page and "Andrea · <b>10.000</b> · 100,00 cr ($1,00) (2 task)" in html_page, "Aggregazione case-insensitive per persona assente"
assert "gemini-4-neon" in html_page and "claude-opus-5.5" in html_page, "Modelli reali da usage_breakdown assenti"
assert "1 retry/timeout" in html_page, "Badge retry/timeout assente"
assert "crediti n/d" in html_page, "Segnalazione crediti n/d su task con token ma senza costo assente"
assert "bob/rev@mac-b" in html_page, "Revisore assente"
assert "3/3 misurati" in html_page, "Conteggio task misurati nella spec assente"
assert "120.000" in html_page and "cache" in html_page, "Cache letta separata assente"
assert "40,00" in html_page and "$0,40" in html_page, "AI credits e costo USD assenti"
assert ">n/d<" in html_page, "Valore n/d per task non misurati assente"
print("PASS: tab Consumi (subagent breakdown, retry/timeout, persona case-insensitive, stima crediti, n/d)")
PY
