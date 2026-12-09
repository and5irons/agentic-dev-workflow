---
id: T-014-04
spec: SPEC-014
title: Spec e task collegati a fonti esterne
status: todo
owner:
claimed_at:
branch:
depends_on: T-014-02
level: base
requires:
created_at: 2026-12-09T07:57Z
---

# T-014-04 — Spec e task collegati a fonti esterne

## Obiettivo
Spec e task possono rimandare a una specifica esterna e il collegamento è visibile a worker, revisore e postazione.

## File toccati
- `scaffold/common/tools/task.sh`
- `tools/task.sh`
- `scaffold/common/specs/_TEMPLATE.md`
- `scaffold/common/tasks/_TEMPLATE.md`
- `tests/test.sh`

## Criteri di accettazione
- [ ] AC-1: `external_spec:` ed `external_id:` opzionali in spec e task; `check` li accetta vuoti o valorizzati e non richiede altro (test).
- [ ] AC-2: il brief del worker e quello del revisore riportano il collegamento; `board --json` ha i campi e la postazione li mostra (test).
- [ ] AC-3: una spec che rimanda all'esterno con solo criteri e tabella dei task supera `check` e `freeze` (test).
- [ ] Build e test passano, nessuna regressione

## Note

## Log
