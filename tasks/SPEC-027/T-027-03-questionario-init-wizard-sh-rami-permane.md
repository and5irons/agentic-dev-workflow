---
id: T-027-03
spec: SPEC-027
title: Questionario init-wizard.sh: rami permanenti e politica fix release -> develop
status: done
level: base
estimate: 20m
owner: andrea/sonnet@mac
claimed_at: 2026-12-10T14:45Z
branch: task/T-027-03-questionario-init-wizard-sh-rami-permane
delivered_commit: 06f7d0cea515464087bc02f5d0b09dbf2dc4d394
approved_commit: 06f7d0cea515464087bc02f5d0b09dbf2dc4d394
review_round: 1
criteria_format: ids
depends_on: T-027-01
requires:
external_spec:
external_id:
created_at: 2026-12-10T14:15Z
review_mode: report
delivery_base: 4f0afcd0723cb8a10da04fc7f30cfbeedfea4754
review_report: reviews/T-027-03/round-1.json
---

# T-027-03 — Questionario init-wizard.sh: rami permanenti e politica fix release -> develop

## Obiettivo
Estendere il questionario `tools/init-wizard.sh` con la configurazione dei rami permanenti del progetto (`dev`/`release`/`store`) e la politica di default per i fix di collaudo (`release -> release, develop`).

## File toccati
- `tools/init-wizard.sh`
- `scaffold/common/tools/init-wizard.sh`
- `tests/test-init-wizard.sh`

## Criteri di accettazione
- [ ] AC-1: `tools/init-wizard.sh` chiede i rami permanenti (es. `develop`, `release`, `master`/`main`, opzionali) e la politica di default per i fix (`release -> release, develop` o solo ramo singolo), salvandoli in `.taskflow` e supportandoli via `--answers` e `--dry-run`.
- [ ] AC-2: `tools/init-wizard.sh` e `scaffold/common/tools/init-wizard.sh` sono identici byte per byte.
- [ ] AC-3: `bash -n tools/init-wizard.sh`, `bash tests/test-init-wizard.sh` e `bash tools/task.sh check` passano.

## Note

## Log
- 2026-12-10T14:45Z — andrea/sonnet@mac — claim (era todo)
- 2026-12-10T14:45Z — andrea/sonnet@mac — preflight ok
- 2026-12-10T14:47Z — andrea/orchestratore@mac — deliver 06f7d0cea515464087bc02f5d0b09dbf2dc4d394 — owner andrea/sonnet@mac — init-wizard.sh: rami permanenti BRANCH_DEV/RELEASE/STORE + HOTFIX_MERGE_INTO; test-init-wizard + check ok — persona=andrea — membro=n/d — modello=github-copilot/claude-sonnet-5.5
- 2026-12-10T14:50Z — andrea/orchestratore@mac — review approve 06f7d0cea515464087bc02f5d0b09dbf2dc4d394 — giro 1 — revisore andrea/codex@mac — reviews/T-027-03/round-1.json — persona=andrea — membro=n/d — modello=github-copilot/gpt-5.3-codex
- 2026-12-10T14:51Z — andrea/sonnet@mac — done
