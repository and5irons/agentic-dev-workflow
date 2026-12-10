---
id: T-019-01
spec: SPEC-019
title: Esporre completed_at in board --json e ordinare fatti dal più recente in board-view.py
status: in-progress
level: base
estimate: 15m
owner: andrea/sonnet@mac
claimed_at: 2026-12-10T10:51Z
branch: task/T-019-01-esporre-completed-at-in-board-json-e-ord
delivered_commit:
approved_commit: 
review_round:
criteria_format: ids
depends_on: T-018-02
requires:
external_spec:
external_id:
created_at: 2026-12-10T10:09Z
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
