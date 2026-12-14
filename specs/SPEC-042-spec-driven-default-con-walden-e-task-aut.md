---
id: SPEC-042
title: Spec-Driven Development nativo di default con task autonomi e adapter opzionale Walden
status: frozen
author: and5irons@andferriw2
created_at: 2026-12-14T16:19Z
frozen_at: 2026-12-14T16:27Z
amends: SPEC-014
target: corrente
lane_branch:
external_spec:
external_id:
---

# SPEC-042 — Spec-Driven Development nativo di default con task autonomi e adapter opzionale Walden

Origine: segnalazione dal campo che la factory non adotta lo sviluppo *Spec-Driven Development (SDD)* come impostazione predefinita. Per evitare il lock-in verso CLI esterne mantenute da singoli sviluppatori (come Walden), la factory adotta come **default uno standard Spec-Driven nativo in puro Markdown + Git** (notazione **EARS**, flusso a 3 fasi `requirements → design → tasks`, tracciabilità `AC → Task → Evidenza`), **preservando integralmente i task atomici autonomi** di Taskflow, e offre **Walden come adapter opzionale** (`SPEC_ENGINE=walden` o per singola spec) per i progetti che lo usano già.

## 1. Requisito funzionale

- **RF-1 · Modello Spec-Driven nativo (`SPEC_ENGINE=sdd`, default nuovi progetti) senza dipendenze esterne.**
  - In `.taskflow` è introdotto `SPEC_ENGINE=sdd|walden|legacy` (default `sdd` nei nuovi progetti; nei progetti esistenti privi della chiave vale `legacy` per piena retrocompatibilità).
  - Con `SPEC_ENGINE=sdd`, `task.sh new-spec "Titolo"` crea:
    - il manifest operativo `specs/SPEC-NNN-<slug>.md` (stato, politica rami, target, multi-repo, stato fasi `phase_requirements`, `phase_design`, `phase_tasks`),
    - `specs/SPEC-NNN/requirements.md` da template SDD con ID stabili (`R1`, `R1.AC1`, `NFR1`, `C1`), **notazione EARS** (`The system SHALL`, `WHEN ..., the system SHALL`, `WHILE ..., the system SHALL`, `WHERE ..., the system SHALL`, `IF ..., THEN the system SHALL`), `Acceptance check:` per ogni AC e sezione *Fuori scopo*,
    - `specs/SPEC-NNN/design.md` da template SDD con le sezioni canoniche (*Architettura*, *Alternative considerate*, *Rischi e tradeoff*, *Piano di verifica*, *Copertura requisiti*).
  - I task restano 100% i **task atomici autonomi** in `tasks/SPEC-NNN/T-NNN-NN-*.md` (claim Git, worktree, `repo:`, `depends_on:`, `level:`, `requires:`, `skills:`, `estimate:`, revisione indipendente), arricchiti con il campo `covers:` (lista ID `R*.AC*`) e comandi di verifica osservabili.
- **RF-2 · Validazione SDD, approvazione fasi e gate di `freeze` in `task.sh`.**
  - Aggiungere `task.sh validate-spec SPEC-NNN [--json]` che controlla:
    - presenza e non-vuotezza di `requirements.md` e `design.md`,
    - formato EARS valido e presenza di `Acceptance check:` per ogni `R*.AC*` (nessun ID duplicato),
    - presenza delle sezioni canoniche in `design.md` e copertura dei requisiti nella tabella,
    - mappatura `covers:` dei task verso AC effettivamente definiti in `requirements.md`.
  - Aggiungere `task.sh approve-phase SPEC-NNN requirements|design|tasks` (operazione umana, tracciata nel frontmatter del manifest `specs/SPEC-NNN-*.md`) per sigillare progressivamente le fasi.
  - In `SPEC_ENGINE=sdd`, `task.sh freeze SPEC-NNN` esegue la validazione SDD e verifica che `requirements`, `design` e `tasks` siano approvate e che ogni `R*.AC*` sia coperto da almeno un task (con bypass esplicito `--skip-sdd-check "<motivo>"` registrato nel log).
