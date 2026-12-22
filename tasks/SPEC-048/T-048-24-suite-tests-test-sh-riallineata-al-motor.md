---
id: T-048-24
spec: SPEC-048
title: Suite tests/test.sh riallineata al motore corrente
status: in-progress
owner: andrea/worker04824@cloud
claimed_at: 2026-12-22T20:34Z
branch: task/T-048-24-suite-tests-test-sh-riallineata-al-motor
delivered_commit:
approved_commit: 
review_round:
criteria_format: ids
depends_on: T-048-22
covers: R7.AC2
level: forte
estimate: 60m
requires: git, python3
external_spec:
external_id:
walden_feature:
walden_task:
created_at: 2026-12-22T20:12Z
---

# T-048-24 — Suite tests/test.sh riallineata al motore corrente

## Obiettivo
Riportare verde `tests/test.sh`, che su `develop` fallisce in circa cento controlli per aspettative rimaste indietro rispetto al motore, così che T-048-21 possa essere superata sul serio.

## File toccati
- `tests/test.sh`

## Ambiente richiesto
- `git`: remoto locale e cloni di prova.
- `python3`: fixture e postazione.

## Verifica preliminare fattibilità
Prima di modificare file verificare spec congelata, dipendenze, checkout e policy rami. Se manca un prerequisito obbligatorio fermarsi e segnalare il blocco.

## Livello del modello
`forte` — va distinta un'aspettativa superata da un difetto vero del motore.

## Criteri di accettazione
- [ ] AC-1: `bash tests/test.sh` termina con codice 0; nessun controllo rimosso, saltato o reso sempre vero, e ogni aspettativa cambiata cita il comportamento corrente del motore che la giustifica.
- [ ] AC-2: Un difetto reale del motore non viene mascherato nel test: si ferma il task e lo si segnala con evidenza.

## Verifica
```bash
bash tests/test.sh
```
Esito atteso: codice 0 e zero controlli falliti.

## Note
Fallimenti preesistenti, già annotati nella consegna di T-048-18 (609 ok, 104 falliti su macOS) e riprodotti su Linux. Le modifiche al motore sono fuori perimetro.

## Log
- 2026-12-22T20:34Z — andrea/worker04824@cloud — claim (era todo)
- 2026-12-22T20:34Z — andrea/worker04824@cloud — preflight ok: git python3
