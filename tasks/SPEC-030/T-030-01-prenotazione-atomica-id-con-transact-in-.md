---
id: T-030-01
spec: SPEC-030
title: Prenotazione atomica ID con transact in new-spec/new-task e check ID duplicati
status: in-progress
level: base
estimate: 20m
owner: andrea/sonnet2@mac
claimed_at: 2026-12-10T15:35Z
branch: task/T-030-01-prenotazione-atomica-id-con-transact-in
delivered_commit:
approved_commit: 
review_round:
criteria_format: ids
depends_on: T-029-01
requires:
external_spec:
external_id:
created_at: 2026-12-10T15:21Z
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
