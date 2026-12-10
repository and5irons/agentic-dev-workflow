---
id: T-025-01
spec: SPEC-025
title: Mostra il ritardo di develop e allinea con pull fast-forward
status: done
owner: gentili76/pi@mac
claimed_at: 2026-12-10T14:15Z
branch: task/T-025-01-mostra-il-ritardo-di-develop-e-allinea-c
delivered_commit: df7d0803ec49a84b8ab73a3ba70106f371192f1c
approved_commit: df7d0803ec49a84b8ab73a3ba70106f371192f1c
review_round: 1
criteria_format: ids
depends_on:
level: forte
requires:
external_spec:
external_id:
created_at: 2026-12-10T14:11Z
review_mode: report
delivery_base: d9c89225766f81f7c86496d2131ff56f1b455730
review_report: reviews/T-025-01/round-1.json
---

# T-025-01 — Mostra il ritardo di develop e allinea con pull fast-forward

## Obiettivo
Mostrare quanti commit separano `develop` locale da `origin/develop` e permettere un allineamento sicuro direttamente dalla postazione.

## File toccati
- `tools/board-view.py`
- `scaffold/common/tools/board-view.py`
- `tests/test-board-develop-sync.sh`

## Ambiente richiesto
Git e Python 3, con repository e remoto bare temporanei per le prove.

## Livello del modello
- `forte`: l’azione introduce una scrittura esplicita nel checkout; occorre verificare vincoli Git, protezione della richiesta e gestione delle corse.

## Criteri di accettazione
- [ ] AC-1: L’indicatore per repository distingue allineato, indietro (numero di commit), avanti, divergente e stato remoto non verificabile. Il confronto è sempre `develop` locale rispetto a `origin/develop`, anche se è aperto un altro ramo. Un refresh non modifica il checkout.
- [ ] AC-2: **Allinea develop** usa solo `git pull --ff-only --no-rebase origin develop`, su richiesta esplicita. Il server rifiuta checkout sporco, ramo diverso, modalità locale, divergenza, riferimenti mancanti o aggiornamento non verificabile. Mostra esito o motivo del rifiuto, e aggiorna il contatore. Non esegue push né comandi di recupero automatico.
- [ ] AC-3: Una GET, una POST senza token valido o con origine non ammessa, e una richiesta che non identifica un repository configurato non possono avviare il pull. La suite verifica anche che, in una dashboard multi-repo, cambi soltanto il checkout selezionato.
- [ ] AC-4: Le due copie di `board-view.py` sono identiche; passano `bash tests/test-board-develop-sync.sh` e `bash tools/task.sh check`.

## Note
I test non devono pubblicare nulla né usare un repository di lavoro come fixture.

## Log
- 2026-12-10T14:15Z — gentili76/pi@mac — claim (era todo)
- 2026-12-10T14:16Z — gentili76/pi@mac — preflight ok
- 2026-12-10T14:20Z — gentili76/pi@mac — deliver df7d0803ec49a84b8ab73a3ba70106f371192f1c — owner gentili76/pi@mac — Passati test-board-develop-sync.sh (fixture HTTP e remoto bare: refresh, POST protetta, blocchi Git, fast-forward e isolamento), test-board-filters.sh, test-board-ui-polish.sh, test-spec-parked.sh e task.sh check. — persona=gentili76 — membro=n/d — modello=n/d
- 2026-12-10T14:22Z — gentili76/pi-review@mac — review approve df7d0803ec49a84b8ab73a3ba70106f371192f1c — giro 1 — revisore gentili76/pi-review@mac — reviews/T-025-01/round-1.json — persona=gentili76 — membro=n/d — modello=n/d
- 2026-12-10T14:25Z — gentili76/pi@mac — done
