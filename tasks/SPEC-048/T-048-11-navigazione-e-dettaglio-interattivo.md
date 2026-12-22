---
id: T-048-11
spec: SPEC-048
title: Navigazione e dettaglio interattivo
status: done
owner: and5irons/worker04811@andferriw2
claimed_at: 2026-12-22T08:58Z
branch: task/T-048-11-navigazione-e-dettaglio-interattivo
delivered_commit: 547afd740e07c3b7fe1cb6225ecb9781ee3bd028
approved_commit: 547afd740e07c3b7fe1cb6225ecb9781ee3bd028
review_round: 2
criteria_format: ids
depends_on: T-048-10
covers: R1.AC5
level: forte
estimate: 55m
requires: git, python3
external_spec:
external_id:
walden_feature:
walden_task:
created_at: 2026-12-21T14:59Z
review_mode: report
delivery_base: 99a62053016fd03f73222523d17b8a96204b9108
model: claude-sonnet-5.5
tokens: 705804
cache_tokens: 12607583
cost_usd: 4.5185
credits: 451.85
credit_source: estimated
usage_breakdown: review|claude-sonnet-5.5|525656|7304162|3.0532|6|0;worker|claude-sonnet-5.5|180148|5303421|1.4653|2|0
review_report: reviews/T-048-11/round-2.json
review_model: claude-sonnet-5.5
---

# T-048-11 — Navigazione e dettaglio interattivo

## Obiettivo
Aggiungere interazioni native e sincronizzare scena, tabella e scheda di dettaglio.

## File toccati
- `tools/impact_controls.py`
- `scaffold/common/tools/impact_controls.py`
- `tests/test-impact-controls.sh`
- `tools/impact_page.py`, `scaffold/common/tools/impact_page.py`: punti di innesto `head`/`explorer` di `render_page` (additivi) e parola «fuori piano» per lo stato riga `added`
- `tools/impact_scene.py`, `scaffold/common/tools/impact_scene.py`: attributi `data-*` e raggruppamento per livello per isolare e riallineare i piani (additivi); `_PLAN_WORDS` ora coincide con `page._ROW_STATUS`
- `tests/test-impact-page.sh`: etichetta «fuori piano» attesa nell'esito di riga

## Ambiente richiesto
- `git`: checkout e revisioni di riferimento.
- `python3`: postazione e verifiche Taskflow. Per la prova interattiva usare un browser locale e una fixture sintetica; distinguere controlli statici da runtime. Collaudo completo: T-048-17.

## Verifica preliminare fattibilità
Prima di modificare file verificare spec congelata, dipendenze, checkout, policy rami, gate umani e disponibilità dell'ambiente di prova. Se manca un prerequisito obbligatorio fermarsi e segnalare il blocco.

## Livello del modello
`forte` — valutare casi limite e attendibilità delle prove per R1.AC5.

## Criteri di accettazione
- [ ] AC-1: Mouse e tastiera passano fra periodi e da funzione a classe e prove; focus e relazioni evidenziate, cambio vista non lascia selezioni invalide.
- [ ] AC-2: Isolare livelli, filtrare per repo, stato e criticità, zoom e reset riportano alla sintesi senza ricaricare la board.

## Verifica
```bash
bash tests/test-impact-controls.sh && bash tests/test-impact-scene.sh && bash tests/test-impact-page.sh && for f in controls scene page; do cmp tools/impact_$f.py scaffold/common/tools/impact_$f.py; done
```
Esito atteso: codice 0 e riscontro documentato di entrambi i criteri.

## Note
Scrivere la prova dedicata su fixture sintetiche e mantenere identiche le due copie. Verifica di blocco comune: T-048-21. Prima di deliver riallineare develop e ripetere le prove mirate. Registrare SHA, comandi, esiti ed eventuali limiti.

## Log
- 2026-12-22T08:47Z — and5irons/worker04811@andferriw2 — claim (era todo)
- 2026-12-22T08:47Z — and5irons/worker04811@andferriw2 — preflight ok: git python3
- 2026-12-22T08:53Z — and5irons/worker04811@andferriw2 — deliver 1ff7beae76e9ca8d77c19323a57927c008290c48 — owner and5irons/worker04811@andferriw2 — tests/test-impact-controls.sh (static + logica JS con node), test-impact-scene/page, cmp copie scaffold: ok; verifica UI solo statica + smoke Chrome headless locale non allegato; runtime completo a T-048-17 — persona=and5irons — membro=n/d — modello=claude-sonnet-5.5 — token=118450
- 2026-12-22T08:58Z — and5irons/reviewer04811@andferriw2 — review changes 1ff7beae76e9ca8d77c19323a57927c008290c48 — giro 1 — revisore and5irons/reviewer04811@andferriw2 — reviews/T-048-11/round-1.json — persona=and5irons — membro=n/d — modello=claude-sonnet-5.5 — token=387697
- 2026-12-22T08:58Z — and5irons/worker04811@andferriw2 — claim (era changes-requested)
- 2026-12-22T08:58Z — and5irons/worker04811@andferriw2 — preflight ok: git python3
- 2026-12-22T09:01Z — and5irons/worker04811@andferriw2 — deliver 547afd740e07c3b7fe1cb6225ecb9781ee3bd028 — owner and5irons/worker04811@andferriw2 — Giro 2: click listener su 'tr th a' (riselezione stessa riga, Invio-Esc-Invio, test su rowLinkAction e statico), focus dopo Esc dal pannello e zoom al limite, validazione kind e proofsOf con chiavi proprie, 'fuori piano' unico fra tabella/filtro/pannello/scena, test senza node dichiara PROVA SALTATA (IMPACT_REQUIRE_NODE=1 per fallire), File toccati aggiornati. Prove: test-impact-controls/scene/page exit 0, cmp controls/scene/page con scaffold, smoke Chrome headless locale (click1/Esc/click2, focus) non allegato; runtime completo a T-048-17 — persona=and5irons — membro=n/d — modello=claude-sonnet-5.5 — token=61698
- 2026-12-22T09:03Z — and5irons/reviewer04811@andferriw2 — review approve 547afd740e07c3b7fe1cb6225ecb9781ee3bd028 — giro 2 — revisore and5irons/reviewer04811b@andferriw2 — reviews/T-048-11/round-2.json — persona=and5irons — membro=n/d — modello=claude-sonnet-5.5 — token=137959
- 2026-12-22T09:03Z — and5irons/worker04811@andferriw2 — done
