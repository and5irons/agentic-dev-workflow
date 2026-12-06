---
id: SPEC-005
title: README con i casi d'uso e dove vedere lo stato
status: frozen
author: Claude
created_at: 2026-12-06
frozen_at: 2026-12-06T01:57Z
amends:
target: corrente
lane_branch:
---

# SPEC-005 — README con i casi d'uso e dove vedere lo stato

Chi apre il repository deve capire in pochi minuti **quale modalità usare nel suo caso** e **dove vedere lo stato**
del progetto e degli agenti. Oggi il README spiega l'installazione agentica ma non i casi concreti, e non dice
dove guardare.

## 1. Requisito funzionale

- **RF-1 · Casi d'uso.** Una sezione "Quale caso è il tuo" con, per ogni caso: quando usarlo, l'opzione di
  `install.sh`, i 3-5 comandi essenziali e cosa si vede nella postazione. Casi minimi:
  1. una persona, un task alla volta, senza agenti (modalità classica);
  2. una persona con più agenti nella stessa cartella (`--local`);
  3. più agenti in parallelo con revisione indipendente (`--agentic`: worktree, submit, review, finish);
  4. colleghi su macchine diverse, con identità `persona/agente@macchina` e passaggio di consegne a metà task;
  5. evolutiva analizzata per una versione futura, da non integrare in `develop` (corsie, SPEC-002);
  6. task che richiede un ambiente particolare, come un emulatore, e squadra scelta per tecnologia (SPEC-003).
- **RF-2 · Onestà sullo stato.** Ogni caso o comando non ancora disponibile in `develop` è marcato *in arrivo* con
  la spec o il task che lo porta. Niente comandi che non esistono presentati come disponibili.
- **RF-3 · Dove vedere lo stato.** Una sezione "La postazione" che spiega `task.sh board` (terminale) e
  `task.sh board --json`, cosa significano le sezioni (lavorabili, in corso, in revisione, da correggere, bloccati
  con motivo, decisioni tue) e da dove viene lo stato (il remoto, quindi anche i colleghi). La pagina web locale
  (`board-view.py`, T-001-04) è indicata come *in arrivo* finché non è integrata, poi descritta con il comando di avvio.
- **RF-4 · Ordine di lettura.** Il README parte da "Per la tua AI" (SPEC-004), poi i casi d'uso, poi la postazione;
  i dettagli tecnici restano sotto o in `WORKFLOW.md` / `AGENTIC.md`.

## 2. Struttura

Sezioni nuove in `README.md`, subito dopo "Per la tua AI". Un esempio di output reale di `task.sh board` (testo),
preso dal repository stesso.

## 3. Impatto sul codice

| Area / file | Nuovo / Modifica | Note |
|---|---|---|
| `README.md` | Modifica | casi d'uso e postazione |

Conflitti: T-004-01 modifica la stessa sezione iniziale del README: T-005-01 parte dopo la sua integrazione.

## 4. Fuori scopo

- Le pull request esterne: restano una normale collaborazione su GitHub, fuori dal flusso.
- Documentare nel dettaglio comandi interni o i formati dei file (restano in `WORKFLOW.md` e `AGENTIC.md`).

## 5. Task

| ID | Obiettivo | Dipende da |
|---|---|---|
| T-005-01 | Casi d'uso e postazione nel README | T-004-01 |
| T-005-02 | Pagina web della postazione nel README quando è integrata | T-005-01, T-001-04 |
