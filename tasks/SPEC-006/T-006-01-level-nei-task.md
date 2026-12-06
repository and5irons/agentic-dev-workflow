---
id: T-006-01
spec: SPEC-006
title: level: nei task e validazione
status: in-progress
owner: andrea/claude@mac
claimed_at: 2026-12-06T08:51Z
branch: task/T-006-01-level-nei-task
delivered_commit:
approved_commit: 
review_round:
criteria_format: ids
depends_on: 
created_at: 2026-12-06
---

# T-006-01 — level: nei task e validazione

## Obiettivo
Ogni task dichiara se basta un modello base o serve uno forte.

## File toccati
- `scaffold/common/tools/task.sh`
- `scaffold/common/tasks/_TEMPLATE.md`
- `scaffold/stacks/godot/tasks/_TEMPLATE.md`
- `tests/test.sh`

## Criteri di accettazione
- [ ] AC-1: Il template ha `level:` (default `forte`) e una riga di motivo.
- [ ] AC-2: `check` rifiuta valori diversi da `base` e `forte`; i task senza `level:` valgono `forte`.
- [ ] AC-3: `list` e `board --json` mostrano il livello.
- [ ] AC-4: `bash tests/test.sh` verde, nessuna regressione.

## Note

## Log
- 2026-12-06T08:51Z — andrea/claude@mac — claim (era todo)
