---
id: T-013-02
spec: SPEC-013
title: Squadra con un solo client: install --client claude
status: done
owner: valerio/claude@mac
claimed_at: 2026-12-10T12:15Z
branch: task/T-013-02-squadra-con-un-solo-client-install-clien
depends_on: 
created_at: 2026-12-08T22:53Z
approved_commit: c9a8b037b9c4c5be2f32f13212c3ca7fb05151e2
review_mode: report
delivered_commit: c9a8b037b9c4c5be2f32f13212c3ca7fb05151e2
delivery_base: 08c4eba518976b69a8d1243934897c4fd3fa84d0
review_round: 3
review_report: reviews/T-013-02/round-3.json
authorized_review_round: 
---

# T-013-02 — Squadra con un solo client: install --client claude

## Obiettivo
Si installa una squadra che usa solo Claude, con il modello giusto per ruolo.

## File toccati
- `install.sh`
- `scaffold/common/team.tsv`
- `scaffold/stacks/`
- `tests/test.sh`

## Criteri di accettazione
- [ ] AC-1: `install.sh --team <stack> --client claude` scrive un `team.tsv` da confermare con tutti i membri su `claude`: specialista e revisore su modello forte, worker su modello medio (base, forte), un worker solo base su modello leggero (test per i quattro preset).
- [ ] AC-2: Senza `--client` i preset e il default restano esattamente come oggi (lo standard resta multi-client); un client sconosciuto è rifiutato (test).

## Note

## Log
- 2026-12-09T06:34Z — andrea/haiku@cloud — claim (era todo)
- 2026-12-09T06:34Z — andrea/haiku@cloud — preflight ok
- 2026-12-09T06:44Z — andrea/orchestratore@cloud — deliver a6adf45fb2edf8a9ac57889d5883bf0580e6bb3e — owner andrea/haiku@cloud — install --client claude, 518 test verdi — persona=andrea — membro=n/d — modello=haiku
- 2026-12-09T06:48Z — andrea/orchestratore@cloud — review approve a6adf45fb2edf8a9ac57889d5883bf0580e6bb3e — giro 1 — revisore andrea/revisore@cloud — reviews/T-013-02/round-1.json — persona=andrea — membro=n/d — modello=sonnet
- 2026-12-09T10:58Z — andrea/haiku@cloud — suspended: ramo ripulito dal file del task, nuovo SHA da consegnare
- 2026-12-09T10:59Z — andrea/haiku@cloud — claim (era suspended)
- 2026-12-09T10:59Z — andrea/haiku@cloud — preflight ok
- 2026-12-09T10:59Z — andrea/orchestratore@cloud — deliver 4190565e12029368acd3ac04a45ce141739eed95 — owner andrea/haiku@cloud — ramo ripulito dal file del task; codice identico a a6adf45 — persona=andrea — membro=n/d — modello=haiku
- 2026-12-09T11:12Z — andrea/orchestratore@cloud — review approve 4190565e12029368acd3ac04a45ce141739eed95 — giro 2 — revisore andrea/revisore@cloud — reviews/T-013-02/round-2.json — persona=andrea — membro=n/d — modello=sonnet
- 2026-12-09T11:12Z — andrea/haiku@cloud — suspended: merge di develop nel ramo
- 2026-12-10T12:15Z — valerio/claude@mac — decisione umana: autorizzato giro 3 — Riallineamento con develop dopo approvazione al giro 2 (autorizzato da Valerio)
- 2026-12-10T12:15Z — valerio/claude@mac — claim (era suspended)
- 2026-12-10T12:15Z — valerio/claude@mac — preflight ok
- 2026-12-10T12:17Z — valerio/claude@mac — deliver c9a8b037b9c4c5be2f32f13212c3ca7fb05151e2 — owner valerio/claude@mac — Riallineato con develop (risolto conflitto in install.sh), verificati i 4 preset --team kmp|godot|web|generic --client claude, client sconosciuto rifiutato, default multi-client invariato, task.sh check verde. — persona=valerio — membro=n/d — modello=n/d
- 2026-12-10T12:17Z — valerio/revisore@mac — review approve c9a8b037b9c4c5be2f32f13212c3ca7fb05151e2 — giro 3 — revisore valerio/revisore@mac — reviews/T-013-02/round-3.json — persona=valerio — membro=n/d — modello=n/d
- 2026-12-10T12:18Z — valerio/claude@mac — done
