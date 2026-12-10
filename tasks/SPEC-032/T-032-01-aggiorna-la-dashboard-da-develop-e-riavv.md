---
id: T-032-01
spec: SPEC-032
title: Aggiorna la dashboard da develop e riavviala con un pulsante
status: done
owner: gentili76/pi@mac
claimed_at: 2026-12-10T15:44Z
branch: task/T-032-01-aggiorna-la-dashboard-da-develop-e-riavv
delivered_commit: ce30407503ff76fa58a2ee723600808ff83bd236
approved_commit: ce30407503ff76fa58a2ee723600808ff83bd236
review_round: 1
criteria_format: ids
depends_on:
level: forte
estimate: 35m
requires:
external_spec:
external_id:
created_at: 2026-12-10T15:42Z
review_mode: report
delivery_base: b9d7c7e01b6c8ba1ba2b1378b1b08b45ecf10382
review_report: reviews/T-032-01/round-1.json
---

# T-032-01 — Aggiorna la dashboard da develop e riavviala con un pulsante

## Obiettivo
Consentire di aggiornare e riavviare la dashboard dal browser, senza aggiornare i repository monitorati né usare il terminale.

## File toccati
- `tools/board-view.py`
- `scaffold/common/tools/board-view.py`
- `tools/avvia.sh`
- `scaffold/common/tools/avvia.sh`
- `tests/test-board-restart.sh`

## Ambiente richiesto
Git, Bash e Python 3, con porta loopback e repository temporanei per le prove.

## Livello del modello
- `forte`: l’azione coordina Git, richieste HTTP concorrenti e avvicendamento del processo locale.

## Criteri di accettazione
- [ ] AC-1: **Aggiorna e riavvia dashboard** allinea con pull fast-forward solo il clone che serve la dashboard, quindi carica il nuovo codice. Anche a clone già allineato, il clic ricarica il codice dal disco. Lo stesso indirizzo, i progetti, l’intervallo e la gestione da `avvia.sh --stato`/`--stop` restano validi. Il test verifica che al ritorno sia servito il commit atteso e che i repository monitorati non abbiano subito un pull.
- [ ] AC-2: Checkout sporco, ramo diverso da `develop`, storia locale avanti o divergente e remoto non raggiungibile non fanno fermare la postazione attuale. Un tentativo di avvio non riuscito non viene presentato come successo e il servizio precedente viene mantenuto o ripristinato senza modificare nuovamente il branch.
- [ ] AC-3: Una GET, una POST senza token valido o con origine non ammessa non aggiornano Git né riavviano il server. Due richieste simultanee non duplicano il riavvio; non sono accettati comandi, percorsi, rami o PID arbitrari.
- [ ] AC-4: Le copie radice/scaffold sono identiche. Passano `bash tests/test-board-restart.sh`, `bash tests/test-board-develop-sync.sh` e `bash tools/task.sh check`.

## Note

## Log
- 2026-12-10T15:44Z — gentili76/pi@mac — claim (era todo)
- 2026-12-10T15:45Z — gentili76/pi@mac — preflight ok
- 2026-12-10T15:52Z — gentili76/pi@mac — deliver ce30407503ff76fa58a2ee723600808ff83bd236 — owner gentili76/pi@mac — Passati test-board-restart.sh (refresh, pull e cambio versione, concorrenza, mantenimento del servizio dopo errore), test-board-develop-sync.sh e task.sh check dopo il riallineamento. — persona=gentili76 — membro=n/d — modello=n/d
- 2026-12-10T15:53Z — gentili76/pi-review@mac — review approve ce30407503ff76fa58a2ee723600808ff83bd236 — giro 1 — revisore gentili76/pi-review@mac — reviews/T-032-01/round-1.json — persona=gentili76 — membro=n/d — modello=n/d
- 2026-12-10T15:54Z — gentili76/pi@mac — done
