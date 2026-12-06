---
id: T-001-01
spec: SPEC-001
title: board --json dallo stato remoto
status: in-progress
owner: andrea/claude@mac
claimed_at: 2026-12-06T01:16Z
branch: task/T-001-01-board-json
depends_on: 
created_at: 2026-12-06
approved_commit: 
---

# T-001-01 — board --json dallo stato remoto

## Obiettivo
`task.sh board --json` restituisce lo stato del progetto letto dalla ref remota del ramo di integrazione.

## File toccati
- `scaffold/common/tools/task.sh`
- `tools/task.sh`
- `tests/test.sh`
- `dist/SKILL.single.md`

## Criteri di accettazione
- [x] Da un clone indietro di N commit, `board` mostra lo stato del remoto, non quello locale
- [x] JSON con `schema`, `fetched_at`, `offline`, corsie, sezioni di RF-2 e decisioni di RF-3
- [x] Senza rete: ultima ref nota e `offline: true`, nessun errore
- [x] Stati sconosciuti (es. introdotti da SPEC-000) non rompono il comando: finiscono in una sezione `altro`
- [ ] `bash tests/test.sh` verde su Linux e macOS, nessuna regressione

## Note
RF-1, RF-2, RF-3.
Consegna: 136 test ok su Linux (bash 5, awk di sistema). macOS/bash 3.2 non verificato: il repo non ha CI, criterio lasciato aperto.
`tools/task.sh` del repo riallineato a `scaffold/common/tools/task.sh` (include anche T-000-01).

## Log
- 2026-12-06T01:16Z — andrea/claude@mac — claim (era todo)
