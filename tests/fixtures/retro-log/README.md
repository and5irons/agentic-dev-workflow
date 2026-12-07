# Fixture della retrospettiva

Esegui il report dal repository con task versionati sul ramo base locale.

    bash tools/task.sh retro SPEC-900 --metrics --pilot /percorso/pilota.tsv

Ometti il TSV per usare solo Git. Un client può riportare un conteggio
osservato nella nota di consegna o nel verdetto inline con il campo
token=numero. Il TSV usa le colonne di T-000-08 ed è la fonte per i token
dei task per cui contiene misure del flusso fattoria. Il report mostra quanti conteggi sono
disponibili e quanti mancano. Il valore n/d corrisponde a ND nel TSV del pilota.

Il coordinamento è un subtotale separato. Le righe attribuite al task
compaiono nel suo subtotale. La riga COORDINAMENTO_CICLO mostra il lavoro
condiviso e TOTALE somma tutte le righe di coordinamento una volta sola.
Il totale dei tempi dei task è una somma, anche quando i task si sovrappongono.
Il tempo prima del freeze entra nell'attesa umana della spec una sola volta.
Una misura mancante rende indisponibile il tempo che dipende da quella misura.
