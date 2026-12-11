---
id: T-038-05
spec: SPEC-038
title: Diagnostica porta occupata in avvia.sh e gate fattibilità build/test in template e AGENTIC.md
status: in-review
owner: andrea/worker-3@mac
claimed_at: 2026-12-11T14:29Z
branch: task/T-038-05-diagnostica-porta-occupata-in-avvia-sh-e
delivered_commit: a9f2ce297566a53c2ddd25344d8072631bdacc30
approved_commit: a9f2ce297566a53c2ddd25344d8072631bdacc30
review_round: 1
criteria_format: ids
depends_on: 
level: base
requires:
external_spec:
external_id:
created_at: 2026-12-11T14:26Z
review_mode: report
delivery_base: 9a250befcc05a60eb8bb477bb974e1c9d6f5792e
review_report: reviews/T-038-05/round-1.json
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
- [x] AC-1: Quando la porta richiesta in `avvia.sh` è già occupata (`Address already in use`), stampa un messaggio diagnostico chiaro con la porta, eventuale PID/processo occupante (best-effort) e suggerimento di `--port <N>`.
- [x] AC-2: `tasks/_TEMPLATE.md` e `AGENTIC.md` (inclusi `scaffold/common/`) includono il gate obbligatorio pre-implementazione: verificare la fattibilità di build e test nell'ambiente corrente prima di scrivere codice o consumare token.
- [x] AC-3: Le copie in `tools/` / root e `scaffold/common/` sono allineate e `bash tests/test-avvia-port-and-template.sh` + `bash tools/task.sh check` passano.

## Note

## Log
- 2026-12-11T14:29Z — andrea/worker-3@mac — claim (era todo)
- 2026-12-11T14:30Z — andrea/worker-3@mac — preflight ok
- 2026-12-11T14:42Z — andrea/orchestratore@mac — deliver a9f2ce297566a53c2ddd25344d8072631bdacc30 — owner andrea/worker-3@mac — test-avvia-port-and-template.sh e test-board-restart.sh ok — persona=andrea — membro=n/d — modello=n/d
- 2026-12-11T14:50Z — andrea/orchestratore@mac — review approve a9f2ce297566a53c2ddd25344d8072631bdacc30 — giro 1 — revisore andrea/revisore@mac — reviews/T-038-05/round-1.json — persona=andrea — membro=n/d — modello=n/d
- 2026-12-11T15:04Z — andrea/worker-3@mac — done (integrato su develop inclusa modifica a tasks/_TEMPLATE.md)
