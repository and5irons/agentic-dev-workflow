---
id: T-006-05
spec: SPEC-006
title: Misure per livello e modello nella retrospettiva
status: in-progress
owner: andrea/codex@mac
claimed_at: 2026-12-08T23:05Z
branch: task/T-006-05-misure-per-livello
delivered_commit:
approved_commit: 
review_round:
criteria_format: ids
depends_on: T-006-03,T-003-05
created_at: 2026-12-06
---

# T-006-05 — Misure per livello e modello nella retrospettiva

## Obiettivo
La retrospettiva dice se i task base convengono davvero.

## File toccati
- `scaffold/common/tools/task.sh`
- `tests/fixtures/retro-log/`
- `tests/test.sh`

## Criteri di accettazione
- [ ] AC-1: `retro --metrics` separa token, durata e giri respinti per livello e per modello.
- [ ] AC-2: Se i task `base` costano più di quanto risparmiano, la bozza di retrospettiva propone di spostare la soglia, come decisione aperta.
- [ ] AC-3: `bash tests/test.sh` verde, nessuna regressione.

## Note

## Log
- 2026-12-08T23:05Z — andrea/codex@mac — claim (era todo)
- 2026-12-08T23:05Z — andrea/codex@mac — preflight ok
