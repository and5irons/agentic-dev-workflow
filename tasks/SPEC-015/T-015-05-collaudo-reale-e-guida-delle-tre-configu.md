---
id: T-015-05
spec: SPEC-015
title: Collaudo reale e guida delle tre configurazioni
status: in-progress
owner: valerio/claude@mac
claimed_at: 2026-12-10T10:18Z
branch: task/T-015-05-collaudo-reale-e-guida-delle-tre-configu
depends_on: T-015-04
level: base
requires:
created_at: 2026-12-09T07:57Z
approved_commit: 
---

# T-015-05 — Collaudo reale e guida delle tre configurazioni

## Obiettivo
Le due configurazioni nuove sono collaudate su repository reali e documentate.

## File toccati
- `README.md`
- `scaffold/common/AGENTIC.md`
- `AGENTIC.md`
- `scaffold/common/WORKFLOW.md`
- `WORKFLOW.md`
- `docs/collaudi/SPEC-015.md`

## Criteri di accettazione
- [ ] AC-1: collaudo su un repo GitHub di prova con `develop` protetto (solo PR approvate), `STATE_BRANCH` e `FINISH_MODE=pr`: un task dal claim alla PR unita e al `done`, con comandi e output registrati.
- [ ] AC-2: collaudo su un hub con due repo fratelli: un task per repo fino alla chiusura della spec, con comandi e output registrati.
- [ ] AC-3: la guida descrive le tre configurazioni (mono-repo, ramo protetto, hub + fratelli) con `.taskflow` d'esempio; le copie in radice coincidono con lo scaffold.
- [ ] AC-4: Build e test passano, nessuna regressione

## Note

## Log
- 2026-12-10T10:18Z — valerio/claude@mac — claim (era todo)
- 2026-12-10T10:19Z — valerio/claude@mac — preflight ok
