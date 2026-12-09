---
id: T-013-02
spec: SPEC-013
title: Squadra con un solo client: install --client claude
status: in-progress
owner: andrea/haiku@cloud
claimed_at: 2026-12-09T06:34Z
branch: task/T-013-02-squadra-con-un-solo-client-install-clien
depends_on: 
created_at: 2026-12-08T22:53Z
approved_commit: 
---

# T-013-02 — Squadra con un solo client: install --client claude

## Obiettivo
Si installa una squadra che usa solo Claude, con il modello giusto per ruolo.

## File toccati
- `install.sh`
- `scaffold/common/team.tsv`
- `scaffold/stacks/`
- `tests/test.sh`

## Criteri di accettazione
- [x] AC-1: `install.sh --team <stack> --client claude` scrive un `team.tsv` da confermare con tutti i membri su `claude`: specialista e revisore su modello forte, worker su modello medio (base, forte), un worker solo base su modello leggero (test per i quattro preset).
- [x] AC-2: Senza `--client` i preset e il default restano esattamente come oggi (lo standard resta multi-client); un client sconosciuto è rifiutato (test).

## Note

## Log
- 2026-12-09T06:34Z — andrea/haiku@cloud — claim (era todo)
- 2026-12-09T06:34Z — andrea/haiku@cloud — preflight ok
