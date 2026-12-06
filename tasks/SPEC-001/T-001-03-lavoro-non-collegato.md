---
id: T-001-03
spec: SPEC-001
title: Lavoro non collegato e adopt
status: todo
owner:
claimed_at:
branch:
depends_on: T-001-01
created_at: 2026-12-06
---

# T-001-03 — Lavoro non collegato e adopt

## Obiettivo
Il board elenca rami e PR senza task; `task.sh adopt <ramo> T-NNN-NN` li collega.

## File toccati
- `scaffold/common/tools/task.sh`
- `tools/task.sh`
- `tests/test.sh`

## Criteri di accettazione
- [ ] Un ramo `feature/x` creato a mano compare in `non_collegati` con la proposta
- [ ] `adopt` registra il ramo nel task senza riscriverne la storia, ed è rifiutato se il task ha già un ramo diverso
- [ ] Dopo `adopt` il ramo sparisce dai non collegati
- [ ] `bash tests/test.sh` verde su Linux e macOS, nessuna regressione

## Note
RF-5. Spunto: factory-adopt.py di Walden Agentic Factory.

## Log
