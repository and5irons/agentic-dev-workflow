---
id: SPEC-011
title: Freehand come client
status: draft
author: andrea/claude@mac
created_at: 2026-12-08T11:25Z
frozen_at:
amends: SPEC-000
target: corrente
lane_branch:
---

# SPEC-011 — Freehand come client

## 1. Requisito funzionale

> **Nice to have, non pianificata** (decisione di Andrea, 2026-12-08): resta in bozza, non va congelata né
> assegnata finché non si decide di riprenderla.

Freehand (Microsoft Research, MIT, anteprima 0.1.x) è un agent harness alternativo a Claude Code e Codex. La fattoria
deve poterlo usare come client di un ruolo, per confrontarne costo ed esito sugli stessi task.

- **RF-1 · Fatti verificati.** Prima del codice, l'help reale di `freehand` installato sul Mac della squadra è
  registrato in `docs/client/freehand.md`: avvio non interattivo (`-p`), scelta di provider e modello da riga di
  comando (se il flag del modello non esiste, va detto), cartelle fidate e lettura di `AGENTS.md`, piattaforme
  (Windows solo WSL2), versione provata. Niente opzioni ipotizzate.
- **RF-2 · Client `freehand`.** `task-herdr.sh --client freehand` avvia Freehand nella worktree con il brief, in avvio
  diretto; con Herdr solo se Herdr lo supporta (verificato), altrimenti un errore chiaro che indica `--direct`.
  Provider e modello dal membro di `team.tsv` dove Freehand lo consente; dove non lo consente, il brief lo dice e il
  log registra il modello effettivo dichiarato dal client.
- **RF-3 · Squadra.** `team.tsv` accetta `freehand` nella colonna client; `check` lo riconosce.
- **RF-4 · Confronto.** La guida spiega come confrontare Freehand con un altro client sullo stesso task con le
  metriche di T-000-08 (stesso SHA di partenza, stessi criteri).

## 2. Struttura
Launcher, guida, documento del client, test con CLI simulata.

## 3. Impatto sul codice
| Area / file | Nuovo / Modifica | Note |
|---|---|---|
| `docs/client/freehand.md` | Nuovo | fatti verificati |
| `scaffold/common/tools/task-herdr.sh`, `tools/task-herdr.sh` | Modifica | client freehand |
| `scaffold/common/tools/task.sh`, `tools/task.sh` | Modifica | client ammesso in team.tsv |
| `scaffold/common/AGENTIC.md`, `AGENTIC.md` | Modifica | uso e confronto |
| `tests/test-herdr.sh`, `tests/test.sh` | Modifica | CLI simulata |

## 4. Fuori scopo
Il confronto vero dei costi (si fa poi su un task reale); installare Freehand dall'installer.

## 5. Task
| Task | Titolo | Dipende da |
|---|---|---|
| T-011-01 | Fatti verificati su Freehand | — |
| T-011-02 | Client freehand nel launcher e nella squadra | T-011-01 |
