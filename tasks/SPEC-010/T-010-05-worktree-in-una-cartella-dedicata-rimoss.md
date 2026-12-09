---
id: T-010-05
spec: SPEC-010
title: Worktree in una cartella dedicata, rimosse al finish; dipendenze della spec nei task
status: in-progress
owner: andrea/codex@mac
claimed_at: 2026-12-09T06:05Z
branch: task/T-010-05-worktree-in-una-cartella-dedicata-rimoss
depends_on: 
created_at: 2026-12-09T06:02Z
approved_commit: 
---

# T-010-05 — Worktree in una cartella dedicata, rimosse al finish; dipendenze della spec nei task

## Obiettivo
Le worktree non sporcano la cartella dei progetti e spariscono a lavoro chiuso; available rispetta le dipendenze delle spec.

## File toccati
- `scaffold/common/tools/task.sh`
- `tools/task.sh`
- `scaffold/common/AGENTIC.md`
- `AGENTIC.md`
- `tests/test.sh`

## Criteri di accettazione
- [ ] AC-1: `worktree T-… ` senza percorso usa una cartella dedicata accanto al repository (es. `../<repo>.worktrees/T-…`); un percorso esplicito resta possibile; la guida agentica usa quella cartella (test).
- [ ] AC-2: `finish` rimuove la worktree del task se è pulita; se ha modifiche non la tocca e lo dice (test).
- [ ] AC-3: `check` segnala un task le cui dipendenze nella tabella §5 della spec non compaiono in `depends_on`, e i task esistenti del repository sono allineati (test).

## Note
Emerso il 2026-12-09: 23 worktree `adw-T-…` sparse in `workspace/` e mai rimosse dopo il finish. Attenzione: `git worktree prune` va eseguito solo dalla macchina che vede i percorsi reali, altrimenti cancella la registrazione di worktree vive.

## Log
- 2026-12-09T06:05Z — andrea/codex@mac — claim (era todo)
- 2026-12-09T06:05Z — andrea/codex@mac — preflight ok
