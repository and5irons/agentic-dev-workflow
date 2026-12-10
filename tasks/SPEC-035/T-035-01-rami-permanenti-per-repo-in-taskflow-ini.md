---
id: T-035-01
spec: SPEC-035
title: Rami permanenti per-repo in .taskflow, init-wizard e task.sh check
status: in-progress
owner: valerio-svg/pi@mac
claimed_at: 2026-12-10T17:02Z
branch: task/T-035-01-rami-permanenti-per-repo-in-taskflow-ini
delivered_commit:
approved_commit: 
review_round:
criteria_format: ids
depends_on:
level: forte
requires: git, python3
external_spec:
external_id:
created_at: 2026-12-10T16:52Z
---

# T-035-01 — Rami permanenti per-repo in .taskflow, init-wizard e task.sh check

## Obiettivo
Supportare la configurazione e la validazione dei rami permanenti per singolo repository fratello (`BRANCH_STORE_<repo>`, `BRANCH_RELEASE_<repo>`, `BRANCH_DEV_<repo>`, `HOTFIX_MERGE_INTO_<repo>`) in `.taskflow`, `init-wizard.sh` e `task.sh check`.

## File toccati
- `tools/task.sh` e `scaffold/common/tools/task.sh`
- `tools/init-wizard.sh` e `scaffold/common/tools/init-wizard.sh`
- `tests/test-hub-multirepo-branches.sh` *(nuovo, parte config/check/wizard)*

## Ambiente richiesto
- `git`: operazioni repository e test isolati.
- `python3`: esecuzione `init-wizard.sh`.

## Livello del modello
- `forte`: estende lo schema `.taskflow`, la validazione in `task.sh check` e il questionario `init-wizard.sh` garantendo retrocompatibilità.

## Criteri di accettazione
- [ ] AC-1: `task.sh check` accetta e valida `BRANCH_STORE_<repo>`, `BRANCH_RELEASE_<repo>`, `BRANCH_DEV_<repo>` e `HOTFIX_MERGE_INTO_<repo>` per i repo dichiarati in `REPOS`, rifiutando nomi di ramo non validi, duplicati o repo non dichiarati.
- [ ] AC-2: Helper in `task.sh` risolvono ciascuna chiave per `<repo>` con fallback ordinato alla chiave globale e a `BASE_BRANCH_<repo>` (retrocompatibilità completa se le chiavi `_<repo>` mancano).
- [ ] AC-3: `init-wizard.sh` supporta le chiavi `_<repo>` (interattivo e `--answers`) in modalità `hub-multi-repo` e le mostra nell'anteprima `--dry-run`.
- [ ] AC-4: Le copie in `tools/` e `scaffold/common/tools/` sono identiche; `bash tests/test.sh` e i nuovi test in `tests/test-hub-multirepo-branches.sh` passano.

## Note

## Log
- 2026-12-10T17:02Z — valerio-svg/pi@mac — claim (era todo)
- 2026-12-10T17:02Z — valerio-svg/pi@mac — preflight ok: git python3
