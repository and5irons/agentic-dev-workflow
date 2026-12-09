---
id: T-014-03
spec: SPEC-014
title: Mappa estensibile dei client
status: todo
owner:
claimed_at:
branch:
depends_on: 
level: base
requires:
created_at: 2026-12-09T07:57Z
---

# T-014-03 — Mappa estensibile dei client

## Obiettivo
I client si leggono da una mappa estendibile dal progetto invece che da un case fisso.

## File toccati
- `scaffold/common/tools/clients.sh`
- `tools/clients.sh`
- `scaffold/common/tools/task-herdr.sh`
- `tools/task-herdr.sh`
- `scaffold/common/tools/avvia.sh`
- `tools/avvia.sh`
- `scaffold/common/tools/task.sh`
- `tools/task.sh`
- `install.sh`
- `tests/test.sh`
- `tests/test-herdr.sh`

## Criteri di accettazione
- [ ] AC-1: `tools/clients.sh` definisce comando, flag del modello e modo del prompt per `claude`, `codex`, `cursor`, `grok`; il comportamento di `task-herdr.sh` per questi client è identico a oggi (test).
- [ ] AC-2: un client aggiunto in `tools/clients.local.sh` si avvia con `task-herdr.sh` e `avvia.sh --ruolo` e si può usare in `team.tsv`; `install.sh --update` non tocca `clients.local.sh` (test).
- [ ] AC-3: `check` rifiuta in `team.tsv` un client assente dalla mappa, indicando dove aggiungerlo (test).
- [ ] Build e test passano, nessuna regressione

## Note

## Log