- **RF-3 · Tracciabilità nativa `task.sh trace SPEC-NNN` e integrazione in `brief` / `finish` / `retro`.**
  - Aggiungere `task.sh trace SPEC-NNN [--json|--markdown]` che ricostruisce la matrice `R*.AC* → Task (T-NNN-NN) → Stato & Referto di revisione`, evidenziando i buchi: AC senza task, task senza `covers:`, AC non ancora verificati/passati.
  - `task.sh brief T-NNN-NN [worker|revisore]` include automaticamente percorsi `specs/SPEC-NNN/{requirements,design}.md`, gli AC `covers:` con testo EARS e `Acceptance check:` e i comandi di verifica.
  - Alla chiusura dell'ultimo task della spec (`finish`), `task.sh` genera il riepilogo `trace` e lo include nella bozza di retrospettiva `docs/retrospettive/SPEC-NNN.md`.
- **RF-4 · Adapter opzionale Walden (`SPEC_ENGINE=walden` o `--walden-feature <slug>`).**
  - Aggiungere la sonda `tools/probes/walden.sh` (rileva `walden` in `PATH` o `$HOME/.local/bin/walden` e verifica `walden version --json >= v0.10.4`), senza **mai** installare o scaricare la CLI automaticamente.
  - Con `SPEC_ENGINE=walden` (oppure `new-spec --walden-feature <slug>`), `new-spec` delega a `walden feature init` / collega `.walden/specs/<slug>/` (`walden_feature:` + `external_spec:`), `freeze` valida le fasi via `walden status --json` + `walden validate --all --json`, `sync-walden-tasks SPEC-NNN` importa in modo idempotente i leaf task di Walden in task autonomi `tasks/SPEC-NNN/T-NNN-NN-*.md` preservando i campi operativi (`repo:`, `depends_on:`, `level:`, ecc.), e `finish` integra l'aggiornamento/verifica evidenze via CLI Walden (`walden task complete`/`verify`/`trace`/`release check`) senza mai modificare file `.walden/` a mano.
