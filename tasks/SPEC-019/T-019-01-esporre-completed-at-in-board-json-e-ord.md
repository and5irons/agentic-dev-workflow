---
id: T-019-01
spec: SPEC-019
title: Esporre completed_at in board --json e ordinare fatti dal più recente in board-view.py
status: done
level: base
estimate: 15m
owner: andrea/sonnet@mac
claimed_at: 2026-12-10T10:51Z
branch: task/T-019-01-esporre-completed-at-in-board-json-e-ord
delivered_commit: 242a3857ad3c958c25155392c7a959c2b99e0287
approved_commit: 242a3857ad3c958c25155392c7a959c2b99e0287
review_round: 1
criteria_format: ids
depends_on: T-018-02
requires:
external_spec:
external_id:
created_at: 2026-12-10T10:09Z
review_mode: report
delivery_base: fe9fd4203383bae0a370d1e4a95708a60d889ca0
review_report: reviews/T-019-01/round-1.json
---

# T-019-01 — Esporre completed_at in board --json e ordinare fatti dal più recente in board-view.py

## Obiettivo
Esporre `completed_at` in `task.sh board --json` e ordinare la sezione `fatti` nella dashboard `board-view.py` dal task completato più di recente al più remoto.

## File toccati
Atomico: 1–2 file applicativi logici (≤ 10–15 min), disgiunti dagli altri task paralleli; test nuovi in file dedicati.
- `tools/task.sh`
- `scaffold/common/tools/task.sh`
- `tools/board-view.py`
- `scaffold/common/tools/board-view.py`
- `tests/test-board-done-order.sh`

## Criteri di accettazione
- [ ] AC-1: `task.sh board --json` espone `completed_at` per i task `done` (estratto dal timestamp di `finish`/`done` nel `## Log`, con fallback sull'ultima voce timestampata del log o `claimed_at`).
- [ ] AC-2: `board-view.py` visualizza i task della sezione `fatti` ordinati dal più recente al più remoto (`completed_at` decrescente, fallback `claimed_at`, poi ID decrescente).
- [ ] AC-3: Copie radice↔scaffold identiche (`tools/task.sh`, `tools/board-view.py`); `bash tests/test-board-done-order.sh`, `python3 -m py_compile tools/board-view.py` e `bash tools/task.sh check` passano.

## Note

## Log
- 2026-12-10T10:51Z — andrea/sonnet@mac — claim (era todo)
- 2026-12-10T10:52Z — andrea/sonnet@mac — preflight ok
- 2026-12-10T11:23Z — andrea/orchestratore@mac — deliver 242a3857ad3c958c25155392c7a959c2b99e0287 — owner andrea/sonnet@mac — completed_at in board --json + ordinamento fatti dal più recente in board-view.py; test-board-done-order + test-board-estimate + check ok — persona=andrea — membro=n/d — modello=github-copilot/claude-sonnet-5.5
- 2026-12-10T12:05Z — valerio/revisore@mac — review approve 242a3857ad3c958c25155392c7a959c2b99e0287 — giro 1 — revisore valerio/revisore@mac — reviews/T-019-01/round-1.json — persona=valerio — membro=n/d — modello=n/d
- 2026-12-10T13:48Z — andrea/sonnet@mac — done
