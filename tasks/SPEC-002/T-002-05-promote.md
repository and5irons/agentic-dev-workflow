---
id: T-002-05
spec: SPEC-002
title: promote con gate umano
status: in-progress
owner: andrea/codex@mac
claimed_at: 2026-12-08T22:55Z
branch: task/T-002-05-promote
depends_on: T-002-02,T-002-04
created_at: 2026-12-06
approved_commit: 
---

# T-002-05 — promote con gate umano

## Obiettivo
`promote SPEC-NNN --into develop|release/*` integra la corsia in un colpo solo.

## File toccati
- `scaffold/common/tools/task.sh`
- `tools/task.sh`
- `tests/test.sh`

## Criteri di accettazione
- [ ] Rifiutato con task non `done`, corsia indietro, o owner che non sia una persona (`persona` senza `/agente`)
- [ ] Dopo `promote`: un solo merge nel ramo scelto, target `corrente`, spec `done`, ramo di corsia conservato fino a cancellazione manuale
- [ ] `bash tests/test.sh` verde su Linux e macOS, nessuna regressione

## Note
RF-6.

## Log
- 2026-12-08T22:55Z — andrea/codex@mac — claim (era todo)
- 2026-12-08T22:55Z — andrea/codex@mac — preflight ok
