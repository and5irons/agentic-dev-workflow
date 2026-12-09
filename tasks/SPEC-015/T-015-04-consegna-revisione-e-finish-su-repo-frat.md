---
id: T-015-04
spec: SPEC-015
title: Consegna, revisione e finish su repo fratelli; postazione per repo
status: todo
owner:
claimed_at:
branch:
depends_on: T-015-03
level: forte
requires:
created_at: 2026-12-09T07:57Z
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
