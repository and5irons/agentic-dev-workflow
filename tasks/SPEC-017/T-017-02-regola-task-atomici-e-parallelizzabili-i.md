---
id: T-017-02
spec: SPEC-017
title: Regola task atomici e parallelizzabili in template e WORKFLOW
status: done
level: base
owner: andrea/sonnet2@mac
claimed_at: 2026-12-10T08:14Z
branch: task/T-017-02-regola-task-atomici-e-parallelizzabili-i
depends_on:
created_at: 2026-12-10T08:12Z
approved_commit: 3cd09e47e1470b6f1b3372d6bc00737f6087e29c
review_mode: report
delivered_commit: 3cd09e47e1470b6f1b3372d6bc00737f6087e29c
delivery_base: f45dc24a2b656dec030adc6eca9f7f62970111a0
review_round: 1
review_report: reviews/T-017-02/round-1.json
---

# T-017-02 — Regola task atomici e parallelizzabili in template e WORKFLOW

## Obiettivo
Documentare in modo esplicito nel template dei task e in `WORKFLOW.md` (radice e scaffold) la regola di atomicità e parallelismo per ridurre tempi di lavorazione e conflitti tra colleghi.

## File toccati
- `tasks/_TEMPLATE.md`
- `scaffold/common/tasks/_TEMPLATE.md`
- `WORKFLOW.md`
- `scaffold/common/WORKFLOW.md`

## Criteri di accettazione
- [x] AC-1: `WORKFLOW.md` e `scaffold/common/WORKFLOW.md` contengono la regola di atomicità dei task (target 1–2 file applicativi logici, effort breve ≤ 10–15 min dove possibile, file disgiunti tra task paralleli e test nuovi in file dedicati per evitare conflitti su suite monolitiche) e sono identici tra loro.
- [x] AC-2: `tasks/_TEMPLATE.md` e `scaffold/common/tasks/_TEMPLATE.md` richiamano il criterio di atomicità in `## File toccati` e sono identici tra loro.
- [x] AC-3: `bash tools/task.sh check` e il test di allineamento radice↔scaffold in `tests/test.sh` passano senza regressioni.

## Note
Task completamente disgiunto da `tools/task.sh`: lavorabile in parallelo a qualsiasi altro task.

## Log
- 2026-12-10T08:14Z — andrea/sonnet2@mac — claim (era todo)
- 2026-12-10T08:14Z — andrea/sonnet2@mac — preflight ok
- 2026-12-10T08:26Z — andrea/orchestratore@mac — deliver 3cd09e47e1470b6f1b3372d6bc00737f6087e29c — owner andrea/sonnet2@mac — WORKFLOW.md + _TEMPLATE.md radice e scaffold allineati; task.sh check ok; tests/test.sh 654 ok 0 fail — persona=andrea — membro=n/d — modello=github-copilot/claude-sonnet-5.5
- 2026-12-10T08:29Z — andrea/sonnet2@mac — review approve 3cd09e47e1470b6f1b3372d6bc00737f6087e29c — giro 1 — revisore andrea/codex@mac — reviews/T-017-02/round-1.json — persona=andrea — membro=n/d — modello=github-copilot/gpt-5.3-codex
- 2026-12-10T08:31Z — andrea/orchestratore@mac — finish (merge acab46a dal ramo base perché tocca tasks/_TEMPLATE.md)
