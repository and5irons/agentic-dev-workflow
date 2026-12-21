---
id: T-048-03
spec: SPEC-048
title: Diff Git attribuibili per repository
status: done
owner: and5irons/worker04803@andferriw2
claimed_at: 2026-12-21T16:31Z
branch: task/T-048-03-diff-git-attribuibili-per-repository
delivered_commit: 00f834230693fcb0d1802c0d1d2ab90242591601
approved_commit: 00f834230693fcb0d1802c0d1d2ab90242591601
review_round: 2
criteria_format: ids
depends_on: T-048-01
covers: R2.AC3
level: forte
estimate: 65m
requires: git, python3
external_spec:
external_id:
walden_feature:
walden_task:
created_at: 2026-12-21T14:58Z
review_mode: report
delivery_base: 8b0447d25f2117f615fe80dedc4cfa62a15db2fa
model: gpt-6.3-astra
tokens: 271501
cache_tokens: 2707541
cost_usd: 4.6884
credits: 468.84
credit_source: estimated
usage_breakdown: review|gpt-6.3-astra|146047|1002307|2.1034|3|0;worker|gpt-6.3-astra|125454|1705234|2.5850|3|0
review_report: reviews/T-048-03/round-2.json
review_model: gpt-6.3-astra
---

# T-048-03 — Diff Git attribuibili per repository

## Obiettivo
Isolare per task e repo i delta locali verificabili, distinguendo consegna, approvazione e integrazione.

## File toccati
- `tools/impact_diff.py`
- `scaffold/common/tools/impact_diff.py`
- `tests/test-impact-diff.sh`

## Ambiente richiesto
- `git`: checkout e revisioni di riferimento.
- `python3`: postazione e verifiche Taskflow.

## Verifica preliminare fattibilità
Prima di modificare file verificare spec congelata, dipendenze, checkout, policy rami, gate umani e disponibilità dell'ambiente di prova. Se manca un prerequisito obbligatorio fermarsi e segnalare il blocco.

## Livello del modello
`forte` — valutare casi limite e attendibilità delle prove per R2.AC3.

## Criteri di accettazione
- [ ] AC-1: Merge con commit concorrente e ramo task eliminato: ricostruire solo il delta pertinente e conservare estremi, percorsi prima/dopo e fonte.
- [ ] AC-2: Con SHA mancante o fratello remoto non clonato segnalare copertura parziale; nessun fetch, nessuna attribuzione dal solo stato approvato.

## Verifica
```bash
bash tests/test-impact-diff.sh && cmp tools/impact_diff.py scaffold/common/tools/impact_diff.py
```
Esito atteso: codice 0 e riscontro documentato di entrambi i criteri.

## Note
Scrivere la prova dedicata su fixture sintetiche e mantenere identiche le due copie. Verifica di blocco comune: T-048-21. Prima di deliver riallineare develop e ripetere le prove mirate. Registrare SHA, comandi, esiti ed eventuali limiti.

## Log
- 2026-12-21T16:17Z — and5irons/worker04803@andferriw2 — claim (era todo)
- 2026-12-21T16:17Z — and5irons/worker04803@andferriw2 — preflight ok: git python3
- 2026-12-21T16:26Z — and5irons@andferriw2 — deliver 066d9fb98982b1134d7872471bf9fbc41e462519 — owner and5irons/worker04803@andferriw2 — Worker: bash tests/test-impact-diff.sh AC-1 e AC-2 OK, cmp scaffold OK, git diff --check OK — persona=and5irons — membro=n/d — modello=gpt-6.3-astra — token=80740
- 2026-12-21T16:29Z — and5irons@andferriw2 — review changes 066d9fb98982b1134d7872471bf9fbc41e462519 — giro 1 — revisore and5irons/reviewer04803@andferriw2 — reviews/T-048-03/round-1.json — persona=and5irons — membro=n/d — modello=gpt-6.3-astra — token=75852
- 2026-12-21T16:31Z — and5irons/worker04803@andferriw2 — claim (era changes-requested)
- 2026-12-21T16:31Z — and5irons/worker04803@andferriw2 — preflight ok: git python3
- 2026-12-21T16:35Z — and5irons@andferriw2 — deliver 00f834230693fcb0d1802c0d1d2ab90242591601 — owner and5irons/worker04803@andferriw2 — Giro 2, regressioni round 1: worker bash tests/test-impact-diff.sh AC-1 e AC-2 OK, cmp scaffold e git diff --check OK — persona=and5irons — membro=n/d — modello=gpt-6.3-astra — token=44714
- 2026-12-21T16:38Z — and5irons@andferriw2 — review approve 00f834230693fcb0d1802c0d1d2ab90242591601 — giro 2 — revisore and5irons/reviewer04803r2@andferriw2 — reviews/T-048-03/round-2.json — persona=and5irons — membro=n/d — modello=gpt-6.3-astra — token=70195
- 2026-12-21T16:39Z — and5irons/worker04803@andferriw2 — done
