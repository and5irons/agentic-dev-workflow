# Verifiche di blocco

Lo specialista crea un task di verifica prima del freeze. Nel suo front matter
aggiunge `block_profile: gradle-completo` e in `depends_on:` elenca tutti i task
del blocco. Nei criteri registra comando, ambiente, risultato atteso e
obbligatorietà. I task applicativi conservano le prove mirate ai propri criteri.
Per un cambiamento a Gradle condiviso, per esempio, verifica la configurazione
nel task che la modifica e riserva la build ampia al blocco integrato.

Dal ramo base aggiornato, l’orchestratore trova il task in `task.sh available`
dopo l’integrazione delle sue dipendenze. Avvia la prova condivisa così.

```bash
bash tools/task.sh block-check T-000-03 --env jdk17-macos-arm64 -- ./gradlew build
```

Usa un identificatore coerente per toolchain e condizioni della prova.
Aggiornalo quando cambiano dipendenze esterne, SDK o condizioni di cache
rilevanti. La prova gira in una worktree temporanea dello SHA integrato.
Il registro del task conserva profilo, ambiente, comando, impronta degli input
e codice di uscita. Le richieste concorrenti sullo stesso task vedono la
prenotazione registrata. La prova riuscita resta valida finché profilo,
argomenti, ambiente e contenuti applicativi coincidono. I file versionati in
`specs/`, `tasks/` e `reviews/` sono metadati del flusso. Il profilo di
build deve prescindere da questi file e dallo SHA come input del risultato.

Prima della promozione, usa lo stesso comando con `--status`.

```bash
bash tools/task.sh block-check T-000-03 --status --env jdk17-macos-arm64 -- ./gradlew build
```

Questo controllo ritorna zero soltanto con una prova riuscita ancora valida.
`task.sh list` mostra l’ultimo esito registrato. Il gate lo confronta con gli
input correnti anche quando il task risulta `done`. Esegui il gate per ogni
prova obbligatoria prima del merge umano verso `main`.

Dopo un errore puoi rilanciare il comando. Se il processo è terminato prima di
poter registrare l’esito, controlla che la build sia ferma e usa l’ID riportato
nel log per sbloccare il task.

```bash
bash tools/task.sh block-check T-000-03 --abandon ID_ESECUZIONE
```
