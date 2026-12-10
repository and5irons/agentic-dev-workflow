---
id: T-036-01
spec: SPEC-036
title: UI board-view.py: dialog leggibile per spec e freeze asincrono non bloccante
status: in-progress
level: forte
estimate: 25m
owner: andrea/opus@mac
claimed_at: 2026-12-10T17:06Z
branch: task/T-036-01-ui-board-view-py-dialog-leggibile-per-sp
delivered_commit:
approved_commit: 
review_round:
criteria_format: ids
depends_on:
requires:
external_spec:
external_id:
created_at: 2026-12-10T17:04Z
---

# T-036-01 — UI board-view.py: dialog leggibile per spec e freeze asincrono non bloccante

## Obiettivo
Sostituire il dettaglio stretto in colonna laterale con un dialog CSS `:target` ampio e leggibile per le spec da congelare e rendere `POST /action/freeze` asincrono (thread in background + badge `In congelamento…`, risposta `303` immediata).

## File toccati
- `tools/board-view.py`
- `scaffold/common/tools/board-view.py`
- `tests/test-board-freeze-action.sh`

## Criteri di accettazione
- [ ] AC-1: In `Decisioni tue`, ogni decisione `freeze` offre un link `Leggi spec` che apre un dialog/overlay CSS `:target` ampio e leggibile (HTML puro senza `<script>`, max-width ~900px, pulsante `Chiudi`, contenuto spec escapato + elenco task + pulsante `Congela` se `--allow-freeze`).
- [ ] AC-2: Con `--allow-freeze`, `POST /action/freeze` (dopo validazione CSRF/Host/Origin/`spec_id`) risponde immediatamente `303` senza attendere la fine di `task.sh freeze`, avvia il freeze in background mostrando lo stato `In congelamento…` finché termina (bloccando doppi invii concorrenti), invalida la cache a fine esecuzione e mostra eventuale errore in modo leggibile; `_send` gestisce `BrokenPipeError` senza traceback. Senza `--allow-freeze` il `POST` resta rifiutato.
- [ ] AC-3: `tools/board-view.py` e `scaffold/common/tools/board-view.py` identici byte per byte; `python3 -m py_compile tools/board-view.py`, `bash tests/test-board-freeze-action.sh` e `bash tools/task.sh check` passano.

## Note

## Log
- 2026-12-10T17:06Z — andrea/opus@mac — claim (era todo)
- 2026-12-10T17:06Z — andrea/opus@mac — preflight ok
