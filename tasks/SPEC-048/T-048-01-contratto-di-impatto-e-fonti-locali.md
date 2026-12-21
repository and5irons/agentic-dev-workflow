---
id: T-048-01
spec: SPEC-048
title: Contratto di impatto e fonti locali
status: in-review
owner: and5irons/worker04801@andferriw2
claimed_at: 2026-12-21T15:17Z
branch: task/T-048-01-contratto-di-impatto-e-fonti-locali
delivered_commit: 59ab2221e6b7a71212c3b1c8c104878b7266bc6e
approved_commit: 
review_round:
criteria_format: ids
depends_on: 
covers: R2.AC1, R3.AC1
level: forte
estimate: 40m
requires: git, python3
external_spec:
external_id:
walden_feature:
walden_task:
created_at: 2026-12-21T14:58Z
review_mode: report
delivery_base: 945d20d62531eb4e0041cd4b7f02c4d2c54715dd
model: gpt-6.3-astra
tokens: 93626
cache_tokens: 1752458
cost_usd: 2.1509
credits: 215.09
credit_source: estimated
usage_breakdown: worker|gpt-6.3-astra|93626|1752458|2.1509|2|0
---

# T-048-01 — Contratto di impatto e fonti locali

## Obiettivo
Normalizzare snapshot e radici locali in fatti con provenienza e identità stabili, senza mutare i dati di board.

## File toccati
- `tools/impact_sources.py`
- `scaffold/common/tools/impact_sources.py`
- `tests/test-impact-sources.sh`

## Ambiente richiesto
- `git`: checkout e revisioni di riferimento.
- `python3`: postazione e verifiche Taskflow.

## Verifica preliminare fattibilità
Prima di modificare file verificare spec congelata, dipendenze, checkout, policy rami, gate umani e disponibilità dell'ambiente di prova. Se manca un prerequisito obbligatorio fermarsi e segnalare il blocco.

## Livello del modello
`forte` — valutare casi limite e attendibilità delle prove per R2.AC1, R3.AC1.

## Criteri di accettazione
- [ ] AC-1: Due progetti, repo omonimi, hub e fratello con lo stesso path restano separati; legacy, SDD e Walden locale non richiedono migrazioni.
- [ ] AC-2: Rifiutare path fuori radice e input eccessivi; null motivato, parziale e zero osservato restano distinti.

## Verifica
```bash
bash tests/test-impact-sources.sh && cmp tools/impact_sources.py scaffold/common/tools/impact_sources.py
```
Esito atteso: codice 0 e riscontro documentato di entrambi i criteri.

## Note
Scrivere la prova dedicata su fixture sintetiche e mantenere identiche le due copie. Verifica di blocco comune: T-048-21. Prima di deliver riallineare develop e ripetere le prove mirate. Registrare SHA, comandi, esiti ed eventuali limiti.

## Log
- 2026-12-21T15:17Z — and5irons/worker04801@andferriw2 — claim (era todo)
- 2026-12-21T15:17Z — and5irons/worker04801@andferriw2 — preflight ok: git python3
- 2026-12-21T15:24Z — and5irons@andferriw2 — deliver 59ab2221e6b7a71212c3b1c8c104878b7266bc6e — owner and5irons/worker04801@andferriw2 — Worker: bash tests/test-impact-sources.sh e cmp tools/impact_sources.py scaffold/common/tools/impact_sources.py superati (AC-1, AC-2). — persona=and5irons — membro=n/d — modello=gpt-6.3-astra — token=93626
