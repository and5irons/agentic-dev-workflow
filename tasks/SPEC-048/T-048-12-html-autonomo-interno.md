---
id: T-048-12
spec: SPEC-048
title: HTML autonomo interno
status: in-progress
owner: and5irons/worker04812@andferriw2
claimed_at: 2026-12-22T09:15Z
branch: task/T-048-12-html-autonomo-interno
delivered_commit: 
approved_commit: 
review_round: 1
criteria_format: ids
depends_on: T-048-11
covers: R5.AC1
level: forte
estimate: 40m
requires: git, python3
external_spec:
external_id:
walden_feature:
walden_task:
created_at: 2026-12-21T14:59Z
review_mode: report
delivery_base: ed140ae2aa437db0d1a3f74d72be8b32c931e301
model: claude-sonnet-5.5
tokens: 402370
cache_tokens: 7047126
cost_usd: 2.4557
credits: 245.57
credit_source: estimated
usage_breakdown: review|claude-sonnet-5.5|327956|4278183|1.7675|3|0;worker|claude-sonnet-5.5|74414|2768943|0.6882|1|0
review_report: reviews/T-048-12/round-1.json
review_model: claude-sonnet-5.5
---

# T-048-12 — HTML autonomo interno

## Obiettivo
Preparare il download HTML autonomo interno dal modello condiviso con asset e interazioni locali.

## File toccati
- `tools/impact_export.py`
- `scaffold/common/tools/impact_export.py`
- `tools/impact_controls.py`
- `scaffold/common/tools/impact_controls.py`
- `tools/impact_page.py`
- `scaffold/common/tools/impact_page.py`
- `tools/impact_scene.py`
- `scaffold/common/tools/impact_scene.py`
- `tests/test-impact-export.sh`
- `tools/impact_controls.py` e copia `scaffold/common/tools/impact_controls.py` (filtri iniziali validati, `initialState`, parametro `notice`)
- `tools/impact_page.py` e copia `scaffold/common/tools/impact_page.py` (parametro `notice` e stile dell'avviso)
- `tools/impact_scene.py` e copia `scaffold/common/tools/impact_scene.py` (riga di legenda lunga spezzata, residuo advisory T-048-10)
- `tests/test-impact-controls.sh`, `tests/test-impact-scene.sh` (asserzioni su `filters` e sulla lunghezza della legenda)

## Ambiente richiesto
- `git`: checkout e revisioni di riferimento.
- `python3`: postazione e verifiche Taskflow. Per la prova interattiva usare un browser locale e una fixture sintetica; distinguere controlli statici da runtime. Collaudo completo: T-048-17.

## Verifica preliminare fattibilità
Prima di modificare file verificare spec congelata, dipendenze, checkout, policy rami, gate umani e disponibilità dell'ambiente di prova. Se manca un prerequisito obbligatorio fermarsi e segnalare il blocco.

## Livello del modello
`forte` — valutare casi limite e attendibilità delle prove per R5.AC1.

## Criteri di accettazione
- [ ] AC-1: Il file include periodo, filtri, provenienza e avviso interno; non contiene token, path assoluti, codice sorgente, valori grezzi o azioni sul progetto.
- [ ] AC-2: Fixture con testo contenente chiusure di script resta inerte; documento senza riferimenti di rete, esplorabile localmente.

## Verifica
```bash
bash tests/test-impact-export.sh && for f in export controls scene page; do cmp tools/impact_$f.py scaffold/common/tools/impact_$f.py; done
```
Esito atteso: codice 0 e riscontro documentato di entrambi i criteri.

## Note
Scrivere la prova dedicata su fixture sintetiche e mantenere identiche le due copie. Verifica di blocco comune: T-048-21. Prima di deliver riallineare develop e ripetere le prove mirate. Registrare SHA, comandi, esiti ed eventuali limiti.

## Log
- 2026-12-22T09:06Z — and5irons/worker04812@andferriw2 — claim (era todo)
- 2026-12-22T09:06Z — and5irons/worker04812@andferriw2 — preflight ok: git python3
- 2026-12-22T09:11Z — and5irons/worker04812@andferriw2 — deliver ab7518dbc74fded5e864521548219149977f76c7 — owner and5irons/worker04812@andferriw2 — HTML autonomo interno: impact_export (avviso uso interno, periodo, filtri, fonti, omissione di percorsi/credenziali/URL, nessuna rete). Prove: tests/test-impact-export.sh, controls, scene, page, cmp copie scaffold (tutte ok, <10s). Controlli UI solo statici + logica node dei filtri iniziali; runtime a T-048-17. — persona=and5irons — membro=n/d — modello=claude-sonnet-5.5 — token=74414
- 2026-12-22T09:15Z — and5irons/reviewer04812@andferriw2 — review changes ab7518dbc74fded5e864521548219149977f76c7 — giro 1 — revisore and5irons/reviewer04812@andferriw2 — reviews/T-048-12/round-1.json — persona=and5irons — membro=n/d — modello=claude-sonnet-5.5 — token=327956
- 2026-12-22T09:15Z — and5irons/worker04812@andferriw2 — claim (era changes-requested)
