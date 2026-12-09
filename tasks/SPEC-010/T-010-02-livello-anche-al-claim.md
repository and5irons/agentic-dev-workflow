---
id: T-010-02
spec: SPEC-010
title: Livello anche al claim
status: done
owner: andrea/sonnet@cloud
claimed_at: 2026-12-09T06:44Z
branch: task/T-010-02-livello-anche-al-claim
depends_on: T-010-01
created_at: 2026-12-08T11:21Z
approved_commit: 02c84c29ec114455c92c9108020f078915199ed9
review_mode: report
delivered_commit: 02c84c29ec114455c92c9108020f078915199ed9
delivery_base: d8098398d9d8d9781d926f553a1584f8ddb7366c
review_round: 1
review_report: reviews/T-010-02/round-1.json
---

# T-010-02 — Livello anche al claim

## Obiettivo
Un worker senza membro forte non può prenotare un task forte.

## File toccati
- `scaffold/common/tools/task.sh`
- `tools/task.sh`
- `tests/test.sh`

## Criteri di accettazione
- [ ] AC-1: In modalità agentica con `team.tsv` confermato, `claim` di un task `forte` è rifiutato se la persona corrente non ha un membro `forte` con le capacità di `requires:`, con un messaggio che rimanda a `who-can`.
- [ ] AC-2: Senza `team.tsv`, con squadra non usata o con task `base`, `claim` si comporta come prima (test).

## Note

## Log
- 2026-12-09T06:44Z — andrea/sonnet@cloud — claim (era todo)
- 2026-12-09T06:44Z — andrea/sonnet@cloud — preflight ok
- 2026-12-09T06:58Z — andrea/orchestratore@cloud — deliver 02c84c29ec114455c92c9108020f078915199ed9 — owner andrea/sonnet@cloud — livello al claim, 524 verdi — persona=andrea — membro=n/d — modello=sonnet
- 2026-12-09T07:01Z — andrea/orchestratore@cloud — review approve 02c84c29ec114455c92c9108020f078915199ed9 — giro 1 — revisore andrea/revisore@cloud — reviews/T-010-02/round-1.json — persona=andrea — membro=n/d — modello=sonnet
- 2026-12-09T07:03Z — andrea/orchestratore@cloud — done
