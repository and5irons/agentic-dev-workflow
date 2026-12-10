---
id: T-017-03
spec: SPEC-017
title: IGNORE_BRANCHES in .taskflow per filtrare non_collegati in board
status: done
level: base
owner: gentili76/pi@mac
claimed_at: 2026-12-10T09:09Z
branch: task/T-017-03-ignore-branches-in-taskflow-per-filtrare
depends_on:
created_at: 2026-12-10T08:12Z
approved_commit: ef08c9b0d602241faed05c2de60079befa396a04
review_mode: report
delivered_commit: ef08c9b0d602241faed05c2de60079befa396a04
delivery_base: adcdc08b65d273296635fd5bd7deac9167f5fc23
review_round: 1
review_report: reviews/T-017-03/round-1.json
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
- 2026-12-10T10:00Z — gentili76/pi@mac — deliver ef08c9b0d602241faed05c2de60079befa396a04 — owner gentili76/pi@mac — Test dedicati testo/JSON, confronto copie e task.sh check superati dopo rebase. Suite generale sul checkout precedente: 627 prove passate, interrotta per timeout senza riepilogo. — persona=gentili76 — membro=n/d — modello=n/d
- 2026-12-10T10:02Z — gentili76/pi-review@mac — review approve ef08c9b0d602241faed05c2de60079befa396a04 — giro 1 — revisore gentili76/pi-review@mac — reviews/T-017-03/round-1.json — persona=gentili76 — membro=n/d — modello=n/d
- 2026-12-10T10:02Z — gentili76/pi@mac — done
