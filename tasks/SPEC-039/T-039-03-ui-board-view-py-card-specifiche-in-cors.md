---
id: T-039-03
spec: SPEC-039
title: UI board-view.py: card Specifiche in corso con avanzamento per repo e checklist chiusura
status: done
owner: andrea/worker-1@mac
claimed_at: 2026-12-11T16:40Z
branch: task/T-039-03-ui-board-view-py-card-specifiche-in-cors
delivered_commit: a7b5339f44679bedc06b171906c5f771a7a91a39
approved_commit: a7b5339f44679bedc06b171906c5f771a7a91a39
review_round: 1
criteria_format: ids
depends_on: T-039-02
level: forte
requires:
external_spec:
external_id:
created_at: 2026-12-11T14:26Z
review_mode: report
delivery_base: f954cc99c872ea7ae831e9fcaca177a17c1a92b7
review_report: reviews/T-039-03/round-1.json
---

# T-039-03 — UI board-view.py: card Specifiche in corso con avanzamento per repo e checklist chiusura

## Obiettivo
Aggiungere in `board-view.py` la vista/card «Specifiche in corso» con avanzamento aggregato per repository e checklist puntuale di cosa manca alla chiusura.

## File toccati
- `tools/board-view.py`
- `scaffold/common/tools/board-view.py`
- `tests/test-board-in-progress-specs.sh` (nuovo)

## Ambiente richiesto
Solo git, bash e python3.

## Livello del modello
- `forte`.

## Criteri di accettazione
- [ ] AC-1: Per le specifiche `frozen`/attive (con task aperti o backport pendenti), `board-view.py` renderizza la sezione/card «Specifiche in corso».
- [ ] AC-2: Ogni card mostra avanzamento per repository (es. `android: 2/2 done + backport OK`, `ios: 1 in-progress, 1 todo`) e l'elenco puntuale di cosa manca alla chiusura (task residui, review, backport pendenti).
- [ ] AC-3: `tools/board-view.py` e `scaffold/common/tools/board-view.py` sono identici e `bash tests/test-board-in-progress-specs.sh` + `bash tools/task.sh check` passano.

## Note

## Log
- 2026-12-11T16:40Z — andrea/worker-1@mac — claim (era todo)
- 2026-12-11T16:41Z — andrea/worker-1@mac — preflight ok
- 2026-12-11T17:00Z — andrea/orchestratore@mac — deliver a7b5339f44679bedc06b171906c5f771a7a91a39 — owner andrea/worker-1@mac — test-board-in-progress-specs.sh e test-board-v062-ux.sh ok — persona=andrea — membro=n/d — modello=n/d
- 2026-12-11T17:00Z — andrea/orchestratore@mac — review approve a7b5339f44679bedc06b171906c5f771a7a91a39 — giro 1 — revisore andrea/revisore@mac — reviews/T-039-03/round-1.json — persona=andrea — membro=n/d — modello=n/d
- 2026-12-11T17:00Z — andrea/worker-1@mac — done
