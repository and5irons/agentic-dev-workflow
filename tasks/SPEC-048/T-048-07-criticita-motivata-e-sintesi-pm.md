---
id: T-048-07
spec: SPEC-048
title: Criticità motivata e sintesi PM
status: in-progress
owner: and5irons/worker04807@andferriw2
claimed_at: 2026-12-21T16:51Z
branch: task/T-048-07-criticita-motivata-e-sintesi-pm
delivered_commit: 
approved_commit: 
review_round: 1
criteria_format: ids
depends_on: T-048-06
covers: R1.AC2, R4.AC2
level: forte
estimate: 40m
requires: git, python3
external_spec:
external_id:
walden_feature:
walden_task:
created_at: 2026-12-21T14:58Z
review_mode: report
delivery_base: 9d098e2d672ac6eff4ac6e6b15ec7d6124e87a31
model: gpt-6.3-astra
tokens: 133721
cache_tokens: 1274838
cost_usd: 2.3044
credits: 230.44
credit_source: estimated
usage_breakdown: review|gpt-6.3-astra|58946|178885|0.7246|1|0;worker|gpt-6.3-astra|74775|1095953|1.5798|1|0
review_report: reviews/T-048-07/round-1.json
review_model: gpt-6.3-astra
---

# T-048-07 — Criticità motivata e sintesi PM

## Obiettivo
Comporre la lettura PM da obiettivo documentato, esiti e lacune, mantenendo indipendente la criticità.

## File toccati
- `tools/impact_summary.py`
- `scaffold/common/tools/impact_summary.py`
- `tests/test-impact-summary.sh`

## Ambiente richiesto
- `git`: checkout e revisioni di riferimento.
- `python3`: postazione e verifiche Taskflow.

## Verifica preliminare fattibilità
Prima di modificare file verificare spec congelata, dipendenze, checkout, policy rami, gate umani e disponibilità dell'ambiente di prova. Se manca un prerequisito obbligatorio fermarsi e segnalare il blocco.

## Livello del modello
`forte` — valutare casi limite e attendibilità delle prove per R1.AC2, R4.AC2.

## Criteri di accettazione
- [ ] AC-1: Con sole configurazioni integrate riportare cosa cambia, pronto, mancante e cautela senza dedurre attivazione; obiettivo mancante dichiarato.
- [ ] AC-2: Rilievo bloccante pertinente e aperto ha motivo e fonte; non propagare a simboli estranei né derivare criticità da eliminazione o avanzamento.

## Verifica
```bash
bash tests/test-impact-summary.sh && cmp tools/impact_summary.py scaffold/common/tools/impact_summary.py
```
Esito atteso: codice 0 e riscontro documentato di entrambi i criteri.

## Note
Scrivere la prova dedicata su fixture sintetiche e mantenere identiche le due copie. Verifica di blocco comune: T-048-21. Prima di deliver riallineare develop e ripetere le prove mirate. Registrare SHA, comandi, esiti ed eventuali limiti.

## Log
- 2026-12-21T16:42Z — and5irons/worker04807@andferriw2 — claim (era todo)
- 2026-12-21T16:42Z — and5irons/worker04807@andferriw2 — preflight ok: git python3
- 2026-12-21T16:48Z — and5irons@andferriw2 — deliver 1499ec91d7210046ff10fa90d6ce0ee10b0abb36 — owner and5irons/worker04807@andferriw2 — Worker: bash tests/test-impact-summary.sh AC-1 e AC-2 superati, copie scaffold identiche. — persona=and5irons — membro=n/d — modello=gpt-6.3-astra — token=74775
- 2026-12-21T16:50Z — and5irons@andferriw2 — review changes 1499ec91d7210046ff10fa90d6ce0ee10b0abb36 — giro 1 — revisore and5irons/reviewer04807@andferriw2 — reviews/T-048-07/round-1.json — persona=and5irons — membro=n/d — modello=gpt-6.3-astra — token=58946
- 2026-12-21T16:51Z — and5irons/worker04807@andferriw2 — claim (era changes-requested)
- 2026-12-21T16:51Z — and5irons/worker04807@andferriw2 — preflight ok: git python3
