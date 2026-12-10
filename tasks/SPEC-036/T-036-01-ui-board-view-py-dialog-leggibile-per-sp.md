---
id: T-036-01
spec: SPEC-036
title: UI board-view.py: dialog leggibile per spec e freeze asincrono non bloccante
status: done
level: forte
estimate: 25m
owner: andrea/opus@mac
claimed_at: 2026-12-10T17:06Z
branch: task/T-036-01-ui-board-view-py-dialog-leggibile-per-sp
delivered_commit: cf609ab444d616c8ffaa43e6cf32403012313c74
approved_commit: cf609ab444d616c8ffaa43e6cf32403012313c74
review_round: 1
criteria_format: ids
depends_on:
requires:
external_spec:
external_id:
created_at: 2026-12-10T17:04Z
review_mode: report
delivery_base: 0ed82d215a2c213fb8309c0d666d66ff1bdf4189
review_report: reviews/T-036-01/round-1.json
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
- 2026-12-10T17:16Z — andrea/orchestratore@mac — deliver cf609ab444d616c8ffaa43e6cf32403012313c74 — owner andrea/opus@mac — dialog CSS :target ampio per spec + freeze asincrono non bloccante con badge In congelamento e gestione BrokenPipeError; test-board-freeze-action + check ok — persona=andrea — membro=n/d — modello=github-copilot/claude-opus-5.5
- 2026-12-10T17:21Z — andrea/orchestratore@mac — review approve cf609ab444d616c8ffaa43e6cf32403012313c74 — giro 1 — revisore andrea/codex@mac — reviews/T-036-01/round-1.json — persona=andrea — membro=n/d — modello=github-copilot/gpt-5.3-codex
- 2026-12-10T17:22Z — andrea/opus@mac — done
