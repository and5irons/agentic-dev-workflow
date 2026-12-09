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
approved_commit: 249545c81814daef0cd6db7518bdf046693880af
review_mode: report
delivered_commit: 249545c81814daef0cd6db7518bdf046693880af
delivery_base: 90c5a4cb10302599cdc2596232ccf1962092b3c7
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
- 2026-12-09T11:30Z — andrea/orchestratore@cloud — deliver b2cc896c45fdf823e8fa79d31f8ac386762a3000 — owner andrea/opus@cloud — STATE_BRANCH, 628 verdi — persona=andrea — membro=n/d — modello=opus
- 2026-12-09T11:30Z — andrea/opus@cloud — suspended: merge di develop nel ramo prima della revisione
- 2026-12-09T11:30Z — andrea/opus@cloud — claim (era suspended)
- 2026-12-09T11:30Z — andrea/opus@cloud — preflight ok
- 2026-12-09T11:39Z — andrea/orchestratore@cloud — deliver 90ed7aa522a57aa56a3f05e17a88b057617dc46b — owner andrea/opus@cloud — STATE_BRANCH aggiornato con develop, 638 verdi — persona=andrea — membro=n/d — modello=opus
- 2026-12-09T11:47Z — andrea/orchestratore@cloud — review changes 90ed7aa522a57aa56a3f05e17a88b057617dc46b — giro 1 — revisore andrea/revisore@cloud — reviews/T-015-01/round-1.json — persona=andrea — membro=n/d — modello=opus
- 2026-12-09T11:48Z — andrea/opus@cloud — claim (era changes-requested)
- 2026-12-09T11:48Z — andrea/opus@cloud — preflight ok
- 2026-12-09T11:55Z — andrea/orchestratore@cloud — deliver 249545c81814daef0cd6db7518bdf046693880af — owner andrea/opus@cloud — giro 2: finish classico, clone superficiale, minori; 640 verdi — persona=andrea — membro=n/d — modello=opus
- 2026-12-09T12:00Z — andrea/orchestratore@cloud — review approve 249545c81814daef0cd6db7518bdf046693880af — giro 2 — revisore andrea/revisore@cloud — reviews/T-015-01/round-2.json — persona=andrea — membro=n/d — modello=opus
- 2026-12-09T12:04Z — andrea/orchestratore@cloud — done
