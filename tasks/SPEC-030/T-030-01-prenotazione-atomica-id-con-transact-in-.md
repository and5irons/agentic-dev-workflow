---
id: T-030-01
spec: SPEC-030
title: Prenotazione atomica ID con transact in new-spec/new-task e check ID duplicati
status: done
level: base
estimate: 20m
owner: andrea/sonnet2@mac
claimed_at: 2026-12-10T15:35Z
branch: task/T-030-01-prenotazione-atomica-id-con-transact-in
delivered_commit: 2dd10e4d3c87168a33b438c1d28df3f3e2c7ea6d
approved_commit: 2dd10e4d3c87168a33b438c1d28df3f3e2c7ea6d
review_round: 1
criteria_format: ids
depends_on: T-029-01
requires:
external_spec:
external_id:
created_at: 2026-12-10T15:21Z
review_mode: report
delivery_base: b77eb1115a7048c0ca00342d1e45536cab689561
review_report: reviews/T-030-01/round-1.json
---

# T-030-01 — Prenotazione atomica ID con transact in new-spec/new-task e check ID duplicati

## Obiettivo
Rendere `new-spec` e `new-task` prenotabili atomicamente sul remoto via `transact` (quando `PUSH=1`) per evitare collisioni di ID tra colleghi in parallelo, e far fallire `task.sh check` in presenza di ID `SPEC-NNN` o `T-NNN-NN` duplicati.

## File toccati
- `tools/task.sh`
- `scaffold/common/tools/task.sh`
- `tests/test-atomic-spec-id.sh`

## Criteri di accettazione
- [ ] AC-1: Con `PUSH=1`, `new-spec` e `new-task` usano `transact` (pull → calcolo ID libero → creazione stub → commit `[skip ci]` → push con retry su rifiuto): due cloni concorrenti ottengono ID distinti (`SPEC-001` e `SPEC-002`, `T-001-01` e `T-001-02`) senza sovrascriversi né collidere; con `PUSH=0` resta locale senza push.
- [ ] AC-2: `task.sh check` fallisce con errore esplicito se due file in `specs/` hanno lo stesso `id:` (`SPEC-NNN`) o due file in `tasks/` hanno lo stesso `id:` (`T-NNN-NN`).
- [ ] AC-3: `tools/task.sh` e `scaffold/common/tools/task.sh` identici byte per byte; `bash -n tools/task.sh`, `bash tests/test-atomic-spec-id.sh` e `bash tools/task.sh check` passano.

## Note

## Log
- 2026-12-10T15:35Z — andrea/sonnet2@mac — claim (era todo)
- 2026-12-10T15:35Z — andrea/sonnet2@mac — preflight ok
- 2026-12-10T16:07Z — andrea/orchestratore@mac — deliver 2dd10e4d3c87168a33b438c1d28df3f3e2c7ea6d — owner andrea/sonnet2@mac — prenotazione atomica ID via transact in new-spec/new-task + blocco duplicati in check; 23/23 test-atomic-spec-id + check ok — persona=andrea — membro=n/d — modello=github-copilot/claude-sonnet-5.5
- 2026-12-10T16:09Z — andrea/orchestratore@mac — review approve 2dd10e4d3c87168a33b438c1d28df3f3e2c7ea6d — giro 1 — revisore andrea/codex@mac — reviews/T-030-01/round-1.json — persona=andrea — membro=n/d — modello=github-copilot/gpt-5.3-codex
- 2026-12-10T16:10Z — andrea/sonnet2@mac — done
