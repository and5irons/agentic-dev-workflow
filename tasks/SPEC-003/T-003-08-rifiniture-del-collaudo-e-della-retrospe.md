---
id: T-003-08
spec: SPEC-003
title: Rifiniture del collaudo e della retrospettiva
status: in-progress
owner: andrea/codex@mac
claimed_at: 2026-12-08T22:49Z
branch: task/T-003-08-rifiniture-del-collaudo-e-della-retrospe
depends_on: T-001-07,T-003-06
created_at: 2026-12-08T22:49Z
approved_commit: 
---

# T-003-08 — Rifiniture del collaudo e della retrospettiva

## Obiettivo
Applicare le correzioni emerse dai referti dei due task già integrati.

## File toccati
- `docs/retrospettive/postazione.md`
- `agents/reviewer.md`
- `scaffold/common/AGENTIC.md`
- `AGENTIC.md`
- `scaffold/common/tools/task.sh`
- `tools/task.sh`
- `tests/test.sh`

## Criteri di accettazione
- [ ] AC-1: Il collaudo documenta la pausa con l’identità dell’owner prima del claim sul secondo clone.
- [ ] AC-2: Il revisore indica una categoria stabile nel campo evidence per ciascun rilievo.
- [ ] AC-3: Se manca il referto citato nel log, retro continua senza stampare il diagnostico Git. La suite resta verde.

## Note

## Log
- 2026-12-08T22:49Z — andrea/codex@mac — claim (era todo)
- 2026-12-08T22:49Z — andrea/codex@mac — preflight ok
