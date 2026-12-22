---
id: T-048-09
spec: SPEC-048
title: Pagina e tabella accessibile
status: done
owner: and5irons/worker04809@andferriw2
claimed_at: 2026-12-21T18:03Z
branch: task/T-048-09-pagina-e-tabella-accessibile
delivered_commit: 28cf20ed4ebec08fc3cc794323ed654012962d02
approved_commit: 28cf20ed4ebec08fc3cc794323ed654012962d02
review_round: 1
criteria_format: ids
depends_on: T-048-08
covers: R1.AC3
level: forte
estimate: 45m
requires: git, python3
external_spec:
external_id:
walden_feature:
walden_task:
created_at: 2026-12-21T14:58Z
review_mode: report
delivery_base: c11c9681c9412be5cb59a159418b293841699e99
model: claude-sonnet-5.5
review_report: reviews/T-048-09/round-1.json
review_model: claude-sonnet-5.5
tokens: 244508
cache_tokens: 3912213
cost_usd: 1.4721
credits: 147.21
credit_source: estimated
usage_breakdown: review|claude-sonnet-5.5|243955|3868408|1.4648|2|0;worker|claude-sonnet-5.5|553|43805|0.0073|1|0
---

# T-048-09 — Pagina e tabella accessibile

## Obiettivo
Rendere dal modello una pagina HTML semantica, responsiva e navigabile anche senza scena.

## File toccati
- `tools/impact_page.py`
- `scaffold/common/tools/impact_page.py`
- `tests/test-impact-page.sh`

## Ambiente richiesto
- `git`: checkout e revisioni di riferimento.
- `python3`: postazione e verifiche Taskflow. Per la prova interattiva usare un browser locale e una fixture sintetica; distinguere controlli statici da runtime. Collaudo completo: T-048-17.

## Verifica preliminare fattibilità
Prima di modificare file verificare spec congelata, dipendenze, checkout, policy rami, gate umani e disponibilità dell'ambiente di prova. Se manca un prerequisito obbligatorio fermarsi e segnalare il blocco.

## Livello del modello
`forte` — valutare casi limite e attendibilità delle prove per R1.AC3.

## Criteri di accettazione
- [ ] AC-1: Con JS disattivato le tabelle restituiscono periodi, gerarchia, relazioni, criticità, esiti e prove con le stesse unità del modello.
- [ ] AC-2: Titoli e righe sono accessibili da tastiera a larghezza ridotta; testo non attendibile viene visualizzato come testo.

## Verifica
```bash
bash tests/test-impact-page.sh && cmp tools/impact_page.py scaffold/common/tools/impact_page.py
```
Esito atteso: codice 0 e riscontro documentato di entrambi i criteri.

## Note
Scrivere la prova dedicata su fixture sintetiche e mantenere identiche le due copie. Verifica di blocco comune: T-048-21. Prima di deliver riallineare develop e ripetere le prove mirate. Registrare SHA, comandi, esiti ed eventuali limiti.

## Log
- 2026-12-21T18:03Z — and5irons/worker04809@andferriw2 — claim (era todo)
- 2026-12-21T18:03Z — and5irons/worker04809@andferriw2 — preflight ok: git python3
- 2026-12-22T08:18Z — and5irons/worker04809@andferriw2 — deliver 28cf20ed4ebec08fc3cc794323ed654012962d02 — owner and5irons/worker04809@andferriw2 — Giro 1: pagina HTML semantica dal modello (tools/impact_page.py + copia scaffold) e tests/test-impact-page.sh. Comandi: bash tests/test-impact-page.sh (passed, ~1s); cmp tools/impact_page.py scaffold/common/tools/impact_page.py (identici); test-impact-summary.sh e test-impact-snapshot.sh (passed). Controlli statici su HTML (tag/attributi, escape, tabelle, ancore, regioni scorrevoli); collaudo browser/tastiera a runtime demandato a T-048-17. — persona=and5irons — membro=n/d — modello=claude-sonnet-5.5
- 2026-12-22T08:22Z — and5irons@andferriw2 — review approve 28cf20ed4ebec08fc3cc794323ed654012962d02 — giro 1 — revisore and5irons/reviewer04809@andferriw2 — reviews/T-048-09/round-1.json — persona=and5irons — membro=n/d — modello=claude-sonnet-5.5 — token=243955
- 2026-12-22T08:23Z — and5irons/worker04809@andferriw2 — done — token=553
