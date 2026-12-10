---
id: T-033-01
spec: SPEC-033
title: UI board-view.py e avvia.sh: dettaglio spec in Decisioni tue e freeze CSRF-safe (--allow-freeze)
status: done
level: forte
estimate: 25m
owner: gentili76/pi@mac
claimed_at: 2026-12-10T16:06Z
branch: task/T-033-01-ui-board-view-py-e-avvia-sh-dettaglio-sp
delivered_commit: 9886b8e1546ed2ea9a581832bba244b1d1b88165
approved_commit: 9886b8e1546ed2ea9a581832bba244b1d1b88165
review_round: 1
criteria_format: ids
depends_on: T-029-02
requires:
external_spec:
external_id:
created_at: 2026-12-10T15:39Z
review_mode: report
delivery_base: d38c3fb41ca5294fc260852a92c5bebcd81cbac6
review_report: reviews/T-033-01/round-1.json
---

# T-033-01 — UI board-view.py e avvia.sh: dettaglio spec in Decisioni tue e freeze CSRF-safe (--allow-freeze)

## Obiettivo
Mostrare in `Decisioni tue` il dettaglio completo di ogni spec da congelare e, con `--allow-freeze`, abilitare un pulsante HTML puro CSRF-safe che esegue `task.sh freeze SPEC-NNN` e aggiorna la dashboard.

## File toccati
- `tools/board-view.py`
- `scaffold/common/tools/board-view.py`
- `tools/avvia.sh`
- `scaffold/common/tools/avvia.sh`
- `tests/test-board-freeze-action.sh`

## Criteri di accettazione
- [ ] AC-1: In `Decisioni tue`, ogni decisione `kind == "freeze"` mostra un `<details>` con il dettaglio della spec (contenuto di `specs/SPEC-NNN-*.md` e lista dei suoi task con livello, stima e dipendenze), sempre attivo in sola lettura, tutto escapato con `html.escape` e senza `<script>`.
- [ ] AC-2: Senza `--allow-freeze`, `board-view.py` rifiuta `POST` (comportamento read-only invariato). Con `--allow-freeze`, mostra il pulsante `<form method="POST" action="/action/freeze">` con token CSRF per sessione; rifiuta CSRF mancante/errato, `Origin` non locale o `spec_id` invalido; con richiesta valida esegue `bash tools/task.sh freeze <SPEC-NNN>`, aggiorna la cache e reindirizza (`303`) a `/` rendendo i task lavorabili. `tools/avvia.sh` supporta `--allow-freeze` (e `--readonly`).
- [ ] AC-3: Copie radice↔scaffold identiche byte per byte (`tools/board-view.py`, `tools/avvia.sh`); `python3 -m py_compile tools/board-view.py`, `bash -n tools/avvia.sh`, `bash tests/test-board-freeze-action.sh` e `bash tools/task.sh check` passano.

## Note

## Log
- 2026-12-10T16:06Z — gentili76/pi@mac — claim (era todo)
- 2026-12-10T16:06Z — gentili76/pi@mac — preflight ok
- 2026-12-10T16:09Z — gentili76/pi@mac — deliver 9886b8e1546ed2ea9a581832bba244b1d1b88165 — owner gentili76/pi@mac — Passati test-board-freeze-action.sh (dettagli, protezioni, opt-in, freeze reale su repo temporaneo), py_compile, test-board-develop-sync.sh, test-board-restart.sh e task.sh check. In avvio normale il solo freeze è disabilitato; --readonly disabilita tutte le POST. — persona=gentili76 — membro=n/d — modello=n/d
- 2026-12-10T16:10Z — gentili76/pi-review@mac — review approve 9886b8e1546ed2ea9a581832bba244b1d1b88165 — giro 1 — revisore gentili76/pi-review@mac — reviews/T-033-01/round-1.json — persona=gentili76 — membro=n/d — modello=n/d
- 2026-12-10T16:11Z — gentili76/pi@mac — done
