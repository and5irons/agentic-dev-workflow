---
id: SPEC-022
title: Stato spec parked (nice to have / sviluppo futuro) e parcheggio SPEC-011
status: frozen
author: andrea/orchestratore@mac
created_at: 2026-12-10T11:00Z
frozen_at: 2026-12-10T11:01Z
amends:
target: corrente
lane_branch:
---

# SPEC-022 — Stato spec parked (nice to have / sviluppo futuro) e parcheggio SPEC-011

Origine: le spec *nice to have* o *sviluppi futuri da verificare* (come `SPEC-011 — Freehand come client`) lasciate in `draft` compaiono oggi tra le decisioni da prendere (`congelare SPEC-NNN`) e sporcano la sezione `bloccati` con i loro task. Serve uno stato dedicato `parked`.

## 1. Requisito funzionale

- **RF-1 · Stato `parked` in `SPEC_STATUSES`.** `tools/task.sh` ammette lo stato `parked` per le spec (oltre a `draft`, `frozen`, `ready`, `done`). Una spec `parked` resta modificabile come una bozza e non può avere task prenotati (`claim` rifiutato con messaggio chiaro).
- **RF-2 · Esclusione da decisioni e `bloccati` in postazione.** In `task.sh board`, `board --json` e `board-view.py`:
  - una spec `parked` non genera la decisione `congelare SPEC-NNN`;
  - i task appartenenti a una spec `parked` non appaiono in `bloccati` né in `lavorabili` (sezione dedicata `parcheggiati` / `sviluppi_futuri`, mostrata in fondo/collassata in `board-view.py` come *"Sviluppi futuri / Nice to have"*).
- **RF-3 · Parcheggio di `SPEC-011`.** `specs/SPEC-011-freehand-come-client.md` viene impostata a `status: parked` e `target: futura` (operazione eseguita sul ramo base dopo il merge o verificata nel task).

## 2. Struttura
- `tools/task.sh`, `scaffold/common/tools/task.sh`: aggiunta `parked` in `SPEC_STATUSES`, filtro decisioni e sezione `parcheggiati` in `board`.
- `tools/board-view.py`, `scaffold/common/tools/board-view.py`: sezione collassata *"Sviluppi futuri / Nice to have"* per spec/task `parked`.
- `tests/test-spec-parked.sh`: test isolato.

## 3. Impatto sul codice
| Area / file | Nuovo / Modifica | Note |
|---|---|---|
| `tools/task.sh`, `scaffold/common/tools/task.sh` | Modifica | Stato `parked` in `check`, `claim`, `board` |
| `tools/board-view.py`, `scaffold/common/tools/board-view.py` | Modifica | Sezione collassata sviluppi futuri |
| `tests/test-spec-parked.sh` | Nuovo | Test isolato |

## 4. Fuori scopo
- Eliminazione automatica delle spec parcheggiate.

## 5. Task
| Task | Titolo | Livello | Stima | Dipende da |
|---|---|---|---|---|
| T-022-01 | Stato parked in task.sh e board-view.py; SPEC-011 parcheggiata | base | 15m | T-019-01 |
