---
id: T-010-04
spec: SPEC-010
title: Guida per progetti nuovi e finish pulito dopo --verify
status: todo
owner:
claimed_at:
branch:
depends_on: T-010-01
created_at: 2026-12-08T11:21Z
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
