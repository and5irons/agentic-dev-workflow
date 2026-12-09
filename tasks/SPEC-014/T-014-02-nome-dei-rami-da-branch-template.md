---
id: T-014-02
spec: SPEC-014
title: Nome dei rami da BRANCH_TEMPLATE
status: todo
owner:
claimed_at:
branch:
depends_on: 
level: forte
requires:
created_at: 2026-12-09T07:57Z
---

# T-014-02 — Nome dei rami da BRANCH_TEMPLATE

## Obiettivo
Il nome dei rami dei task segue BRANCH_TEMPLATE e nessun comando ricava più il task dal nome del ramo.

## File toccati
- `scaffold/common/tools/task.sh`
- `tools/task.sh`
- `scaffold/common/.taskflow`
- `tests/test.sh`

## Criteri di accettazione
- [ ] AC-1: `BRANCH_TEMPLATE` con `{prefix}`, `{id}`, `{slug}`, `{spec}`, `{date}` genera il nome del ramo al claim; senza impostazione il nome resta `{prefix}{id}-{slug}` (test: nomi identici a oggi).
- [ ] AC-2: claim, worktree, submit, deliver, review, finish, pause e board funzionano con un template senza prefisso (es. `{date}-{slug}`): il task si risolve dal campo `branch:` (test del giro completo).
- [ ] AC-3: `check` rifiuta un template senza `{id}` né `{slug}` o che produce un nome non valido per `git check-ref-format` (test).
- [ ] Build e test passano, nessuna regressione

## Note

## Log
