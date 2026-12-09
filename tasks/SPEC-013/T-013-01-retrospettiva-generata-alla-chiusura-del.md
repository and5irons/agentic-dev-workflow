---
id: T-013-01
spec: SPEC-013
title: Retrospettiva generata alla chiusura della spec e decisione in postazione
status: in-progress
owner: luca/claude@mac
claimed_at: 2026-12-09T14:38Z
branch: task/T-013-01-retrospettiva-generata-alla-chiusura-del
depends_on: 
created_at: 2026-12-08T22:53Z
approved_commit: 
---

# T-013-01 — Retrospettiva generata alla chiusura della spec e decisione in postazione

## Obiettivo
Chiudere una spec produce da solo la bozza di retrospettiva e la postazione chiede di rivederla.

## File toccati
- `scaffold/common/tools/task.sh`
- `tools/task.sh`
- `tests/test.sh`

## Criteri di accettazione
- [ ] AC-1: Il finish (o block-check) che chiude l'ultimo task di una spec scrive la bozza `docs/retrospettive/SPEC-NNN.md` e la voce nell'indice con i dati di `retro`, senza comandi in più (test, anche per una corsia futura che va a `ready`).
- [ ] AC-2: Rigenerare non duplica la voce e non sovrascrive una scheda già rivista a mano (test).
- [ ] AC-3: Finché le proposte non sono confermate o scartate in `docs/decisioni.md`, `board` e `board --json` mostrano la decisione "retrospettiva da rivedere: SPEC-NNN" (test).

## Note

## Log
- 2026-12-09T14:38Z — luca/claude@mac — claim (era todo)
- 2026-12-09T14:38Z — luca/claude@mac — preflight ok
