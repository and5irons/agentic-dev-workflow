---
id: T-041-01
spec: SPEC-041
title: REQUIRE_HUMAN_TEST, task.sh confirm-test, gate finish e stato in board --json
status: done
owner: andrea/worker-2@mac
claimed_at: 2026-12-11T16:06Z
branch: task/T-041-01-require-human-test-task-sh-confirm-test
delivered_commit: edb394965cc3827ab6196b4877c19e7174211b23
approved_commit: edb394965cc3827ab6196b4877c19e7174211b23
review_round: 1
criteria_format: ids
depends_on: T-039-01
level: forte
requires:
external_spec:
external_id:
created_at: 2026-12-11T14:27Z
review_mode: report
delivery_base: b0612dd92728516c995f7eee0ea4399cb5b4b6d0
review_report: reviews/T-041-01/round-1.json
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
- 2026-12-11T16:19Z — andrea/orchestratore@mac — deliver edb394965cc3827ab6196b4877c19e7174211b23 — owner andrea/worker-2@mac — test-human-test-gate.sh e test-board-json-v062.sh ok — persona=andrea — membro=n/d — modello=n/d
- 2026-12-11T16:20Z — andrea/orchestratore@mac — review approve edb394965cc3827ab6196b4877c19e7174211b23 — giro 1 — revisore andrea/revisore@mac — reviews/T-041-01/round-1.json — persona=andrea — membro=n/d — modello=n/d
- 2026-12-11T16:40Z — andrea/worker-2@mac — done
