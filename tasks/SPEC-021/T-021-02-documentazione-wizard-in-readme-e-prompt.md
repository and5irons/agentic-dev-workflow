---
id: T-021-02
spec: SPEC-021
title: Documentazione wizard in README e prompt di avvio AI
status: in-progress
level: base
estimate: 15m
owner: gentili76/pi@mac
claimed_at: 2026-12-10T10:52Z
branch: task/T-021-02-documentazione-wizard-in-readme-e-prompt
delivered_commit:
approved_commit: 
review_round:
criteria_format: ids
depends_on: T-021-01
requires:
external_spec:
external_id:
created_at: 2026-12-10T10:29Z
---

# T-021-02 — Documentazione wizard in README e prompt di avvio AI

## Obiettivo
Documentare il questionario iniziale (`install.sh --wizard` / `tools/init-wizard.sh`) in `README.md` e `WORKFLOW.md` (radice e scaffold), aggiornando il prompt "Per la tua AI" per guidare l'utente sulle scelte di struttura multi-repo, team, rami e modelli.

## File toccati
Atomico: 1–2 file applicativi logici (≤ 10–15 min), disgiunti dagli altri task paralleli; test nuovi in file dedicati.
- `README.md`
- `WORKFLOW.md`
- `scaffold/common/WORKFLOW.md`

## Criteri di accettazione
- [ ] AC-1: `README.md` documenta `install.sh --wizard` e `tools/init-wizard.sh` (inclusi `--dry-run` e `--answers`) e aggiorna la sezione "Per la tua AI" includendo le domande su struttura multi-repo, ramo base protetto, team/client e modelli per livello.
- [ ] AC-2: `WORKFLOW.md` e `scaffold/common/WORKFLOW.md` citano il questionario iniziale e sono identici tra loro (`diff -u` exit 0).
- [ ] AC-3: `bash tools/task.sh check` passa senza regressioni.

## Note

## Log
- 2026-12-10T10:52Z — gentili76/pi@mac — claim (era todo)
- 2026-12-10T10:53Z — gentili76/pi@mac — preflight ok
