---
id: SPEC-037
title: Dashboard v0.6: configurazione rami per-repo da UI e stato Knowledge Graph (Graphify)
status: parked
author: andrea/orchestratore@mac
created_at: 2026-12-10T17:17Z
frozen_at:
amends: SPEC-035
target: v0.6.0
lane_branch:
---

# SPEC-037 — Dashboard v0.6: configurazione rami per-repo da UI e stato Knowledge Graph (Graphify)

Origine: evolutive pianificate per la **v0.6.0** (dopo il primo giro reale di `v0.5.0` su un ecosistema multi-repo come un progetto multi-repo). Si appoggia direttamente a `SPEC-035` (rami permanenti per-repo + backport) e `SPEC-036` (dialog ampio + azioni asincrone CSRF-safe).

## 1. Requisito funzionale

- **RF-1 · Configurazione rami per-repo direttamente dalla dashboard (`--allow-config` / `--allow-freeze`).**
  - Nel box `Repo fratelli` di `board-view.py`, aggiungere un pulsante/link `Configura rami` che apre un dialog CSRF-safe per impostare/aggiornare per singolo repo `BRANCH_STORE_<repo>`, `BRANCH_RELEASE_<repo>`, `BRANCH_DEV_<repo>` e `HOTFIX_MERGE_INTO_<repo>` (scrivendo su `.taskflow` e validando con `task.sh check`).
  - Nel dialog pre-freeze di una spec `draft`, consentire di impostare o correggere `base_branch` e `merge_into` per ciascun repo impattato prima di avviare il freeze asincrono.
- **RF-2 · Riquadro stato e link Knowledge Graph (`graphify-out/`).**
  - Se nel progetto/hub esiste `graphify-out/graph.json`, `board-view.py` mostra una card compatta **Knowledge Graph (Graphify)** con numero di nodi/archi/comunità principali, data ultimo aggiornamento, link per aprire `graphify-out/graph.html` (servito in sola lettura su localhost se richiesto, o percorso locale) e avviso se il grafo è più vecchio dell'ultima spec chiusa (`graphify --update`).
  - Se `graphify-out/` non esiste, il riquadro non compare (zero rumore per progetti senza Graphify).

## 2. Struttura
- `tools/board-view.py`, `scaffold/common/tools/board-view.py`
- `tests/test-board-v06-config.sh`, `tests/test-board-graphify.sh`

## 3. Impatto sul codice
| Area / file | Nuovo / Modifica | Note |
|---|---|---|
| `tools/board-view.py`, `scaffold/common/tools/board-view.py` | Modifica | Dialog configurazione rami per-repo + riquadro stato Graphify |
| `tests/test-board-v06-config.sh`, `tests/test-board-graphify.sh` | Nuovo | Test isolati |

## 4. Fuori scopo
- JavaScript client-side o esecuzione automatica di `graphify` ad ogni refresh.

## 5. Task
| Task | Titolo | Livello | Stima | Dipende da |
|---|---|---|---|---|
| T-037-01 | UI board-view.py: dialog configurazione rami per-repo e override flussi pre-freeze | forte | 25m | T-035-04, T-036-01 |
| T-037-02 | UI board-view.py: riquadro stato e link Knowledge Graph (graphify-out) | base | 20m | — |
