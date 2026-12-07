# Decisioni

Registro delle decisioni tecniche e di processo, la più recente in alto. Ogni voce: data, decisione, motivo, riferimenti.

## 2026-12-07 — Brief dei ruoli portabile fra client

Il modello del brief vive nella guida `AGENTIC.md` dello scaffold. Spec,
decisioni, retrospettive, task e referti forniscono il contesto da un clone
fresco. Un brief indica checkout e SHA, associa prove ai criteri e rinvia
le prove ampie al task di verifica del blocco. Il profilo del revisore
descrive le prove autonome e il referto da restituire all’orchestratore.

Client e modello si scelgono per ruolo. Il modello richiesto va nel brief.
Quando il client comunica il modello effettivo, il worker lo riporta nella
nota di consegna e il revisore lo annota nell’evidenza del referto, usando
i campi già previsti dallo schema. → T-000-06

## 2026-12-06 — Identità con @ o / (escalation di T-001-06 al terzo giro)

- **Decisione di Andrea (opzione A):** un `git user.name` che contiene `@` o `/` vale come identità completa: `me()` lo usa così com'è, senza aggiungere agente e macchina. Il riconoscimento degli owner nel formato vecchio vale solo per i nomi semplici.
- **Limite noto, accettato:** chi imposta come `user.name` esattamente l'identità di un altro (es. `ada/codex@mac`) viene trattato come quella persona. Non è un buco nuovo: lo stesso vale per `TASKFLOW_ME`, che è un'etichetta del flusso e non un permesso; i permessi sono quelli del remoto Git (AGENTIC.md).
- **Alternativa scartata per ora:** marcare nel file del task il formato dell'owner (richiede di cambiare il template del task, fuori da T-001-06). → verdetto 43efadf, rilievo di Codex del 06/12 02:09

## 2026-12-06 — Postazione, identità, CI, motore unico, corsie

- **Primo progetto della postazione: questo repository.** La fattoria va finita comunque; usarla su sé stessa è il collaudo più onesto. → SPEC-001
- **Owner `persona/agente@macchina`** (es. `andrea/claude@mac`, `andrea@dell` per il lavoro a mano). Serve a distinguere persone, agenti e macchine nella postazione. → T-001-06
- **Push sempre**, perché la postazione dei colleghi vede solo ciò che è pubblicato; i commit di soli metadati portano `[skip ci]`. → T-001-06
- **Postazione come pagina web locale** su 127.0.0.1, in sola lettura (spunto: Walden Agentic Factory). → T-001-04
- **Motore unico: questo repository (agentic-dev-workflow).** `spec-task-workflow` resta come distribuzione ridotta finché non viene allineata o ritirata; le correzioni del motore vanno fatte qui e riportate là. Da riportare subito: il mutex di `claim` in modalità locale (spec-task-workflow f195000).
- **Le evolutive possono avere una destinazione futura**: analizzate ora, sviluppate in una corsia propria, promosse in blocco quando la versione è decisa. → SPEC-002
