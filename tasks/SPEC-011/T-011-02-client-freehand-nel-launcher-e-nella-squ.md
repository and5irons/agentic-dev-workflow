---
id: T-011-02
spec: SPEC-011
title: Client freehand nel launcher e nella squadra
status: todo
owner:
claimed_at:
branch:
depends_on: T-011-01
created_at: 2026-12-08T11:25Z
---

# T-011-02 — Client freehand nel launcher e nella squadra

## Obiettivo
Freehand si avvia come client di un ruolo con il brief, dalla squadra.

## File toccati
- `scaffold/common/tools/task-herdr.sh`
- `tools/task-herdr.sh`
- `scaffold/common/tools/task.sh`
- `tools/task.sh`
- `scaffold/common/AGENTIC.md`
- `AGENTIC.md`
- `tests/test-herdr.sh`
- `tests/test.sh`

## Criteri di accettazione
- [ ] AC-1: `task-herdr.sh --client freehand --direct` avvia Freehand nella worktree con il brief, con gli argomenti documentati in `docs/client/freehand.md` (test con CLI simulata, senza injection).
- [ ] AC-2: Con Herdr: avvio se supportato, altrimenti errore che indica `--direct` (test).
- [ ] AC-3: `team.tsv` accetta `freehand` come client; provider e modello del membro applicati dove Freehand lo consente, altrimenti dichiarati nel brief (test).
- [ ] AC-4: AGENTIC.md spiega uso e confronto con le metriche di T-000-08.

## Note

## Log
