---
id: T-003-01
spec: SPEC-003
title: requires: nei task e validazione in check
status: in-progress
owner: andrea/claude@mac
claimed_at: 2026-12-06T02:54Z
branch: task/T-003-01-requires-nei-task
delivered_commit:
approved_commit: 
review_round:
criteria_format: ids
depends_on: 
created_at: 2026-12-06
---

# T-003-01 — requires: nei task e validazione in check

## Obiettivo
Lo specialista dichiara l'ambiente richiesto nel task e `check` lo valida contro il catalogo.

## File toccati
- `scaffold/common/tools/task.sh`
- `scaffold/common/tasks/_TEMPLATE.md`
- `scaffold/stacks/godot/tasks/_TEMPLATE.md`
- `tests/test.sh`

## Criteri di accettazione
- [ ] AC-1: Il template ha `requires:` e la sezione "Ambiente richiesto" con il motivo di ogni capacità.
- [ ] AC-2: `check` fallisce su una capacità non presente nel catalogo né in `tools/probes.local/`, indicando il task.
- [ ] AC-3: Task esistenti senza `requires:` restano validi e valgono come "solo git e shell".
- [ ] AC-4: `bash tests/test.sh` verde, nessuna regressione.

## Note
RF-1.

## Log
- 2026-12-06T02:54Z — andrea/claude@mac — claim (era todo)
