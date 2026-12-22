---
id: T-015-01
spec: SPEC-015
title: Ramo di stato separato (STATE_BRANCH)
status: done
owner: andrea/opus@cloud
claimed_at: 2026-12-09T11:48Z
branch: task/T-015-01-ramo-di-stato-separato-state-branch
depends_on: 
level: forte
requires:
created_at: 2026-12-09T07:57Z
approved_commit: eb80076e20a21706acd025eaf1a5df51ec363606
review_mode: report
delivered_commit: eb80076e20a21706acd025eaf1a5df51ec363606
delivery_base: 12ce5d5412e53c5056479abcf78f925765ed89d0
review_round: 2
review_report: reviews/T-015-01/round-2.json
---

# T-015-01 — Ramo di stato separato (STATE_BRANCH)

## Obiettivo
Lo stato del flusso può vivere su un ramo separato dal ramo di integrazione del codice.

## File toccati
- `scaffold/common/tools/task.sh`
- `tools/task.sh`
- `scaffold/common/tools/board-view.py`
- `tools/board-view.py`
- `install.sh`
- `tests/test.sh`

## Criteri di accettazione
- [ ] AC-1: senza `STATE_BRANCH` ogni commit di stato resta su `$BASE_BRANCH` come oggi (suite invariata).
- [ ] AC-2: con `STATE_BRANCH=taskflow/state` claim, deliver, review, decisioni e chiusure committano solo sul ramo di stato; `$BASE_BRANCH` non riceve commit di stato; lock e slot dei worker funzionano tra due cloni (test).
- [ ] AC-3: `available`, `board`, `board --json` e la postazione leggono lo stato dal ramo di stato; il primo uso crea il ramo dal base (test).
- [ ] AC-4: `install.sh --state-branch <nome>` scrive la configurazione; `check` segnala un ramo di stato mancante o spec/task divergenti dal base (test).
- [ ] AC-5: Build e test passano, nessuna regressione

## Note

## Log
- 2026-12-09T11:06Z — andrea/opus@cloud — claim (era todo)
- 2026-12-09T11:06Z — andrea/opus@cloud — preflight ok
- 2026-12-09T11:30Z — andrea/orchestratore@cloud — deliver 2fd0322edd4c1222f765192f006a831b180944ad — owner andrea/opus@cloud — STATE_BRANCH, 628 verdi — persona=andrea — membro=n/d — modello=opus
- 2026-12-09T11:30Z — andrea/opus@cloud — suspended: merge di develop nel ramo prima della revisione
- 2026-12-09T11:30Z — andrea/opus@cloud — claim (era suspended)
- 2026-12-09T11:30Z — andrea/opus@cloud — preflight ok
- 2026-12-09T11:39Z — andrea/orchestratore@cloud — deliver 8947595549b9b7ed55f18606a55f14d292b1dd77 — owner andrea/opus@cloud — STATE_BRANCH aggiornato con develop, 638 verdi — persona=andrea — membro=n/d — modello=opus
- 2026-12-09T11:47Z — andrea/orchestratore@cloud — review changes 8947595549b9b7ed55f18606a55f14d292b1dd77 — giro 1 — revisore andrea/revisore@cloud — reviews/T-015-01/round-1.json — persona=andrea — membro=n/d — modello=opus
- 2026-12-09T11:48Z — andrea/opus@cloud — claim (era changes-requested)
- 2026-12-09T11:48Z — andrea/opus@cloud — preflight ok
- 2026-12-09T11:55Z — andrea/orchestratore@cloud — deliver eb80076e20a21706acd025eaf1a5df51ec363606 — owner andrea/opus@cloud — giro 2: finish classico, clone superficiale, minori; 640 verdi — persona=andrea — membro=n/d — modello=opus
- 2026-12-09T12:00Z — andrea/orchestratore@cloud — review approve eb80076e20a21706acd025eaf1a5df51ec363606 — giro 2 — revisore andrea/revisore@cloud — reviews/T-015-01/round-2.json — persona=andrea — membro=n/d — modello=opus
- 2026-12-09T12:04Z — andrea/orchestratore@cloud — done
