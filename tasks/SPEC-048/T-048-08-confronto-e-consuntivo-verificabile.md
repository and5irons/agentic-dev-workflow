---
id: T-048-08
spec: SPEC-048
title: Confronto e consuntivo verificabile
status: done
owner: and5irons/worker04808@andferriw2
claimed_at: 2026-12-21T17:44Z
branch: task/T-048-08-confronto-e-consuntivo-verificabile
delivered_commit: 5d2155adf0adff6c8756b70b097c22657fdecf74
approved_commit: 5d2155adf0adff6c8756b70b097c22657fdecf74
review_round: 3
criteria_format: ids
depends_on: T-048-02,T-048-04,T-048-05,T-048-07
covers: R2.AC4
level: forte
estimate: 50m
requires: git, python3
external_spec:
external_id:
walden_feature:
walden_task:
created_at: 2026-12-21T14:58Z
review_mode: report
delivery_base: 2ee8dade90fe8354a3513a6d54074b67d4179217
model: claude-sonnet-5
tokens: 1130870
cache_tokens: 14124052
cost_usd: 9.9230
credits: 992.30
credit_source: estimated
usage_breakdown: review|claude-sonnet-5|78874|497188|0.4099|1|0;review|claude-sonnet-5.5|326038|5031069|1.4297|2|0;review|gpt-6.3-astra|165156|2057690|2.7347|4|0;worker|claude-sonnet-5|87371|1917062|0.7793|1|0;worker|claude-sonnet-5.5|329003|894088|0.9316|1|0;worker|gpt-6.3-astra|144428|3726955|3.6378|4|0
review_report: reviews/T-048-08/round-3.json
review_model: claude-sonnet-5
authorized_review_round: 
---

# T-048-08 — Confronto e consuntivo verificabile

## Obiettivo
Orchestrare le letture per periodo e costruire la matrice previsto/riscontrato e il consuntivo.

## File toccati
- `tools/impact_snapshot.py`
- `scaffold/common/tools/impact_snapshot.py`
- `tests/test-impact-snapshot.sh`

## Ambiente richiesto
- `git`: checkout e revisioni di riferimento.
- `python3`: postazione e verifiche Taskflow.

## Verifica preliminare fattibilità
Prima di modificare file verificare spec congelata, dipendenze, checkout, policy rami, gate umani e disponibilità dell'ambiente di prova. Se manca un prerequisito obbligatorio fermarsi e segnalare il blocco.

## Livello del modello
`forte` — valutare casi limite e attendibilità delle prove per R2.AC4.

## Criteri di accettazione
- [ ] AC-1: Prima di done, anche su corsia ready, mostrare confronto parziale e residui; dopo done congelare il risultato alla chiusura anche se avanza la base.
- [ ] AC-2: Deduplicare task sovrapposti; distinguere aggiunto, non riscontrato, non confrontabile e scarto numerico con unità e copertura identiche.

## Verifica
```bash
bash tests/test-impact-snapshot.sh && cmp tools/impact_snapshot.py scaffold/common/tools/impact_snapshot.py
```
Esito atteso: codice 0 e riscontro documentato di entrambi i criteri.

## Note
Scrivere la prova dedicata su fixture sintetiche e mantenere identiche le due copie. Verifica di blocco comune: T-048-21. Prima di deliver riallineare develop e ripetere le prove mirate. Registrare SHA, comandi, esiti ed eventuali limiti.

## Log
- 2026-12-21T17:21Z — and5irons/worker04808@andferriw2 — claim (era todo)
- 2026-12-21T17:21Z — and5irons/worker04808@andferriw2 — preflight ok: git python3
- 2026-12-21T17:28Z — and5irons@andferriw2 — deliver 2a642f99c4c50bb3286ddf5ab29b6639b46f746b — owner and5irons/worker04808@andferriw2 — Worker: bash tests/test-impact-snapshot.sh AC-1 e AC-2 superati su fixture Git, parità scaffold. — persona=and5irons — membro=n/d — modello=gpt-6.3-astra — token=91480
- 2026-12-21T17:31Z — and5irons@andferriw2 — review changes 2a642f99c4c50bb3286ddf5ab29b6639b46f746b — giro 1 — revisore and5irons/reviewer04808@andferriw2 — reviews/T-048-08/round-1.json — persona=and5irons — membro=n/d — modello=gpt-6.3-astra — token=78323
- 2026-12-21T17:31Z — and5irons/worker04808@andferriw2 — claim (era changes-requested)
- 2026-12-21T17:31Z — and5irons/worker04808@andferriw2 — preflight ok: git python3
- 2026-12-21T17:35Z — and5irons@andferriw2 — deliver 67aa1e6e86481d968a3cfe077054a2a91506e230 — owner and5irons/worker04808@andferriw2 — Giro 2: worker test-impact-snapshot.sh OK inclusi piano incerto, provenienza e rinomina; cmp scaffold e git diff --check OK — persona=and5irons — membro=n/d — modello=gpt-6.3-astra — token=52948
- 2026-12-21T17:43Z — and5irons@andferriw2 — review changes 67aa1e6e86481d968a3cfe077054a2a91506e230 — giro 2 — revisore and5irons/reviewer04808r2@andferriw2 — reviews/T-048-08/round-2.json — persona=and5irons — membro=n/d — modello=gpt-6.3-astra — token=387279
- 2026-12-21T17:43Z — and5irons@andferriw2 — escalation: serve una decisione umana per un nuovo giro
- 2026-12-21T17:43Z — and5irons@andferriw2 — decisione umana: autorizzato giro 3 — Giro 3 coperto dall approvazione utente preventiva fino a quattro giri per task SPEC-048; controlli invariati.
- 2026-12-21T17:44Z — and5irons/worker04808@andferriw2 — claim (era changes-requested)
- 2026-12-21T17:44Z — and5irons/worker04808@andferriw2 — preflight ok: git python3
- 2026-12-21T17:50Z — and5irons@andferriw2 — deliver 5d2155adf0adff6c8756b70b097c22657fdecf74 — owner and5irons/worker04808@andferriw2 — Giro 3: provenienza per stadio, test snapshot OK, cmp scaffold OK — persona=and5irons — membro=n/d — modello=claude-sonnet-5 — token=416374
- 2026-12-21T17:55Z — and5irons@andferriw2 — review approve 5d2155adf0adff6c8756b70b097c22657fdecf74 — giro 3 — revisore and5irons/reviewer04808r3@andferriw2 — reviews/T-048-08/round-3.json — persona=and5irons — membro=n/d — modello=claude-sonnet-5 — token=104466
- 2026-12-21T17:56Z — and5irons/worker04808@andferriw2 — done
