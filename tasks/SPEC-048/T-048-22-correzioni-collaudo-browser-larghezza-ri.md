---
id: T-048-22
spec: SPEC-048
title: Correzioni collaudo browser: larghezza ridotta, conteggi filtrati e link offline
status: in-progress
owner: and5irons/worker04822@andferriw2
claimed_at: 2026-12-22T15:43Z
branch: task/T-048-22-correzioni-collaudo-browser-larghezza-ri
delivered_commit:
approved_commit: 
review_round:
criteria_format: ids
depends_on: T-048-17
covers: R1.AC3, R5.AC1, R5.AC2
level: forte
estimate: 90m
requires: git, python3
external_spec:
external_id:
walden_feature:
walden_task:
created_at: 2026-12-22T15:40Z
---

# T-048-22 — Correzioni collaudo browser: larghezza ridotta, conteggi filtrati e link offline

## Obiettivo
Correggere i difetti D-1, D-4 e D-5 emersi dal collaudo `docs/collaudi/SPEC-048-browser.md` senza cambiare i requisiti: nessun taglio a larghezza ridotta, conteggi coerenti con i filtri, HTML salvato autonomo.

## File toccati
- `tools/impact_page.py` e `scaffold/common/tools/impact_page.py` (copia identica)
- `tools/impact_controls.py` e `scaffold/common/tools/impact_controls.py` (copia identica)
- `tools/board-view.py` e `scaffold/common/tools/board-view.py` (copia identica; solo il link di ritorno alla postazione, D-5)
- `tests/test-impact-route.sh` (adeguare le asserzioni sul link di ritorno)
- `tests/test-impact-responsive.sh` (nuovo)

## Ambiente richiesto
- `git`: checkout e revisioni di riferimento.
- `python3`: pagina e verifiche.
- Facoltativo: Google Chrome headless per la prova a 375 e 320 px; senza browser reale fermarsi e segnalarlo, senza simulare l'esito.

## Verifica preliminare fattibilità
Prima di modificare file verificare spec congelata, dipendenze, checkout e policy rami. Leggere i difetti D-1, D-4 e D-5 nel documento di collaudo. Se manca un prerequisito obbligatorio fermarsi e segnalare il blocco.

## Livello del modello
`forte` — richiede riprodurre i difetti nel browser e verificare l'assenza di regressioni su stampa e tabella.

## Criteri di accettazione
- [ ] AC-1 (D-1, R1.AC3): A 375 e 320 px la pagina non scorre in orizzontale: le revisioni lunghe vanno a capo e il menu «Livello» resta nella larghezza; tastiera e tabella restano funzionanti. Provato in browser reale con scrollWidth uguale alla larghezza della finestra.
- [ ] AC-2 (D-4, R5.AC2): Con un filtro attivo i conteggi di piani e blocchi riflettono gli elementi mostrati e un piano senza elementi non è disegnato vuoto; PNG e PDF dichiarano gli stessi conteggi.
- [ ] AC-3 (D-5, R5.AC1): L'HTML salvato non contiene link che puntano alla postazione (come `/?tab=specs`) né altra risorsa non autonoma; riaperto a server spento non fa richieste oltre al file.
- [ ] AC-4: Nessuna regressione: test impact esistenti, copie scaffold identiche con `cmp`, stampa invariata.

## Verifica
```bash
bash tests/test-impact-responsive.sh && bash tests/test-impact-page.sh && bash tests/test-impact-export.sh && cmp tools/impact_page.py scaffold/common/tools/impact_page.py && cmp tools/impact_controls.py scaffold/common/tools/impact_controls.py
```
Esito atteso: codice 0 e riscontro documentato dei criteri.

## Note
Fuori perimetro e già dichiarati come limiti noti: D-2 (scena molto piccola a viewport stretto), D-3 (scostamenti estetici), D-6 (colonne del PDF). Aggiungere al documento di collaudo non è richiesto; registrare nel referto SHA, comandi ed esiti. Verifica di blocco comune: T-048-21.

## Log
- 2026-12-22T15:43Z — and5irons/worker04822@andferriw2 — claim (era todo)
- 2026-12-22T15:43Z — and5irons/worker04822@andferriw2 — preflight ok: git python3
- 2026-12-22T15:44Z — and5irons/worker04822@andferriw2 — preflight ok: git python3
