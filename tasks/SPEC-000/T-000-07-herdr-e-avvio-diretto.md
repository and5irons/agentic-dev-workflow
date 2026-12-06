---
id: T-000-07
spec: SPEC-000
title: Avvio diretto e adattatore Herdr
status: todo
owner:
claimed_at:
branch:
depends_on: T-000-06
created_at: 2026-12-04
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
