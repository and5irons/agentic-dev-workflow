---
id: T-015-03
spec: SPEC-015
title: Hub con repository fratelli: REPOS, campo repo e worktree
status: done
owner: andrea/opus@mac
claimed_at: 2026-12-10T09:08Z
branch: task/T-015-03-hub-con-repository-fratelli-repos-campo
depends_on: T-015-02
level: forte
requires:
created_at: 2026-12-09T07:57Z
approved_commit: a68d4d14557e140cc1fbd890250ed2d93df03780
review_mode: report
delivered_commit: a68d4d14557e140cc1fbd890250ed2d93df03780
delivery_base: f9de5f62fc93826e353ac5cfcb4687fdfc0a2889
review_round: 1
review_report: reviews/T-015-03/round-1.json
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
- 2026-12-10T09:28Z — andrea/orchestratore@mac — deliver a68d4d14557e140cc1fbd890250ed2d93df03780 — owner andrea/opus@mac — REPOS + repo: + worktree/preflight su repo fratello + BASE_BRANCH_<n>/FINISH_MODE_<n>; 6/6 nuovi test + regressioni mirate ok — persona=andrea — membro=n/d — modello=github-copilot/claude-opus-5.5
- 2026-12-10T09:33Z — andrea/orchestratore@mac — review approve a68d4d14557e140cc1fbd890250ed2d93df03780 — giro 1 — revisore andrea/codex@mac — reviews/T-015-03/round-1.json — persona=andrea — membro=n/d — modello=github-copilot/gpt-5.3-codex
- 2026-12-10T09:33Z — andrea/opus@mac — done
