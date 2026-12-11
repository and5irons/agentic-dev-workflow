---
id: T-041-01
spec: SPEC-041
title: REQUIRE_HUMAN_TEST, task.sh confirm-test, gate finish e stato in board --json
status: in-progress
owner: andrea/worker-2@mac
claimed_at: 2026-12-11T16:06Z
branch: task/T-041-01-require-human-test-task-sh-confirm-test
delivered_commit:
approved_commit: 
review_round:
criteria_format: ids
depends_on: T-039-01
level: forte
requires:
external_spec:
external_id:
created_at: 2026-12-11T14:27Z
---

# T-041-01 — REQUIRE_HUMAN_TEST, task.sh confirm-test, gate finish e stato in board --json

## Obiettivo
Implementare `REQUIRE_HUMAN_TEST=1`, il comando `task.sh confirm-test`, il blocco in `cmd_finish` (con `--skip-human-test "motivo"`) e la decisione `confirm_test` in `board --json`.

## File toccati
- `tools/task.sh`
- `scaffold/common/tools/task.sh`
- `tests/test-human-test-gate.sh` (nuovo)

## Ambiente richiesto
Solo git, bash e python3.

## Livello del modello
- `forte`.

## Criteri di accettazione
- [ ] AC-1: `.taskflow` supporta `REQUIRE_HUMAN_TEST=0|1` (default `0`). Quando `REQUIRE_HUMAN_TEST=1`, `task.sh finish` su un task approvato fallisce se `manual_test_commit` non coincide con `approved_commit`, salvo `--skip-human-test "<motivo>"` (registrato nel log).
- [ ] AC-2: `task.sh confirm-test <task> [nota]` verifica che il task sia approvato, registra `manual_test_commit`, `manual_test_by`, `manual_test_at` nel frontmatter e nel log del task (via `transact`).
- [ ] AC-3: `task.sh board --json` espone una decisione `confirm_test` per i task approvati che attendono conferma test manuale quando `REQUIRE_HUMAN_TEST=1`.
- [ ] AC-4: `tools/task.sh` e `scaffold/common/tools/task.sh` sono identici e `bash tests/test-human-test-gate.sh` + `bash tools/task.sh check` passano.

## Note

## Log
- 2026-12-11T16:06Z — andrea/worker-2@mac — claim (era todo)
- 2026-12-11T16:06Z — andrea/worker-2@mac — preflight ok
