---
id: SPEC-006
title: Modelli per task, squadre per persona e risalita del modello
status: frozen
author: Claude
created_at: 2026-12-06
frozen_at: 2026-12-06T07:43Z
amends:
target: corrente
lane_branch:
---

# SPEC-006 — Modelli per task, squadre per persona e risalita del modello

Non tutto il lavoro chiede un modello potente. Analisi, scomposizione e revisione sì; un task piccolo e ben
specificato spesso no. Questa spec permette di scegliere il modello **per task**, di far lavorare un task a una
**squadra di una persona** (i suoi agenti, sulla sua macchina, con i suoi modelli, anche via Herdr) e di **risalire**
a un modello più forte quando la revisione respinge. Si appoggia a SPEC-003 (`team.tsv`, metriche e retrospettiva)
e a SPEC-000 (giri di revisione, avvio con Herdr) senza modificarle.

## 1. Requisito funzionale

- **RF-1 · Livello del task, deciso in analisi.** Lo specialista scrive nel task `level: base | forte` con il motivo
  in una riga. Default `forte` (prudente). `check` rifiuta valori diversi.
- **RF-2 · Modelli per livello e per ruolo.** In `team.tsv` ogni membro dichiara i livelli che copre (`base`, `forte`
  o entrambi). Analisi, scomposizione e revisione usano sempre un membro di livello `forte`; un worker di livello
  `base` prende solo task `level: base`.
- **RF-3 · Squadre per persona.** Ogni membro di `team.tsv` ha una persona e una macchina (`andrea@mac`): chi prende
  un task lo assegna a un membro della propria squadra. `task.sh who-can T-NNN-NN --mine` elenca solo i propri.
- **RF-4 · Il brief porta il modello.** Il brief del worker e del revisore indica client e modello del membro scelto;
  l'avvio con Herdr (o diretto) usa quel modello. Il log del task registra persona, membro e modello di ogni
  consegna e di ogni verdetto, quando il client li rende noti.
- **RF-5 · Risalita.** Un task `level: base` respinto in revisione passa a `level: forte` per il giro successivo, con
  la riga nel log. Il livello non scende da solo.
- **RF-6 · Misura.** La retrospettiva (T-003-05/06) separa token, durata e giri respinti per livello e per modello, e
  segnala quando i task `base` costano più di quanto risparmiano (proposta di spostare la soglia, decisione umana).

## 2. Struttura

- Front matter del task: `level:`. `team.tsv`: colonne `persona@macchina` e `livelli`.
- `task.sh`: validazione in `check`, risalita nel verdetto `changes`, filtro in `who-can`, campi nel log.
- Brief (T-000-06) e launcher Herdr (T-000-07): leggono client e modello dal membro scelto.

## 3. Impatto sul codice

| Area / file | Nuovo / Modifica | Note |
|---|---|---|
| `scaffold/common/tools/task.sh` | Modifica | level, risalita, who-can --mine, log |
| `scaffold/common/tasks/_TEMPLATE.md`, `scaffold/stacks/godot/tasks/_TEMPLATE.md` | Modifica | campo `level` |
| `scaffold/common/team.tsv`, `scaffold/stacks/*/team.tsv` | Modifica | persona@macchina, livelli |
| `scaffold/common/tools/task-herdr.sh`, `scaffold/common/AGENTIC.md` | Modifica | modello dal membro |
| `tests/` | Modifica | livelli, risalita, squadre |

Dipendenze: `team.tsv` nasce con T-003-04; i giri con T-000-04; brief e Herdr con T-000-06 e T-000-07.

## 4. Fuori scopo

- Scegliere da sé il modello in base al costo o alla disponibilità del momento.
- Stimare token non forniti dal client. Abbassare il livello di un task in automatico.

## 5. Task

| ID | Obiettivo | Dipende da |
|---|---|---|
| T-006-01 | `level:` nei task e validazione | — |
| T-006-02 | Livelli e persona@macchina in `team.tsv`, `who-can --mine` | T-003-04, 01 |
| T-006-03 | Risalita del livello al giro respinto e log di membro e modello | 01, T-000-04 |
| T-006-04 | Brief e Herdr con il modello del membro scelto | 02, T-000-06, T-000-07 |
| T-006-05 | Misure per livello e modello nella retrospettiva | 03, T-003-05 |
