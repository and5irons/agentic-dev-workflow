---
id: T-048-02
spec: SPEC-048
title: Piano storico al freeze
status: done
owner: and5irons/worker04802@andferriw2
claimed_at: 2026-12-21T16:16Z
branch: task/T-048-02-piano-storico-al-freeze
delivered_commit: 48e14f2a72593c259a9140de56230306dcfbd2f0
approved_commit: 48e14f2a72593c259a9140de56230306dcfbd2f0
review_round: 1
criteria_format: ids
depends_on: T-048-01
covers: R2.AC2
level: forte
estimate: 55m
requires: git, python3
external_spec:
external_id:
walden_feature:
walden_task:
created_at: 2026-12-21T14:58Z
review_mode: report
delivery_base: 067693ccf3857c6ef357e507c71147e21f69bd29
model: gpt-6.3-astra
tokens: 124852
cache_tokens: 1642953
cost_usd: 2.3173
credits: 231.73
credit_source: estimated
usage_breakdown: review|gpt-6.3-astra|65276|490729|0.9655|2|0;worker|gpt-6.3-astra|59576|1152224|1.3518|3|0
review_report: reviews/T-048-02/round-1.json
review_model: gpt-6.3-astra
---

# T-048-02 — Piano storico al freeze

## Obiettivo
Ricostruire da Git le revisioni di freeze e chiusura sul ramo di stato con letture limitate di oggetti storici.

## File toccati
- `tools/impact_history.py`
- `scaffold/common/tools/impact_history.py`
- `tests/test-impact-history.sh`

## Ambiente richiesto
- `git`: checkout e revisioni di riferimento.
- `python3`: postazione e verifiche Taskflow.

## Verifica preliminare fattibilità
Prima di modificare file verificare spec congelata, dipendenze, checkout, policy rami, gate umani e disponibilità dell'ambiente di prova. Se manca un prerequisito obbligatorio fermarsi e segnalare il blocco.

## Livello del modello
`forte` — valutare casi limite e attendibilità delle prove per R2.AC2.

## Criteri di accettazione
- [ ] AC-1: Una fixture con rinomina, modifica e aggiunta di task dopo il freeze conserva piano, documenti, data e SHA originali; done ha una revisione distinta.
- [ ] AC-2: Con draft, cronologia shallow o ambigua nessun ripiego sui task attuali; non trasferire SHA dall'hub al codice.

## Verifica
```bash
bash tests/test-impact-history.sh && cmp tools/impact_history.py scaffold/common/tools/impact_history.py
```
Esito atteso: codice 0 e riscontro documentato di entrambi i criteri.

## Note
Scrivere la prova dedicata su fixture sintetiche e mantenere identiche le due copie. Verifica di blocco comune: T-048-21. Prima di deliver riallineare develop e ripetere le prove mirate. Registrare SHA, comandi, esiti ed eventuali limiti.

## Log
- 2026-12-21T16:16Z — and5irons/worker04802@andferriw2 — claim (era todo)
- 2026-12-21T16:16Z — and5irons/worker04802@andferriw2 — preflight ok: git python3
- 2026-12-21T16:26Z — and5irons@andferriw2 — deliver 48e14f2a72593c259a9140de56230306dcfbd2f0 — owner and5irons/worker04802@andferriw2 — Worker: bash tests/test-impact-history.sh AC-1 e AC-2 OK, cmp scaffold OK, git diff --check OK — persona=and5irons — membro=n/d — modello=gpt-6.3-astra — token=58776
- 2026-12-21T16:29Z — and5irons@andferriw2 — review approve 48e14f2a72593c259a9140de56230306dcfbd2f0 — giro 1 — revisore and5irons/reviewer04802@andferriw2 — reviews/T-048-02/round-1.json — persona=and5irons — membro=n/d — modello=gpt-6.3-astra — token=65276
- 2026-12-21T16:30Z — and5irons/worker04802@andferriw2 — done — token=800
