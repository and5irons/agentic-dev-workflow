---
id: T-003-07
spec: SPEC-003
title: Collaudo su un task che richiede un emulatore
status: in-progress
owner: andrea/codex@mac
claimed_at: 2026-12-08T23:09Z
branch: task/T-003-07-collaudo-emulatore
delivered_commit:
approved_commit: 
review_round:
criteria_format: ids
depends_on: T-003-03,T-003-06
created_at: 2026-12-06
---

# T-003-07 — Collaudo su un task che richiede un emulatore

## Obiettivo
Un task che richiede un emulatore non fa partire un agente che non lo ha, e il giro produce la sua retrospettiva.

## File toccati
- `docs/retrospettive/SPEC-003.md`
- `tests/test.sh`

## Criteri di accettazione
- [ ] AC-1: Su una macchina senza AVD il preflight di un task con `requires: android-emulator` fallisce prima di aprire il checkout.
- [ ] AC-2: `who-can` indica il membro della squadra che lo dichiara; su quella macchina il preflight passa.
- [ ] AC-3: La retrospettiva del giro riporta il preflight fallito come tempo evitato e almeno un candidato di miglioramento.
- [ ] AC-4: `bash tests/test.sh` verde, nessuna regressione.

## Note


## Log
- 2026-12-08T23:09Z — andrea/codex@mac — claim (era todo)
- 2026-12-08T23:09Z — andrea/codex@mac — preflight ok
