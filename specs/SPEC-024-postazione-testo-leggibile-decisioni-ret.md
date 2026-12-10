---
id: SPEC-024
title: Postazione: testo leggibile decisioni retro e tempistiche nel box Chi lavora
status: frozen
author: andrea/orchestratore@mac
created_at: 2026-12-10T14:01Z
frozen_at: 2026-12-10T14:01Z
amends:
target: corrente
lane_branch:
---

# SPEC-024 — Postazione: testo leggibile decisioni retro e tempistiche nel box Chi lavora

Origine: feedback visivo live sulla dashboard `http://127.0.0.1:4790/`. Due ritocchi mirati in `board-view.py`:
1. Le decisioni di tipo `retro` vengono oggi mostrate come JSON grezzo (`{"kind": "retro", "spec": "SPEC-003"}`) perché manca `"retro"` in `DECISION_TEXT`.
2. Nel box laterale **Chi lavora** mancano l'orario di presa in carico, il tempo trascorso (`da Xm`) e la macrostima/fine stimata (e `da Xm` è utile anche nel box centrale **In corso**).

## 1. Requisito funzionale

- **RF-1 · Testo leggibile per decisioni `retro`.** `DECISION_TEXT` in `board-view.py` formatta le decisioni con `kind == "retro"` in italiano leggibile (es. `Rivedere retrospettiva SPEC-003 (docs/retrospettive/SPEC-003.md)`), mai come JSON grezzo.
- **RF-2 · Tempistiche in `Chi lavora` e `da Xm` in `In corso`.**
  - Nel box laterale **Chi lavora**, sotto/accanto a ogni worker + task ID, mostrare quando ha preso il task (`preso DD/MM HH:MM`), da quanto ci sta lavorando (`da Xm` / `da 1h 10m`), e se presente `estimate`, macrostima e fine stimata (`stima 15m · fine ~HH:MM`, con classe `.late` se superata).
  - Anche nella sezione centrale **In corso**, aggiungere il tempo trascorso `da Xm` accanto a `preso DD/MM HH:MM`.

## 2. Struttura
- `tools/board-view.py` e `scaffold/common/tools/board-view.py`
- `tests/test-board-ui-polish.sh`

## 3. Impatto sul codice
| Area / file | Nuovo / Modifica | Note |
|---|---|---|
| `tools/board-view.py`, `scaffold/common/tools/board-view.py` | Modifica | `DECISION_TEXT["retro"]`, `da Xm` e tempistiche nel box `Chi lavora` |
| `tests/test-board-ui-polish.sh` | Nuovo | Test isolato |

## 4. Fuori scopo
- Modifiche a `tools/task.sh` o alla CSP della dashboard (resta HTML puro senza `<script>`).

## 5. Task
| Task | Titolo | Livello | Stima | Dipende da |
|---|---|---|---|---|
| T-024-01 | UI board-view.py: formatta decisioni retro e mostra presa/da quanto/stima in Chi lavora | base | 10m | — |
