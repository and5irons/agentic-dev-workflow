---
id: T-002-02
spec: SPEC-002
title: Claim, worktree e integrazione sulla base della spec
status: todo
owner:
claimed_at:
branch:
depends_on: T-002-01,T-000-05
created_at: 2026-12-06
---

# T-002-02 — Claim, worktree e integrazione sulla base della spec

## Obiettivo
I task di una corsia partono dal ramo di corsia e si integrano lì, mai in develop.

## File toccati
- `scaffold/common/tools/task.sh`
- `tools/task.sh`
- `tests/test.sh`

## Criteri di accettazione
- [ ] Un task di spec futura: ramo creato dal ramo di corsia, merge finale sul ramo di corsia, develop invariato (test)
- [ ] Un task corrente si comporta esattamente come prima
- [ ] `bash tests/test.sh` verde su Linux e macOS, nessuna regressione

## Note
RF-3. Coordinarsi con l'integrazione di SPEC-000.

## Log
