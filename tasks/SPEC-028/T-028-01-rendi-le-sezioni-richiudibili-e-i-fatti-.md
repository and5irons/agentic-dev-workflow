---
id: T-028-01
spec: SPEC-028
title: Rendi le sezioni richiudibili e i Fatti filtrabili per più autori
status: done
owner: gentili76/pi@mac
claimed_at: 2026-12-10T15:22Z
branch: task/T-028-01-rendi-le-sezioni-richiudibili-e-i-fatti
delivered_commit: 97d7ae33f0e918e5b3534e303c0ef088a39c6280
approved_commit: 97d7ae33f0e918e5b3534e303c0ef088a39c6280
review_round: 1
criteria_format: ids
depends_on:
level: base
estimate: 20m
requires:
external_spec:
external_id:
created_at: 2026-12-10T15:13Z
review_mode: report
delivery_base: cfa475f5b4a5f5cd575a3d74d62a82fed58ab98e
review_report: reviews/T-028-01/round-1.json
---

# T-028-01 — Rendi le sezioni richiudibili e i Fatti filtrabili per più autori

## Obiettivo
Rendere più facile consultare la dashboard: sezioni informative richiudibili e multiselezione di autori nella vista **Fatti**.

## File toccati
- `tools/board-view.py`
- `scaffold/common/tools/board-view.py`
- `tests/test-board-sections-and-authors.sh`

## Ambiente richiesto
Git e Python 3 per i test del renderer.

## Livello del modello
- `base`: modifica al renderer e ai filtri con scenari di verifica circoscritti.

## Criteri di accettazione
- [ ] AC-1: Ogni sezione informativa visibile, comprese le sezioni laterali, usa `<details>` e `<summary>`; il titolo e l’eventuale contatore sono visibili da chiusa. Le regole di visibilità e le impostazioni iniziali del Grafo e degli Sviluppi futuri non cambiano.
- [ ] AC-2: In **Fatti**, selezionare due autori mostra l’unione dei risultati e indica entrambi come attivi; deselezionarne uno mantiene l’altro. **Tutti** non si combina con altri autori: azzera la selezione, come deselezionare l’ultimo autore.
- [ ] AC-3: I link del filtro conservano vista e repository; cambiare vista o repository e ricaricare l’URL non azzera gli autori selezionati. Gli URL con un solo `done_author` restano validi. Il filtro non modifica le altre sezioni o i conteggi globali.
- [ ] AC-4: Le due copie del renderer sono identiche. Passano `bash tests/test-board-sections-and-authors.sh`, i test esistenti dei filtri e `bash tools/task.sh check`.

## Note

## Log
- 2026-12-10T15:15Z — andrea/sonnet@mac — preflight ok
- 2026-12-10T15:22Z — gentili76/pi@mac — claim (era todo)
- 2026-12-10T15:22Z — gentili76/pi@mac — preflight ok
- 2026-12-10T15:25Z — gentili76/pi@mac — deliver 97d7ae33f0e918e5b3534e303c0ef088a39c6280 — owner gentili76/pi@mac — Passati test-board-sections-and-authors.sh (incl. HTTP con multi-autore e refresh), test-board-filters.sh e task.sh check dopo rebase. Passati anche test-spec-parked.sh e i test di grafo, ordine e formattazione della dashboard nel checkout di lavoro. — persona=gentili76 — membro=n/d — modello=n/d
- 2026-12-10T15:27Z — gentili76/pi-review@mac — review approve 97d7ae33f0e918e5b3534e303c0ef088a39c6280 — giro 1 — revisore gentili76/pi-review@mac — reviews/T-028-01/round-1.json — persona=gentili76 — membro=n/d — modello=n/d
- 2026-12-10T15:36Z — gentili76/pi@mac — done
