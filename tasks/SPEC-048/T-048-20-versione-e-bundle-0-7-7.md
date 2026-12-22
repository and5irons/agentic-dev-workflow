---
id: T-048-20
spec: SPEC-048
title: Versione e bundle 0.7.7
status: in-progress
owner: andrea/worker04820@cloud
claimed_at: 2026-12-22T20:46Z
branch: task/T-048-20-versione-e-bundle-0-7-7
delivered_commit:
approved_commit: 
review_round:
criteria_format: ids
depends_on: T-048-19
covers: R7.AC1
level: base
estimate: 15m
requires: git, python3
external_spec:
external_id:
walden_feature:
walden_task:
created_at: 2026-12-21T14:59Z
---

# T-048-20 — Versione e bundle 0.7.7

## Obiettivo
Allineare i tre marcatori 0.7.7 e rigenerare il bundle con il generatore esistente.

## File toccati
- `VERSION`
- `tools/VERSION`
- `scaffold/common/tools/VERSION`
- `dist/SKILL.single.md`

## Ambiente richiesto
- `git`: checkout e revisioni di riferimento.
- `python3`: postazione e verifiche Taskflow.

## Verifica preliminare fattibilità
Prima di modificare file verificare spec congelata, dipendenze, checkout, policy rami, gate umani e disponibilità dell'ambiente di prova. Se manca un prerequisito obbligatorio fermarsi e segnalare il blocco.

## Livello del modello
`base` — verifica meccanica su fonti e formato già definiti.

## Criteri di accettazione
- [ ] AC-1: I tre VERSION coincidono con 0.7.7 e la postazione riporta la versione corretta.
- [ ] AC-2: Due generazioni consecutive producono il medesimo dist, senza edit manuali, inclusione di task-auto, tag o pubblicazione.

## Verifica
```bash
cmp VERSION tools/VERSION && cmp VERSION scaffold/common/tools/VERSION && grep -Fx 0.7.7 VERSION && python3 tools/build-single.py && git diff --exit-code HEAD -- dist/SKILL.single.md
```
Esito atteso: codice 0 e riscontro documentato di entrambi i criteri.

## Note
Eseguire il confronto con HEAD dopo il commit della prima generazione. Verifica di blocco comune: T-048-21. Prima di deliver riallineare develop e ripetere le prove mirate. Registrare SHA, comandi, esiti ed eventuali limiti.

## Log
- 2026-12-22T20:46Z — andrea/worker04820@cloud — claim (era todo)
- 2026-12-22T20:46Z — andrea/worker04820@cloud — preflight ok: git python3
