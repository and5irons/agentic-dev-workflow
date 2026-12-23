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
approved_commit: 00d4f0981b4ef8d4fbc6456b616ab08bc2f9a544
review_mode: report
delivered_commit: 00d4f0981b4ef8d4fbc6456b616ab08bc2f9a544
delivery_base: 184e330a43414855046162cc51fa46905cdf0605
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
- 2026-12-08T23:24Z — andrea/codex@mac — deliver de6f5a0d67221d684a2b71a0f1ecd29cf064d438 — owner andrea/codex@mac — Suite macOS verde. Test con server HTTP reale e browser simulato: avvio idempotente, due progetti, stato da worktree collegata, stop, SSH, remoto assente, check KO e reinstallazione. — persona=andrea — membro=n/d — modello=n/d
- 2026-12-09T05:46Z — andrea/revisore@cloud — review approve de6f5a0d67221d684a2b71a0f1ecd29cf064d438 — giro 1 — revisore andrea/revisore@cloud — reviews/T-012-01/round-1.json — persona=andrea — membro=n/d — modello=n/d
- 2026-12-09T06:00Z — andrea/codex@mac — suspended: Riallineamento a develop dopo T-010-01; nuova revisione dello SHA risultante.
- 2026-12-09T06:00Z — andrea/codex@mac — claim (era suspended)
- 2026-12-09T06:02Z — andrea/codex@mac — deliver 27968bb8b0b72e7e835f70c6ec2e4e4b3cf9864f — owner andrea/codex@mac — Merge di develop dopo T-010-01. Risolto il conflitto in tests/test.sh preservando entrambe le sezioni; cinque prove mirate della postazione e check superati. — persona=andrea — membro=n/d — modello=n/d
- 2026-12-09T06:17Z — andrea/codex@mac — suspended: Riallineamento dei soli test prima del secondo referto; il blocco del launcher verrà spostato per integrarsi con T-006-05.
- 2026-12-09T06:17Z — andrea/codex@mac — claim (era suspended)
- 2026-12-09T06:17Z — andrea/codex@mac — deliver 00d4f0981b4ef8d4fbc6456b616ab08bc2f9a544 — owner andrea/codex@mac — Spostato il solo blocco di test del launcher. Cinque prove mirate e check superati; git merge-tree conferma compatibilità con T-006-05 (49598a6). — persona=andrea — membro=n/d — modello=n/d
- 2026-12-09T06:30Z — andrea/revisore@cloud — review approve 00d4f0981b4ef8d4fbc6456b616ab08bc2f9a544 — giro 2 — revisore andrea/revisore@cloud — reviews/T-012-01/round-2.json — persona=andrea — membro=n/d — modello=n/d
- 2026-12-09T06:41Z — andrea/orchestratore@cloud — done
