---
id: T-017-04
spec: SPEC-017
title: Hook opzionale post-worktree.sh alla creazione della worktree
status: done
level: base
owner: luca/claude@mac
claimed_at: 2026-12-10T10:11Z
branch: task/T-017-04-hook-opzionale-post-worktree-sh-alla-cre
depends_on:
created_at: 2026-12-10T08:12Z
approved_commit: f955e15a9301951d5ba396f4c3d501dd9071cbb4
review_mode: report
delivered_commit: f955e15a9301951d5ba396f4c3d501dd9071cbb4
delivery_base: b59c7be9d6f31d6443624189c17b2a1f303748dc
review_round: 1
review_report: reviews/T-017-04/round-1.json
---

# T-017-04 — Hook opzionale post-worktree.sh alla creazione della worktree

## Obiettivo
Eseguire automaticamente un hook locale opzionale `tools/hooks.local/post-worktree.sh` alla creazione di una worktree con `task.sh worktree`, per inizializzare file locali gitignored (es. `local.properties`) o codegen di progetto.

## File toccati
- `tools/task.sh`
- `scaffold/common/tools/task.sh`
- `tests/test-post-worktree.sh`

## Criteri di accettazione
- [ ] AC-1: Dopo `git worktree add`, `task.sh worktree` verifica se `tools/hooks.local/post-worktree.sh` esiste ed è eseguibile nel clone principale; se sì, lo esegue passando `<root_clone_principale>` e `<percorso_worktree>` (e `TASKFLOW_TASK_ID=<id>`).
- [ ] AC-2: Se `tools/hooks.local/post-worktree.sh` non esiste, `task.sh worktree` procede normalmente senza errori; se esiste e fallisce (exit ≠ 0), `task.sh worktree` fallisce con un messaggio chiaro che indica l'hook.
- [ ] AC-3: `tools/task.sh` e `scaffold/common/tools/task.sh` sono identici; `bash tests/test-post-worktree.sh` verifica assenza hook, esecuzione con argomenti e fallimento; `bash tools/task.sh check` passa.

## Note
Tocca la sezione `worktree` di `tools/task.sh`. Test isolati in `tests/test-post-worktree.sh`.

## Log
- 2026-12-10T10:11Z — luca/claude@mac — claim (era todo)
- 2026-12-10T10:11Z — luca/claude@mac — preflight ok
- 2026-12-10T10:18Z — luca/orchestratore@mac — deliver f955e15a9301951d5ba396f4c3d501dd9071cbb4 — owner luca/claude@mac — hook post-worktree locale e facoltativo; suite 687 ok — persona=luca — membro=n/d — modello=n/d
- 2026-12-10T10:23Z — luca/orchestratore@mac — review approve f955e15a9301951d5ba396f4c3d501dd9071cbb4 — giro 1 — revisore revisore/claude@mac — reviews/T-017-04/round-1.json — persona=revisore — membro=n/d — modello=n/d
- 2026-12-10T10:55Z — luca/claude@mac — done
