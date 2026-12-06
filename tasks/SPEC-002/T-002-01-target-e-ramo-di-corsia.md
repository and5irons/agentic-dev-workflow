---
id: T-002-01
spec: SPEC-002
title: Campo target, ramo di corsia al freeze, validazioni
status: todo
owner:
claimed_at:
branch:
depends_on: 
created_at: 2026-12-06
---

# T-002-01 — Campo target, ramo di corsia al freeze, validazioni

## Obiettivo
Le spec hanno `target`; il freeze di una spec non corrente crea `lane/SPEC-NNN-slug` da develop.

## File toccati
- `scaffold/common/tools/task.sh`
- `tools/task.sh`
- `tests/test.sh`
- `scaffold/common/specs/_TEMPLATE.md`
- `specs/_TEMPLATE.md`

## Criteri di accettazione
- [ ] Spec senza `target` trattate come `corrente` (compatibilità)
- [ ] `freeze` di una spec `futura` crea e pubblica il ramo di corsia e lo registra in `lane_branch`
- [ ] `check` rifiuta target sconosciuti, `lane_branch` mancante e dipendenze da corrente verso futura
- [ ] `bash tests/test.sh` verde su Linux e macOS, nessuna regressione

## Note
RF-1, RF-3, RF-7.

## Log
