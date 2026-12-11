---
id: T-037-02
spec: SPEC-037
title: UI board-view.py: riquadro stato e link Knowledge Graph (graphify-out)
status: done
level: base
estimate: 20m
owner: andrea/sonnet@mac
claimed_at: 2026-12-11T07:57Z
branch: task/T-037-02-ui-board-view-py-riquadro-stato-e-link-k
delivered_commit: cc085cb33967c0c518802528374621a2035ec53f
approved_commit: cc085cb33967c0c518802528374621a2035ec53f
review_round: 1
criteria_format: ids
depends_on: T-037-01
requires:
external_spec:
external_id:
created_at: 2026-12-10T17:17Z
review_mode: report
delivery_base: c519a434dd355c190c7e7e3d7d4d83dbcf1a414d
review_report: reviews/T-037-02/round-1.json
---

# T-037-02 — UI board-view.py: riquadro stato e link Knowledge Graph (graphify-out)

## Obiettivo
Mostrare nella dashboard `board-view.py` un riquadro leggero sullo stato del Knowledge Graph (`graphify-out/graph.json`) quando presente nel progetto/hub, con conteggi, data aggiornamento e segnalazione se datato rispetto all'ultima spec chiusa.

## File toccati
- `tools/board-view.py`
- `scaffold/common/tools/board-view.py`
- `tests/test-board-graphify.sh`

## Criteri di accettazione
- [ ] AC-1: Se `graphify-out/graph.json` esiste, `board-view.py` mostra la card `Knowledge Graph (Graphify)` con nodi/archi, data ultima modifica, avviso se più vecchio dell'ultima spec `done` e (con azioni opt-in CSRF-safe) pulsante asincrono `Aggiorna grafo` (`graphify --update`). Se `graphify-out/` manca, mostra comunque la card con pulsante asincrono `Crea grafo (graphify)` (se `graphify` è nel `PATH` e azioni abilitate) o indicazione chiara se `graphify` non è installato.
- [ ] AC-2: Tutto HTML puro CSP-safe (nessun `<script>`, solo libreria standard Python, escaping con `html.escape`, tollerante a JSON incompleto/corrotto).
- [ ] AC-3: Copie radice↔scaffold identiche; `python3 -m py_compile tools/board-view.py`, `bash tests/test-board-graphify.sh` e `bash tools/task.sh check` passano.

## Note

## Log
- 2026-12-11T07:57Z — andrea/sonnet@mac — claim (era todo)
- 2026-12-11T07:57Z — andrea/sonnet@mac — preflight ok
- 2026-12-11T08:05Z — andrea/orchestratore@mac — deliver cc085cb33967c0c518802528374621a2035ec53f — owner andrea/sonnet@mac — card Knowledge Graph (Graphify) con conteggi/data/obsolescenza e POST /action/graphify asincrono CSRF-safe (crea/aggiorna); test-board-graphify + v06-config + check ok — persona=andrea — membro=n/d — modello=github-copilot/claude-sonnet-5.5
- 2026-12-11T08:09Z — andrea/orchestratore@mac — review approve cc085cb33967c0c518802528374621a2035ec53f — giro 1 — revisore andrea/codex@mac — reviews/T-037-02/round-1.json — persona=andrea — membro=n/d — modello=github-copilot/gpt-5.3-codex
- 2026-12-11T08:09Z — andrea/sonnet@mac — done
