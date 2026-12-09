---
id: T-006-05
spec: SPEC-006
title: Misure per livello e modello nella retrospettiva
status: suspended
owner: andrea/codex@mac
claimed_at: 2026-12-08T23:05Z
branch: task/T-006-05-misure-per-livello
delivered_commit: a495f249c43f5f0b34e9edeacc9f87ec809b3210
approved_commit: a495f249c43f5f0b34e9edeacc9f87ec809b3210
review_round: 1
criteria_format: ids
depends_on: T-006-03,T-003-05
created_at: 2026-12-06
review_mode: report
delivery_base: f627ef26818b718272c1159faf11f47a9cc0238c
review_report: reviews/T-006-05/round-1.json
---

# T-006-05 — Misure per livello e modello nella retrospettiva

## Obiettivo
La retrospettiva dice se i task base convengono davvero.

## File toccati
- `scaffold/common/tools/task.sh`
- `tests/fixtures/retro-log/`
- `tests/test.sh`

## Criteri di accettazione
- [ ] AC-1: `retro --metrics` separa token, durata e giri respinti per livello e per modello.
- [ ] AC-2: Se i task `base` costano più di quanto risparmiano, la bozza di retrospettiva propone di spostare la soglia, come decisione aperta.
- [ ] AC-3: `bash tests/test.sh` verde, nessuna regressione.

## Note

## Log
- 2026-12-08T23:05Z — andrea/codex@mac — claim (era todo)
- 2026-12-08T23:05Z — andrea/codex@mac — preflight ok
- 2026-12-08T23:09Z — andrea/codex@mac — deliver a495f249c43f5f0b34e9edeacc9f87ec809b3210 — owner andrea/codex@mac — Suite macOS Bash 3.2: 502 ok. Misure per modello e livello del giro, token dal TSV e proposta aperta soltanto con baseline comparabile. — persona=andrea — membro=n/d — modello=n/d
- 2026-12-09T05:46Z — andrea/revisore@cloud — review approve a495f249c43f5f0b34e9edeacc9f87ec809b3210 — giro 1 — revisore andrea/revisore@cloud — reviews/T-006-05/round-1.json — persona=andrea — membro=n/d — modello=n/d
- 2026-12-09T05:59Z — andrea/codex@mac — suspended: Riallineamento a develop dopo T-010-01; nuova revisione dello SHA risultante.
