---
id: T-048-11
spec: SPEC-048
title: Navigazione e dettaglio interattivo
status: in-progress
owner: and5irons/worker04811@andferriw2
claimed_at: 2026-12-22T08:47Z
branch: task/T-048-11-navigazione-e-dettaglio-interattivo
delivered_commit:
approved_commit: 
review_round:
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
---

# T-048-11 — Navigazione e dettaglio interattivo

## Obiettivo
Aggiungere interazioni native e sincronizzare scena, tabella e scheda di dettaglio.

## File toccati
- `tools/impact_controls.py`
- `scaffold/common/tools/impact_controls.py`
- `tests/test-impact-controls.sh`
- `tools/impact_page.py` (solo parametri `head`/`explorer` di `render_page` ed estrazione di `_evidence_checks`, pagina senza interazioni invariata)
- `scaffold/common/tools/impact_page.py`
- `tools/impact_scene.py` (solo attributi `data-*` e gruppo `ie-layer` per livelli, etichette e riallineamento; aspetto invariato)
- `scaffold/common/tools/impact_scene.py`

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
bash tests/test-impact-controls.sh && bash tests/test-impact-scene.sh && bash tests/test-impact-page.sh \
  && for f in impact_controls impact_scene impact_page; do cmp tools/$f.py scaffold/common/tools/$f.py; done
```
Esito atteso: codice 0 e riscontro documentato di entrambi i criteri.

## Note
Scrivere la prova dedicata su fixture sintetiche e mantenere identiche le due copie. Verifica di blocco comune: T-048-21. Prima di deliver riallineare develop e ripetere le prove mirate. Registrare SHA, comandi, esiti ed eventuali limiti.

## Log
- 2026-12-22T08:47Z — and5irons/worker04811@andferriw2 — claim (era todo)
- 2026-12-22T08:47Z — and5irons/worker04811@andferriw2 — preflight ok: git python3
