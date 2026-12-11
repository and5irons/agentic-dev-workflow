---
id: T-041-02
spec: SPEC-041
title: UI board-view.py: decisione e azione CSRF-safe Conferma test manuale
status: in-progress
owner: andrea/worker-1@mac
claimed_at: 2026-12-11T17:18Z
branch: task/T-041-02-ui-board-view-py-decisione-e-azione-csrf
delivered_commit:
approved_commit: 
review_round:
criteria_format: ids
depends_on: T-040-02,T-041-01
level: base
requires:
external_spec:
external_id:
created_at: 2026-12-11T14:27Z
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
