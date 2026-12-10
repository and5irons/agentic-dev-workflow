---
id: T-023-01
spec: SPEC-023
title: Elimina branch locale e remoto al finish e aggiungi task.sh prune-branches
status: done
level: base
estimate: 15m
owner: andrea/sonnet@mac
claimed_at: 2026-12-10T13:57Z
branch: task/T-023-01-elimina-branch-locale-e-remoto-al-finish
delivered_commit: da87f0fcb462fe40a6378ae5a99ac05409ee0393
approved_commit: da87f0fcb462fe40a6378ae5a99ac05409ee0393
review_round: 1
criteria_format: ids
depends_on: T-022-01
requires:
external_spec:
external_id:
created_at: 2026-12-10T11:00Z
review_mode: report
delivery_base: ef57e7fc9ef19932d1d3be7e6d7b689317339237
review_report: reviews/T-023-01/round-1.json
---

# T-023-01 — Elimina branch locale e remoto al finish e aggiungi task.sh prune-branches

## Obiettivo
Eliminare automaticamente branch locale e remoto del task al completamento di `finish` (e al `sync` di una PR unita) e aggiungere `tools/task.sh prune-branches [--dry-run]` per ripulire in sicurezza i rami dei task già `done` e mergiati.

## File toccati
Atomico: 1–2 file applicativi logici (≤ 10–15 min), disgiunti dagli altri task paralleli; test nuovi in file dedicati.
- `tools/task.sh`
- `scaffold/common/tools/task.sh`
- `tests/test-prune-branches.sh`

## Criteri di accettazione
- [ ] AC-1: `task.sh finish T-NNN-NN` (dopo l'integrazione riuscita su `$BASE_BRANCH` o sul repo fratello) elimina il branch locale del task (`git branch -d`) e, se `PUSH=1`, anche il branch remoto su `$REMOTE` (senza fallire se già rimosso).
- [ ] AC-2: `task.sh prune-branches [--dry-run]` elimina solo i branch locali/remoti associati a task `done` il cui tip è già antenato del ramo di integrazione; con `--dry-run` stampa l'elenco senza cancellare nulla; non tocca mai branch di task non `done` o non mergiati.
- [ ] AC-3: `tools/task.sh` e `scaffold/common/tools/task.sh` identici; `bash tests/test-prune-branches.sh`, `bash -n tools/task.sh` e `bash tools/task.sh check` passano.

## Note

## Log
- 2026-12-10T13:57Z — andrea/sonnet@mac — claim (era todo)
- 2026-12-10T13:57Z — andrea/sonnet@mac — preflight ok
- 2026-12-10T14:31Z — andrea/orchestratore@mac — deliver da87f0fcb462fe40a6378ae5a99ac05409ee0393 — owner andrea/sonnet@mac — pulizia automatica branch locale/remoto al finish + task.sh prune-branches [--dry-run]; 40/40 test-prune-branches + check ok — persona=andrea — membro=n/d — modello=github-copilot/claude-sonnet-5.5
- 2026-12-10T14:36Z — andrea/orchestratore@mac — review approve da87f0fcb462fe40a6378ae5a99ac05409ee0393 — giro 1 — revisore andrea/codex@mac — reviews/T-023-01/round-1.json — persona=andrea — membro=n/d — modello=github-copilot/gpt-5.3-codex
- 2026-12-10T14:36Z — andrea/sonnet@mac — done
