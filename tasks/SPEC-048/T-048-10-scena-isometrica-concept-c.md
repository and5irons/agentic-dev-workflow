---
id: T-048-10
spec: SPEC-048
title: Scena isometrica Concept C
status: in-progress
owner: and5irons/worker04810@andferriw2
claimed_at: 2026-12-22T08:23Z
branch: task/T-048-10-scena-isometrica-concept-c
delivered_commit:
approved_commit: 
review_round:
criteria_format: ids
depends_on: T-048-09
covers: R1.AC4
level: forte
estimate: 65m
requires: git, python3
external_spec:
external_id:
walden_feature:
walden_task:
created_at: 2026-12-21T14:58Z
---

# T-048-10 — Scena isometrica Concept C

## Obiettivo
Generare la scena SVG isometrica Concept C dal modello, con identificativi utili alla selezione.

## File toccati
- `tools/impact_scene.py`
- `scaffold/common/tools/impact_scene.py`
- `tests/test-impact-scene.sh`

## Ambiente richiesto
- `git`: checkout e revisioni di riferimento.
- `python3`: postazione e verifiche Taskflow. Per la prova interattiva usare un browser locale e una fixture sintetica; distinguere controlli statici da runtime. Collaudo completo: T-048-17.

## Verifica preliminare fattibilità
Prima di modificare file verificare spec congelata, dipendenze, checkout, policy rami, gate umani e disponibilità dell'ambiente di prova. Se manca un prerequisito obbligatorio fermarsi e segnalare il blocco.

## Livello del modello
`forte` — valutare casi limite e attendibilità delle prove per R1.AC4.

## Criteri di accettazione
- [ ] AC-1: Piani distanziati, componenti e tessere, connettori diretti e legenda testuale distinguono piano, avanzamento, modifica e criticità.
- [ ] AC-2: Fixture densa raggruppata senza perdere conteggi o inventare classi; etichette leggibili, nessun WebGL, font o script esterno.

## Verifica
```bash
bash tests/test-impact-scene.sh && cmp tools/impact_scene.py scaffold/common/tools/impact_scene.py
```
Esito atteso: codice 0 e riscontro documentato di entrambi i criteri.

## Note
Scrivere la prova dedicata su fixture sintetiche e mantenere identiche le due copie. Verifica di blocco comune: T-048-21. Prima di deliver riallineare develop e ripetere le prove mirate. Registrare SHA, comandi, esiti ed eventuali limiti.

## Log
- 2026-12-22T08:23Z — and5irons/worker04810@andferriw2 — claim (era todo)
- 2026-12-22T08:24Z — and5irons/worker04810@andferriw2 — preflight ok: git python3
