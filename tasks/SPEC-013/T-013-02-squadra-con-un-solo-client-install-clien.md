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
approved_commit: c7dd7f6ec5a88229e471e43db3664965955a9a8e
review_mode: report
delivered_commit: c7dd7f6ec5a88229e471e43db3664965955a9a8e
delivery_base: a3a21421156f4302afb2a1fb5cca7c76347163c1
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
- 2026-12-09T06:44Z — andrea/orchestratore@cloud — deliver 4022ddbd98aa319731bffbc22667b6708bb32e71 — owner andrea/haiku@cloud — install --client claude, 518 test verdi — persona=andrea — membro=n/d — modello=haiku
- 2026-12-09T06:48Z — andrea/orchestratore@cloud — review approve 4022ddbd98aa319731bffbc22667b6708bb32e71 — giro 1 — revisore andrea/revisore@cloud — reviews/T-013-02/round-1.json — persona=andrea — membro=n/d — modello=sonnet
- 2026-12-09T10:58Z — andrea/haiku@cloud — suspended: ramo ripulito dal file del task, nuovo SHA da consegnare
- 2026-12-09T10:59Z — andrea/haiku@cloud — claim (era suspended)
- 2026-12-09T10:59Z — andrea/haiku@cloud — preflight ok
- 2026-12-09T10:59Z — andrea/orchestratore@cloud — deliver 498448c546f4c57faa31927cdd9d605fd0b4308d — owner andrea/haiku@cloud — ramo ripulito dal file del task; codice identico a 4022ddb — persona=andrea — membro=n/d — modello=haiku
- 2026-12-09T11:12Z — andrea/orchestratore@cloud — review approve 498448c546f4c57faa31927cdd9d605fd0b4308d — giro 2 — revisore andrea/revisore@cloud — reviews/T-013-02/round-2.json — persona=andrea — membro=n/d — modello=sonnet
- 2026-12-09T11:12Z — andrea/haiku@cloud — suspended: merge di develop nel ramo
- 2026-12-10T12:15Z — valerio/claude@mac — decisione umana: autorizzato giro 3 — Riallineamento con develop dopo approvazione al giro 2 (autorizzato da Valerio)
- 2026-12-10T12:15Z — valerio/claude@mac — claim (era suspended)
- 2026-12-10T12:15Z — valerio/claude@mac — preflight ok
- 2026-12-10T12:17Z — valerio/claude@mac — deliver c7dd7f6ec5a88229e471e43db3664965955a9a8e — owner valerio/claude@mac — Riallineato con develop (risolto conflitto in install.sh), verificati i 4 preset --team kmp|godot|web|generic --client claude, client sconosciuto rifiutato, default multi-client invariato, task.sh check verde. — persona=valerio — membro=n/d — modello=n/d
- 2026-12-10T12:17Z — valerio/revisore@mac — review approve c7dd7f6ec5a88229e471e43db3664965955a9a8e — giro 3 — revisore valerio/revisore@mac — reviews/T-013-02/round-3.json — persona=valerio — membro=n/d — modello=n/d
- 2026-12-10T12:18Z — valerio/claude@mac — done
