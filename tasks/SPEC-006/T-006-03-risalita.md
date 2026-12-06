---
id: T-006-03
spec: SPEC-006
title: Risalita del livello al giro respinto e log di membro e modello
status: todo
owner:
claimed_at:
branch:
delivered_commit:
approved_commit:
review_round:
criteria_format: ids
depends_on: T-006-01,T-000-04
created_at: 2026-12-06
---

# T-006-03 — Risalita del livello al giro respinto e log di membro e modello

## Obiettivo
Un task base respinto passa a forte, e il log dice chi e con quale modello ha consegnato e rivisto.

## File toccati
- `scaffold/common/tools/task.sh`
- `tests/test.sh`

## Criteri di accettazione
- [ ] AC-1: Un verdetto `changes` su un task `level: base` porta il task a `level: forte`, con la riga nel log.
- [ ] AC-2: Il livello non scende mai da solo.
- [ ] AC-3: Consegne e verdetti registrano persona, membro e modello quando noti; altrimenti `n/d`.
- [ ] AC-4: `bash tests/test.sh` verde, nessuna regressione.

## Note

## Log
