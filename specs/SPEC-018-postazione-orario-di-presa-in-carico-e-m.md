---
id: SPEC-018
title: Postazione: orario di presa in carico e macrostima sui task in corso
status: frozen
author: andrea/orchestratore@mac
created_at: 2026-12-10T09:44Z
frozen_at: 2026-12-10T09:45Z
amends:
target: corrente
lane_branch:
---

# SPEC-018 — Postazione: orario di presa in carico e macrostima sui task in corso

Origine: feedback diretto durante l'uso live della dashboard (`http://127.0.0.1:4790/`). Nella sezione di chi sta lavorando (`in_corso`) è utile vedere subito quando il task è stato preso in carico (`claimed_at`) e una macrostima iniziale (`estimate`) con l'orario stimato di chiusura del giro.

## 1. Requisito funzionale

- **RF-1 · Campo opzionale `estimate:` nei task (soglia max 2h).** I file task supportano un campo opzionale `estimate:` nel front matter (es. `15m`, `30m`, `1h`, `1h30m`, `2h`, oppure minuti interi come `20`). `task.sh claim T-NNN-NN [--estimate <valore>]` permette di impostare o aggiornare la macrostima al momento della presa in carico. Per regola i task non devono superare le **2 ore (`120m`)**: se la macrostima supera `2h`, `claim --estimate` e `check` segnalano un avviso/errore invitando a spezzare il task in sotto-task più atomici. Senza `estimate:`, il campo resta vuoto e tutto continua a funzionare senza errori (piena retrocompatibilità).
- **RF-2 · Esposizione in `board --json` e `board`.** `task.sh board --json` include per i task in `in_corso` (e negli altri stati dove presente) `claimed_at` (ISO UTC), `estimate` (stringa normalizzata o `""`) e `estimated_end` (orario ISO UTC calcolato `claimed_at + estimate` quando entrambi sono validi, altrimenti `""`). Anche `task.sh board` testuale mostra in modo compatto orario di presa in carico e macrostima sui task in corso.
- **RF-3 · Visualizzazione nella dashboard web (`board-view.py`).** Nella sezione `Chi lavora` / `in_corso` di `board-view.py`, ogni task mostra in modo chiaro e leggibile:
  - data e orario di presa in carico (formattati in ora locale del browser o leggibili `DD/MM HH:MM`),
  - la macrostima iniziale (se presente, es. `stima 15m`),
  - l'orario stimato di chiusura del giro (es. `fine ~11:05`, evidenziando visivamente se superato).

## 2. Struttura
- `tools/task.sh` e `scaffold/common/tools/task.sh`: supporto `--estimate` in `claim`, validazione formato in `check`, esposizione `claimed_at`, `estimate`, `estimated_end` in `board` e `board --json`.
- `tools/board-view.py` e `scaffold/common/tools/board-view.py`: rendering di data/orario di presa in carico, macrostima e chiusura stimata nella sezione dei task in corso.
- Test dedicati e isolati: `tests/test-board-estimate.sh`.

## 3. Impatto sul codice
| Area / file | Nuovo / Modifica | Note |
|---|---|---|
| `tools/task.sh`, `scaffold/common/tools/task.sh` | Modifica | `estimate:` in front matter, `claim --estimate`, campi in `board --json` |
| `tools/board-view.py`, `scaffold/common/tools/board-view.py` | Modifica | UI data/ora presa in carico + macrostima + fine stimata |
| `tests/test-board-estimate.sh` | Nuovo | Test isolati per parser, `claim --estimate`, `board --json` e rendering HTML/JS |

Dipendenza da `T-015-04` per evitare conflitti su `tools/task.sh` e `tools/board-view.py`.

## 4. Fuori scopo
- Tracciamento automatico dei tempi reali (già coperto dalle metriche di retrospettiva).
- Blocchi o rifiuti se `estimate:` è assente (resta sempre opzionale).

## 5. Task
| Task | Titolo | Livello | Dipende da |
|---|---|---|---|
| T-018-01 | Campo estimate nei task e dati claimed_at/estimate in board --json | base | T-015-04 |
| T-018-02 | UI board-view.py: orario presa in carico, macrostima e fine stimata | base | T-018-01 |
