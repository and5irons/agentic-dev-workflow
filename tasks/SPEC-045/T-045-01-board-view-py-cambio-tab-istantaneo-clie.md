---
id: T-045-01
spec: SPEC-045
title: board-view.py: cambio tab istantaneo client-side e Cache stale-while-revalidate non bloccante
status: in-progress
owner: andrea/worker-1@mac
claimed_at: 2026-12-16T09:47Z
branch: task/T-045-01-board-view-py-cambio-tab-istantaneo-clie
delivered_commit:
approved_commit: 
review_round:
criteria_format: ids
depends_on: 
covers:
level: forte
requires:
external_spec:
external_id:
walden_feature:
walden_task:
created_at: 2026-12-16T09:46Z
---

# T-045-01 — board-view.py: cambio tab istantaneo client-side e Cache stale-while-revalidate non bloccante

## Obiettivo
Rendere istantaneo il cambio tab in `board-view.py` tramite gestione client-side in `BOARD_JS` e rendere `Cache.get()` non bloccante (*stale-while-revalidate* con refresh in thread background).

## File toccati
- `tools/board-view.py`
- `scaffold/common/tools/board-view.py`
- `tests/test-board-performance.sh`

## Ambiente richiesto
Senza `requires:` il task chiede solo git e shell. Altrimenti una riga per capacità, con il motivo:
- `android-emulator`: es. i test strumentali girano su un AVD.

## Verifica preliminare fattibilità
Gate obbligatorio pre-implementazione: prima di scrivere codice o consumare token, il worker verifica che build e suite di test richieste dal task siano effettivamente eseguibili nell'ambiente corrente. Se manca la toolchain o un prerequisito bloccante (es. Xcode non aggiornato o SDK assente), si ferma subito e segnala il blocco senza modificare file.

## Livello del modello
- `forte`: perché serve un modello forte (es. area nuova, scelte di progetto). Scrivi `level: base` se il lavoro è
  meccanico e i criteri bastano a guidarlo: costa meno token.

## Criteri di accettazione
- [ ] AC-1: `BOARD_JS` intercetta il click sui tab `.portal-nav a` (senza modificatori Ctrl/Cmd/Shift/Alt), commuta la classe `.portal-active-<tab>` e aggiorna l'URL con `history.replaceState` senza ricaricare la pagina (mantenendo il fallback `href` e la CSP `script-src 'self'`).
- [ ] AC-2: Quando `Cache.value` è già presente e scaduto, `Cache.get()` restituisce immediatamente il valore in memoria (< 50 ms) e avvia al massimo un refresh in background.
- [ ] AC-3: `tests/test-board-performance.sh` e `tests/test-board-v064-ui.sh` passano senza regressioni.

## Note

## Log
- 2026-12-16T09:47Z — andrea/worker-1@mac — claim (era todo)
- 2026-12-16T09:47Z — andrea/worker-1@mac — preflight ok
