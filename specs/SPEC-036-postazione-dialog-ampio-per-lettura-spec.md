---
id: SPEC-036
title: Postazione: dialog ampio per lettura spec e freeze asincrono con stato In congelamento
status: frozen
author: andrea/orchestratore@mac
created_at: 2026-12-10T17:04Z
frozen_at: 2026-12-10T17:06Z
amends: SPEC-033
target: corrente
lane_branch:
---

# SPEC-036 — Postazione: dialog ampio per lettura spec e freeze asincrono con stato In congelamento

Origine: test reale del pulsante `Congela` introdotto da `SPEC-033`. Sono emersi due problemi di usabilità:
1. Leggere la specifica compressa dentro la colonna laterale `Decisioni tue` è scomodo: serve un dialog/overlay ampio (es. CSS `:target` a tutta larghezza o vista dedicata) leggibile con comodo.
2. Eseguire `task.sh freeze` in modo sincrono dentro `POST /action/freeze` blocca la risposta HTTP finché il browser non chiude la connessione (`BrokenPipeError`), rompendo la UX della dashboard.

## 1. Requisito funzionale

- **RF-1 · Dialog ampio e leggibile per il dettaglio della spec.**
  - In `Decisioni tue`, ogni decisione `kind == "freeze"` mostra una riga compatta con un link **`Leggi spec`** che apre un **dialog/overlay ampio centrato** (CSS `:target`, HTML puro senza `<script>`, max-width ~900px, sfondo oscurato, scroll interno comodo e pulsante `Chiudi` che riporta a `#`) contenente il testo completo della spec (`specs/SPEC-NNN-*.md`), la tabella/elenco dei suoi task in bozza (livello, stima, dipendenze) e, se `--allow-freeze` è attivo, il pulsante **`Congela SPEC-NNN`**.
- **RF-2 · Freeze asincrono non bloccante con stato `In congelamento…`.**
  - Con `--allow-freeze`, `POST /action/freeze` valida CSRF, `Host`/`Origin` locale e `spec_id`, poi:
    - registra subito in memoria lo stato `freezing` per `(progetto, SPEC-NNN)` (evitando doppi avvii concorrenti sullo stesso ID),
    - avvia `bash tools/task.sh freeze SPEC-NNN` in un **thread in background**,
    - risponde **immediatamente** (`303 See Other` a `/`, nessun blocco del socket!).
  - Finché il thread è attivo, in `Decisioni tue` la spec mostra il badge **`In congelamento…`** (con pulsante disabilitato/nascosto per evitare doppi click).
  - Al termine del thread, la cache della postazione viene invalidata: se il freeze è riuscito, al refresh successivo la spec scompare da `Decisioni tue` e i suoi task diventano lavorabili; se è fallito, viene mostrato un avviso leggibile con l'errore (cancellabile o superato al successivo tentativo/refresh).
  - `_send` gestisce `BrokenPipeError`/`ConnectionResetError` senza stampare traceback nel log.

## 2. Struttura
- `tools/board-view.py`, `scaffold/common/tools/board-view.py`
- `tests/test-board-freeze-action.sh`

## 3. Impatto sul codice
| Area / file | Nuovo / Modifica | Note |
|---|---|---|
| `tools/board-view.py`, `scaffold/common/tools/board-view.py` | Modifica | Dialog CSS `:target` ampio + freeze asincrono in thread con stato `In congelamento…` + gestione `BrokenPipeError` |
| `tests/test-board-freeze-action.sh` | Modifica | Test su dialog ampio, risposta immediata `303`, stato `In congelamento…`, completamento ed errore asincrono |

## 4. Fuori scopo
- JavaScript client-side o rimozione dei controlli CSRF / `--allow-freeze`.

## 5. Task
| Task | Titolo | Livello | Stima | Dipende da |
|---|---|---|---|---|
| T-036-01 | UI board-view.py: dialog leggibile per spec e freeze asincrono non bloccante | forte | 25m | — |
