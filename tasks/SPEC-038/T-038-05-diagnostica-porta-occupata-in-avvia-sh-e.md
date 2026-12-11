---
id: T-038-05
spec: SPEC-038
title: Diagnostica porta occupata in avvia.sh e gate fattibilità build/test in template e AGENTIC.md
status: in-progress
owner: andrea/worker-3@mac
claimed_at: 2026-12-11T14:29Z
branch: task/T-038-05-diagnostica-porta-occupata-in-avvia-sh-e
delivered_commit:
approved_commit: 
review_round:
criteria_format: ids
depends_on: 
level: base
requires:
external_spec:
external_id:
created_at: 2026-12-11T14:26Z
---

# T-038-05 — Diagnostica porta occupata in avvia.sh e gate fattibilità build/test in template e AGENTIC.md

## Obiettivo
Migliorare la diagnostica di porta occupata in `avvia.sh` e inserire il gate preliminare di fattibilità build/test nei template dei task e in `AGENTIC.md`.

## File toccati
- `tools/avvia.sh`
- `scaffold/common/tools/avvia.sh`
- `tasks/_TEMPLATE.md`
- `scaffold/common/tasks/_TEMPLATE.md`
- `AGENTIC.md`
- `scaffold/common/AGENTIC.md`
- `tests/test-avvia-port-and-template.sh` (nuovo)

## Ambiente richiesto
Solo git, bash e python3.

## Livello del modello
- `base`.

## Criteri di accettazione
- [ ] AC-1: Quando la porta richiesta in `avvia.sh` è già occupata (`Address already in use`), stampa un messaggio diagnostico chiaro con la porta, eventuale PID/processo occupante (best-effort) e suggerimento di `--port <N>`.
- [ ] AC-2: `tasks/_TEMPLATE.md` e `AGENTIC.md` (inclusi `scaffold/common/`) includono il gate obbligatorio pre-implementazione: verificare la fattibilità di build e test nell'ambiente corrente prima di scrivere codice o consumare token.
- [ ] AC-3: Le copie in `tools/` / root e `scaffold/common/` sono allineate e `bash tests/test-avvia-port-and-template.sh` + `bash tools/task.sh check` passano.

## Note

## Log
- 2026-12-11T14:29Z — andrea/worker-3@mac — claim (era todo)
- 2026-12-11T14:30Z — andrea/worker-3@mac — preflight ok
