---
id: T-012-02
spec: SPEC-012
title: Postazione all'avvio dei ruoli e README
status: todo
owner:
claimed_at:
branch:
depends_on: T-012-01
created_at: 2026-12-08T11:25Z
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
