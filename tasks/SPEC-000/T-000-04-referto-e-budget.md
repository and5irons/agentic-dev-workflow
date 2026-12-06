---
id: T-000-04
spec: SPEC-000
title: Referto per criterio e budget di revisione
status: in-review
owner: andrea/codex@mac
claimed_at: 2026-12-06T08:31Z
branch: task/T-000-04-referto-e-budget
depends_on: T-000-03
created_at: 2026-12-04
approved_commit: 
delivered_commit: d090bd4912dba721907e4e052dae5662701edd12
---

# T-000-04 — Referto per criterio e budget di revisione

## Obiettivo
Accettare referti completi sullo SHA consegnato e limitare i giri automatici.

## File toccati
- `scaffold/common/tools/task.sh`
- `scaffold/common/review-report.schema.json`
- `install.sh`
- `tools/build-single.py`
- `tests/test.sh`

## Criteri di accettazione
- [ ] Un referto valido contiene un esito e un’evidenza per ogni criterio, oltre a task, giro, revisore e SHA. Solo tutti i criteri passati consentono l’approvazione.
- [ ] Referto incompleto, autore coincidente con l’owner, giro duplicato o SHA superato non modificano l’approvazione.
- [ ] Un esito negativo apre changes-requested. Dopo due referti validi, ogni revisione ulteriore richiede una decisione umana registrata, anche se un'approvazione è diventata obsoleta.
- [ ] L’orchestratore registra referto e metadati insieme. Sessione interrotta e handoff non azzerano il contatore.

## Note
RF-4, RF-5, RF-6. Il revisore restituisce il file da una sessione in sola lettura.

## Log
- 2026-12-06T08:31Z — andrea/codex@mac — claim (era todo)
- 2026-12-06T08:36Z — andrea/codex@mac — deliver d090bd4912dba721907e4e052dae5662701edd12 — owner andrea/codex@mac — bash tests/test.sh su macOS: 383 passati, 0 falliti. Verificati referti, correzioni, budget, retry e merge di prova.
