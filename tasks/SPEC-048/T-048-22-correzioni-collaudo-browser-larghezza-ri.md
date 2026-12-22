---
id: T-048-22
spec: SPEC-048
title: Correzioni collaudo browser: larghezza ridotta, conteggi filtrati e link offline
status: done
owner: and5irons/worker04822@andferriw2
claimed_at: 2026-12-22T15:43Z
branch: task/T-048-22-correzioni-collaudo-browser-larghezza-ri
delivered_commit: 0c2666cfcedefc0774d120b313bdd6f9992fdfe6
approved_commit: 0c2666cfcedefc0774d120b313bdd6f9992fdfe6
review_round: 1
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
review_mode: report
delivery_base: 45c6d932fffdf7bbd53d66e18068ac546cb91bc7
model: claude-sonnet-5.5
tokens: 622503
cache_tokens: 10782825
cost_usd: 3.5738
credits: 357.38
credit_source: estimated
usage_breakdown: worker|claude-sonnet-5.5|622503|10782825|3.5738|4|0
review_report: reviews/T-048-22/round-1.json
review_model: claude-sonnet-5.5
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
- 2026-12-22T15:54Z — and5irons/worker04822@andferriw2 — deliver 0c2666cfcedefc0774d120b313bdd6f9992fdfe6 — owner and5irons/worker04822@andferriw2 — Prove in Chrome 159 headless (DevTools): bash tests/test-impact-responsive.sh (36 controlli: 375/320 px senza scorrimento orizzontale, tastiera e tabella, conteggi con filtro in scena/PNG/stampa, file salvato e riaperto a server spento senza link né richieste); test-impact-page, -export, -route, -controls, -print, -install, -isolation, -scene OK; cmp copie scaffold (page, controls, board-view) OK; PDF di stampa invariato (12 pagine, stesso peso) rispetto alla base. Perimetro esteso a board-view.py e test-impact-route.sh per D-5 su approvazione. Fuori perimetro: D-2, D-3, D-6. — persona=and5irons — membro=n/d — modello=claude-sonnet-5.5 — token=144471
- 2026-12-22T15:59Z — Andrea@andferriw2 — review approve 0c2666cfcedefc0774d120b313bdd6f9992fdfe6 — giro 1 — revisore revisore-indipendente/claude-sonnet-5.5 — reviews/T-048-22/round-1.json — persona=revisore-indipendente/claude-sonnet-5.5 — membro=n/d — modello=claude-sonnet-5.5
- 2026-12-22T16:00Z — and5irons/worker04822@andferriw2 — done — token=478032
