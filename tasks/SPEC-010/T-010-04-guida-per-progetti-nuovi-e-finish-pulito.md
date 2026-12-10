---
id: T-010-04
spec: SPEC-010
title: Guida per progetti nuovi e finish pulito dopo --verify
status: in-progress
owner: andrea/sonnet2@mac
claimed_at: 2026-12-10T15:07Z
branch: task/T-010-04-guida-per-progetti-nuovi-e-finish-pulito
depends_on: T-010-01
created_at: 2026-12-08T11:21Z
approved_commit: 
review_mode: report
delivered_commit: 
delivery_base: 72d4ea7d1733a31019eb05971066669a6cd63428
review_round: 1
review_report: reviews/T-010-04/round-1.json
estimate: 10m
---

# T-010-04 — Guida per progetti nuovi e finish pulito dopo --verify

## Obiettivo
Un progetto appena installato non rimanda a file assenti e finish dice cosa ha lasciato --verify.

## File toccati
- `scaffold/common/AGENTIC.md`
- `AGENTIC.md`
- `install.sh`
- `scaffold/common/tools/task.sh`
- `tools/task.sh`
- `tests/test.sh`

## Criteri di accettazione
- [ ] AC-1: In un progetto appena installato ogni percorso citato da `AGENTIC.md` esiste o la guida dice cosa fare se manca (test).
- [ ] AC-2: Se il comando di `--verify` crea file non tracciati, `finish` fallisce elencandoli (test).

## Note

## Log
- 2026-12-09T12:09Z — andrea/sonnet3@cloud — claim (era todo)
- 2026-12-09T12:09Z — andrea/sonnet3@cloud — preflight ok
- 2026-12-09T12:13Z — andrea/orchestratore@cloud — deliver bd9cd681cd9bb352ccdcd2a8724415b3f0c6090b — owner andrea/sonnet3@cloud — guida progetti nuovi + finish pulito dopo --verify; 651 test ok — persona=andrea — membro=n/d — modello=sonnet
- 2026-12-10T08:25Z — andrea/orchestratore@mac — review approve bd9cd681cd9bb352ccdcd2a8724415b3f0c6090b — giro 1 — revisore andrea/codex@mac — reviews/T-010-04/round-1.json — persona=andrea — membro=n/d — modello=github-copilot/gpt-5.3-codex
- 2026-12-10T15:06Z — andrea/sonnet3@cloud — suspended: riallineamento conflitto tests/test.sh con develop
- 2026-12-10T15:07Z — andrea/sonnet2@mac — claim (era suspended)
- 2026-12-10T15:07Z — andrea/sonnet2@mac — preflight ok
