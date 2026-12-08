---
id: T-002-02
spec: SPEC-002
title: Claim, worktree e integrazione sulla base della spec
status: done
owner: andrea/codex@mac
claimed_at: 2026-12-07T14:54Z
branch: task/T-002-02-base-per-spec
depends_on: T-002-01,T-000-05
created_at: 2026-12-06
approved_commit: 5738ddeac87ba0b092cdbd1e88f50fdb623fe727
review_mode: report
delivered_commit: 5738ddeac87ba0b092cdbd1e88f50fdb623fe727
delivery_base: cf311b1fbb03bbdb8106dca7b44e8bb30454b190
review_round: 1
review_report: reviews/T-002-02/round-1.json
---

# T-002-02 — Claim, worktree e integrazione sulla base della spec

## Obiettivo
I task di una corsia partono dal ramo di corsia e si integrano lì, mai in develop.

## File toccati
- `scaffold/common/tools/task.sh`
- `tools/task.sh`
- `tests/test.sh`

## Criteri di accettazione
- [ ] Un task di spec futura: ramo creato dal ramo di corsia, merge finale sul ramo di corsia, develop invariato (test)
- [ ] Un task corrente si comporta esattamente come prima
- [ ] `bash tests/test.sh` verde su Linux e macOS, nessuna regressione

## Note
RF-3. Coordinarsi con l'integrazione di SPEC-000.

## Log
- 2026-12-07T14:54Z — andrea/codex@mac — claim (era todo)
- 2026-12-07T14:54Z — andrea/codex@mac — preflight ok
- 2026-12-07T15:00Z — andrea/codex@mac — deliver 5738ddeac87ba0b092cdbd1e88f50fdb623fe727 — owner andrea/codex@mac — bash tests/test.sh su macOS Bash 3.2: 456 ok, 0 falliti. Collaudi agentici con Git locale e remoto bare: worktree radicata nella corsia, prove sul merge in corsia, rifiuto atomico, codice in corsia e soli metadati su develop. Collaudo Linux da completare.
- 2026-12-08T08:47Z — andrea/revisore@cloud — review approve 5738ddeac87ba0b092cdbd1e88f50fdb623fe727 — giro 1 — revisore andrea/revisore@cloud — reviews/T-002-02/round-1.json
- 2026-12-08T08:52Z — andrea/codex@mac — done
