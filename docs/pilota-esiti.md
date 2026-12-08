# Esiti del pilota Mac e Dell

## Verifiche eseguite su Mac

| Prova | Evidenza |
|---|---|
| Clone fresco da GitHub e installazione | Col tag `v0.2.0` allo SHA `d4095e3e622c93e13560a016a7a0bce1ccc953dc`, l’installazione locale agentica in un repo vuoto ha superato `task.sh check`. Motore, launcher e board installati coincidevano con lo scaffold del tag. |
| Distribuzione a file singolo | Nel tag il file dichiarava `0.1.0` mentre `VERSION` dichiarava `0.2.0`. Il file è stato rigenerato nella worktree T-000-09 e la riproducibilità è verificata dal pilota. |
| Shell, Herdr e worktree | Le fixture provano il launcher con CLI simulate, l’integrazione locale senza push, il limite dei worker, il passaggio a un secondo clone e il budget di revisione. |
| Prove condivise | La fixture di `tests/test-block-checks.sh` esegue le prove mirate sui due task. La prima verifica ampia lancia una build. La richiesta concorrente vede la build in corso. Una richiesta successiva con gli stessi input riusa la prova. Cambiare un input causa una nuova esecuzione. |

## Prove operative aperte

- Completare il ciclo sul Mac con sessioni distinte e registrare il ruolo
  visibile nel pannello Herdr durante lo stesso ciclo.
- Eseguire il passaggio Mac → Dell con i due client, a partire da cloni
  reali. Registrare ramo, SHA della prima consegna, referto, SHA della
  correzione e nuovo referto.
- Ripetere lo stesso brief con un agente singolo e riportare i dati
  osservati nel [TSV del pilota](pilota-metriche.md). Tempi e token
  dei cicli reali e della baseline sono `n/d` finché il confronto
  non è eseguito.

Per il collaudo della coda a due cloni sullo stesso Mac, vedi
[il task T-001-07](../tasks/SPEC-001/T-001-07-collaudo-su-se-stessa.md).
