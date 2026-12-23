---
id: T-048-01
spec: SPEC-048
title: Contratto di impatto e fonti locali
status: done
owner: and5irons/worker04801@andferriw2
claimed_at: 2026-12-21T16:11Z
branch: task/T-048-01-contratto-di-impatto-e-fonti-locali
delivered_commit: 6c955a74c98a959d59832470471c94e8d07e35bc
approved_commit: 6c955a74c98a959d59832470471c94e8d07e35bc
review_round: 3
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
delivery_base: a997d32634ad4ec88a6110204021aefdcb2e9b01
model: gpt-6.3-astra
tokens: 363668
cache_tokens: 5810709
cost_usd: 7.1523
credits: 715.23
credit_source: estimated
usage_breakdown: review|gpt-6.3-astra|197531|2824339|3.4949|6|0;worker|gpt-6.3-astra|166137|2986370|3.6574|7|0
review_report: reviews/T-048-01/round-3.json
review_model: gpt-6.3-astra
authorized_review_round: 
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
- 2026-12-21T15:24Z — and5irons@andferriw2 — deliver f29229353eae7cc087ed32cc3dff0c6d23e72d8f — owner and5irons/worker04801@andferriw2 — Worker: bash tests/test-impact-sources.sh e cmp tools/impact_sources.py scaffold/common/tools/impact_sources.py superati (AC-1, AC-2). — persona=and5irons — membro=n/d — modello=gpt-6.3-astra — token=93626
- 2026-12-21T15:28Z — and5irons@andferriw2 — review changes f29229353eae7cc087ed32cc3dff0c6d23e72d8f — giro 1 — revisore and5irons/reviewer04801@andferriw2 — reviews/T-048-01/round-1.json — persona=and5irons — membro=n/d — modello=gpt-6.3-astra — token=68929
- 2026-12-21T15:28Z — and5irons/worker04801@andferriw2 — claim (era changes-requested)
- 2026-12-21T15:28Z — and5irons/worker04801@andferriw2 — preflight ok: git python3
- 2026-12-21T15:31Z — and5irons@andferriw2 — deliver d856005a71ee4b6eab2c39800efe40426bc5fd89 — owner and5irons/worker04801@andferriw2 — Round 2: worker conferma bash tests/test-impact-sources.sh, cmp copie, git diff --check superati incluse regressioni sui 4 rilievi. — persona=and5irons — membro=n/d — modello=gpt-6.3-astra — token=43793
- 2026-12-21T15:55Z — and5irons@andferriw2 — review changes d856005a71ee4b6eab2c39800efe40426bc5fd89 — giro 2 — revisore and5irons/reviewer04801r2@andferriw2 — reviews/T-048-01/round-2.json — persona=and5irons — membro=n/d — modello=gpt-6.3-astra — token=74800
- 2026-12-21T15:55Z — and5irons@andferriw2 — escalation: serve una decisione umana per un nuovo giro
- 2026-12-21T16:11Z — and5irons@andferriw2 — decisione umana: autorizzato giro 3 — Autorizzazione esplicita utente per il terzo giro: correggere il falso zero con tasks non directory, aggiungere test di regressione e rieseguire la revisione indipendente.
- 2026-12-21T16:11Z — and5irons/worker04801@andferriw2 — claim (era changes-requested)
- 2026-12-21T16:11Z — and5irons/worker04801@andferriw2 — preflight ok: git python3
- 2026-12-21T16:13Z — and5irons@andferriw2 — deliver 6c955a74c98a959d59832470471c94e8d07e35bc — owner and5irons/worker04801@andferriw2 — Giro 3: regressione AC-2 riprodotta e corretta. Worker: bash tests/test-impact-sources.sh, cmp copie, git diff --check OK. — persona=and5irons — membro=n/d — modello=gpt-6.3-astra — token=28371
- 2026-12-21T16:15Z — and5irons@andferriw2 — review approve 6c955a74c98a959d59832470471c94e8d07e35bc — giro 3 — revisore and5irons/reviewer04801r3@andferriw2 — reviews/T-048-01/round-3.json — persona=and5irons — membro=n/d — modello=gpt-6.3-astra — token=53802
- 2026-12-21T16:16Z — and5irons/worker04801@andferriw2 — done — token=347
