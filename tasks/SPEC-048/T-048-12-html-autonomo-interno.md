---
id: T-048-12
spec: SPEC-048
title: HTML autonomo interno
status: in-progress
owner: and5irons/worker04812@andferriw2
claimed_at: 2026-12-22T09:06Z
branch: task/T-048-12-html-autonomo-interno
delivered_commit:
approved_commit: 
review_round:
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
---

# T-048-12 — HTML autonomo interno

## Obiettivo
Preparare il download HTML autonomo interno dal modello condiviso con asset e interazioni locali.

## File toccati
- `tools/impact_export.py`
- `scaffold/common/tools/impact_export.py`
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
bash tests/test-impact-export.sh && cmp tools/impact_export.py scaffold/common/tools/impact_export.py
```
Esito atteso: codice 0 e riscontro documentato di entrambi i criteri.

## Note
Scrivere la prova dedicata su fixture sintetiche e mantenere identiche le due copie. Verifica di blocco comune: T-048-21. Prima di deliver riallineare develop e ripetere le prove mirate. Registrare SHA, comandi, esiti ed eventuali limiti.

## Log
- 2026-12-22T09:06Z — and5irons/worker04812@andferriw2 — claim (era todo)
- 2026-12-22T09:06Z — and5irons/worker04812@andferriw2 — preflight ok: git python3
