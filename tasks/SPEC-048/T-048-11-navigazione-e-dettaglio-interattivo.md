---
id: T-048-11
spec: SPEC-048
title: Navigazione e dettaglio interattivo
status: in-progress
owner: and5irons/worker04811@andferriw2
claimed_at: 2026-12-22T08:58Z
branch: task/T-048-11-navigazione-e-dettaglio-interattivo
delivered_commit: 
approved_commit: 
review_round: 1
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
delivery_base: 3adc6af5f8f8785cb56c0bcea64fe361c03d8052
model: claude-sonnet-5.5
tokens: 506147
cache_tokens: 9765102
cost_usd: 3.3550
credits: 335.50
credit_source: estimated
usage_breakdown: review|claude-sonnet-5.5|387697|5588041|2.2866|3|0;worker|claude-sonnet-5.5|118450|4177061|1.0684|1|0
review_report: reviews/T-048-11/round-1.json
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
