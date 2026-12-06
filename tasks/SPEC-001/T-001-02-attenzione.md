---
id: T-001-02
spec: SPEC-001
title: Regole di attenzione e soglie
status: in-progress
owner: andrea/claude@mac
claimed_at: 2026-12-06T02:28Z
branch: task/T-001-02-attenzione
depends_on: T-001-01
created_at: 2026-12-06
approved_commit: 
---

# T-001-02 — Regole di attenzione e soglie

## Obiettivo
La sezione `attenzione` del board segnala i casi di RF-4 con task e motivo.

## File toccati
- `scaffold/common/tools/task.sh`
- `tools/task.sh`
- `tests/test.sh`
- `scaffold/common/.taskflow`

## Criteri di accettazione
- [ ] Un test per ogni regola di RF-4, con fixture in un remoto locale
- [ ] Soglie (ore) configurabili in `.taskflow`, con valori di default documentati
- [ ] Conflitto previsto tra rami calcolato con `git merge-tree`, senza toccare i checkout
- [ ] `bash tests/test.sh` verde su Linux e macOS, nessuna regressione

## Note
RF-4. La regola sulla corsia futura si attiva solo se SPEC-002 è presente.

## Log
- 2026-12-06T02:28Z — andrea/claude@mac — claim (era todo)
