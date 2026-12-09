---
id: T-002-06
spec: SPEC-002
title: Corsia futura end-to-end e documentazione
status: done
owner: andrea/codex@mac
claimed_at: 2026-12-09T06:17Z
branch: task/T-002-06-collaudo-e-documentazione
depends_on: T-002-03,T-002-05
created_at: 2026-12-06
approved_commit: eb4f6acfc1a05b5d7ea0396ae47d3e95964071b4
review_mode: report
delivered_commit: eb4f6acfc1a05b5d7ea0396ae47d3e95964071b4
delivery_base: 7ad42d0f6e9bf3f718fbda6520c82ba218a1f719
review_round: 1
review_report: reviews/T-002-06/round-1.json
---

# T-002-06 — Corsia futura end-to-end e documentazione

## Obiettivo
Un test e la guida coprono il ciclo: analisi → parcheggio → sviluppo in corsia → sync → promozione.

## File toccati
- `tests/test.sh`
- `scaffold/common/WORKFLOW.md`
- `scaffold/common/AGENTIC.md`
- `README.md`

## Criteri di accettazione
- [ ] Test end-to-end con due cloni: una spec futura sviluppata mentre develop avanza, poi promossa
- [ ] WORKFLOW.md spiega quando usare `futura` e cosa fa `promote`
- [ ] `bash tests/test.sh` verde su Linux e macOS, nessuna regressione

## Note


## Log
- 2026-12-09T06:17Z — andrea/codex@mac — claim (era todo)
- 2026-12-09T06:17Z — andrea/codex@mac — preflight ok
- 2026-12-09T06:21Z — andrea/codex@mac — deliver eb4f6acfc1a05b5d7ea0396ae47d3e95964071b4 — owner andrea/codex@mac — Suite macOS verde; fixture locale e remota verificate. Due cloni confermano isolamento, avanzamento concorrente, conflitto, sync e promozione. Guida e README aggiornati. Resta da ripetere la suite su Linux nel referto indipendente. — persona=andrea — membro=n/d — modello=n/d
- 2026-12-09T06:28Z — andrea/revisore@cloud — review approve eb4f6acfc1a05b5d7ea0396ae47d3e95964071b4 — giro 1 — revisore andrea/revisore@cloud — reviews/T-002-06/round-1.json — persona=andrea — membro=n/d — modello=n/d
- 2026-12-09T06:37Z — andrea/orchestratore@cloud — done
