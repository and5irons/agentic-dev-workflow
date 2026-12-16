---
id: SPEC-047
title: Consumi: AI credits e costo stimato derivati dai token in task.sh, retro e tab Consumi
status: frozen
author: and5irons@andferriw2
created_at: 2026-12-16T09:50Z
frozen_at: 2026-12-16T15:54Z
amends: SPEC-046
target: corrente
lane_branch:
external_spec:
external_id:
walden_feature:
---

# SPEC-047 — Consumi: AI credits e costo stimato derivati dai token in task.sh, retro e tab Consumi

Origine: completare la filiera `token → AI credits → costo stimato ($)` sia per singolo task e per Spec nella dashboard (`Consumi`) sia nella bozza di retrospettiva (`task.sh retro`), per la release **0.7.5**.

## 1. Requisito funzionale

- **RF-1 · Calcolo delta `cost_usd` e `credits` da sessione (`tools/task.sh`).**
  - Parametro opzionale `CREDIT_USD` in `.taskflow` (default `0.01`, ovvero 1 AI Credit = $0.01).
  - `_usage_mark_baseline` e `_usage_consume_delta` leggono anche `usage.cost.total` dai JSONL di `pi` (e `cost-state.totalCostUSD` di Claude Code), calcolano il delta di costo del singolo task (`d_cost`) senza doppio conteggio e derivano gli AI Credits (`d_credits = d_cost / CREDIT_USD`).
  - `deliver`, `review` e `release --done` accumulano nei campi opzionali `cost_usd:` e `credits:` del frontmatter del task.
  - `board --json` espone per ogni task `cost_usd` e `credits` (`null` se assenti).
- **RF-2 · Tab `Consumi` in `board-view.py` con AI credits e costo stimato.**
  - Mostra **AI Credits** e **Costo stimato ($)** accanto ai token netti e alla cache sia nel riepilogo globale (inclusi breakdown per modello e per agente/macchina) sia nella vista gerarchica **Spec → singoli Task**.
- **RF-3 · Riepilogo AI credits e costo nella bozza di retrospettiva (`task.sh retro`).**
  - Quando i task di una spec registrano `credits` / `cost_usd`, `task.sh retro` stampa una riga sintetica con il totale di AI credits e costo stimato della spec nella bozza `docs/retrospettive/SPEC-NNN.md`.

## 2. Struttura
- `tools/task.sh`, `scaffold/common/tools/task.sh`
- `tools/board-view.py`, `scaffold/common/tools/board-view.py`
- `dist/SKILL.single.md`
- `tests/test-consumption-tracking.sh`, `tests/test-board-consumption-tab.sh`

## 3. Task
1. `T-047-01` — Calcolo `cost_usd` e `credits` in `task.sh`, esposizione in `board --json` / `retro` / tab `Consumi`, test e `SKILL.single.md`
