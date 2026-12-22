---
id: T-013-03
spec: SPEC-013
title: README e guida: ciclo completo con retrospettiva e scelta dei modelli
status: done
owner: valerio/claude@mac
claimed_at: 2026-12-10T12:18Z
branch: task/T-013-03-readme-e-guida-ciclo-completo-con-retros
depends_on: T-013-01,T-013-02
created_at: 2026-12-08T22:53Z
approved_commit: a0e7198952ad2b352ed873eebe38102a1a44aade
review_mode: report
delivered_commit: a0e7198952ad2b352ed873eebe38102a1a44aade
delivery_base: d23b4cc416d9726de26ccad3d1c90315579d9740
review_round: 1
review_report: reviews/T-013-03/round-1.json
---

# T-013-03 — README e guida: ciclo completo con retrospettiva e scelta dei modelli

## Obiettivo
Chi usa la fattoria trova nel README il ciclo completo, retrospettiva e scelta dei modelli compresi.

## File toccati
- `README.md`
- `scaffold/common/AGENTIC.md`
- `AGENTIC.md`

## Criteri di accettazione
- [ ] AC-1: Il README descrive il ciclo: avvio, task, chiusura della spec con retrospettiva automatica, revisione delle proposte in `docs/decisioni.md`, con i comandi esatti.
- [ ] AC-2: Il README presenta la squadra multi-client come standard e l'opzione a un solo client (`--client claude`) come variante e come scegliere i modelli per ruolo e livello per consumare meno; la guida agentica è coerente.

## Note

## Log
- 2026-12-10T12:18Z — valerio/claude@mac — claim (era todo)
- 2026-12-10T12:18Z — valerio/claude@mac — preflight ok
- 2026-12-10T12:20Z — valerio/claude@mac — deliver a0e7198952ad2b352ed873eebe38102a1a44aade — owner valerio/claude@mac — Documentato nel README e in AGENTIC.md/scaffold il ciclo completo (avvio, task, chiusura con retrospettiva automatica e decisioni in docs/decisioni.md), squadra multi-client come standard, variante --client claude e scelta dei modelli per ruolo/livello. task.sh check verde. — persona=valerio — membro=n/d — modello=n/d
- 2026-12-10T12:20Z — valerio/revisore@mac — review approve a0e7198952ad2b352ed873eebe38102a1a44aade — giro 1 — revisore valerio/revisore@mac — reviews/T-013-03/round-1.json — persona=valerio — membro=n/d — modello=n/d
- 2026-12-10T12:21Z — valerio/claude@mac — done
