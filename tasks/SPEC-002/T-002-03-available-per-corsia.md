---
id: T-002-03
spec: SPEC-002
title: available e list per corsia
status: in-progress
owner: andrea/claude@mac
claimed_at: 2026-12-06T02:50Z
branch: task/T-002-03-available-per-corsia
depends_on: T-002-01
created_at: 2026-12-06
approved_commit: 
---

# T-002-03 — available e list per corsia

## Obiettivo
`available` mostra di default solo la corsia corrente; `--lane <nome>` e `--all` le altre.

## File toccati
- `scaffold/common/tools/task.sh`
- `tools/task.sh`
- `tests/test.sh`

## Criteri di accettazione
- [ ] Spec futura congelata: i suoi task non compaiono in `available`, compaiono con `--lane futura`
- [ ] `list` mostra la colonna corsia
- [ ] `bash tests/test.sh` verde su Linux e macOS, nessuna regressione

## Note
RF-4.

## Log
- 2026-12-06T02:50Z — andrea/claude@mac — claim (era todo)
