---
id: T-002-04
spec: SPEC-002
title: lane-sync e dati di divergenza
status: todo
owner:
claimed_at:
branch:
depends_on: T-002-02
created_at: 2026-12-06
---

# T-002-04 — lane-sync e dati di divergenza

## Obiettivo
`lane-sync` porta develop nella corsia; il board riceve commit di ritardo e conflitto previsto.

## File toccati
- `scaffold/common/tools/task.sh`
- `tools/task.sh`
- `tests/test.sh`

## Criteri di accettazione
- [ ] `lane-sync` usa merge, mai rebase; con conflitto si ferma senza lasciare stati a metà
- [ ] Il board espone `indietro_di` e `conflitto_previsto` per ogni corsia
- [ ] `bash tests/test.sh` verde su Linux e macOS, nessuna regressione

## Note
RF-5. Fornisce dati a T-001-02.

## Log
