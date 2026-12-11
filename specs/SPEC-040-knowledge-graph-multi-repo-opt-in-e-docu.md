---
id: SPEC-040
title: Knowledge Graph multi-repo opt-in e documentazione as-is compatta
status: frozen
author: and5irons@andferriw2
created_at: 2026-12-11T14:22Z
frozen_at: 2026-12-11T14:29Z
amends: SPEC-037
target: corrente
lane_branch:
---

# SPEC-040 — Knowledge Graph multi-repo opt-in e documentazione as-is compatta

Origine: prima prova reale multi-repo su un progetto multi-repo (`v0.6.1`). Eseguire `graphify update .` solo sull'hub documentale (quasi solo `.md`) ha prodotto 345 componenti sconnesse con il 96,3% di archi intra-file: poco utile alla navigazione cross-repo.

## 1. Requisito funzionale

- **RF-1 · Scelta esplicita opt-in per i grafi dei sottorepository (`init-wizard.sh` e `install.sh --upgrade`).**
  - Nei progetti multi-repo (`REPOS` configurato), `init-wizard.sh` e `install.sh --upgrade` devono **chiedere esplicitamente all'utente (opt-in, mai automatico)** se desidera generare anche i **grafi AST locali** (`graphify-out/` + `.graphifyignore`, costo 0 token LLM) in ciascun sottorepository di codice raggiungibile localmente, distinguendo questa scelta dalla sola generazione del grafo dell'hub.
  - Supportare anche un flag non interattivo dedicato (es. `--with-subrepo-graphs`) per l'automazione/test.
  - Garantire che in ogni sottorepository in cui viene generato il grafo, `graphify-out/` sia presente nel `.gitignore` locale (o segnalato) per non sporcare il checkout.
- **RF-2 · Sezione Graphify multi-repo nella dashboard (`board-view.py`).**
  - Quando `REPOS` è configurato, la card *Knowledge Graph (Graphify)* mostra lo stato del grafo dell'hub e, separatamente, lo stato di ciascun sottorepository configurato (presente/assente, nodi/archi, data ultimo aggiornamento).
  - Con `--allow-freeze`, offrire azioni esplicite e opt-in (pulsanti asincroni CSRF-safe) per generare/aggiornare il grafo AST di un singolo sottorepo o di tutti i sottorepo selezionati, senza mai eseguirli automaticamente.
- **RF-3 · Supporto a `.graphifyignore` e documentazione as-is compatta cross-repo.**
  - Predisporre un template `.graphifyignore` mirato per hub documentali e sottorepository (escludendo archivi storici, artefatti di build, `graphify-out/`, file generati) per ridurre il rumore e i componenti sconnessi.
  - Documentare e integrare nel flusso multi-repo la convenzione per la **documentazione as-is compatta verificata dal codice** per ogni sottorepo, così che il grafo dell'hub possa collegare i sottorepo con consumo minimo di token nelle lavorazioni successive.
- **RF-4 · Regole di verità e flusso branch per l'intervento documentale.**
  - Il codice del sottorepo è fonte di verità per la documentazione as-is; il flusso non deve mai riscrivere automaticamente le specifiche approvate/congelate (eventuali divergenze vanno solo segnalate).
  - L'aggiornamento della documentazione as-is segue il flusso `develop → develop`, senza propagazione automatica su `release`/`master`.

## 2. Struttura
- `tools/init-wizard.sh`, `scaffold/common/tools/init-wizard.sh`, `install.sh`
- `tools/board-view.py`, `scaffold/common/tools/board-view.py`
- `scaffold/common/.graphifyignore` (template opzionale)
- `AGENTIC.md`, `WORKFLOW.md`, `README.md` (+ `scaffold/common/`)
- `tests/test-graphify-multirepo-optin.sh`, `tests/test-board-graphify-multirepo.sh`

## 3. Impatto sul codice
| Area / file | Nuovo / Modifica | Note |
|---|---|---|
| `tools/init-wizard.sh`, `scaffold/common/tools/init-wizard.sh`, `install.sh` | Modifica | Prompt opt-in grafi sottorepo + `--with-subrepo-graphs` + `.graphifyignore` |
| `tools/board-view.py`, `scaffold/common/tools/board-view.py` | Modifica | Stato e azioni opt-in per-repo nella card Graphify |
| `AGENTIC.md`, `WORKFLOW.md`, `README.md` (+ `scaffold/common/`) | Modifica | Guida documentazione as-is compatta, verità dal codice, flusso `develop → develop` |
| `tests/test-graphify-multirepo-optin.sh`, `tests/test-board-graphify-multirepo.sh` | Nuovo | Test isolati con repo fratelli fittizi |

Rischi:
- Alcuni repo in `REPOS` possono essere URL remoti non ancora clonati localmente: l'opt-in deve saltarli con messaggio chiaro invece di fallire o clonare senza permesso.

## 4. Fuori scopo
- Estrazione semantica LLM automatica non richiesta dall'utente.
- Riscrittura automatica di specifiche congelate o merge automatici su `release`/`master`.

## 5. Task
Da generare con `tools/task.sh new-task SPEC-040 "..."` in tagli atomici:
1. Wizard e `install.sh --upgrade`: prompt opt-in grafi AST per sottorepository, `--with-subrepo-graphs` e `.graphifyignore` + test
2. UI `board-view.py`: stato per-repo e azioni opt-in CSRF-safe per grafi dei sottorepository + test
3. Documentazione del flusso as-is compatto cross-repo (`develop → develop`, codice come fonte di verità, non riscrittura spec)