- **RF-5 · Wizard e `install.sh` (`--spec-engine sdd|walden|legacy` e `--upgrade`).**
  - `init-wizard.sh` e `install.sh` impostano `SPEC_ENGINE=sdd` come **default** nei nuovi progetti (zero prerequisiti esterni).
  - Permettono la scelta esplicita `--spec-engine walden` (verificando la sonda e, se manca la CLI, stampando l'istruzione per piattaforma senza installarla, con fallback a `sdd` o `legacy`) oppure `--spec-engine legacy`.
  - In `install.sh --upgrade` su progetti esistenti privi di `SPEC_ENGINE`, il comportamento resta `legacy` (non bloccante) con proposta opt-in di attivare `sdd` (o `walden`).
- **RF-6 · Dashboard (`board --json` e `board-view.py`): fasi SDD/Walden, tracciabilità e lettura documenti.**
  - `task.sh board --json` espone `spec_engine` a livello progetto e, per ogni spec SDD o Walden, un oggetto normalizzato `sdd` (`engine`, stato fasi `requirements`/`design`/`tasks`, `ready_to_freeze`, conteggio `trace`: AC totali, coperti, verificati, buchi).
  - `board-view.py` mostra uno stepper compatto (`Req · Des · Tasks`) e il riepilogo copertura AC sulle spec, e permette di leggere in sola lettura `requirements.md` e `design.md` (da `specs/SPEC-NNN/` o `.walden/specs/<feature>/`) nel dialog di dettaglio spec.
- **RF-7 · Documentazione, profili agente e `dist/SKILL.single.md`.**
  - Aggiornare `AGENTIC.md`, `WORKFLOW.md`, `AGENTS.md`, `SKILL.md`, `README.md` (+ `scaffold/common/` e rigenerazione `dist/SKILL.single.md`) descrivendo il flusso Spec-Driven nativo di default (EARS + 3 fasi + `trace`), il ruolo dello Specialista, la continuità dei task atomici autonomi e l'opzione adapter Walden.

## 2. Struttura
- `tools/task.sh`, `scaffold/common/tools/task.sh`
- `specs/_TEMPLATE.md`, `specs/_TEMPLATE_REQUIREMENTS.md`, `specs/_TEMPLATE_DESIGN.md` (+ `scaffold/common/specs/`)
- `tasks/_TEMPLATE.md`, `scaffold/common/tasks/_TEMPLATE.md`
- `tools/probes/walden.sh`, `scaffold/common/tools/probes/walden.sh` (nuovo, opzionale)
- `tools/init-wizard.sh`, `scaffold/common/tools/init-wizard.sh`, `install.sh`, `scaffold/common/.taskflow`
- `tools/board-view.py`, `scaffold/common/tools/board-view.py`
- `AGENTIC.md`, `WORKFLOW.md`, `AGENTS.md`, `SKILL.md`, `README.md` (+ `scaffold/common/`), `dist/SKILL.single.md`
- Suite di test isolate: `tests/test-sdd-spec-phases.sh`, `tests/test-sdd-trace-brief-finish.sh`, `tests/test-walden-adapter.sh`, `tests/test-sdd-wizard-install.sh`, `tests/test-board-sdd.sh`

## 3. Impatto sul codice
| Area / file | Nuovo / Modifica | Note |
|---|---|---|
| `specs/_TEMPLATE*.md`, `tasks/_TEMPLATE.md` (+ `scaffold/`) | Nuovo / Modifica | Template EARS `requirements.md`, `design.md` canonico, `covers:` nei task |
| `tools/task.sh` (+ `scaffold/`) | Modifica | `SPEC_ENGINE`, `validate-spec`, `approve-phase`, `trace`, gate `freeze`, `brief`, `finish`, adapter `walden` opzionale |
| `tools/probes/walden.sh` (+ `scaffold/`) | Nuovo | Sonda opzionale CLI `walden >= v0.10.4` |
| `tools/init-wizard.sh`, `install.sh`, `scaffold/common/.taskflow` | Modifica | Default `SPEC_ENGINE=sdd`, scelta opzionale `walden`/`legacy`, `--upgrade` opt-in |
| `tools/board-view.py` (+ `scaffold/`) | Modifica | Stepper fasi SDD/Walden, copertura `trace` e lettura `requirements.md`/`design.md` nel dialog |
| `AGENTIC.md`, `WORKFLOW.md`, `AGENTS.md`, `SKILL.md`, `README.md`, `dist/SKILL.single.md` | Modifica | Guida SDD nativo di default + adapter Walden opzionale |
| `tests/test-sdd-*.sh`, `tests/test-walden-adapter.sh`, `tests/test-board-sdd.sh` | Nuovo | Test isolati (incluso stub `walden` nel `PATH` per CI) |

Rischi e compatibilità:
- Tutti i progetti e le spec esistenti (`SPEC-000..SPEC-041`) senza `SPEC_ENGINE` o senza `specs/SPEC-NNN/` devono continuare a passare `task.sh check` e l'intera suite di test esistente senza modifiche forzate.
- L'adapter Walden è strettamente opzionale: nessuna funzionalità core della factory deve dipendere dalla presenza del binario `walden`.

## 4. Fuori scopo
- Installazione automatica o download della CLI `walden` da parte della factory.
- Migrazione automatica forzata delle spec storiche (`SPEC-000..SPEC-041`).
- Sostituzione del motore autonomo di claim/worktree/revisione di Taskflow.

## 5. Task
| Task | Titolo | Livello | Stima | Dipende da |
|---|---|---|---|---|
| T-042-01 | `SPEC_ENGINE=sdd` in `.taskflow`, template SDD (`requirements.md` EARS + `design.md`) e `new-spec` | base | 35m | — |
| T-042-02 | `validate-spec`, `approve-phase` e gate SDD in `freeze` e `check` | forte | 45m | T-042-01 |
| T-042-03 | Tracciabilità nativa `task.sh trace`, campo `covers:` nei task, `brief` e riepilogo in `finish`/`retro` | forte | 45m | T-042-02 |
| T-042-04 | Adapter opzionale Walden: sonda `walden.sh`, `new-spec`/`freeze` Walden, `sync-walden-tasks` ed evidenze in `finish` | forte | 50m | T-042-02 |
| T-042-05 | Wizard e `install.sh`: default `SPEC_ENGINE=sdd`, opzione `walden`/`legacy` e `--upgrade` opt-in | base | 35m | T-042-01, T-042-04 |
| T-042-06 | Dashboard (`board --json` e `board-view.py`): stepper fasi SDD/Walden, copertura `trace` e lettura documenti | forte | 45m | T-042-03, T-042-04 |
| T-042-07 | Documentazione, profili agente e rigenerazione `dist/SKILL.single.md` | base | 30m | T-042-05, T-042-06 |
