---
id: T-044-01
spec: SPEC-044
title: Raccolta automatica modello e delta token per task e aggregazione board --json
status: done
owner: andrea/worker-1@mac
claimed_at: 2026-12-16T08:39Z
branch: task/T-044-01-raccolta-automatica-modello-e-delta-toke
delivered_commit: 39605d8c50c8642f3eecd76467c1adde31564c5a
approved_commit: 39605d8c50c8642f3eecd76467c1adde31564c5a
review_round: 1
criteria_format: ids
depends_on: 
covers:
level: forte
requires:
external_spec:
external_id:
walden_feature:
walden_task:
created_at: 2026-12-16T08:38Z
review_mode: report
delivery_base: 8a424991ab8363411761bc4a00d7aa4f68a685f8
model: gemini-4-neon
review_report: reviews/T-044-01/round-1.json
review_model: gemini-4-neon
---

# T-044-01 — Raccolta automatica modello e delta token per task e aggregazione board --json

## Obiettivo
Rendere funzionante e automatico il tracciamento di modello e delta token per singolo task in `tools/task.sh` (checkpoint sessione al `claim`, delta esatto a `deliver`/`review`/`release`, auto-rilevamento modello da env) ed esporre `reviewer` e i dati di consumo in `board --json`.

## File toccati
- `tools/task.sh`
- `scaffold/common/tools/task.sh`
- `tests/test-consumption-tracking.sh`

## Ambiente richiesto
Senza `requires:` il task chiede solo git e shell. Altrimenti una riga per capacità, con il motivo:
- `android-emulator`: es. i test strumentali girano su un AVD.

## Verifica preliminare fattibilità
Gate obbligatorio pre-implementazione: prima di scrivere codice o consumare token, il worker verifica che build e suite di test richieste dal task siano effettivamente eseguibili nell'ambiente corrente. Se manca la toolchain o un prerequisito bloccante (es. Xcode non aggiornato o SDK assente), si ferma subito e segnala il blocco senza modificare file.

## Livello del modello
- `forte`: perché serve un modello forte (es. area nuova, scelte di progetto). Scrivi `level: base` se il lavoro è
  meccanico e i criteri bastano a guidarlo: costa meno token.

## Criteri di accettazione
- [ ] AC-1: `deliver`, `review` e `release --done` rilevano automaticamente il modello dall'ambiente (`PI_MODEL`, `TASKFLOW_MODEL`, `CLAUDE_MODEL`, `ANTHROPIC_MODEL`, `CODEX_MODEL`, `OPENAI_MODEL`) quando `--model` non è passato esplicitamente (senza sovrascrivere `--model` esplicito).
- [ ] AC-2: Quando `PI_SESSION_FILE` è presente, `claim` salva un checkpoint locale dei token cumulati in `.git/taskflow-usage/` e `deliver`/`review`/`release --done` registrano il delta reale del singolo task (senza doppio conteggio su task sequenziali nella stessa sessione); in assenza di sorgente misurabile non vengono inventati token.
- [ ] AC-3: `board --json` espone per ogni task `model`, `review_model`, `reviewer`, `tokens` e `owner` (agente/macchina), e `tests/test-consumption-tracking.sh` passa integralmente.

## Note

## Log
- 2026-12-16T08:39Z — andrea/worker-1@mac — claim (era todo)
- 2026-12-16T08:39Z — andrea/worker-1@mac — preflight ok
- 2026-12-16T08:42Z — andrea/worker-1@mac — deliver 39605d8c50c8642f3eecd76467c1adde31564c5a — owner andrea/worker-1@mac — Raccolta automatica modello e delta token da sessione + reviewer — persona=andrea — membro=n/d — modello=gemini-4-neon
- 2026-12-16T08:42Z — and5irons@andferriw2 — review approve 39605d8c50c8642f3eecd76467c1adde31564c5a — giro 1 — revisore andrea/reviewer@mac — reviews/T-044-01/round-1.json — persona=andrea — membro=n/d — modello=gemini-4-neon
- 2026-12-16T08:42Z — andrea/worker-1@mac — done
