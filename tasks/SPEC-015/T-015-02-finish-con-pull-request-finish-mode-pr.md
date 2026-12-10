---
id: T-015-02
spec: SPEC-015
title: Finish con pull request (FINISH_MODE=pr)
status: done
owner: andrea/opus2@cloud
claimed_at: 2026-12-10T09:03Z
branch: task/T-015-02-finish-con-pull-request-finish-mode-pr
depends_on: T-015-01
level: forte
requires:
created_at: 2026-12-09T07:57Z
approved_commit: 803c373ba1699e9ed299e6d852654906bdcc7017
review_mode: report
delivered_commit: 803c373ba1699e9ed299e6d852654906bdcc7017
delivery_base: 4d72a9d2b68b8d0db49a1074160871554890fd2c
review_round: 2
review_report: reviews/T-015-02/round-2.json
---

# T-015-02 — Finish con pull request (FINISH_MODE=pr)

## Obiettivo
Con FINISH_MODE=pr il finish apre o aggiorna una PR invece di fare push sul ramo base.

## File toccati
- `scaffold/common/tools/task.sh`
- `tools/task.sh`
- `scaffold/common/tools/board-view.py`
- `tools/board-view.py`
- `install.sh`
- `tests/test.sh`

## Criteri di accettazione
- [ ] AC-1: senza `FINISH_MODE` o con `merge` il finish resta quello di oggi (suite invariata).
- [ ] AC-2: con `pr` il finish prepara il ramo di integrazione dello SHA approvato, ripete `--verify` sul merge, lo pubblica e apre o aggiorna la PR via REST (`gh api`/`glab api`), senza alcun push su `$BASE_BRANCH`; il task passa a `integrating` con il link (test con `gh` simulato).
- [ ] AC-3: PR unita → task `done` (rilevato da `block-check`, `board` o `task.sh sync`); PR chiusa senza merge → `in-review` e decisione in postazione (test).
- [ ] AC-4: senza `gh`/`glab` stampa l'URL di creazione della PR e lascia il task `integrating` (test).
- [ ] AC-5: Build e test passano, nessuna regressione

## Note

## Log
- 2026-12-09T12:04Z — andrea/opus2@cloud — claim (era todo)
- 2026-12-09T12:04Z — andrea/opus2@cloud — preflight ok
- 2026-12-10T08:26Z — andrea/opus2@cloud — preflight ok
- 2026-12-10T08:53Z — andrea/orchestratore@mac — deliver 16c6bcaa1af11937bb2405c1ce116fe3fdc517ac — owner andrea/opus2@cloud — FINISH_MODE=pr + task.sh sync + board/board-view.py + install.sh --finish-mode; 664 ok, 0 falliti — persona=andrea — membro=n/d — modello=github-copilot/claude-opus-5.5
- 2026-12-10T08:58Z — andrea/orchestratore@mac — review changes 16c6bcaa1af11937bb2405c1ce116fe3fdc517ac — giro 1 — revisore andrea/codex@mac — reviews/T-015-02/round-1.json — persona=andrea — membro=n/d — modello=github-copilot/gpt-5.3-codex
- 2026-12-10T09:03Z — andrea/opus2@cloud — claim (era changes-requested)
- 2026-12-10T09:04Z — andrea/orchestratore@mac — deliver 803c373ba1699e9ed299e6d852654906bdcc7017 — owner andrea/opus2@cloud — giro 2: FINISH_MODE=pr richiede STATE_BRANCH != BASE_BRANCH in motore e installer; 11/11 test sezione PR ok — persona=andrea — membro=n/d — modello=github-copilot/claude-opus-5.5
- 2026-12-10T09:08Z — andrea/orchestratore@mac — review approve 803c373ba1699e9ed299e6d852654906bdcc7017 — giro 2 — revisore andrea/codex@mac — reviews/T-015-02/round-2.json — persona=andrea — membro=n/d — modello=github-copilot/gpt-5.3-codex
- 2026-12-10T09:08Z — andrea/opus2@cloud — done
