---
id: T-007-03
spec: SPEC-007
title: README: deliver e consegna in revisione disponibili
status: in-progress
owner: andrea/claude@mac
claimed_at: 2026-12-06T08:25Z
branch: task/T-007-03-readme-deliver-e-consegna-in-revisione-d
depends_on: 
created_at: 2026-12-06T08:25Z
approved_commit: 
---

# T-007-03 — README: deliver e consegna in revisione disponibili

## Obiettivo
Il README descrive come disponibile la consegna con `deliver` (T-000-03, integrato) e lascia *in arrivo* solo i giri di revisione (T-000-04).

## File toccati
- `README.md`

## Criteri di accettazione
- [ ] AC-1: Caso 3 e tabella della postazione descrivono `deliver T-… <SHA> <owner> "nota"` (stato *in revisione*, slot liberato, ripetibile) come disponibile, con i comandi esatti di `task.sh`.
- [ ] AC-2: Restano *in arrivo* i giri di revisione con referto per criterio, lo stato *da correggere* dopo un verdetto negativo e l'escalation (T-000-04), senza altre affermazioni false.

## Note
RF-1. Nato dopo l'integrazione di T-000-03, avvenuta durante la scrittura delle note di release (T-007-02).

## Log
- 2026-12-06T08:25Z — andrea/claude@mac — claim (era todo)
