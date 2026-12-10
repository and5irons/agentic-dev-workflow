---
id: SPEC-020
title: Postazione: filtri e viste task completati (alfabetica, per autore, per tempistiche)
status: frozen
author: andrea/orchestratore@mac
created_at: 2026-12-10T10:11Z
frozen_at: 2026-12-10T10:12Z
amends:
target: corrente
lane_branch:
---

# SPEC-020 — Postazione: filtri e viste task completati (alfabetica, per autore, per tempistiche)

Origine: feedback diretto sulla dashboard web (`http://127.0.0.1:4790/`). Oltre all'ordinamento cronologico introdotto da `SPEC-019`, nella sezione dei task completati (`fatti`) servono controlli visivi per scegliere vista/ordinamento e filtrare per autore o tempistiche.

## 1. Requisito funzionale

- **RF-1 · Viste / ordinamenti selezionabili su `fatti`.** La sezione `fatti` di `board-view.py` offre un selettore di vista/ordinamento:
  - **Più recenti** (default, da `SPEC-019`: `completed_at` decrescente),
  - **Alfabetica (ID)** (ordine classico crescente per ID task),
  - **Per autore** (raggruppamento o ordinamento per chi li ha completati, `owner`),
  - **Per tempistiche** (ordinamento per durata `completed_at - claimed_at` o macrostima `estimate`, con visualizzazione della durata quando disponibile).
- **RF-2 · Filtro rapido per autore (`owner`).** Un filtro opzionale (dropdown o pill cliccabili) consente di filtrare i task completati per uno specifico autore/persona (es. `Tutti`, `andrea`, `luca`, `gentili76`, ecc.), combinabile con qualsiasi vista/ordinamento senza ricaricare la pagina.
- **RF-3 · Persistenza in pagina durante il refresh automatico.** Le scelte di vista e filtro non vengono azzerate al polling/refresh periodico della dashboard (`board-view.py`).

## 2. Struttura
- `tools/board-view.py` e `scaffold/common/tools/board-view.py`: controlli UI (selettore vista + filtro autore), calcolo durata client-side da `claimed_at`/`completed_at` e persistenza dello stato UI al refresh.
- Test dedicati in `tests/test-board-filters.sh`.

## 3. Impatto sul codice
| Area / file | Nuovo / Modifica | Note |
|---|---|---|
| `tools/board-view.py`, `scaffold/common/tools/board-view.py` | Modifica | Selettore vista (recenti / alfabetica / autore / tempistiche) + filtro autore |
| `tests/test-board-filters.sh` | Nuovo | Test isolato sul rendering e logica di ordinamento/filtro |

Dipende da `T-019-01` per lavorare senza conflitti su `tools/board-view.py` e sfruttare `completed_at` + `claimed_at` + `estimate`.

## 4. Fuori scopo
- Filtri lato server o salvataggio su disco delle preferenze UI.

## 5. Task
| Task | Titolo | Livello | Dipende da |
|---|---|---|---|
| T-020-01 | UI board-view.py: filtri e viste alfabetica, per autore e per tempistiche | base | T-019-01 |
