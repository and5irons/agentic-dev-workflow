---
id: T-017-03
spec: SPEC-017
title: IGNORE_BRANCHES in .taskflow per filtrare non_collegati in board
status: in-progress
level: base
owner: gentili76/pi@mac
claimed_at: 2026-12-10T09:09Z
branch: task/T-017-03-ignore-branches-in-taskflow-per-filtrare
depends_on:
created_at: 2026-12-10T08:12Z
approved_commit: 
---

# T-017-03 — IGNORE_BRANCHES in .taskflow per filtrare non_collegati in board

## Obiettivo
Permettere di configurare in `.taskflow` un elenco di branch long-lived/protetti (`IGNORE_BRANCHES`) da escludere automaticamente dalla sezione `non_collegati` di `task.sh board` (sia testo che `--json`).

## File toccati
- `tools/task.sh`
- `scaffold/common/tools/task.sh`
- `scaffold/common/.taskflow`
- `tests/test-ignore-branches.sh`

## Criteri di accettazione
- [ ] AC-1: `.taskflow` supporta `IGNORE_BRANCHES="..."` (lista separata da spazi di nomi esatti o glob shell, default vuoto); `scaffold/common/.taskflow` documenta il parametro commentato.
- [ ] AC-2: `task.sh board` e `task.sh board --json` escludono da `non_collegati` i rami che corrispondono a un elemento di `IGNORE_BRANCHES`, mantenendo invariato il comportamento quando `IGNORE_BRANCHES` è vuoto.
- [ ] AC-3: `tools/task.sh` e `scaffold/common/tools/task.sh` sono identici; `bash tests/test-ignore-branches.sh` verifica nome esatto, pattern glob e default vuoto; `bash tools/task.sh check` passa.

## Note
Tocca la sezione `board` di `tools/task.sh`. Test isolati in `tests/test-ignore-branches.sh` per non confliggere con `tests/test.sh`.

## Log
- 2026-12-10T09:09Z — gentili76/pi@mac — claim (era todo)
- 2026-12-10T09:09Z — gentili76/pi@mac — preflight ok
