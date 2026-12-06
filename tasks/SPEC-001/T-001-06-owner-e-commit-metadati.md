---
id: T-001-06
spec: SPEC-001
title: Owner persona/agente@macchina e commit di metadati senza CI
status: in-progress
owner: andrea/claude@mac
claimed_at: 2026-12-06T01:24Z
branch: task/T-001-06-owner-e-commit-metadati
depends_on: 
created_at: 2026-12-06
approved_commit: 
---

# T-001-06 — Owner persona/agente@macchina e commit di metadati senza CI

## Obiettivo
L'owner segue il formato `persona/agente@macchina` e i commit di soli metadati non fanno partire la CI.

## File toccati
- `scaffold/common/tools/task.sh`
- `tools/task.sh`
- `tests/test.sh`
- `scaffold/common/.taskflow`
- `scaffold/ci/github/.github/workflows/taskflow.yml`
- `scaffold/ci/gitlab/.gitlab-ci.yml`

## Criteri di accettazione
- [ ] `me()` compone l'owner da `TASKFLOW_PERSON`, `TASKFLOW_AGENT` e `TASKFLOW_MACHINE` (default: git user.name, vuoto, hostname breve)
- [ ] I commit di claim/freeze/suspend/review hanno `[skip ci]`; la CI dei metadati resta eseguibile a mano
- [ ] Owner nel formato vecchio ancora riconosciuto da `mine`, `pause`, `finish`
- [ ] `bash tests/test.sh` verde su Linux e macOS, nessuna regressione

## Note
RF-8. Decisione del 06/12, vedi docs/decisioni.md.

## Log
- 2026-12-06T01:24Z — andrea/claude@mac — claim (era todo)
