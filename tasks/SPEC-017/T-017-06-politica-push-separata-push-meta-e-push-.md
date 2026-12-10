---
id: T-017-06
spec: SPEC-017
title: Politica push separata PUSH_META e PUSH_CODE
status: done
level: forte
owner: valerio/claude@mac
claimed_at: 2026-12-10T11:30Z
branch: task/T-017-06-politica-push-separata-push-meta-e-push
depends_on:
created_at: 2026-12-10T08:12Z
approved_commit: a373bf5edfba9b965971df9ffd073d7a620352f9
review_mode: report
delivered_commit: a373bf5edfba9b965971df9ffd073d7a620352f9
delivery_base: 2dd962b78a86c7f307b1c53e206db468f35f514e
review_round: 1
review_report: reviews/T-017-06/round-1.json
---

# T-017-06 — Politica push separata PUSH_META e PUSH_CODE

## Obiettivo
Separare in `.taskflow` e `tools/task.sh` la politica di push dei metadati di coordinamento (`PUSH_META`) dal push del codice (`PUSH_CODE`), mantenendo piena retrocompatibilità con `PUSH=0|1`.

## File toccati
- `tools/task.sh`
- `scaffold/common/tools/task.sh`
- `scaffold/common/.taskflow`
- `tests/test-push-policy.sh`

## Criteri di accettazione
- [ ] AC-1: `.taskflow` supporta `PUSH_META=0|1` e `PUSH_CODE=0|1`; se omessi o vuoti, entrambi ereditano il valore di `PUSH` (retrocompatibilità 100%). `scaffold/common/.taskflow` documenta entrambi i parametri.
- [ ] AC-2: Con `PUSH_META=1` e `PUSH_CODE=0`, i comandi di coordinamento (`freeze`, `claim`, `pause` metadati, `review`, `deliver`) pushano sul remoto, mentre `submit` e il push del codice in `finish` non pushano e stampano un messaggio chiaro che il push del codice è disabilitato (`PUSH_CODE=0`).
- [ ] AC-3: `tools/task.sh` e `scaffold/common/tools/task.sh` sono identici; `bash tests/test-push-policy.sh` verifica retrocompatibilità `PUSH=0|1` e combinazione `PUSH_META=1 PUSH_CODE=0`; `bash tools/task.sh check` passa.

## Note
Test isolati in `tests/test-push-policy.sh`.

## Log
- 2026-12-10T11:30Z — valerio/claude@mac — claim (era todo)
- 2026-12-10T11:30Z — valerio/claude@mac — preflight ok
- 2026-12-10T11:43Z — valerio/claude@mac — deliver a373bf5edfba9b965971df9ffd073d7a620352f9 — owner valerio/claude@mac — Implementata politica push separata PUSH_META/PUSH_CODE con retrocompatibilità PUSH=0|1, documentazione in scaffold/common/.taskflow, suite tests/test-push-policy.sh (20 ok, 0 fail), check e test-herdr/ignore-branches/block-checks verdi. — persona=valerio — membro=n/d — modello=n/d
- 2026-12-10T11:43Z — valerio/revisore@mac — review approve a373bf5edfba9b965971df9ffd073d7a620352f9 — giro 1 — revisore valerio/revisore@mac — reviews/T-017-06/round-1.json — persona=valerio — membro=n/d — modello=n/d
- 2026-12-10T11:43Z — valerio/claude@mac — done
