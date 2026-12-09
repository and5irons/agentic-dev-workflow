---
id: T-012-02
spec: SPEC-012
title: Postazione all'avvio dei ruoli e README
status: done
owner: andrea/sonnet2@cloud
claimed_at: 2026-12-09T06:45Z
branch: task/T-012-02-postazione-all-avvio-dei-ruoli-e-readme
depends_on: T-012-01
created_at: 2026-12-08T11:25Z
approved_commit: d517bf85f503f6efd580c051706dff4f43935674
review_mode: report
delivered_commit: d517bf85f503f6efd580c051706dff4f43935674
delivery_base: 7cd202ce7f580ec3491d212a23de9dfb6a88bf08
review_round: 1
review_report: reviews/T-012-02/round-1.json
---

# T-012-02 — Postazione all'avvio dei ruoli e README

## Obiettivo
Avviare un ruolo apre anche la postazione, e il README lo racconta.

## File toccati
- `scaffold/common/tools/task-herdr.sh`
- `tools/task-herdr.sh`
- `scaffold/common/tools/avvia.sh`
- `tools/avvia.sh`
- `README.md`
- `tests/test-herdr.sh`

## Criteri di accettazione
- [ ] AC-1: `avvia.sh --ruolo … --member …` apre la postazione e poi avvia l'agente (test con CLI simulate).
- [ ] AC-2: `task-herdr.sh` apre la postazione se non è attiva, salvo `--no-board` (test).
- [ ] AC-3: Il README presenta `bash tools/avvia.sh` come primo comando per iniziare, con dove trovare la postazione.

## Note

## Log
- 2026-12-09T06:45Z — andrea/sonnet2@cloud — claim (era todo)
- 2026-12-09T06:45Z — andrea/sonnet2@cloud — preflight ok
- 2026-12-09T06:51Z — andrea/orchestratore@cloud — deliver d517bf85f503f6efd580c051706dff4f43935674 — owner andrea/sonnet2@cloud — postazione all'avvio dei ruoli, 518 verdi + herdr — persona=andrea — membro=n/d — modello=sonnet
- 2026-12-09T06:54Z — andrea/orchestratore@cloud — review approve d517bf85f503f6efd580c051706dff4f43935674 — giro 1 — revisore andrea/revisore@cloud — reviews/T-012-02/round-1.json — persona=andrea — membro=n/d — modello=sonnet
- 2026-12-09T06:56Z — andrea/orchestratore@cloud — done
