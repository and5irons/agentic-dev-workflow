---
id: T-000-07
spec: SPEC-000
title: Avvio diretto e adattatore Herdr
status: done
owner: andrea/codex@mac
claimed_at: 2026-12-06T23:59Z
branch: task/T-000-07-herdr-e-avvio-diretto
depends_on: T-000-06
created_at: 2026-12-04
approved_commit: f0c87dc168b73fdcb0f23a1f38d675288cc6c83e
review_mode: report
delivered_commit: f0c87dc168b73fdcb0f23a1f38d675288cc6c83e
review_round: 1
review_report: reviews/T-000-07/round-1.json
---

# T-000-07 — Avvio diretto e adattatore Herdr

## Obiettivo
Avviare sessioni nuove con e senza Herdr usando lo stesso brief e checkout.

## File toccati
- `scaffold/common/tools/task-herdr.sh`
- `scaffold/common/AGENTIC.md`
- `tests/test-herdr.sh`

## Criteri di accettazione
- [ ] Il launcher apre il checkout e instrada il brief al client scelto. L’uso da shell o IDE apre lo stesso checkout e carica lo stesso brief senza Herdr.
- [ ] Una sessione bloccata o un badge done non modificano lo stato su Git. Un avvio riuscito o fallito è recuperabile senza duplicare la prenotazione.
- [ ] Un test con CLI simulata verifica i parametri. Una prova con Herdr reale registra i client disponibili e le eventuali differenze di rilevamento.
- [ ] Il launcher passa al client il modello selezionato per il ruolo usando i parametri supportati. Un errore su un modello esplicito è visibile e permette di correggere la scelta.

## Note
RF-7. La prova reale del launcher richiede Herdr e credenziali del client scelto nell’ambiente del pilota.

## Log
- 2026-12-06T23:59Z — andrea/codex@mac — claim (era todo)
- 2026-12-06T23:59Z — andrea/codex@mac — preflight ok
- 2026-12-07T00:03Z — andrea/codex@mac — deliver f0c87dc168b73fdcb0f23a1f38d675288cc6c83e — owner andrea/codex@mac — 425 test passati con bash tests/test.sh su macOS; tests/test-herdr.sh verifica entrambi i percorsi, brief identico, flag del modello, recupero dagli errori e ref Git invariate. Prova isolata Herdr 0.9.5: Codex e Claude installati e rilevati (2 voci in agent list), entrambi agent_not_ready all’avvio, senza invio di prompt. Cursor e Grok assenti. Follow-up da Andrea: riallineare AGENTIC.md in radice allo scaffold in un task autorizzato; gestire anche docs/decisioni.md assente nei progetti appena installati, oltre all’indice delle retrospettive.
- 2026-12-07T00:08Z — andrea/revisore@cloud — review approve f0c87dc168b73fdcb0f23a1f38d675288cc6c83e — giro 1 — revisore andrea/revisore@cloud — reviews/T-000-07/round-1.json
- 2026-12-07T00:09Z — andrea/codex@mac — done
