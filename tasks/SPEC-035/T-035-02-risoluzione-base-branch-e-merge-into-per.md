---
id: T-035-02
spec: SPEC-035
title: Risoluzione base_branch e merge_into per-task da spec_type e repo
status: done
owner: valerio-svg/pi@mac
claimed_at: 2026-12-10T17:50Z
branch: task/T-035-02-risoluzione-base-branch-e-merge-into-per
delivered_commit: 763605c85162b1f40dca2b53acc22605cd56840d
approved_commit: 763605c85162b1f40dca2b53acc22605cd56840d
review_round: 1
criteria_format: ids
depends_on: T-035-01
level: forte
requires: git
external_spec:
external_id:
created_at: 2026-12-10T16:52Z
review_mode: report
delivery_base: 4557143e9668549942cd3b605bdbbc661253838c
review_report: reviews/T-035-02/round-1.json
---

# T-035-02 — Risoluzione base_branch e merge_into per-task da spec_type e repo

## Obiettivo
Permettere a una singola macro-spec su hub di coordinare task su repo fratelli con flussi branch distinti, risolvendo `base_branch` e `merge_into` per singolo task (da `spec_type` + config del `repo:`, con override esplicito nel front matter del task).

## File toccati
- `tools/task.sh` e `scaffold/common/tools/task.sh`
- `tests/test-hub-multirepo-branches.sh` *(estensione per worktree/deliver/review/finish multi-repo)*

## Ambiente richiesto
- `git`: test con hub e due repo fratelli locali.

## Livello del modello
- `forte`: interviene sul cuore della risoluzione branch (`worktree`, `deliver`, `review`, `finish`, `check`, `board --json`) senza rompere i flussi mono-repo e `protected-pr`.

## Criteri di accettazione
- [ ] AC-1: `task.sh check` valida i campi opzionali `base_branch:` e `merge_into:` nel front matter dei task con le stesse regole di sicurezza delle spec.
- [ ] AC-2: Per un task con `repo: <r>` senza override espliciti, `task.sh` deriva automaticamente `base_branch` e `merge_into` da `spec_type` della spec e dalle chiavi `_<r>` (es. `hotfix` → `BRANCH_RELEASE_<r>` e `HOTFIX_MERGE_INTO_<r>`; `standard` → `BRANCH_DEV_<r>`).
- [ ] AC-3: In una singola `SPEC` (`spec_type: hotfix`) con due task su due repo fratelli diversi, `worktree` stacca ciascuna worktree dal proprio `BRANCH_RELEASE_<repo>` e `finish` integra nel rispettivo ramo primario popolando `backport_pending` con i rami secondari del singolo repo.
- [ ] AC-4: `tools/task.sh` e `scaffold/common/tools/task.sh` restano identici; `bash tests/test.sh` e `tests/test-hub-multirepo-branches.sh` passano.

## Note

## Log
- 2026-12-10T17:50Z — valerio-svg/pi@mac — claim (era todo)
- 2026-12-10T17:50Z — valerio-svg/pi@mac — preflight ok: git
- 2026-12-10T18:02Z — valerio-svg/pi@mac — deliver 763605c85162b1f40dca2b53acc22605cd56840d — owner valerio-svg/pi@mac — test-hub-multirepo-branches.sh ok, test-init-wizard.sh ok, test-spec-branches.sh ok, task.sh check ok, cmp ok — persona=valerio-svg — membro=n/d — modello=n/d
- 2026-12-10T18:04Z — valerio-svg/opus-reviewer@mac — review approve 763605c85162b1f40dca2b53acc22605cd56840d — giro 1 — revisore valerio-svg/opus-reviewer@mac — reviews/T-035-02/round-1.json — persona=valerio-svg — membro=n/d — modello=n/d
- 2026-12-10T18:04Z — valerio-svg/pi@mac — done
