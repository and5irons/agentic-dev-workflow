---
id: SPEC-039
title: Dashboard v0.6.2: vista specifiche in corso, ticket esterni e chiarezza UX
status: frozen
author: and5irons@andferriw2
created_at: 2026-12-11T14:22Z
frozen_at: 2026-12-11T14:29Z
amends: SPEC-037
target: corrente
lane_branch:
---

# SPEC-039 — Dashboard v0.6.2: vista specifiche in corso, ticket esterni e chiarezza UX

Origine: prima prova reale multi-repo su un progetto multi-repo (`v0.6.1`). Migliora leggibilità, trasparenza operativa e visione d'insieme multi-repo in `board-view.py` e `task.sh board --json`.

## 1. Requisito funzionale

- **RF-1 · Vista «Specifiche in corso» e checklist di chiusura (multi-repo).**
  - Aggiungere in `board-view.py` una sezione/card dedicata alle **Specifiche in corso** (`frozen` / attive con almeno un task non chiuso o backport pendenti) che mostri per ogni macro-specifica:
    - avanzamento aggregato per repository (es. `android: 2/2 done + backport OK`, `ios: 1 in-progress, 1 todo`),
    - elenco puntuale di **cosa manca esattamente per la chiusura** (task residui per stato, review pendenti, backport ancora da eseguire, eventuali conferme/verifiche richieste).
  - Esporre in `task.sh board --json` i dati aggregati necessari per spec/repo/chiusura così che la vista sia deterministica e testabile.
- **RF-2 · Non mostrare di default la card/decisione «Merge su main» nei progetti multi-repo.**
  - Nei progetti configurati con `REPOS` (hub multi-repo dove `master` = store, `release` = test, `develop` = sviluppo), non emettere di default la decisione `merge_main` in *Decisioni tue* (salvo opt-in esplicito in `.taskflow`, es. `SHOW_MERGE_MAIN=1`), poiché il disallineamento tra `develop`/`release` e `main`/`master` è fisiologico.
- **RF-3 · Avviso visibile quando la dashboard è avviata senza `--allow-freeze`.**
  - Quando `board-view.py` gira in sola lettura (senza `--allow-freeze`), mostrare un badge/avviso discreto nell'intestazione: *"Modalità sola lettura — avvia con `--allow-freeze` per abilitare configurazione rami, grafo e freeze"*, evitando che i pulsanti scompaiano senza spiegazione.
- **RF-4 · Nota esplicita sul carattere locale del Knowledge Graph (Graphify).**
  - Nella card *Knowledge Graph (Graphify)* di `board-view.py`, mostrare una riga informativa chiara: *"Grafo locale (non versionato su Git): ogni postazione lo genera con «Crea grafo»"*.
- **RF-5 · Evidenza dei ticket esterni (`external_id`) con link opzionale.**
  - Rendere ben visibile `external_id` come pillola/badge dedicato sulle righe Spec e Task in `board-view.py` (es. `TKT-1234`).
  - Supportare in `.taskflow` un template URL opzionale `EXTERNAL_ID_URL` (es. `https://jira.example.com/browse/{id}`): quando configurato, la pillola del ticket è un link cliccabile (`target="_blank" rel="noopener"`).

## 2. Struttura
- `tools/task.sh`, `scaffold/common/tools/task.sh` (`board --json`, soppressione `merge_main` su hub multi-repo, lettura `EXTERNAL_ID_URL` / `SHOW_MERGE_MAIN`)
- `tools/board-view.py`, `scaffold/common/tools/board-view.py` (vista Specifiche in corso, badge sola lettura, nota Graphify locale, pillola/link `external_id`)
- `tests/test-board-v062-ux.sh`, `tests/test-board-in-progress-specs.sh`

## 3. Impatto sul codice
| Area / file | Nuovo / Modifica | Note |
|---|---|---|
| `tools/task.sh`, `scaffold/common/tools/task.sh` | Modifica | Filtro `merge_main` per multi-repo + campi `external_id_url` e aggregati di chiusura in `board --json` |
| `tools/board-view.py`, `scaffold/common/tools/board-view.py` | Modifica | Card «Specifiche in corso», badge sola lettura, nota Graphify locale, badge/link `external_id` |
| `tests/test-board-v062-ux.sh`, `tests/test-board-in-progress-specs.sh` | Nuovo | Test HTML/JSON isolati |

Rischi:
- Validare `EXTERNAL_ID_URL` (solo `http://` o `https://`, escape HTML/URL) per evitare XSS nella dashboard.

## 4. Fuori scopo
- JavaScript client-side non necessario.
- Generazione grafi multi-repo nei sottorepository (coperta da `SPEC-040`).

## 5. Task
Da generare con `tools/task.sh new-task SPEC-039 "..."` in tagli atomici:
1. `board --json`: soppressione `merge_main` su hub multi-repo, `EXTERNAL_ID_URL` e stato chiusura per macro-spec + test
2. UI `board-view.py`: badge modalità sola lettura, nota Graphify locale e pillola/link `external_id` + test
3. UI `board-view.py`: card «Specifiche in corso» con avanzamento per repo e checklist di cosa manca alla chiusura + test
