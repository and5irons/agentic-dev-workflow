---
id: T-027-02
spec: SPEC-027
title: finish su merge_into (standalone e multi-ramo) e comando task.sh backport
status: in-progress
level: forte
estimate: 35m
owner: gentili76/pi@mac
claimed_at: 2026-12-10T14:40Z
branch: task/T-027-02-finish-su-merge-into-standalone-e-multi
delivered_commit:
approved_commit: 
review_round:
criteria_format: ids
depends_on: T-027-01
requires:
external_spec:
external_id:
created_at: 2026-12-10T14:15Z
---

# T-027-02 — finish su merge_into (standalone e multi-ramo) e comando task.sh backport

## Obiettivo
Adattare `finish` alla politica `merge_into` della spec (singolo ramo, `none`/standalone, multi-ramo come `release, develop`) e aggiungere `task.sh backport` + rilevazione in `board --json`.

## File toccati
- `tools/task.sh`
- `scaffold/common/tools/task.sh`
- `tests/test-spec-backport.sh`

## Criteri di accettazione
- [ ] AC-1: Con `merge_into: none` (`standalone`), `finish` chiude il task senza mergiare su `develop`; con singolo ramo integra su quel ramo; con più rami (es. `release, develop`) integra sul primo e marca il riallineamento pendente sui successivi.
- [ ] AC-2: `board --json` espone `base_branch`, `merge_into` e le decisioni `{"kind":"backport","spec":...,"target":...}` quando manca il riallineamento; `task.sh backport <SPEC|TASK>` riallinea il commit sul ramo secondario e chiude la decisione (fermandosi con errore chiaro in caso di conflitto).
- [ ] AC-3: `tools/task.sh` e `scaffold/common/tools/task.sh` identici byte per byte; `bash tests/test-spec-backport.sh`, `bash -n tools/task.sh` e `bash tools/task.sh check` passano.

## Note

## Log
- 2026-12-10T14:40Z — gentili76/pi@mac — claim (era todo)
- 2026-12-10T14:40Z — gentili76/pi@mac — preflight ok
