# Retrospettiva del bootstrap locale

Data 2026-12-04. Baseline `90dd45f`. Osservazioni raccolte prima del freeze di
[SPEC-000](../../specs/SPEC-000-fattoria-agentica.md).

## La coda mostra il task disponibile ma segnala errore

- **Evidenza.** Nel clone di prova di `90dd45f`, dopo il freeze locale,
  `bash tools/task.sh available` stampa `T-000-01` e termina con codice `1`
  quando l'ultimo task ha dipendenze aperte. `claim T-000-01` riesce.
- **Impatto.** Un orchestratore che controlla il codice di uscita può scartare
  una coda valida o ripetere inutilmente la lettura. Tempo e token aggiuntivi
  non misurati.
- **Azione aperta.** [T-000-01](../../tasks/SPEC-000/T-000-01-stati-e-criteri.md)
  verifica che una lettura riuscita termini con codice `0`, sia con una lista
  vuota sia con task disponibili seguiti da altri bloccati.

## La prova Herdr copre il launcher tramite una CLI simulata

- **Evidenza.** La suite 0.1.0 esercita apertura del checkout, scelta dell'agente
  e passaggio del prompt con una CLI Herdr simulata.
- **Impatto.** Per il pilota restano da verificare apertura e avvio dei client
  effettivi. Durata e token di quei client non misurati.
- **Azione aperta.** [T-000-07](../../tasks/SPEC-000/T-000-07-herdr-e-avvio-diretto.md)
  registra una prova con Herdr reale e le eventuali differenze di rilevamento.
