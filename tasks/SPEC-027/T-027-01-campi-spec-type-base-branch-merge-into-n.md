---
id: T-027-01
spec: SPEC-027
title: Campi spec_type/base_branch/merge_into, new-spec --wizard e worktree su base_branch
status: in-progress
level: forte
estimate: 35m
owner: gentili76/pi@mac
claimed_at: 2026-12-10T14:30Z
branch: task/T-027-01-campi-spec-type-base-branch-merge-into-n
delivered_commit:
approved_commit: 
review_round:
criteria_format: ids
depends_on:
requires:
external_spec:
external_id:
created_at: 2026-12-10T14:15Z
---

# T-027-01 — Campi spec_type/base_branch/merge_into, new-spec --wizard e worktree su base_branch

## Obiettivo
Introdurre nelle spec i campi opzionali `spec_type:`, `base_branch:` e `merge_into:`, aggiungerli a `new-spec` (flag + `--wizard`), validarli in `check` e far partire `worktree` dal `base_branch` della spec.

## File toccati
- `tools/task.sh`
- `scaffold/common/tools/task.sh`
- `tests/test-spec-branches.sh`

## Criteri di accettazione
- [ ] AC-1: `new-spec "Titolo" [--type standard|hotfix|standalone|custom] [--base <ramo>] [--merge-into <rami|none>] [--wizard]` scrive i campi nel front matter (senza opzioni mantiene il default retrocompatibile); `check` valida `spec_type` e i nomi dei rami.
- [ ] AC-2: `task.sh worktree` di un task appartenente a una spec con `base_branch` esplicito crea il ramo del task a partire da quel ramo (invece di `BASE_BRANCH`), sia in mono-repo sia su repo fratello.
- [ ] AC-3: `tools/task.sh` e `scaffold/common/tools/task.sh` identici byte per byte; `bash tests/test-spec-branches.sh`, `bash -n tools/task.sh` e `bash tools/task.sh check` passano.

## Note

## Log
- 2026-12-10T14:30Z — gentili76/pi@mac — claim (era todo)
- 2026-12-10T14:30Z — gentili76/pi@mac — preflight ok
