---
id: T-038-02
spec: SPEC-038
title: Pulizia automatica worktree gitignored e branch dopo merge e backport
status: done
owner: andrea/worker-1@mac
claimed_at: 2026-12-11T15:18Z
branch: task/T-038-02-pulizia-automatica-worktree-gitignored-e
delivered_commit: c3f2cff575111dce4e11d84159e7aa27f99c4434
approved_commit: c3f2cff575111dce4e11d84159e7aa27f99c4434
review_round: 1
criteria_format: ids
depends_on: T-038-01
level: forte
requires:
external_spec:
external_id:
created_at: 2026-12-11T14:26Z
review_mode: report
delivery_base: fb94669cf3b9b65cdc53e17ef4e1295befa24510
review_report: reviews/T-038-02/round-1.json
---

# T-038-02 — Pulizia automatica worktree gitignored e branch dopo merge e backport

## Obiettivo
Garantire la rimozione automatica di TUTTE le worktree (anche con artefatti gitignored come `build/` o `local.properties`) e dei relativi branch locali/remoti al completamento di merge e backport.

## File toccati
- `tools/task.sh`
- `scaffold/common/tools/task.sh`
- `tests/test-worktree-branch-cleanup.sh` (nuovo)

## Ambiente richiesto
Solo git, bash e python3.

## Livello del modello
- `forte`.

## Criteri di accettazione
- [ ] AC-1: `_finish_remove_worktree()` verifica `git -C "$path" status --porcelain` (senza `--ignored`): se è vuoto (solo file ignorati da `.gitignore`), rimuove la worktree con `worktree remove --force`; se ci sono modifiche tracciate o file untracked non ignorati, la conserva.
- [ ] AC-2: Dopo `finish` (su ramo singolo e su target multi-ramo) e al completamento dell'ultimo backport via `task.sh backport`, la worktree del task e i branch locale e remoto vengono eliminati automaticamente (dopo verifica che il tip sia antenato del ramo integrato).
- [ ] AC-3: `task.sh prune-branches` ripulisce anche eventuali worktree pulite associate ai rami dei task `done` prima di eliminare i branch locali.
- [ ] AC-4: `tools/task.sh` e `scaffold/common/tools/task.sh` sono identici e `bash tests/test-worktree-branch-cleanup.sh` + `bash tools/task.sh check` passano.

## Note

## Log
- 2026-12-11T15:18Z — andrea/worker-1@mac — claim (era todo)
- 2026-12-11T15:18Z — andrea/worker-1@mac — preflight ok
- 2026-12-11T15:33Z — andrea/orchestratore@mac — deliver c3f2cff575111dce4e11d84159e7aa27f99c4434 — owner andrea/worker-1@mac — test-worktree-branch-cleanup.sh (55 ok) e test-prune-branches.sh (40 ok) ok — persona=andrea — membro=n/d — modello=n/d
- 2026-12-11T15:36Z — andrea/orchestratore@mac — review approve c3f2cff575111dce4e11d84159e7aa27f99c4434 — giro 1 — revisore andrea/revisore@mac — reviews/T-038-02/round-1.json — persona=andrea — membro=n/d — modello=n/d
- 2026-12-11T15:36Z — andrea/worker-1@mac — done
