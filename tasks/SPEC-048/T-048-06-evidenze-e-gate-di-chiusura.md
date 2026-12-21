---
id: T-048-06
spec: SPEC-048
title: Evidenze e gate di chiusura
status: done
owner: and5irons/worker04806@andferriw2
claimed_at: 2026-12-21T16:31Z
branch: task/T-048-06-evidenze-e-gate-di-chiusura
delivered_commit: 91201879877a5afece95c51d7452f55f36222d7f
approved_commit: 91201879877a5afece95c51d7452f55f36222d7f
review_round: 2
criteria_format: ids
depends_on: T-048-01
covers: R4.AC1
level: forte
estimate: 60m
requires: git, python3
external_spec:
external_id:
walden_feature:
walden_task:
created_at: 2026-12-21T14:58Z
review_mode: report
delivery_base: 8b0447d25f2117f615fe80dedc4cfa62a15db2fa
model: gpt-6.3-astra
tokens: 232830
cache_tokens: 2140870
cost_usd: 3.8215
credits: 382.15
credit_source: estimated
usage_breakdown: review|gpt-6.3-astra|126153|893225|1.8195|3|0;worker|gpt-6.3-astra|106677|1247645|2.0020|2|0
review_report: reviews/T-048-06/round-2.json
review_model: gpt-6.3-astra
---

# T-048-06 — Evidenze e gate di chiusura

## Obiettivo
Unire AC, task, review, verifiche e gate applicabili in un elenco di ostacoli alla chiusura.

## File toccati
- `tools/impact_evidence.py`
- `scaffold/common/tools/impact_evidence.py`
- `tests/test-impact-evidence.sh`

## Ambiente richiesto
- `git`: checkout e revisioni di riferimento.
- `python3`: postazione e verifiche Taskflow.

## Verifica preliminare fattibilità
Prima di modificare file verificare spec congelata, dipendenze, checkout, policy rami, gate umani e disponibilità dell'ambiente di prova. Se manca un prerequisito obbligatorio fermarsi e segnalare il blocco.

## Livello del modello
`forte` — valutare casi limite e attendibilità delle prove per R4.AC1.

## Criteri di accettazione
- [ ] AC-1: Esporre AC scoperti, referto obsoleto, PR pendente, block-check fallito e conferma assente se richiesta; indicare ID, giro e fonte.
- [ ] AC-2: Con gate spento nessuna conferma mancante; distinguere prova statica da runtime, stato ignoto da superato, senza invocare comandi di workflow.

## Verifica
```bash
bash tests/test-impact-evidence.sh && cmp tools/impact_evidence.py scaffold/common/tools/impact_evidence.py
```
Esito atteso: codice 0 e riscontro documentato di entrambi i criteri.

## Note
Scrivere la prova dedicata su fixture sintetiche e mantenere identiche le due copie. Verifica di blocco comune: T-048-21. Prima di deliver riallineare develop e ripetere le prove mirate. Registrare SHA, comandi, esiti ed eventuali limiti.

## Log
- 2026-12-21T16:17Z — and5irons/worker04806@andferriw2 — claim (era todo)
- 2026-12-21T16:17Z — and5irons/worker04806@andferriw2 — preflight ok: git python3
- 2026-12-21T16:18Z — and5irons/worker04806@andferriw2 — preflight ok: git python3
- 2026-12-21T16:26Z — and5irons@andferriw2 — deliver 14869fcc2430cea0b40f5d765d50a1cc49797e99 — owner and5irons/worker04806@andferriw2 — Worker: bash tests/test-impact-evidence.sh AC-1 e AC-2 OK, cmp scaffold OK, git diff --check OK — persona=and5irons — membro=n/d — modello=gpt-6.3-astra — token=75823
- 2026-12-21T16:30Z — and5irons@andferriw2 — review changes 14869fcc2430cea0b40f5d765d50a1cc49797e99 — giro 1 — revisore and5irons/reviewer04806@andferriw2 — reviews/T-048-06/round-1.json — persona=and5irons — membro=n/d — modello=gpt-6.3-astra — token=70281
- 2026-12-21T16:31Z — and5irons/worker04806@andferriw2 — claim (era changes-requested)
- 2026-12-21T16:31Z — and5irons/worker04806@andferriw2 — preflight ok: git python3
- 2026-12-21T16:36Z — and5irons@andferriw2 — deliver 91201879877a5afece95c51d7452f55f36222d7f — owner and5irons/worker04806@andferriw2 — Giro 2, regressioni round 1: worker bash tests/test-impact-evidence.sh AC-1 e AC-2 OK, cmp scaffold e git diff --check OK — persona=and5irons — membro=n/d — modello=gpt-6.3-astra — token=30854
- 2026-12-21T16:40Z — and5irons@andferriw2 — review approve 91201879877a5afece95c51d7452f55f36222d7f — giro 2 — revisore and5irons/reviewer04806r2@andferriw2 — reviews/T-048-06/round-2.json — persona=and5irons — membro=n/d — modello=gpt-6.3-astra — token=55872
- 2026-12-21T16:41Z — and5irons/worker04806@andferriw2 — done
