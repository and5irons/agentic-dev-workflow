---
id: T-014-02
spec: SPEC-014
title: Nome dei rami da BRANCH_TEMPLATE e collegamento a spec esterne
status: done
owner: andrea/sonnet@cloud
claimed_at: 2026-12-09T10:48Z
branch: task/T-014-02-nome-dei-rami-da-branch-template
depends_on: 
level: forte
requires:
created_at: 2026-12-09T07:57Z
approved_commit: 85261bf55ac922312437672d7a480b3ee879cfac
review_mode: report
delivered_commit: 85261bf55ac922312437672d7a480b3ee879cfac
delivery_base: 0b34b2e082f0825175f37779ee314e20ba87ffde
review_round: 2
review_report: reviews/T-014-02/round-2.json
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
- `AGENTIC.md`
- `scaffold/common/AGENTIC.md`

## Criteri di accettazione
- [ ] AC-1: `BRANCH_TEMPLATE` con `{prefix}`, `{id}`, `{slug}`, `{spec}`, `{date}` genera il nome del ramo al claim; senza impostazione il nome resta `{prefix}{id}-{slug}` (test: nomi identici a oggi).
- [ ] AC-2: claim, worktree, submit, deliver, review, finish, pause e board funzionano con un template senza prefisso (es. `{date}-{slug}`): il task si risolve dal campo `branch:` (test del giro completo).
- [ ] AC-3: `check` rifiuta un template senza `{id}` né `{slug}` o che produce un nome non valido per `git check-ref-format` (test).
- [ ] AC-4: `external_spec:` ed `external_id:` opzionali in spec e task; `check` li accetta vuoti o valorizzati e non richiede altro (test).
- [ ] AC-5: il brief del worker e quello del revisore riportano il collegamento; `board --json` ha i campi e la postazione li mostra (test).
- [ ] AC-6: una spec che rimanda all'esterno con solo criteri e tabella dei task supera `check` e `freeze` (test).
- [ ] AC-7: Build e test passano, nessuna regressione

## Note

## Log
- 2026-12-09T08:09Z — andrea/sonnet@cloud — claim (era todo)
- 2026-12-09T08:09Z — andrea/sonnet@cloud — preflight ok
- 2026-12-09T08:21Z — andrea/orchestratore@cloud — deliver b1025fe3b23b5fd2497565f53d349e28d1a989a9 — owner andrea/sonnet@cloud — BRANCH_TEMPLATE e spec esterne, 593 verdi — persona=andrea — membro=n/d — modello=sonnet
- 2026-12-09T10:48Z — andrea/orchestratore@cloud — review changes b1025fe3b23b5fd2497565f53d349e28d1a989a9 — giro 1 — revisore andrea/revisore@cloud — reviews/T-014-02/round-1.json — persona=andrea — membro=n/d — modello=n/d
- 2026-12-09T10:48Z — andrea/sonnet@cloud — claim (era changes-requested)
- 2026-12-09T10:48Z — andrea/sonnet@cloud — preflight ok
- 2026-12-09T10:53Z — andrea/orchestratore@cloud — deliver 85261bf55ac922312437672d7a480b3ee879cfac — owner andrea/sonnet@cloud — Giro 2: riga della specifica esterna nel brief portabile di AGENTIC.md e scaffold, comando task.sh brief citato, test di presenza; suite 594 ok 0 falliti — modello=claude-sonnet-5-5 — persona=andrea — membro=n/d — modello=n/d
- 2026-12-09T10:59Z — andrea/orchestratore@cloud — review approve 85261bf55ac922312437672d7a480b3ee879cfac — giro 2 — revisore andrea/revisore@cloud — reviews/T-014-02/round-2.json — persona=andrea — membro=n/d — modello=sonnet
- 2026-12-09T11:03Z — andrea/orchestratore@cloud — done
