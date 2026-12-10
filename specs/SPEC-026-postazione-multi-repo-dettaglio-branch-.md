---
id: SPEC-026
title: Postazione multi-repo: dettaglio branch/worker, filtro per repo e grafo SVG dipendenze
status: frozen
author: andrea/orchestratore@mac
created_at: 2026-12-10T14:15Z
frozen_at: 2026-12-10T14:15Z
amends:
target: corrente
lane_branch:
---

# SPEC-026 — Postazione multi-repo: dettaglio branch/worker, filtro per repo e grafo SVG dipendenze

Origine: esigenza di visibilità completa sui progetti multi-repo (Hub + repo fratelli, es. un progetto multi-repo). Nella dashboard `board-view.py` occorre capire a colpo d'occhio quali repo e branch sono impattati da ciascuna spec, chi sta lavorando su quale repo/branch e come si concatenano le dipendenze tra progetti e task.

*(Nota numerazione: `SPEC-025` è riservata al lavoro parallelo di Luca.)*

## 1. Requisito funzionale

- **RF-1 · Dettaglio vivo nei `Repo fratelli` e in `Chi lavora`.**
  - Nel box `Repo fratelli` di `board-view.py`, per ciascun repo mostrare conteggio task (`in corso`, `in revisione`, `lavorabili`, `bloccati`) e l'elenco dei branch attivi con relativo `owner` e stato.
  - Nel box `Chi lavora`, mostrare accanto a ogni task attivo anche `repo` e `branch` (quando presenti).
  - Nel box `Spec`, mostrare le pill dei repo impattati da ciascuna specifica (derivati dal campo `repo` dei suoi task).
- **RF-2 · Filtro per repo nella dashboard.** In presenza di `repos`, esporre in cima alla dashboard una barra di filtro rapido per repo (`Tutti`, `hub`, e ciascun repo fratello) via query string GET (`?repo=...`), combinabile con i filtri di `fatti` e preservata durante il refresh automatico (HTML puro CSP-safe, zero `<script>`).
- **RF-3 · Grafo SVG delle dipendenze cross-repo.** In presenza di dipendenze tra task (in particolare in progetti multi-repo), renderizzare un grafo **SVG inline** (CSP-safe, nessuna libreria esterna, nessuno `<script>`) che mostra:
  - nodi per i task con ID, repo e colore di stato (`done`, `in_corso`, `in_revisione`, `lavorabili`, `bloccati`),
  - frecce dirette dalle dipendenze ai task dipendenti (evidenziando i passaggi cross-repo, es. `config → android → ios`),
  - raggruppamento/corsie visive per repo o per spec attiva (in `<details open>` collassabile).

## 2. Struttura
- `tools/board-view.py`, `scaffold/common/tools/board-view.py`
- `tests/test-board-multirepo-view.sh`, `tests/test-board-dep-graph.sh`

## 3. Impatto sul codice
| Area / file | Nuovo / Modifica | Note |
|---|---|---|
| `tools/board-view.py`, `scaffold/common/tools/board-view.py` | Modifica | Dettaglio `Repo fratelli`, pill repo su `Spec`, `Chi lavora`, filtro `?repo=`, grafo SVG |
| `tests/test-board-multirepo-view.sh` | Nuovo | Test isolato RF-1 + RF-2 |
| `tests/test-board-dep-graph.sh` | Nuovo | Test isolato RF-3 (grafo SVG) |

## 4. Fuori scopo
- JavaScript client-side o modifica alla CSP `default-src 'none'`.
- Modifiche a `tools/task.sh` (tutti i dati `repos`, `tasks[].repo`, `tasks[].branch`, `tasks[].depends_on` sono già esposti da `board --json`).

## 5. Task
| Task | Titolo | Livello | Stima | Dipende da |
|---|---|---|---|---|
| T-026-01 | UI board-view.py: dettaglio Repo fratelli, pill repo su Spec, Chi lavora e filtro ?repo= | base | 25m | — |
| T-026-02 | UI board-view.py: grafo SVG inline delle dipendenze cross-repo | forte | 35m | T-026-01 |
