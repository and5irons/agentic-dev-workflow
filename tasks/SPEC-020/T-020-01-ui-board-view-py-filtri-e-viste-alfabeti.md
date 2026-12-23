---
id: T-020-01
spec: SPEC-020
title: UI board-view.py: filtri e viste alfabetica, per autore e per tempistiche
status: done
level: base
estimate: 20m
owner: andrea/sonnet@mac
claimed_at: 2026-12-10T13:48Z
branch: task/T-020-01-ui-board-view-py-filtri-e-viste-alfabeti
delivered_commit: a9b6cee5d837e4f17243e8a100c7f8eae09744e5
approved_commit: a9b6cee5d837e4f17243e8a100c7f8eae09744e5
review_round: 1
criteria_format: ids
depends_on: T-019-01
requires:
external_spec:
external_id:
created_at: 2026-12-10T10:11Z
review_mode: report
delivery_base: 5151f379fc027a238b4272605275a907a0ce6e87
review_report: reviews/T-020-01/round-1.json
---

# T-020-01 — UI board-view.py: filtri e viste alfabetica, per autore e per tempistiche

## Obiettivo
Aggiungere nella sezione `fatti` della dashboard `board-view.py` i controlli di vista/ordinamento (più recenti, alfabetica, per autore, per tempistiche) e il filtro rapido per autore, preservandoli durante l'auto-refresh.

## File toccati
Atomico: 1–2 file applicativi logici (≤ 10–15 min), disgiunti dagli altri task paralleli; test nuovi in file dedicati.
- `tools/board-view.py`
- `scaffold/common/tools/board-view.py`
- `tests/test-board-filters.sh`

## Criteri di accettazione
- [ ] AC-1: La sezione `fatti` di `board-view.py` espone il selettore di vista/ordinamento con le 4 modalità: **Più recenti** (default), **Alfabetica (ID)**, **Per autore** e **Per tempistiche** (durata calcolata da `claimed_at` → `completed_at` o `estimate`, con durata mostrata se disponibile).
- [ ] AC-2: È presente un filtro per autore (`owner` / persona) combinabile con la vista selezionata; sia la vista sia il filtro restano invariati durante il refresh automatico della dashboard.
- [ ] AC-3: `tools/board-view.py` e `scaffold/common/tools/board-view.py` sono identici; `python3 -m py_compile tools/board-view.py`, `bash tests/test-board-filters.sh` e `bash tools/task.sh check` passano.

## Note

## Log
- 2026-12-10T13:48Z — andrea/sonnet@mac — claim (era todo)
- 2026-12-10T13:48Z — andrea/sonnet@mac — preflight ok
- 2026-12-10T13:52Z — andrea/orchestratore@mac — deliver a9b6cee5d837e4f17243e8a100c7f8eae09744e5 — owner andrea/sonnet@mac — viste recent/alpha/author/duration + filtro done_author HTML puro CSP-safe; test-board-filters + test-board-done-order + test-board-estimate + check ok — persona=andrea — membro=n/d — modello=github-copilot/claude-sonnet-5.5
- 2026-12-10T13:56Z — andrea/orchestratore@mac — review approve a9b6cee5d837e4f17243e8a100c7f8eae09744e5 — giro 1 — revisore andrea/codex@mac — reviews/T-020-01/round-1.json — persona=andrea — membro=n/d — modello=github-copilot/gpt-5.3-codex
- 2026-12-10T13:56Z — andrea/sonnet@mac — done
