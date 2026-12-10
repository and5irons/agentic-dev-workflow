---
id: T-015-04
spec: SPEC-015
title: Consegna, revisione e finish su repo fratelli; postazione per repo
status: suspended
owner: andrea/opus@mac
claimed_at: 2026-12-10T09:34Z
branch: task/T-015-04-consegna-revisione-e-finish-su-repo-frat
depends_on: T-015-03
level: forte
requires:
created_at: 2026-12-09T07:57Z
approved_commit: 70e8083c03b86897480998587ddea277302ef2f6
review_mode: report
delivered_commit: 70e8083c03b86897480998587ddea277302ef2f6
delivery_base: a85cb3ed83d381469cfc39d14c50d92407042735
review_round: 1
review_report: reviews/T-015-04/round-1.json
---

# T-015-04 — Consegna, revisione e finish su repo fratelli; postazione per repo

## Obiettivo
Consegna, revisione e integrazione operano sul repo fratello; lo stato resta nell'hub.

## File toccati
- `scaffold/common/tools/task.sh`
- `tools/task.sh`
- `scaffold/common/tools/board-view.py`
- `tools/board-view.py`
- `tests/test.sh`

## Criteri di accettazione
- [ ] AC-1: `submit`, `deliver`, `review --report` e `finish` di un task con `repo:` verificano e integrano SHA e rami del repo fratello, con merge o PR secondo `FINISH_MODE_<nome>`; i commit di stato restano nell'hub (test del giro completo con due fratelli).
- [ ] AC-2: dipendenze tra task di repo diversi bloccano e sbloccano come oggi (test).
- [ ] AC-3: `list`, `board`, `board --json` e postazione mostrano il repo di ogni task e, se disponibili, PR e CI per repo (test).
- [ ] AC-4: Build e test passano, nessuna regressione

## Note

## Log
- 2026-12-10T09:34Z — andrea/opus@mac — claim (era todo)
- 2026-12-10T09:34Z — andrea/opus@mac — preflight ok
- 2026-12-10T10:02Z — andrea/orchestratore@mac — deliver 70e8083c03b86897480998587ddea277302ef2f6 — owner andrea/opus@mac — submit/deliver/review/finish/sync su repo fratelli (merge+pr) + board/board-view.py per repo; 8/8 nuovi test + regressioni mirate ok — persona=andrea — membro=n/d — modello=github-copilot/claude-opus-5.5
- 2026-12-10T10:08Z — andrea/orchestratore@mac — review approve 70e8083c03b86897480998587ddea277302ef2f6 — giro 1 — revisore andrea/codex@mac — reviews/T-015-04/round-1.json — persona=andrea — membro=n/d — modello=github-copilot/gpt-5.3-codex
- 2026-12-10T10:11Z — andrea/opus@mac — suspended: riallineamento merge develop
