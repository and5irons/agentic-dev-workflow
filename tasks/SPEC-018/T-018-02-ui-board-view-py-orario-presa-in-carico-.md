---
id: T-018-02
spec: SPEC-018
title: UI board-view.py: orario presa in carico, macrostima e fine stimata
status: in-progress
level: base
owner: andrea/sonnet@mac
claimed_at: 2026-12-10T10:46Z
branch: task/T-018-02-ui-board-view-py-orario-presa-in-carico
delivered_commit:
approved_commit: 
review_round:
criteria_format: ids
depends_on: T-018-01
requires:
external_spec:
external_id:
created_at: 2026-12-10T09:44Z
estimate: 15m
---

# T-018-02 — UI board-view.py: orario presa in carico, macrostima e fine stimata

## Obiettivo
Mostrare nella dashboard web (`board-view.py`) per ogni task in corso la data e l'orario di presa in carico, la macrostima iniziale e l'orario stimato di chiusura del giro.

## File toccati
Atomico: 1–2 file applicativi logici (≤ 10–15 min), disgiunti dagli altri task paralleli; test nuovi in file dedicati.
- `tools/board-view.py`
- `scaffold/common/tools/board-view.py`
- `tests/test-board-estimate.sh`

## Criteri di accettazione
- [ ] AC-1: Nella sezione dei task in corso di `board-view.py`, ogni voce mostra data e ora di presa in carico (`claimed_at`, formattata in ora locale) e, se presente `estimate`, la macrostima e l'orario stimato di fine giro (`estimated_end`), evidenziando con uno stile dedicato quando l'orario stimato è superato.
- [ ] AC-2: Quando `estimate` è assente, la UI mostra comunque data/ora di presa in carico senza errori né segnaposto sporchi (`undefined`/`NaN`).
- [ ] AC-3: `tools/board-view.py` e `scaffold/common/tools/board-view.py` sono identici; `python3 -m py_compile tools/board-view.py`, `bash tests/test-board-estimate.sh` e `bash tools/task.sh check` passano.

## Note

## Log
- 2026-12-10T10:46Z — andrea/sonnet@mac — claim (era todo)
- 2026-12-10T10:46Z — andrea/sonnet@mac — preflight ok
