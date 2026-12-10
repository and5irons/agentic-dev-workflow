---
id: SPEC-019
title: Postazione: ordinamento task completati dal più recente al più remoto
status: frozen
author: andrea/orchestratore@mac
created_at: 2026-12-10T10:09Z
frozen_at: 2026-12-10T10:09Z
amends:
target: corrente
lane_branch:
---

# SPEC-019 — Postazione: ordinamento task completati dal più recente al più remoto

Origine: feedback diretto sulla dashboard web (`http://127.0.0.1:4790/`). Con decine di task completati, vedere i task `fatti` in ordine crescente nasconde in fondo i task appena chiusi; vanno mostrati dal più recente al più remoto.

## 1. Requisito funzionale

- **RF-1 · Data di completamento in `board --json`.** `task.sh board --json` espone il campo `completed_at` (timestamp ISO UTC) per i task `done`, ricavato dalla voce di chiusura (`finish` / `done`) nel `## Log` del task (o dall'ultima voce timestampata del log / `claimed_at` come fallback; `""` se assente).
- **RF-2 · Ordinamento decrescente dei completati nella dashboard.** `board-view.py` ordina la sezione `fatti` dal più recente al più remoto usando `completed_at` (fallback `claimed_at`, poi ID decrescente a parità o in assenza di data), così gli ultimi task chiusi appaiono sempre in cima.

## 2. Struttura
- `tools/task.sh` e `scaffold/common/tools/task.sh`: estrazione di `completed_at` in `board --json`.
- `tools/board-view.py` e `scaffold/common/tools/board-view.py`: ordinamento decrescente della lista `fatti`.
- Test dedicati in `tests/test-board-done-order.sh`.

## 3. Impatto sul codice
| Area / file | Nuovo / Modifica | Note |
|---|---|---|
| `tools/task.sh`, `scaffold/common/tools/task.sh` | Modifica | `completed_at` nel payload JSON di `board` |
| `tools/board-view.py`, `scaffold/common/tools/board-view.py` | Modifica | Ordinamento decrescente dei task `fatti` |
| `tests/test-board-done-order.sh` | Nuovo | Test isolato per `completed_at` e ordinamento decrescente |

Dipende da `T-018-02` per lavorare senza conflitti su `tools/board-view.py`.

## 4. Fuori scopo
- Modifiche all'ordinamento delle sezioni `lavorabili`, `in_corso`, `in_revisione`, `bloccati`.

## 5. Task
| Task | Titolo | Livello | Dipende da |
|---|---|---|---|
| T-019-01 | Esporre completed_at in board --json e ordinare fatti dal più recente in board-view.py | base | T-018-02 |
