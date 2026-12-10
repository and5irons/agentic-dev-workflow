---
id: SPEC-023
title: Pulizia automatica branch al finish e comando prune-branches
status: frozen
author: andrea/orchestratore@mac
created_at: 2026-12-10T11:00Z
frozen_at: 2026-12-10T11:01Z
amends:
target: corrente
lane_branch:
---

# SPEC-023 — Pulizia automatica branch al finish e comando prune-branches

Origine: in modalità agentica `finish` rimuove la worktree ma lascia sia il branch locale sia il branch remoto `task/...`, accumulando decine di rami già integrati. Serve la rimozione automatica alla chiusura del task più un comando sicuro per pulire eventuali rami storici già `done` e mergiati.

## 1. Requisito funzionale

- **RF-1 · Pulizia automatica al `finish`.** Quando `task.sh finish T-NNN-NN` integra un task su `$BASE_BRANCH` (o sul ramo base del repo fratello in modalità `merge`), dopo la rimozione della worktree elimina automaticamente il branch locale del task (`git branch -d`, mai `-D` se non integrato) e, con `PUSH=1`, elimina anche il branch remoto (`git push "$REMOTE" --delete <branch>`), senza fallire se il branch è già assente.
- **RF-2 · Comando `task.sh prune-branches [--dry-run]`.** Un nuovo comando sicuro ispeziona i rami dei task marcati `done` il cui commit è già antenato del ramo di integrazione (`git merge-base --is-ancestor`), elenca ed elimina rami locali e remoti residui (con `--dry-run` solo anteprima). Non tocca mai rami di task non `done` né rami non mergiati.

## 2. Struttura
- `tools/task.sh`, `scaffold/common/tools/task.sh`: eliminazione branch locale/remoto in `cmd_finish` (e `integration_sync` quando una PR è unita) + comando `prune-branches`.
- `tests/test-prune-branches.sh`: test isolato per `finish` e `prune-branches` (incluso `--dry-run` e protezione dei rami non mergiati o non `done`).

## 3. Impatto sul codice
| Area / file | Nuovo / Modifica | Note |
|---|---|---|
| `tools/task.sh`, `scaffold/common/tools/task.sh` | Modifica | Pulizia branch al `finish` + comando `prune-branches` |
| `tests/test-prune-branches.sh` | Nuovo | Test isolato |

## 4. Fuori scopo
- Eliminazione di rami non collegati ai task (es. `release/*`, `develop`, `main`).

## 5. Task
| Task | Titolo | Livello | Stima | Dipende da |
|---|---|---|---|---|
| T-023-01 | Elimina branch locale e remoto al finish e aggiungi task.sh prune-branches | base | 15m | T-022-01 |
