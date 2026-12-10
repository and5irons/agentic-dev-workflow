---
id: T-035-01
spec: SPEC-035
title: Rami permanenti per-repo in .taskflow, init-wizard e task.sh check
status: done
owner: valerio-svg/pi@mac
claimed_at: 2026-12-10T17:33Z
branch: task/T-035-01-rami-permanenti-per-repo-in-taskflow-ini
delivered_commit: 2c1d162c770e42e9a7dbb79b7727312a81106307
approved_commit: 2c1d162c770e42e9a7dbb79b7727312a81106307
review_round: 3
criteria_format: ids
depends_on:
level: forte
requires: git, python3
external_spec:
external_id:
created_at: 2026-12-10T16:52Z
review_mode: report
delivery_base: 3375510d8d065877281a0fd9580ab70f01f130f2
review_report: reviews/T-035-01/round-3.json
authorized_review_round: 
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
- 2026-12-10T17:13Z — valerio-svg/pi@mac — deliver 8dc0c5d5fc496c9f0c0b8c4fccd189ec2544c5c3 — owner valerio-svg/pi@mac — test-hub-multirepo-branches.sh ok, test-init-wizard.sh ok, test-spec-branches.sh ok, task.sh check ok — persona=valerio-svg — membro=n/d — modello=n/d
- 2026-12-10T17:21Z — valerio-svg/opus-reviewer@mac — review changes 8dc0c5d5fc496c9f0c0b8c4fccd189ec2544c5c3 — giro 1 — revisore valerio-svg/opus-reviewer@mac — reviews/T-035-01/round-1.json — persona=valerio-svg — membro=n/d — modello=n/d
- 2026-12-10T17:21Z — valerio-svg/pi@mac — claim (era changes-requested)
- 2026-12-10T17:24Z — valerio-svg/pi@mac — deliver 2c1d162c770e42e9a7dbb79b7727312a81106307 — owner valerio-svg/pi@mac — test-hub-multirepo-branches.sh ok, test-init-wizard.sh ok, test-spec-branches.sh ok, task.sh check ok, cmp ok — persona=valerio-svg — membro=n/d — modello=n/d
- 2026-12-10T17:26Z — valerio-svg/opus-reviewer@mac — review changes 2c1d162c770e42e9a7dbb79b7727312a81106307 — giro 2 — revisore valerio-svg/opus-reviewer@mac — reviews/T-035-01/round-2.json — persona=valerio-svg — membro=n/d — modello=n/d
- 2026-12-10T17:26Z — valerio-svg/opus-reviewer@mac — escalation: serve una decisione umana per un nuovo giro
- 2026-12-10T17:33Z — valerio-svg@mac — decisione umana: autorizzato giro 3 — Autorizzato giro 3: confronto tests/test.sh base (3375510d) vs SHA per verificare assenza di regressioni su AC-4
- 2026-12-10T17:33Z — valerio-svg/pi@mac — claim (era changes-requested)
- 2026-12-10T17:44Z — valerio-svg/pi@mac — deliver 2c1d162c770e42e9a7dbb79b7727312a81106307 — owner valerio-svg/pi@mac — Confronto tests/test.sh 3375510d vs 2c1d162c: diff FAIL lines IDENTICI (zero regressioni); test-hub-multirepo-branches.sh, test-init-wizard.sh, test-spec-branches.sh, task.sh check e cmp tutti OK — persona=valerio-svg — membro=n/d — modello=n/d
- 2026-12-10T17:45Z — valerio-svg/opus-reviewer@mac — review approve 2c1d162c770e42e9a7dbb79b7727312a81106307 — giro 3 — revisore valerio-svg/opus-reviewer@mac — reviews/T-035-01/round-3.json — persona=valerio-svg — membro=n/d — modello=n/d
- 2026-12-10T17:48Z — valerio-svg/pi@mac — done
