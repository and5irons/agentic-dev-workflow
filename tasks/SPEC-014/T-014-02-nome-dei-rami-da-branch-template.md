---
id: T-014-02
spec: SPEC-014
title: Nome dei rami da BRANCH_TEMPLATE e collegamento a spec esterne
status: in-progress
owner: andrea/sonnet@cloud
claimed_at: 2026-12-09T08:09Z
branch: task/T-014-02-nome-dei-rami-da-branch-template
depends_on: 
level: forte
requires:
created_at: 2026-12-09T07:57Z
approved_commit: 
---

# T-014-02 — Nome dei rami da BRANCH_TEMPLATE e collegamento a spec esterne

## Obiettivo
I rami seguono BRANCH_TEMPLATE senza ricavare il task dal nome; spec e task possono rimandare a una specifica esterna, visibile a worker, revisore e postazione.

## File toccati
- `scaffold/common/tools/task.sh`
- `tools/task.sh`
- `scaffold/common/.taskflow`
- `tests/test.sh`
- `scaffold/common/specs/_TEMPLATE.md`
- `scaffold/common/tasks/_TEMPLATE.md`

## Criteri di accettazione
- [ ] AC-1: `BRANCH_TEMPLATE` con `{prefix}`, `{id}`, `{slug}`, `{spec}`, `{date}` genera il nome del ramo al claim; senza impostazione il nome resta `{prefix}{id}-{slug}` (test: nomi identici a oggi).
- [ ] AC-2: claim, worktree, submit, deliver, review, finish, pause e board funzionano con un template senza prefisso (es. `{date}-{slug}`): il task si risolve dal campo `branch:` (test del giro completo).
- [ ] AC-3: `check` rifiuta un template senza `{id}` né `{slug}` o che produce un nome non valido per `git check-ref-format` (test).
- [ ] AC-4: `external_spec:` ed `external_id:` opzionali in spec e task; `check` li accetta vuoti o valorizzati e non richiede altro (test).
- [ ] AC-5: il brief del worker e quello del revisore riportano il collegamento; `board --json` ha i campi e la postazione li mostra (test).
- [ ] AC-6: una spec che rimanda all'esterno con solo criteri e tabella dei task supera `check` e `freeze` (test).
- [ ] Build e test passano, nessuna regressione

## Note

## Log
- 2026-12-09T08:09Z — andrea/sonnet@cloud — claim (era todo)
- 2026-12-09T08:09Z — andrea/sonnet@cloud — preflight ok
