---
id: SPEC-032
title: Postazione: dettaglio spec da congelare e pulsante freeze in Decisioni tue
status: frozen
author: andrea/orchestratore@mac
created_at: 2026-12-10T15:39Z
frozen_at: 2026-12-10T15:46Z
amends:
target: corrente
lane_branch:
---

# SPEC-032 — Postazione: dettaglio spec da congelare e pulsante freeze in Decisioni tue

Origine: feedback diretto sulla dashboard (`http://127.0.0.1:4790/`). Quando in `Decisioni tue` compare una nuova spec da congelare (`congelare SPEC-NNN`), l'utente vuole poterne vedere subito il dettaglio completo (contenuto della spec + elenco dei task in bozza) e premere un pulsante dedicato per avviare il `freeze` e abilitare la lavorazione.

## 1. Requisito funzionale

- **RF-1 · Dettaglio della spec da congelare (sempre attivo, sola lettura).**
  - In `Decisioni tue`, per ogni decisione con `kind == "freeze"`, `board-view.py` mostra un pannello espandibile (`<details>`) o vista dettaglio (es. `GET /spec/<SPEC-NNN>`) che visualizza il contenuto del file `specs/SPEC-NNN-*.md` (requisiti, struttura, impatto) e l'elenco dei task associati a quella spec (ID, titolo, livello, stima, dipendenze). Tutto escapato con `html.escape`, senza `<script>`.
- **RF-2 · Pulsante "Congela spec (`freeze`)" opt-in e CSRF-safe (`--allow-freeze`).**
  - `board-view.py` senza flag resta strettamente in sola lettura (rifiuta `POST` con `405` come oggi, preservando tutti i test di sicurezza esistenti).
  - Con `--allow-freeze`, `board-view.py` abilita nelle decisioni `freeze` un `<form method="POST" action="/action/freeze">` (HTML puro, zero JS, CSP `form-action 'self'`) con token CSRF generato per sessione (`<input type="hidden" name="csrf" value="...">`) + verifica `Host` locale + verifica `Origin`/`Referer` locale.
  - Il `POST /action/freeze` valida il `spec_id` (`^SPEC-[0-9]+$`), verifica il token CSRF, esegue `bash tools/task.sh freeze <SPEC-NNN>` nella cartella del progetto corrispondente, invalida la cache della postazione e reindirizza (`303 See Other`) a `/` (o mostra un messaggio di errore chiaro in caso di fallimento).
- **RF-3 · Attivazione in `tools/avvia.sh`.** `tools/avvia.sh` supporta `--allow-freeze` (o lo attiva di default con opt-out `--readonly`, preservando la compatibilità con i test esistenti di `avvia.sh`!).

## 2. Struttura
- `tools/board-view.py`, `scaffold/common/tools/board-view.py`: dettaglio spec + `--allow-freeze` + `POST /action/freeze` CSRF-safe.
- `tools/avvia.sh`, `scaffold/common/tools/avvia.sh`: passaggio opzione `--allow-freeze` / `--readonly`.
- `tests/test-board-freeze-action.sh`: test isolato su dettaglio spec, rifiuto `POST` di default, CSRF invalido/mancante rifiutato, `POST /action/freeze` valido che congela davvero la spec.

## 3. Impatto sul codice
| Area / file | Nuovo / Modifica | Note |
|---|---|---|
| `tools/board-view.py`, `scaffold/common/tools/board-view.py` | Modifica | Dettaglio spec in `Decisioni tue` + `--allow-freeze` CSRF-safe |
| `tools/avvia.sh`, `scaffold/common/tools/avvia.sh` | Modifica | Flag `--allow-freeze` / `--readonly` |
| `tests/test-board-freeze-action.sh` | Nuovo | Test isolato sicurezza + freeze reale |

## 4. Fuori scopo
- JavaScript client-side o apertura della postazione su interfacce non-localhost.
- Altre azioni di scrittura (claim, finish, merge su main) dalla dashboard.

## 5. Task
| Task | Titolo | Livello | Stima | Dipende da |
|---|---|---|---|---|
| T-032-01 | UI board-view.py e avvia.sh: dettaglio spec in Decisioni tue e freeze CSRF-safe (--allow-freeze) | forte | 25m | T-029-02 |
