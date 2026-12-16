---
id: T-047-01
spec: SPEC-047
title: Calcolo AI credits e cost_usd da token in task.sh, retro e tab Consumi + SKILL.single.md
status: done
owner: andrea/worker-1@mac
claimed_at: 2026-12-16T15:54Z
branch: task/T-047-01-calcolo-ai-credits-e-cost-usd-da-token-i
delivered_commit: 0ca3019bf81988b3f22b69f25db1b94ef8266c4d
approved_commit: 0ca3019bf81988b3f22b69f25db1b94ef8266c4d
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
created_at: 2026-12-16T15:53Z
review_mode: report
delivery_base: fbce64d7cee02fc1cea267c8773e4439d1a08823
model: gemini-4-neon
tokens: 54575
cache_tokens: 2785624
review_report: reviews/T-047-01/round-1.json
review_model: gemini-4-neon
---

# T-047-01 — Calcolo AI credits e cost_usd da token in task.sh, retro e tab Consumi + SKILL.single.md

## Obiettivo
Calcolare e salvare `cost_usd` e `credits` (derivati da `usage.cost.total` dei token e `CREDIT_USD`, default `0.01`) in `tools/task.sh`, esporli in `board --json`, `task.sh retro` e nel tab `Consumi` di `tools/board-view.py`, allineare `scaffold/common/` e rigenerare `dist/SKILL.single.md`.

## File toccati
- `tools/task.sh`
- `scaffold/common/tools/task.sh`
- `tools/board-view.py`
- `scaffold/common/tools/board-view.py`
- `dist/SKILL.single.md`
- `tests/test-consumption-tracking.sh`
- `tests/test-board-consumption-tab.sh`

## Ambiente richiesto
Senza `requires:` il task chiede solo git e shell. Altrimenti una riga per capacità, con il motivo:
- `android-emulator`: es. i test strumentali girano su un AVD.

## Verifica preliminare fattibilità
Gate obbligatorio pre-implementazione: prima di scrivere codice o consumare token, il worker verifica che build e suite di test richieste dal task siano effettivamente eseguibili nell'ambiente corrente. Se manca la toolchain o un prerequisito bloccante (es. Xcode non aggiornato o SDK assente), si ferma subito e segnala il blocco senza modificare file.

## Livello del modello
- `forte`: perché serve un modello forte (es. area nuova, scelte di progetto). Scrivi `level: base` se il lavoro è
  meccanico e i criteri bastano a guidarlo: costa meno token.

## Criteri di accettazione
- [ ] AC-1: `_usage_mark_baseline` e `_usage_consume_delta` leggono anche `usage.cost.total` da `PI_SESSION_FILE`, calcolano `d_cost` e `d_credits = d_cost / CREDIT_USD` (default `0.01`) e `deliver`/`review`/`release --done` accumulano `cost_usd:` e `credits:` nel frontmatter del task (senza doppio conteggio).
- [ ] AC-2: `board --json` espone `cost_usd` e `credits` (`null` se assenti), `task.sh retro` include il riepilogo AI credits e costo stimato nella bozza di retrospettiva, e il tab `Consumi` in `board-view.py` mostra AI credits e `$` sia nel riepilogo globale (inclusi modello e agente/macchina) sia per Spec e per singolo task.
- [ ] AC-3: `scaffold/common/` e `dist/SKILL.single.md` sono allineati; `task.sh check`, `test-consumption-tracking.sh`, `test-board-consumption-tab.sh` e `test-task-model-tokens.sh` passano senza errori.

## Note

## Log
- 2026-12-16T15:54Z — andrea/worker-1@mac — claim (era todo)
- 2026-12-16T15:54Z — andrea/worker-1@mac — preflight ok
- 2026-12-16T16:00Z — andrea/worker-1@mac — deliver 0ca3019bf81988b3f22b69f25db1b94ef8266c4d — owner andrea/worker-1@mac — AI credits e costo stimato da token in task.sh, retro e tab Consumi — persona=andrea — membro=n/d — modello=gemini-4-neon — token=54575
- 2026-12-16T16:00Z — and5irons@andferriw2 — review approve 0ca3019bf81988b3f22b69f25db1b94ef8266c4d — giro 1 — revisore andrea/reviewer@mac — reviews/T-047-01/round-1.json — persona=andrea — membro=n/d — modello=gemini-4-neon
- 2026-12-16T16:00Z — andrea/worker-1@mac — done
