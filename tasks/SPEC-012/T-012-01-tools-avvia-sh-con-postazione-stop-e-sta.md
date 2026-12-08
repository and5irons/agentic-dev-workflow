---
id: T-012-01
spec: SPEC-012
title: tools/avvia.sh con postazione, stop e stato
status: in-progress
owner: andrea/codex@mac
claimed_at: 2026-12-08T23:21Z
branch: task/T-012-01-tools-avvia-sh-con-postazione-stop-e-sta
depends_on: 
created_at: 2026-12-08T11:25Z
approved_commit: 
---

# T-012-01 — tools/avvia.sh con postazione, stop e stato

## Obiettivo
Un comando avvia il lavoro con la postazione già aperta.

## File toccati
- `scaffold/common/tools/avvia.sh`
- `tools/avvia.sh`
- `install.sh`
- `tests/test.sh`

## Criteri di accettazione
- [ ] AC-1: `tools/avvia.sh` controlla git, remoto e `check`, avvia `board-view.py` in background e apre il browser; ripetuto non avvia una seconda pagina (test).
- [ ] AC-2: `--stop` ferma la pagina avviata e `--stato` dice se è attiva e dove (test); processo e log sotto la cartella comune di Git.
- [ ] AC-3: Più cartelle: una sola pagina con tutte le schede; senza browser stampa indirizzo e comando del tunnel SSH (test).
- [ ] AC-4: `install.sh` installa `tools/avvia.sh` eseguibile, anche con `--update`.

## Note

## Log
- 2026-12-08T23:21Z — andrea/codex@mac — claim (era todo)
- 2026-12-08T23:21Z — andrea/codex@mac — preflight ok
