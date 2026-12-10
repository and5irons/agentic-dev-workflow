---
id: T-018-02
spec: SPEC-018
title: UI board-view.py: orario presa in carico, macrostima e fine stimata
status: done
level: base
owner: andrea/sonnet@mac
claimed_at: 2026-12-10T10:46Z
branch: task/T-018-02-ui-board-view-py-orario-presa-in-carico
delivered_commit: 030a3707a63f5dcde9e2462f2f7e49189435e07a
approved_commit: 030a3707a63f5dcde9e2462f2f7e49189435e07a
review_round: 1
criteria_format: ids
depends_on: T-018-01
requires:
external_spec:
external_id:
created_at: 2026-12-10T09:44Z
estimate: 15m
review_mode: report
delivery_base: 9ab963dc59c698c92f539ac3622b6ff064f5767b
review_report: reviews/T-018-02/round-1.json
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
- 2026-12-10T10:49Z — andrea/orchestratore@mac — deliver 030a3707a63f5dcde9e2462f2f7e49189435e07a — owner andrea/sonnet@mac — UI in_corso con preso DD/MM HH:MM, stima e fine ~HH:MM (+ badge .late superata), HTML puro CSP-safe; test-board-estimate ok — persona=andrea — membro=n/d — modello=github-copilot/claude-sonnet-5.5
- 2026-12-10T10:51Z — andrea/orchestratore@mac — review approve 030a3707a63f5dcde9e2462f2f7e49189435e07a — giro 1 — revisore andrea/codex@mac — reviews/T-018-02/round-1.json — persona=andrea — membro=n/d — modello=github-copilot/gpt-5.3-codex
- 2026-12-10T10:51Z — andrea/sonnet@mac — done
