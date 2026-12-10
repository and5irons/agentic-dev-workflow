---
id: T-015-03
spec: SPEC-015
title: Hub con repository fratelli: REPOS, campo repo e worktree
status: in-progress
owner: andrea/opus@mac
claimed_at: 2026-12-10T09:08Z
branch: task/T-015-03-hub-con-repository-fratelli-repos-campo
depends_on: T-015-02
level: forte
requires:
created_at: 2026-12-09T07:57Z
approved_commit: 
---

# T-015-03 — Hub con repository fratelli: REPOS, campo repo e worktree

## Obiettivo
Un hub dichiara i repository fratelli e i task vi aprono la worktree.

## File toccati
- `scaffold/common/tools/task.sh`
- `tools/task.sh`
- `tests/test.sh`

## Criteri di accettazione
- [ ] AC-1: `REPOS` in `.taskflow` (nome=percorso o URL) e `repo:` nei task; senza `REPOS` tutto resta come oggi (suite invariata).
- [ ] AC-2: `worktree` di un task con `repo: mobile` apre il checkout del repo fratello sul ramo del task, clonandolo se manca, nella cartella dedicata; preflight e sonde girano lì (test con due repo locali).
- [ ] AC-3: `check` rifiuta un `repo:` non dichiarato e segnala task senza `repo:` in un hub con `REPOS` quando la spec non indica l'hub come destinazione (test).
- [ ] AC-4: `BASE_BRANCH_<nome>` e `FINISH_MODE_<nome>` per repo sono letti e validati (test).
- [ ] AC-5: Build e test passano, nessuna regressione

## Note

## Log
- 2026-12-10T09:08Z — andrea/opus@mac — claim (era todo)
- 2026-12-10T09:09Z — andrea/opus@mac — preflight ok
