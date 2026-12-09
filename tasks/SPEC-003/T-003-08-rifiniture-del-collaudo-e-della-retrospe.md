---
id: T-003-08
spec: SPEC-003
title: Rifiniture del collaudo e della retrospettiva
status: done
owner: andrea/codex@mac
claimed_at: 2026-12-08T22:49Z
branch: task/T-003-08-rifiniture-del-collaudo-e-della-retrospe
depends_on: T-001-07,T-003-06
created_at: 2026-12-08T22:49Z
approved_commit: 136f0b649516da6ca15650993cdb1d2b9f675535
review_mode: report
delivered_commit: 136f0b649516da6ca15650993cdb1d2b9f675535
delivery_base: 33916e3ea3021b53f0333e348cce7573ed681e39
review_round: 1
review_report: reviews/T-003-08/round-1.json
---

# T-003-08 — Rifiniture del collaudo e della retrospettiva

## Obiettivo
Applicare le correzioni emerse dai referti dei due task già integrati.

## File toccati
- `docs/retrospettive/postazione.md`
- `agents/reviewer.md`
- `scaffold/common/AGENTIC.md`
- `AGENTIC.md`
- `scaffold/common/tools/task.sh`
- `tools/task.sh`
- `tests/test.sh`

## Criteri di accettazione
- [ ] AC-1: Il collaudo documenta la pausa con l’identità dell’owner prima del claim sul secondo clone.
- [ ] AC-2: Il revisore indica una categoria stabile nel campo evidence per ciascun rilievo.
- [ ] AC-3: Se manca il referto citato nel log, retro continua senza stampare il diagnostico Git. La suite resta verde.

## Note

## Log
- 2026-12-08T22:49Z — andrea/codex@mac — claim (era todo)
- 2026-12-08T22:49Z — andrea/codex@mac — preflight ok
- 2026-12-08T22:53Z — andrea/codex@mac — deliver 136f0b649516da6ca15650993cdb1d2b9f675535 — owner andrea/codex@mac — Corrette le tre note: pausa con owner per il secondo clone, categoria stabile in evidence e referto mancante silenzioso. Bash 3.2 macOS: 498 ok, 0 falliti. — persona=andrea — membro=n/d — modello=n/d
- 2026-12-08T23:01Z — andrea/revisore@cloud — review approve 136f0b649516da6ca15650993cdb1d2b9f675535 — giro 1 — revisore andrea/revisore@cloud — reviews/T-003-08/round-1.json — persona=andrea — membro=n/d — modello=n/d
- 2026-12-08T23:05Z — andrea/codex@mac — done
