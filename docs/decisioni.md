# Decisioni

Registro delle decisioni tecniche e di processo, la più recente in alto. Ogni voce: data, decisione, motivo, riferimenti.

## 2026-12-06 — Postazione, identità, CI, motore unico, corsie

- **Primo progetto della postazione: questo repository.** La fattoria va finita comunque; usarla su sé stessa è il collaudo più onesto. → SPEC-001
- **Owner `persona/agente@macchina`** (es. `andrea/claude@mac`, `andrea@dell` per il lavoro a mano). Serve a distinguere persone, agenti e macchine nella postazione. → T-001-06
- **Push sempre**, perché la postazione dei colleghi vede solo ciò che è pubblicato; i commit di soli metadati portano `[skip ci]`. → T-001-06
- **Postazione come pagina web locale** su 127.0.0.1, in sola lettura (spunto: Walden Agentic Factory). → T-001-04
- **Motore unico: questo repository (agentic-dev-workflow).** `spec-task-workflow` resta come distribuzione ridotta finché non viene allineata o ritirata; le correzioni del motore vanno fatte qui e riportate là. Da riportare subito: il mutex di `claim` in modalità locale (spec-task-workflow f195000).
- **Le evolutive possono avere una destinazione futura**: analizzate ora, sviluppate in una corsia propria, promosse in blocco quando la versione è decisa. → SPEC-002
