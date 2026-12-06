---
id: T-004-01
spec: SPEC-004
title: Sezione "Per la tua AI" nel README
status: in-progress
owner: andrea/claude@mac
claimed_at: 2026-12-06T01:41Z
branch: task/T-004-01-sezione-per-la-tua-ai
delivered_commit:
approved_commit: 
review_round:
criteria_format: ids
depends_on:
created_at: 2026-12-06
---

# T-004-01 — Sezione "Per la tua AI" nel README

## Obiettivo
In cima al README c'è un prompt da incollare nella propria AI per installare e avviare il flusso.

## File toccati
- `README.md`
- `dist/SKILL.single.md`

## Criteri di accettazione
- [ ] AC-1: La sezione "Per la tua AI" è la prima del README, con il prompt in un blocco copiabile e una riga su cosa farà e non farà.
- [ ] AC-2: Il prompt rispetta RF-2: esamina senza modificare, aspetta l'OK, nessuna installazione di sistema, commit, push, freeze, agenti o prenotazioni.
- [ ] AC-3: I comandi citati esistono nella versione del repo (install.sh e tools/task.sh), verificato lanciandoli su un progetto di prova.
- [ ] AC-4: Il README dice da dove clonare (repository pubblico su GitHub) e quali versioni di git, bash e python3 servono.
- [ ] AC-5: `bash tests/test.sh` verde, nessuna regressione.

## Note
RF-1..RF-4.

## Log
- 2026-12-06T01:41Z — andrea/claude@mac — claim (era todo)
