---
id: T-016-01
spec: SPEC-016
title: CLAUDE.md di default, --no-claude-md e install-hooks che rispetta hooksPath
status: done
owner: andrea/haiku2@cloud
claimed_at: 2026-12-09T11:03Z
branch: task/T-016-01-claude-md-di-default-no-claude-md-e-inst
depends_on: T-014-02
level: base
requires:
created_at: 2026-12-09T08:26Z
approved_commit: a33f194fdd2717e4c025615e15050e6ee050eb30
review_mode: report
delivered_commit: a33f194fdd2717e4c025615e15050e6ee050eb30
delivery_base: e918abc1a60625581bfa123ae402088feef72497
review_round: 1
review_report: reviews/T-016-01/round-1.json
---

# T-016-01 — CLAUDE.md di default, --no-claude-md e install-hooks che rispetta hooksPath

## Obiettivo
L'installer crea CLAUDE.md come prima, con opt-out esplicito, e install-hooks rispetta un core.hooksPath esistente.

## File toccati
- `install.sh`
- `scaffold/common/tools/task.sh`
- `tools/task.sh`
- `README.md`
- `tests/test.sh`

## Criteri di accettazione
- [ ] AC-1: un'installazione nuova senza `--team` e senza opzioni crea `CLAUDE.md` come prima di SPEC-014; con CLAUDE.md esistente aggiunge la sezione una sola volta, anche reinstallando (test).
- [ ] AC-2: `--no-claude-md` non crea né modifica `CLAUDE.md`, mentre `AGENTS.md` riceve comunque la sezione una sola volta (test).
- [ ] AC-3: `task.sh install-hooks` con `core.hooksPath` impostato altrove non lo sovrascrive, avvisa e stampa la riga da aggiungere al pre-commit; `--force` lo forza; vuoto o già `tools/hooks` come prima (test).
- [ ] AC-4: Build e test passano, nessuna regressione

## Note

## Log
- 2026-12-09T11:03Z — andrea/haiku2@cloud — claim (era todo)
- 2026-12-09T11:04Z — andrea/haiku2@cloud — preflight ok
- 2026-12-09T11:13Z — andrea/orchestratore@cloud — deliver a33f194fdd2717e4c025615e15050e6ee050eb30 — owner andrea/haiku2@cloud — CLAUDE.md di default, --no-claude-md, install-hooks rispettoso, 618 verdi — persona=andrea — membro=n/d — modello=haiku
- 2026-12-09T11:17Z — andrea/orchestratore@cloud — review approve a33f194fdd2717e4c025615e15050e6ee050eb30 — giro 1 — revisore andrea/revisore@cloud — reviews/T-016-01/round-1.json — persona=andrea — membro=n/d — modello=sonnet
- 2026-12-09T11:21Z — andrea/orchestratore@cloud — done
