---
id: T-002-06
spec: SPEC-002
title: Corsia futura end-to-end e documentazione
status: todo
owner:
claimed_at:
branch:
depends_on: T-002-03,T-002-05
created_at: 2026-12-06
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
