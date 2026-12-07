---
id: T-000-08
spec: SPEC-000
title: Metriche per task e baseline a singolo agente
status: in-progress
owner: andrea/codex@mac
claimed_at: 2026-12-07T00:39Z
branch: task/T-000-08-misure-e-baseline
depends_on: T-000-04
created_at: 2026-12-04
approved_commit: 
---

# T-000-08 — Metriche per task e baseline a singolo agente

## Obiettivo
Raccogliere dati confrontabili su durata, token e primo giro di revisione.

## File toccati
- `docs/pilota-metriche.md`
- `tests/fixtures/pilota-metriche.tsv`

## Criteri di accettazione
- [ ] Il formato distingue durata attiva, attese e tempo totale. I token mancanti hanno un valore esplicito distinto da zero e gli overhead sono attribuiti o dichiarati separati.
- [ ] Il report rende calcolabile la quota di approvazioni al primo giro e separa correzioni, crash e referti incompleti.
- [ ] Il piano di baseline fissa gli stessi criteri e descrive cambi di modello, ambiente e cache quando incidono sulla comparabilità.
- [ ] Rilavorazioni e tentativi ripetuti sono collegabili al task e al giro che li ha causati. La retrospettiva può citare la misura senza copiarla.
- [ ] Il report distingue token, durata delle build e costo CI se disponibile. Conta le esecuzioni ampie, le riesecuzioni e le prove riusate.
- [ ] Le misure sono attribuite alla fase Mac o Mac–Dell e riportano client e modello effettivi per ruolo, quando disponibili.

## Note
RF-8. Registrare tempi e token dove il client li rende disponibili, senza stimare valori mancanti.

## Log
- 2026-12-07T00:39Z — andrea/codex@mac — claim (era todo)
- 2026-12-07T00:39Z — andrea/codex@mac — preflight ok
