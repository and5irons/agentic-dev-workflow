---
id: T-026-02
spec: SPEC-026
title: UI board-view.py: grafo SVG inline delle dipendenze cross-repo
status: done
level: forte
estimate: 35m
owner: andrea/opus@mac
claimed_at: 2026-12-10T14:28Z
branch: task/T-026-02-ui-board-view-py-grafo-svg-inline-delle
delivered_commit: 73a90557d815a5d453da1f2f30747d28b39db6f4
approved_commit: 73a90557d815a5d453da1f2f30747d28b39db6f4
review_round: 1
criteria_format: ids
depends_on: T-026-01
requires:
external_spec:
external_id:
created_at: 2026-12-10T14:15Z
review_mode: report
delivery_base: 495ae68854edea96237cc7dd58d897da3fa5a9d0
review_report: reviews/T-026-02/round-1.json
---

# T-026-02 — UI board-view.py: grafo SVG inline delle dipendenze cross-repo

## Obiettivo
Renderizzare in `board-view.py` un grafo SVG inline (CSP-safe, zero JS) delle dipendenze tra task e repository fratelli, con nodi colorati per stato e frecce dirette tra dipendenze.

## File toccati
Atomico: 1–2 file applicativi logici, disgiunti dagli altri task paralleli; test nuovi in file dedicati.
- `tools/board-view.py`
- `scaffold/common/tools/board-view.py`
- `tests/test-board-dep-graph.sh`

## Criteri di accettazione
- [ ] AC-1: Quando esistono dipendenze tra task (o un progetto multi-repo con task), `board-view.py` renderizza una sezione `<details>` con un `<svg>` inline che mostra i nodi (ID, repo/etichetta, colore per stato `done`/`in_corso`/`in_revisione`/`lavorabili`/`bloccati`) raggruppati per repo o per livello topologico e le frecce dirette `dipendenza -> task` (evidenziando i collegamenti cross-repo).
- [ ] AC-2: Il grafo gestisce senza errori anche assenza di dipendenze, dipendenze mancanti o grafi con molti nodi (layout deterministico, nessun overflow non gestito, solo libreria standard Python, nessun `<script>`, tutto escapato con `html.escape`).
- [ ] AC-3: `tools/board-view.py` e `scaffold/common/tools/board-view.py` identici byte per byte; `python3 -m py_compile tools/board-view.py`, `bash tests/test-board-dep-graph.sh` e `bash tools/task.sh check` passano.

## Note

## Log
- 2026-12-10T14:28Z — andrea/opus@mac — claim (era todo)
- 2026-12-10T14:29Z — andrea/opus@mac — preflight ok
- 2026-12-10T14:40Z — andrea/orchestratore@mac — deliver 73a90557d815a5d453da1f2f30747d28b39db6f4 — owner andrea/opus@mac — grafo SVG inline dipendenze cross-repo in board-view.py (CSP-safe, layout topologico, frecce cross-repo); test-board-dep-graph + test-board-filters/estimate/ui-polish + check ok — persona=andrea — membro=n/d — modello=github-copilot/claude-opus-5.5
- 2026-12-10T14:43Z — andrea/orchestratore@mac — review approve 73a90557d815a5d453da1f2f30747d28b39db6f4 — giro 1 — revisore andrea/codex@mac — reviews/T-026-02/round-1.json — persona=andrea — membro=n/d — modello=github-copilot/gpt-5.3-codex
- 2026-12-10T14:44Z — andrea/opus@mac — done
