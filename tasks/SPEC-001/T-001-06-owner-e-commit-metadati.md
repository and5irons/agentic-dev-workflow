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
- [x] `me()` compone l'owner da `TASKFLOW_PERSON`, `TASKFLOW_AGENT` e `TASKFLOW_MACHINE` (default: git user.name, vuoto, hostname breve)
- [x] I commit di claim/freeze/suspend/review hanno `[skip ci]`; la CI dei metadati resta eseguibile a mano
- [x] Owner nel formato vecchio ancora riconosciuto da `mine`, `pause`, `finish`
- [ ] `bash tests/test.sh` verde su Linux e macOS, nessuna regressione

## Note
RF-8.
Consegna: 141 test ok su Linux; macOS/bash 3.2 non verificato (il repo non ha CI), criterio lasciato aperto.
`[skip ci]` solo se il commit di metadati è l'unico del push (mai in modalità locale con push manuale). SKIP_CI_META si imposta in `.taskflow`. Decisione del 06/12, vedi docs/decisioni.md.

## Log
- 2026-12-06T01:24Z — andrea/claude@mac — claim (era todo)
