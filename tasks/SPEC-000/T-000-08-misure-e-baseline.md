---
id: T-000-08
spec: SPEC-000
title: Metriche per task e baseline a singolo agente
status: done
owner: andrea/codex@mac
claimed_at: 2026-12-07T00:39Z
branch: task/T-000-08-misure-e-baseline
depends_on: T-000-04
created_at: 2026-12-04
approved_commit: 7f241b8a531e9f4d7dfa9a66c5100363d99fcc82
review_mode: report
delivered_commit: 7f241b8a531e9f4d7dfa9a66c5100363d99fcc82
delivery_base: 47485415c43f464666937de876b3545d260e83fe
review_round: 1
review_report: reviews/T-000-08/round-1.json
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
- 2026-12-07T00:43Z — andrea/codex@mac — deliver 7f241b8a531e9f4d7dfa9a66c5100363d99fcc82 — owner andrea/codex@mac — bash tests/test.sh su macOS: 454 passati, 0 falliti. Validazione TSV: 28 misure sintetiche, 4 riepiloghi di task, approvazioni al primo giro 1/2, crash e referti incompleti distinti, correzione tracciabile a SHA e giro, build ampie 2 eseguite e 1 riusata con 230 s e 0,12 EUR osservati nella fixture e 1 costo ND. Verificate le due coppie baseline con gli stessi criteri e SHA iniziale, e il caso con cache diversa da riportare separatamente. Dati di prova sintetici, misure reali da raccogliere nel pilota.
- 2026-12-07T00:48Z — andrea/revisore@cloud — review approve 7f241b8a531e9f4d7dfa9a66c5100363d99fcc82 — giro 1 — revisore andrea/revisore@cloud — reviews/T-000-08/round-1.json
- 2026-12-07T00:51Z — andrea/codex@mac — done
