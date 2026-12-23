---
id: T-046-01
spec: SPEC-046
title: Separazione token netti e cache_tokens in task.sh, tab Consumi in board-view.py e SKILL.single.md
status: done
owner: andrea/worker-1@mac
claimed_at: 2026-12-16T15:06Z
branch: task/T-046-01-separazione-token-netti-e-cache-tokens-i
delivered_commit: 28f56a1640ced43556333a3eb90a1ce763a5c77a
approved_commit: 28f56a1640ced43556333a3eb90a1ce763a5c77a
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
created_at: 2026-12-16T15:06Z
review_mode: report
delivery_base: 64612d2a5801f8b88df7d07024d35a8e95ddc64a
model: gemini-4-neon
tokens: 3568162
review_report: reviews/T-046-01/round-1.json
review_model: gemini-4-neon
---

# T-046-01 — Separazione token netti e cache_tokens in task.sh, tab Consumi in board-view.py e SKILL.single.md

## Obiettivo
Separare i token netti (`input + output + cacheWrite` → `tokens`) dai token letti da cache (`cacheRead` → `cache_tokens`) in `tools/task.sh` e visualizzarli chiaramente (netti in evidenza + cache separata) nel tab `Consumi` di `tools/board-view.py`.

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
- [ ] AC-1: `_usage_mark_baseline` e `_usage_consume_delta` calcolano separatamente il delta di token netti (`input + output + cacheWrite`, con fallback `totalTokens` solo se `input`/`output` mancano) e `cacheRead`; `deliver`, `review` e `release --done` salvano `tokens` (netti) e `cache_tokens` (cacheRead) senza doppio conteggio.
- [ ] AC-2: `board --json` espone `tokens` e `cache_tokens` (`null` se assenti), e il tab `Consumi` in `board-view.py` usa i token netti come metrica principale affiancando la cache letta quando presente.
- [ ] AC-3: `scaffold/common/` e `dist/SKILL.single.md` sono allineati e i test `test-consumption-tracking.sh`, `test-board-consumption-tab.sh` e `task.sh check` passano senza errori.

## Note

## Log
- 2026-12-16T15:06Z — andrea/worker-1@mac — claim (era todo)
- 2026-12-16T15:06Z — andrea/worker-1@mac — preflight ok
- 2026-12-16T15:11Z — andrea/worker-1@mac — deliver 28f56a1640ced43556333a3eb90a1ce763a5c77a — owner andrea/worker-1@mac — Separazione token netti e cache_tokens in task.sh, board-view.py e SKILL.single.md — persona=andrea — membro=n/d — modello=gemini-4-neon — token=3568162
- 2026-12-16T15:11Z — and5irons@andferriw2 — review approve 28f56a1640ced43556333a3eb90a1ce763a5c77a — giro 1 — revisore andrea/reviewer@mac — reviews/T-046-01/round-1.json — persona=andrea — membro=n/d — modello=gemini-4-neon
- 2026-12-16T15:11Z — andrea/worker-1@mac — done
