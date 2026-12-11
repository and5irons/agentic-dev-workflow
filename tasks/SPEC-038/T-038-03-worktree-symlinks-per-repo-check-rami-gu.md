---
id: T-038-03
spec: SPEC-038
title: WORKTREE_SYMLINKS per-repo, check rami guidato e install-hooks --append
status: done
owner: andrea/worker-1@mac
claimed_at: 2026-12-11T15:37Z
branch: task/T-038-03-worktree-symlinks-per-repo-check-rami-gu
delivered_commit: 57fe70dbd74ce98dd137e0f40082e810b4c6efea
approved_commit: 57fe70dbd74ce98dd137e0f40082e810b4c6efea
review_round: 1
criteria_format: ids
depends_on: T-038-02
level: forte
requires:
external_spec:
external_id:
created_at: 2026-12-11T14:26Z
review_mode: report
delivery_base: 4f0d8dc2de2da0bb7f99268a0c45b9782b5fc726
review_report: reviews/T-038-03/round-1.json
---

# T-038-03 — WORKTREE_SYMLINKS per-repo, check rami guidato e install-hooks --append

## Obiettivo
Supportare `WORKTREE_SYMLINKS` / `WORKTREE_SYMLINKS_<repo>` alla creazione worktree, aggiungere `install-hooks --append` per `.githooks` esistenti e rendere esplicito il check/override dei rami per-repo in macro-specifiche multi-repo.

## File toccati
- `tools/task.sh`
- `scaffold/common/tools/task.sh`
- `tests/test-worktree-symlinks-and-hooks.sh` (nuovo)

## Ambiente richiesto
Solo git, bash e python3.

## Livello del modello
- `forte`.

## Criteri di accettazione
- [ ] AC-1: `cmd_worktree()` legge `WORKTREE_SYMLINKS_<repo>` (o `WORKTREE_SYMLINKS`) da `.taskflow` e crea symlink relativi/sicuri dal checkout principale del repo alla nuova worktree per i file esistenti, prima di eseguire l'eventuale `post-worktree.sh`.
- [ ] AC-2: `task.sh install-hooks --append` quando `core.hooksPath` punta a una directory esistente (es. `.githooks`) accoda in modo idempotente `bash tools/hooks/pre-commit || exit $?` al `pre-commit` esistente (rendendolo eseguibile) senza sovrascrivere gli hook del progetto.
- [ ] AC-3: In modalità hub multi-repo, `cmd_worktree()` / `cmd_claim()` segnala chiaramente il ramo base/destinazione risolto per il repo del task e, se un repo di una macro-spec hotfix non ha `BRANCH_RELEASE_<repo>` configurato, guida all'override esplicito senza richiedere una spec separata.
- [ ] AC-4: `tools/task.sh` e `scaffold/common/tools/task.sh` sono identici e `bash tests/test-worktree-symlinks-and-hooks.sh` + `bash tools/task.sh check` passano.

## Note

## Log
- 2026-12-11T15:37Z — andrea/worker-1@mac — claim (era todo)
- 2026-12-11T15:37Z — andrea/worker-1@mac — preflight ok
- 2026-12-11T15:48Z — andrea/orchestratore@mac — deliver 57fe70dbd74ce98dd137e0f40082e810b4c6efea — owner andrea/worker-1@mac — test-worktree-symlinks-and-hooks.sh (47 ok, 0 falliti) ok — persona=andrea — membro=n/d — modello=n/d
- 2026-12-11T15:48Z — andrea/orchestratore@mac — review approve 57fe70dbd74ce98dd137e0f40082e810b4c6efea — giro 1 — revisore andrea/revisore@mac — reviews/T-038-03/round-1.json — persona=andrea — membro=n/d — modello=n/d
- 2026-12-11T15:48Z — andrea/worker-1@mac — done
