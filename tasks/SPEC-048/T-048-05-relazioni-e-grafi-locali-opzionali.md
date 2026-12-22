---
id: T-048-05
spec: SPEC-048
title: Relazioni e grafi locali opzionali
status: done
owner: and5irons/worker04805@andferriw2
claimed_at: 2026-12-21T16:31Z
branch: task/T-048-05-relazioni-e-grafi-locali-opzionali
delivered_commit: e14e499bbd4109c99b1e04e88ea4ea424ea19eb9
approved_commit: e14e499bbd4109c99b1e04e88ea4ea424ea19eb9
review_round: 2
criteria_format: ids
depends_on: T-048-01
covers: R3.AC3
level: forte
estimate: 45m
requires: git, python3
external_spec:
external_id:
walden_feature:
walden_task:
created_at: 2026-12-21T14:58Z
review_mode: report
delivery_base: db263cfc882d8a58eb0f6656edc280839da4569e
model: gpt-6.3-astra
tokens: 254482
cache_tokens: 2427601
cost_usd: 4.2828
credits: 428.28
credit_source: estimated
usage_breakdown: review|gpt-6.3-astra|126143|513018|1.6365|2|0;worker|gpt-6.3-astra|128339|1914583|2.6463|2|0
review_report: reviews/T-048-05/round-2.json
review_model: gpt-6.3-astra
---

# T-048-05 — Relazioni e grafi locali opzionali

## Obiettivo
Raccogliere archi diretti con tipo e provenienza senza richiedere grafi.

## File toccati
- `tools/impact_links.py`
- `scaffold/common/tools/impact_links.py`
- `tests/test-impact-links.sh`

## Ambiente richiesto
- `git`: checkout e revisioni di riferimento.
- `python3`: postazione e verifiche Taskflow.

## Verifica preliminare fattibilità
Prima di modificare file verificare spec congelata, dipendenze, checkout, policy rami, gate umani e disponibilità dell'ambiente di prova. Se manca un prerequisito obbligatorio fermarsi e segnalare il blocco.

## Livello del modello
`forte` — valutare casi limite e attendibilità delle prove per R3.AC3.

## Criteri di accettazione
- [ ] AC-1: Un ciclo tra moduli non duplica nodi; depends_on non diventa un import, modulo condiviso non diventa repository.
- [ ] AC-2: Con grafo locale assente, guasto o non riferibile allo SHA non generare nulla; nessuna relazione incerta come prova storica.

## Verifica
```bash
bash tests/test-impact-links.sh && cmp tools/impact_links.py scaffold/common/tools/impact_links.py
```
Esito atteso: codice 0 e riscontro documentato di entrambi i criteri.

## Note
Scrivere la prova dedicata su fixture sintetiche e mantenere identiche le due copie. Verifica di blocco comune: T-048-21. Prima di deliver riallineare develop e ripetere le prove mirate. Registrare SHA, comandi, esiti ed eventuali limiti.

## Log
- 2026-12-21T16:17Z — and5irons/worker04805@andferriw2 — claim (era todo)
- 2026-12-21T16:17Z — and5irons/worker04805@andferriw2 — preflight ok: git python3
- 2026-12-21T16:26Z — and5irons@andferriw2 — deliver 1bcc1e224769a1cc790bebf0f0f3daa76a73d897 — owner and5irons/worker04805@andferriw2 — Worker: bash tests/test-impact-links.sh AC-1 e AC-2 OK, cmp scaffold OK, git diff --check OK — persona=and5irons — membro=n/d — modello=gpt-6.3-astra — token=74258
- 2026-12-21T16:30Z — and5irons@andferriw2 — review changes 1bcc1e224769a1cc790bebf0f0f3daa76a73d897 — giro 1 — revisore and5irons/reviewer04805@andferriw2 — reviews/T-048-05/round-1.json — persona=and5irons — membro=n/d — modello=gpt-6.3-astra — token=61191
- 2026-12-21T16:31Z — and5irons/worker04805@andferriw2 — claim (era changes-requested)
- 2026-12-21T16:31Z — and5irons/worker04805@andferriw2 — preflight ok: git python3
- 2026-12-21T16:36Z — and5irons@andferriw2 — deliver e14e499bbd4109c99b1e04e88ea4ea424ea19eb9 — owner and5irons/worker04805@andferriw2 — Giro 2, regressioni round 1: worker bash tests/test-impact-links.sh AC-1 e AC-2 OK, cmp scaffold e git diff --check OK — persona=and5irons — membro=n/d — modello=gpt-6.3-astra — token=54081
- 2026-12-21T16:39Z — and5irons@andferriw2 — review approve e14e499bbd4109c99b1e04e88ea4ea424ea19eb9 — giro 2 — revisore and5irons/reviewer04805r2@andferriw2 — reviews/T-048-05/round-2.json — persona=and5irons — membro=n/d — modello=gpt-6.3-astra — token=64952
- 2026-12-21T16:40Z — and5irons/worker04805@andferriw2 — done
