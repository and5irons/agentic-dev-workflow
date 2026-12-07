# Metriche del pilota

Raccogli le misure per task nelle due fasi del [pilota Mac e Dell](pilota-mac-dell.md).
La [fixture TSV](../tests/fixtures/pilota-metriche.tsv) mostra il formato con valori sintetici per esercitare il report.

## Raccolta

Usa un TSV UTF-8 per ciclo. Mantieni i nomi delle colonne della fixture e assegna
un `misura_id` stabile a ciascuna riga. `fase` vale `mac` o `mac-dell`.
`flusso` vale `fattoria` o `baseline`. `caso` collega lo stesso lavoro nei due
flussi. `task` contiene l’ID del task. `ambiente` e `cache` identificano la
configurazione della singola prova o sessione. Usa `ND` per dati applicabili ma
indisponibili, `NA` per quelli non applicabili e `0` solo per uno zero osservato.

| Record | Misura e attribuzione |
|---|---|
| `totale_task` | Una riga per fase, flusso, caso e task. `totale_s` è il tempo tra avvio e chiusura del task, `attivo_s` l’unione degli intervalli di lavoro effettivo, `attesa_s` la differenza. Registra `ND` se mancano gli intervalli per ricostruire una delle misure. |
| `sessione` | Una riga per tentativo di un ruolo. Registra `ruolo`, `client` e `modello_effettivo` se comunicati dal client, oltre a `attivo_s`, `attesa_s`, `totale_s` e `token` comunicati per quella sessione. Se una sessione copre più task e il client non separa i token, usa `ND` per ciascun task e conserva il totale nell’evidenza. |
| `overhead` | Coordinamento attribuito al task, con gli stessi campi di una sessione. Se serve più di un task, usa `NA` per `task` e registra la misura a livello di ciclo. Mostra l’overhead come subtotale separato dal tempo trascorso del task. |
| `referto` | Una riga per tentativo di revisione, con `giro` logico, `tentativo`, SHA completo ed `evidenza`. Gli esiti sono `approve`, `changes`, `crash` o `incompleto`. Collega il tentativo alla sessione con `causa_id`. |
| `prova` | Una riga per prova mirata o ampia, con `livello_prova`, `azione_prova` ed esito. Per una verifica di blocco indica `task_blocco`, SHA integrato e gli input nell’evidenza. Lega eventuali riesecuzioni o riusi alla riga precedente con `causa_id`. |

Nelle righe di sessione e referto, `giro` indica il giro atteso e `tentativo`
identifica il tentativo nel giro. Un crash o un referto incompleto può
richiedere una nuova sessione sullo stesso giro. Solo un referto valido
`approve` o `changes` consuma il giro. Per una correzione, indica nella
sessione del worker il referto negativo come `causa_id` e lo SHA prodotto
dalla rilavorazione. Per un retry, collega l’errore originario o l’ultima
misura dello stesso tentativo. `evidenza` punta a un referto, comando con
esito, log del client, run della CI o commit verificabile.

Quando un client mostra soltanto il modello richiesto nel brief, conserva
quella scelta nell’evidenza e registra `ND` in `modello_effettivo`.
Misura la durata della build in `build_s` per le esecuzioni effettive.
Registra `costo_ci` e `valuta` dalla fatturazione o da una misura disponibile.
Se una build locale ha zero costo CI documentato, puoi registrare zero.
Per una prova riusata lascia `build_s`, `costo_ci` e `valuta` a `NA` e
indica l’ID della prova sorgente. Token, durata di build e costo CI sono
grandezze distinte.

Una retrospettiva può citare il percorso del TSV, il commit e l’ID della
misura. Nella fixture `tests/fixtures/pilota-metriche.tsv` l’ID
`md-f-correzione` rimanda al referto negativo `md-f-verdetto1`.
Mantieni il riferimento anche se una riga cambia posizione.

## Report del ciclo

- **Tempo e overhead.** Riporta per task `attivo_s`, `attesa_s` e
  `totale_s` dalla riga riepilogativa. I totali di sessione aiutano a
  spiegare il costo, perché gli intervalli di ruoli o task possono
  sovrapporsi. Mostra il coordinamento non attribuito come voce separata.
- **Primo giro.** Per fase conta i task della fattoria con un referto valido
  di giro 1. Il numeratore è il numero di questi task con `approve` al
  primo giro. Riporta a parte i task privi di primo verdetto valido,
  il numero di `changes`, le sessioni di correzione, i crash e i referti
  incompleti. Il confronto non usa i tentativi incompleti come verdetti.
- **Token.** Somma le misure disponibili per fase, flusso, ruolo e modello
  effettivo. Accanto a ogni somma mostra il numero di sessioni con `ND`.
  Un subtotale parziale resta parziale.
- **Build e CI.** Fra le prove ampie contate separa `eseguita`,
  `rieseguita` e `riusata`. Le prime due concorrono alle build
  effettivamente eseguite. Somma i secondi di build disponibili e
  i costi CI per valuta, indicando il numero di costi `ND`.

Con la fixture la quota approvata al primo giro è **1/2** nella fattoria.
La fase Mac–Dell contiene un crash, un referto incompleto, un verdetto
negativo e una sessione di correzione collegata. Le prove ampie della
fattoria contano una prima esecuzione, una riesecuzione e un riuso.

## Baseline con un agente singolo

1. Scegli due casi. Fissa per ciascuno lo SHA di partenza, il brief
   tecnico, gli ID dei criteri, i file autorizzati, i comandi e le condizioni
   di accettazione. Lo stesso caso usa questi input in entrambi i flussi.
2. Esegui fattoria e baseline da checkout distinti dello stesso SHA.
   Nella baseline un solo agente porta a termine il lavoro in una sessione
   nuova e produce il commit. Valuta il risultato con le stesse prove e
   gli stessi criteri. Registra separatamente il tempo dell’eventuale
   valutazione comune ai due flussi.
3. Prima delle due esecuzioni allinea ambiente, toolchain e stato della
   cache. Registra client e modello effettivi per ruolo. Se cambia il modello,
   lo stato della cache o l’ambiente in modo rilevante, indica la differenza
   nel report e ripeti il caso sotto condizioni comparabili oppure presenta
   le misure come osservazioni separate.
4. Confronta per coppia tempo attivo, attese, totale, token con copertura
   dichiarata, build e costo CI. Se una misura manca, lascia `ND`.
   Distingui la fase Mac da Mac–Dell e annota eventuali cambi di client
   durante un handoff.

Nella fixture, `brief-check` usa lo stesso ambiente e cache iniziale per i
due flussi. `handoff-check` cambia lo stato iniziale della cache e mostra
un caso da tenere separato nel confronto.
