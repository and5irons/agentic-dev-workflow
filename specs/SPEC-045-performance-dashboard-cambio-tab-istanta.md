---
id: SPEC-045
title: Performance dashboard: cambio tab istantaneo, cache stale-while-revalidate e lettura batch board
status: frozen
author: and5irons@andferriw2
created_at: 2026-12-16T09:05Z
frozen_at: 2026-12-16T09:47Z
amends:
target: corrente
lane_branch:
external_spec:
external_id:
walden_feature:
---

# SPEC-045 — Performance dashboard: cambio tab istantaneo, cache stale-while-revalidate e lettura batch board

Origine: latenza ~11s osservata al cambio tab nella Postazione su repository con ~45 spec e ~150 task/referti (`board --json` sincrono e bloccante in `Cache.get()`, più centinaia di subprocess `git show`).

## 1. Requisito funzionale

- **RF-1 · Cambio tab istantaneo lato client (`board-view.py` / `BOARD_JS`).**
  - I pulsanti tab nella navigazione a portale (`.portal-nav a.ptab-btn`) commutano istantaneamente la classe `.portal-active-<tab>` sul proprio `.portal` e aggiornano l'URL tramite `history.replaceState` senza ricaricare la pagina (0 ms), mantenendo il fallback link `href="?tab=..."` per browser senza JS o apertura in nuova scheda.
- **RF-2 · Cache *stale-while-revalidate* non bloccante (`board-view.py`).**
  - Quando `Cache.value` è già popolato e supera il TTL `every`, `Cache.get()` restituisce **immediatamente** l'ultimo snapshot in memoria e avvia un solo refresh in background (thread dedicato), così né `GET /` né `GET /state-hash` restano mai bloccati sul `git fetch` o su `task.sh board --json`.
  - Solo al primissimo avvio (quando `Cache.value is None`) si attende la prima lettura.
- **RF-3 · Lettura batch `git cat-file --batch` in `tools/task.sh` (`_board_reviews` e `_board_retro_pending`).**
  - Sostituire i loop di subprocess `git show` in `_board_reviews` e `_board_retro_pending` con lettura batch (`git cat-file --batch`), riducendo drasticamente il tempo di `task.sh board --json` a parità di output JSON.

## 2. Struttura
- `tools/board-view.py`, `scaffold/common/tools/board-view.py`
- `tools/task.sh`, `scaffold/common/tools/task.sh`
- `tests/test-board-performance.sh`

## 3. Fuori scopo
- Rimozione del `git fetch` remoto in `task.sh board` (resta invariato per mantenere lo stato sincronizzato col remoto).

## 4. Task
1. `T-045-01` — `board-view.py`: cambio tab istantaneo client-side in `BOARD_JS` e `Cache` stale-while-revalidate non bloccante + test
2. `T-045-02` — `tools/task.sh`: lettura batch `git cat-file --batch` in `_board_reviews` e `_board_retro_pending`, allineamento `scaffold/common/` e rigenerazione `dist/SKILL.single.md`
