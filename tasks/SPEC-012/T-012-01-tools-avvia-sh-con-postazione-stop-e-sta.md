---
id: T-012-01
spec: SPEC-012
title: tools/avvia.sh con postazione, stop e stato
status: done
owner: andrea/codex@mac
claimed_at: 2026-12-09T06:17Z
branch: task/T-012-01-tools-avvia-sh-con-postazione-stop-e-sta
depends_on: 
created_at: 2026-12-08T11:25Z
approved_commit: 3666945a1a3d82ff6e13b68b8d8b53a4770e6ad4
review_mode: report
delivered_commit: 3666945a1a3d82ff6e13b68b8d8b53a4770e6ad4
delivery_base: 7e207d00fde46e766b0ca71aa58b3b6ed7e6588e
review_round: 2
review_report: reviews/T-012-01/round-2.json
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
- 2026-12-08T23:24Z — andrea/codex@mac — deliver ca9c64c5a1f444889c1560b24aae589948e7fedd — owner andrea/codex@mac — Suite macOS verde. Test con server HTTP reale e browser simulato: avvio idempotente, due progetti, stato da worktree collegata, stop, SSH, remoto assente, check KO e reinstallazione. — persona=andrea — membro=n/d — modello=n/d
- 2026-12-09T05:46Z — andrea/revisore@cloud — review approve ca9c64c5a1f444889c1560b24aae589948e7fedd — giro 1 — revisore andrea/revisore@cloud — reviews/T-012-01/round-1.json — persona=andrea — membro=n/d — modello=n/d
- 2026-12-09T06:00Z — andrea/codex@mac — suspended: Riallineamento a develop dopo T-010-01; nuova revisione dello SHA risultante.
- 2026-12-09T06:00Z — andrea/codex@mac — claim (era suspended)
- 2026-12-09T06:02Z — andrea/codex@mac — deliver 153878c14bab2275606fa6282fe5430caf6448fb — owner andrea/codex@mac — Merge di develop dopo T-010-01. Risolto il conflitto in tests/test.sh preservando entrambe le sezioni; cinque prove mirate della postazione e check superati. — persona=andrea — membro=n/d — modello=n/d
- 2026-12-09T06:17Z — andrea/codex@mac — suspended: Riallineamento dei soli test prima del secondo referto; il blocco del launcher verrà spostato per integrarsi con T-006-05.
- 2026-12-09T06:17Z — andrea/codex@mac — claim (era suspended)
- 2026-12-09T06:17Z — andrea/codex@mac — deliver 3666945a1a3d82ff6e13b68b8d8b53a4770e6ad4 — owner andrea/codex@mac — Spostato il solo blocco di test del launcher. Cinque prove mirate e check superati; git merge-tree conferma compatibilità con T-006-05 (aebafbf). — persona=andrea — membro=n/d — modello=n/d
- 2026-12-09T06:30Z — andrea/revisore@cloud — review approve 3666945a1a3d82ff6e13b68b8d8b53a4770e6ad4 — giro 2 — revisore andrea/revisore@cloud — reviews/T-012-01/round-2.json — persona=andrea — membro=n/d — modello=n/d
- 2026-12-09T06:41Z — andrea/orchestratore@cloud — done
