---
id: T-041-02
spec: SPEC-041
title: UI board-view.py: decisione e azione CSRF-safe Conferma test manuale
status: done
owner: andrea/worker-1@mac
claimed_at: 2026-12-11T17:18Z
branch: task/T-041-02-ui-board-view-py-decisione-e-azione-csrf
delivered_commit: 7a215570d1ad3f883c30922b93e83c7a1fb6af6d
approved_commit: 7a215570d1ad3f883c30922b93e83c7a1fb6af6d
review_round: 1
criteria_format: ids
depends_on: T-040-02,T-041-01
level: base
requires:
external_spec:
external_id:
created_at: 2026-12-11T14:27Z
review_mode: report
delivery_base: 2246ca4241b8a620c7a94d0160987506234e650d
review_report: reviews/T-041-02/round-1.json
---

# T-041-02 — UI board-view.py: decisione e azione CSRF-safe Conferma test manuale

## Obiettivo
Mostrare in `board-view.py` la decisione `confirm_test` in *Decisioni tue* e offrire il pulsante CSRF-safe «Conferma test manuale» con `--allow-freeze`.

## File toccati
- `tools/board-view.py`
- `scaffold/common/tools/board-view.py`
- `tests/test-board-human-test.sh` (nuovo)

## Ambiente richiesto
Solo git, bash e python3.

## Livello del modello
- `base`.

## Criteri di accettazione
- [ ] AC-1: Quando `board --json` include una decisione `confirm_test`, *Decisioni tue* la visualizza con ID task, commit approvato e testo leggibile.
- [ ] AC-2: Con `--allow-freeze`, la voce offre un pulsante CSRF-safe (`POST /action/confirm-test`) che invoca `task.sh confirm-test <task>` in modo sicuro e aggiorna lo stato.
- [ ] AC-3: `tools/board-view.py` e `scaffold/common/tools/board-view.py` sono identici e `bash tests/test-board-human-test.sh` + `bash tools/task.sh check` passano.

## Note

## Log
- 2026-12-11T17:18Z — andrea/worker-1@mac — claim (era todo)
- 2026-12-11T17:18Z — andrea/worker-1@mac — preflight ok
- 2026-12-11T17:20Z — andrea/orchestratore@mac — deliver 7a215570d1ad3f883c30922b93e83c7a1fb6af6d — owner andrea/worker-1@mac — test-board-human-test.sh ok — persona=andrea — membro=n/d — modello=n/d
- 2026-12-11T17:20Z — andrea/orchestratore@mac — review approve 7a215570d1ad3f883c30922b93e83c7a1fb6af6d — giro 1 — revisore andrea/revisore@mac — reviews/T-041-02/round-1.json — persona=andrea — membro=n/d — modello=n/d
- 2026-12-11T17:20Z — andrea/worker-1@mac — done
