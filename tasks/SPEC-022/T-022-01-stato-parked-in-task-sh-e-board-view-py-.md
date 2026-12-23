---
id: T-022-01
spec: SPEC-022
title: Stato parked in task.sh e board-view.py; SPEC-011 parcheggiata
status: done
level: base
estimate: 15m
owner: gentili76/pi@mac
claimed_at: 2026-12-10T13:49Z
branch: task/T-022-01-stato-parked-in-task-sh-e-board-view-py
delivered_commit: 6938ae9a5a3b877ca5cf8d0b5fdc55ae8b755d7d
approved_commit: 6938ae9a5a3b877ca5cf8d0b5fdc55ae8b755d7d
review_round: 1
criteria_format: ids
depends_on: T-019-01
requires:
external_spec:
external_id:
created_at: 2026-12-10T11:00Z
review_mode: report
delivery_base: 4bf1f2429a8358b18ec0e27544cafcacfc9a667c
review_report: reviews/T-022-01/round-1.json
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
- 2026-12-10T13:53Z — gentili76/pi@mac — deliver 6938ae9a5a3b877ca5cf8d0b5fdc55ae8b755d7d — owner gentili76/pi@mac — Passati test-spec-parked.sh (check staged/against, claim, available, board testo/JSON e HTML), py_compile board-view.py, task.sh check, test-board-done-order.sh e test-board-estimate.sh. SPEC-011 sarà parcheggiata sul ramo base dopo finish, come da nota. — persona=gentili76 — membro=n/d — modello=n/d
- 2026-12-10T13:54Z — gentili76/pi-review@mac — review approve 6938ae9a5a3b877ca5cf8d0b5fdc55ae8b755d7d — giro 1 — revisore gentili76/pi-review@mac — reviews/T-022-01/round-1.json — persona=gentili76 — membro=n/d — modello=n/d
- 2026-12-10T13:55Z — gentili76/pi@mac — done
