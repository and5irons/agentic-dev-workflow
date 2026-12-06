---
id: SPEC-004
title: Prompt di avvio nel README
status: draft
author: Claude
created_at: 2026-12-06
frozen_at:
amends:
target: corrente
lane_branch:
---

# SPEC-004 — Prompt di avvio nel README

Chi scopre il progetto deve poterlo far installare alla propria AI (Claude Code, Codex, Cursor) incollando un solo
prompt, senza leggere tutta la documentazione prima. Ispirato al prompt d'installazione di Walden Agentic Factory.

## 1. Requisito funzionale

- **RF-1 · Un prompt da copiare.** In cima al README c'è un blocco di testo pronto da incollare nella propria AI.
- **RF-2 · Prudenza.** Il prompt fa esaminare il progetto senza modificarlo, propone modalità e comando di
  installazione e aspetta l'OK; non installa dipendenze di sistema, non fa commit né push, non congela spec,
  non avvia agenti e non prenota task.
- **RF-3 · Avvio guidato.** Dopo l'installazione fa preparare con l'utente una SPEC-000 di avvio in draft e chiude con
  i comandi per partire.
- **RF-4 · Indipendente dal client.** Il prompt non usa comandi o strumenti propri di un solo client.

## 2. Struttura

Testo proposto per il README:

```text
Installa e avvia nel mio progetto il flusso Agentic Dev Workflow (spec → freeze → task, con revisione indipendente e prenotazione via Git).

1. Controlla che git e bash funzionino; segnala se ci sono anche python3, gh o glab, herdr. Se manca git o bash, fermati e dimmelo: non installare nulla da solo.
2. Clona https://github.com/and5irons/agentic-dev-workflow in ~/agentic-dev-workflow (se esiste già, aggiornalo con git pull). Leggi README.md, WORKFLOW.md e AGENTIC.md.
3. Esamina il mio progetto senza cambiare nulla: remoto e hosting (GitHub o GitLab), ramo di integrazione (develop se esiste), tecnologia. Proponimi: modalità (classica, locale per più agenti nella stessa cartella, o agentica con worktree e revisione), ramo base, CI, stack (godot o generic), e il comando install.sh esatto. Aspetta il mio OK.
4. Dopo l'OK esegui l'installer dalla cartella clonata sul mio progetto. Poi bash tools/task.sh install-hooks e bash tools/task.sh check. Non fare commit né push senza che io lo chieda.
5. Prepara con me SPEC-000 di avvio con tools/task.sh new-spec e new-task: obiettivo, requisiti osservabili, task atomici con i file toccati e criteri verificabili. Lasciala in draft: il freeze lo faccio io.
6. Non avviare agenti e non prenotare task. Chiudi con: cosa hai installato, la modalità scelta, cosa manca, e i comandi per partire (bash tools/task.sh board, available, claim, worktree).
```

## 3. Impatto sul codice

| Area / file | Nuovo / Modifica | Note |
|---|---|---|
| `README.md` | Modifica | sezione "Per la tua AI" in cima |
| `dist/SKILL.single.md` | Modifica | rigenerato se il README vi è incluso |

## 4. Fuori scopo

- Rendere pubblico il repository (oggi è privato: chi non ha accesso non può clonarlo).
- Un installer che si scarica da sé o un pacchetto npm.

## 5. Task

| ID | Obiettivo | Dipende da |
|---|---|---|
| T-004-01 | Sezione "Per la tua AI" nel README con il prompt | — |
