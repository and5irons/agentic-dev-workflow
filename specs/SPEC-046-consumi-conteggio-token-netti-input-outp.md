---
id: SPEC-046
title: Consumi: conteggio token netti (input+output+cacheWrite) separati da cacheRead
status: frozen
author: and5irons@andferriw2
created_at: 2026-12-16T09:30Z
frozen_at: 2026-12-16T15:06Z
amends: SPEC-044
target: corrente
lane_branch:
external_spec:
external_id:
walden_feature:
---

# SPEC-046 — Consumi: conteggio token netti (input+output+cacheWrite) separati da cacheRead

Origine: nel tab `Consumi` introdotto in `v0.7.2`, l'uso di `usage.totalTokens` includeva tutti i `cacheRead` ripetuti a ogni tool call (~95% del numero), rendendo i valori poco leggibili (~2M per task) rispetto ai token effettivi (`input + output + cacheWrite`, ~40–60k).

## 1. Requisito funzionale

- **RF-1 · Separazione token netti e cache in `tools/task.sh`.**
  - `_usage_mark_baseline` e `_usage_consume_delta` calcolano separatamente dal file di sessione (`PI_SESSION_FILE`):
    - **token netti**: `input + output + cacheWrite` (o `input_tokens + output_tokens`; fallback su `totalTokens` solo se il record non espone `input`/`output`);
    - **token cache**: `cacheRead`.
  - `deliver`, `review` e `release --done` registrano i token netti nel campo `tokens:` e i token letti da cache nel nuovo campo opzionale `cache_tokens:` (accumulati per task, senza doppio conteggio).
  - `task.sh board --json` espone sia `tokens` (netti) sia `cache_tokens` (`null` se assenti).
- **RF-2 · Visualizzazione netti + cache nel tab `Consumi` di `board-view.py`.**
  - Il tab `Consumi` usa i **token netti** come metrica principale (totale globale, totale per Spec, dettaglio per singolo Task e barre proporzionali) e mostra separatamente la **cache letta** (`cache 2,1M`) quando `cache_tokens > 0`.

## 2. Struttura
- `tools/task.sh`, `scaffold/common/tools/task.sh`
- `tools/board-view.py`, `scaffold/common/tools/board-view.py`
- `dist/SKILL.single.md`
- `tests/test-consumption-tracking.sh`, `tests/test-board-consumption-tab.sh`

## 3. Task
1. `T-046-01` — Separazione token netti (`tokens`) e `cache_tokens` in `task.sh`, tab `Consumi` in `board-view.py`, test e `SKILL.single.md`
