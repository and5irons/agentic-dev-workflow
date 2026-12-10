---
id: T-022-01
spec: SPEC-022
title: Stato parked in task.sh e board-view.py; SPEC-011 parcheggiata
status: in-progress
level: base
estimate: 15m
owner: gentili76/pi@mac
claimed_at: 2026-12-10T13:49Z
branch: task/T-022-01-stato-parked-in-task-sh-e-board-view-py
delivered_commit:
approved_commit: 
review_round:
criteria_format: ids
depends_on: T-019-01
requires:
external_spec:
external_id:
created_at: 2026-12-10T11:00Z
---

# T-022-01 — Stato parked in task.sh e board-view.py; SPEC-011 parcheggiata

## Obiettivo
Supportare lo stato spec `parked` (*nice to have / sviluppo futuro da verificare*) in `task.sh` e `board-view.py`, escludendolo da decisioni e `bloccati`.

## File toccati
Atomico: 1–2 file applicativi logici (≤ 10–15 min), disgiunti dagli altri task paralleli; test nuovi in file dedicati.
- `tools/task.sh`
- `scaffold/common/tools/task.sh`
- `tools/board-view.py`
- `scaffold/common/tools/board-view.py`
- `tests/test-spec-parked.sh`

## Criteri di accettazione
- [ ] AC-1: `SPEC_STATUSES` in `tools/task.sh` include `parked`; `check` accetta spec `parked` e le tratta come modificabili; `claim` su un task di una spec `parked` rifiuta con messaggio chiaro.
- [ ] AC-2: `board` e `board --json` escludono le spec `parked` dalle decisioni `congelare` e collocano i relativi task fuori da `bloccati`/`lavorabili` (sezione `parcheggiati`); `board-view.py` mostra gli sviluppi futuri in una sezione collassata/separata in fondo.
- [ ] AC-3: Copie radice↔scaffold identiche (`tools/task.sh`, `tools/board-view.py`); `bash tests/test-spec-parked.sh`, `python3 -m py_compile tools/board-view.py` e `bash tools/task.sh check` passano.

## Note
Nota: l'aggiornamento di `specs/SPEC-011-freehand-come-client.md` a `status: parked` verrà committato sul ramo base `develop` subito dopo il `finish` di questo task (poiché i rami task non modificano file in `specs/`).

## Log
- 2026-12-10T13:49Z — gentili76/pi@mac — claim (era todo)
- 2026-12-10T13:49Z — gentili76/pi@mac — preflight ok
