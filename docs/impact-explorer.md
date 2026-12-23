# Impact Explorer 3D

Guida operativa dell'Impact Explorer 3D, introdotto con la versione 0.7.7. Mostra, per una spec, che cosa era previsto al freeze, che cosa
risulta oggi in Git, dove le due cose coincidono o divergono e quali prove mancano. È uno strumento di lettura per il team e per chi
decide: non sostituisce Git né il motore Taskflow, che restano le sole fonti autorevoli, e non autorizza merge o release.

Questo documento riguarda l'Explorer. Il prototipo `tools/task-auto.sh` (sviluppo parallelo già presente nella storia del repository) è
un'altra cosa: non fa parte dell'Explorer né dell'installer e non è descritto qui.

## 1. Che cosa è e che cosa non fa

- **Su richiesta.** L'analisi parte solo quando apri la pagina. Non gira al refresh della postazione, né con `board --json`, `freeze`
  o `finish`, e non rallenta la dashboard.
- **Sola lettura.** Legge Git locale (oggetti, storia, referti), i file versionati e, se presenti, i grafi locali e gli allegati Walden non versionati. Non fa fetch, checkout, scritture, installazioni né
  grafi; l'analisi non esegue gli script del progetto (la postazione che le fornisce i dati sì: vedi la sezione 9); non invia nulla in rete e non crea file sul server.
- **Nessun nuovo gate.** Una pagina «tutta verde» non è un via libera, una «rossa» non è un blocco: decidono Git e il flusso.
- **Nessuna dipendenza.** HTML, SVG e JavaScript locali: funziona offline, senza WebGL, CDN o AI. Se la scena non è utilizzabile resta la
  tabella con gli stessi dati.
- **Niente configurazione nuova.** Nessuna chiave, migrazione, grafo o CLI aggiuntivi; funziona con spec legacy, SDD e Walden locale, su
  mono-repo e hub.

## 2. Ingresso

1. Avvia la postazione come di consueto (`bash tools/avvia.sh`) e apri la tab delle spec.
2. Su ogni spec (anche negli elenchi storici, draft o done) c'è il link **Impact Explorer 3D**. Si apre in una **nuova scheda**: lo stato
   della dashboard non cambia.
3. In **cima** alla pagina, **Torna alla dashboard** riporta alla tab di partenza. Lo crea uno script, quindi compare solo con JavaScript
   e solo se la pagina è servita dalla postazione (http o https): senza JavaScript, o aprendo un file salvato, non c'è. Non è stampato.

Se il link manca, i moduli `tools/impact_*.py` non sono presenti accanto alla dashboard (installazione precedente alla 0.7.7: vedi
`install.sh --update`). Se la pagina dice che lo snapshot non è pronto (503), apri la dashboard, che esegue la prima lettura, e riprova. Un
progetto o una spec non riconosciuti, o una lettura troppo lenta o troppo grande, danno un errore controllato o una vista parziale con il
motivo; la dashboard resta utilizzabile. Funziona anche con la postazione avviata con `--readonly`.

La pagina contiene, in ordine: avviso **Uso interno · riservato**, **Esplora l'impatto** (scena e controlli), **Sintesi**, **Periodi**,
**Gerarchia e confronto**, **Totali**, **Relazioni**, **Esiti e prove**, **Limiti**. **Periodi**, **Gerarchia e confronto**, **Totali**, **Relazioni** ed **Esiti e prove** sono tabelle; **Sintesi** e **Limiti** sono testo ed
elenchi. Senza JavaScript le tabelle contengono tutte le righe e gli stessi dati della scena.

### Esplorare

Con JavaScript compare una barra di controllo (tutto è raggiungibile da tastiera, con focus visibile):

- **Periodo**: Confronto, Freeze, Stato attuale (o Consuntivo a spec chiusa).
- **Filtri**: Repository, Stato, Criticità, Livello (isola un piano della scena).
- **Selezione**: un blocco della scena o il link nella prima colonna di **Gerarchia e confronto** aggiorna focus, relazioni e pannello di dettaglio (task, fonte e revisione,
  prove collegate). `Esc` annulla la sola selezione, i filtri restano; **Torna alla sintesi** azzera selezione, filtri, periodo e zoom.
- **Riduci / Ingrandisci**: zoom della scena.

La scena disegna piani isometrici distanziati (moduli, componenti, configurazioni). Stato e criticità si leggono anche dai simboli e dal
testo: nessuna informazione dipende dal solo colore o dal solo passaggio del mouse. Cambiando periodo la selezione resta solo se
l'elemento esiste ancora nel nuovo periodo.

## 3. Periodi

| Periodo | Che cosa mostra | Da dove viene |
|---|---|---|
| **Freeze** | Il piano come era al congelamento: task, file previsti, data e SHA. | Dalla **transizione storica a frozen** nella storia Git del manifest, non dai file attuali né dalla sola data. Task aggiunti o modificati dopo il freeze non cambiano il piano. |
| **Stato attuale** | Solo il lavoro osservato alla revisione letta, con lo stadio raggiunto: **consegnato**, **approvato** o **integrato**. Le righe previste e non riscontrate si vedono in Confronto. | Dalle differenze di codice attribuibili ai task nel rispettivo repository, con base e intervallo verificati. Approvato **non** equivale a integrato. |
| **Confronto** | Piano e osservato affiancati, per unità e perimetro comparabili. | Dai due periodi precedenti. Esito per riga: *riscontrato*, *fuori piano* (presente ma non previsto), *non ancora riscontrato*, *non confrontabile*. |
| **Consuntivo** | La fotografia di chiusura. | Solo a spec chiusa e con evidenza storica della fine; resta stabile anche con commit successivi. Il codice dei repository fratelli non è ricostruito alla chiusura: lì il lato osservato è `n/d` con motivo, anche in Confronto. Prima: `n/d` («spec non chiusa»). |

Un freeze non ricostruibile (spec in bozza, storia troncata o ambigua) non viene stimato: la riga dice `n/d` con il motivo. Un `ready` su una
corsia non è `done`. Prima della chiusura gli scarti sono provvisori: lo segnala l'avviso sopra la tabella
di confronto, non la singola riga di **Totali**. Un commit estraneo ai task non è attribuito e non viene segnalato: l'Explorer guarda solo le
consegne dei task. Un ramo di destinazione o un repository fratello mancante compaiono invece come limite esplicito.

## 4. Configurazioni e classi

Sono due cose distinte e non si sommano.

- **Classi**: dichiarazioni qualificate (`percorso#Nome`) confrontate prima e dopo; ogni classe è *aggiunta*, *modificata*,
  *eliminata* o *rinominata* (un indizio: stessa dichiarazione salvo il nome, dato parziale), mai dedotta dal numero di file. Più classi nello stesso file sono più righe;
  una classe invariata non compare tra le modifiche. Il riconoscimento è conservativo: Python con `ast`, classi comuni Kotlin, Java e
  Swift. I file di un linguaggio non riconosciuto restano righe di tipo file, senza classi; il motivo può comparire in **Limiti**.
- **Configurazioni**: sono i soli file con suffisso `.json` (maiuscole comprese), contati in **file univoci**. YAML, TOML, `.properties` e gli altri
  formati restano file e non entrano nel totale delle configurazioni: uno zero non dice che non ne siano state
  toccate. I valori non sono mai letti né mostrati. Una configurazione nel piano o nel codice **non dimostra** che la funzione sia attiva.

Se il piano elenca file ma non classi, le classi osservate risultano *non confrontabili* («classi non dichiarate dal piano dei file»): non
sono «fuori piano» e non producono scarti.

Le relazioni distinguono la dipendenza tra task (`depends_on`) da quelle tecniche; queste ultime vengono solo da grafi locali già presenti
e compatibili con repository e revisione, mai generati. Un grafo assente, obsoleto o malformato è dichiarato; il piano resta navigabile.
Un modulo interno non è un repository.

## 5. Criticità

Ogni elemento ha una criticità con **motivo e fonte**, indipendente dal tipo di modifica e dall'avanzamento:

- **bloccante**: c'è un rilievo di qualità bloccante, ancora aperto, nel referto dello stesso elemento (il motivo cita categoria, posizione e giro);
- **non valutata**: in tutti gli altri casi. È una dichiarazione onesta, non un «tutto a posto».

Oggi la pagina mostra solo questi due valori: un livello di criticità scritto nei task o in altri file del progetto non viene letto.

Una classe nuova senza valutazione è «non valutata»; una modificata con rilievo bloccante aperto è «bloccante»; un'eliminazione da sola non
implica alta criticità. Un rischio del task non si estende alle classi senza legame. Nel badge di criticità `!` indica
bloccante, `?` non valutata; nello stato di un blocco `?` indica invece *non confrontabile*.

Le sezioni **Esiti e prove** e **Sintesi** collegano criteri, task, SHA, referti, verifiche di blocco e conferme umane richieste,
distinguendo *mancante*, *fallito*, *superato*, *obsoleto*, *non applicabile*. Un gate disattivato non risulta mancante. Il risultato
atteso in **Sintesi** viene dagli obiettivi documentati, non dedotto da configurazioni o da uno stato `done`.

## 6. Dati mancanti

Ogni dato delle tabelle di confronto, totali, relazioni e prove riporta unità, fonte, revisione e qualità: **previsto**, **osservato**,
**parziale** o **n/d**. Progetto e spec sono in testa alla pagina.

- `n/d` significa «non disponibile» e riporta il motivo (fonte assente, storia incompleta, repository fratello non risolvibile, tempo scaduto).
  **Non è zero.**
- Zero compare solo se l'insieme è completo e davvero vuoto.
- Un insieme parziale è un sottoinsieme, mai un totale: nessun delta se manca un lato, nessuna somma fra unità diverse o fra progetti.
  Un denominatore è mostrato solo se noto.
- Lo stesso vale per le fonti: un limite dichiarato in **Limiti** è parte del risultato, non un dettaglio da ignorare.

## 7. Esportazioni a uso interno

Tre uscite, tutte avviate esplicitamente da chi usa la pagina; il server non crea file.

| Uscita | Come | Contenuto |
|---|---|---|
| **HTML** | Salva il **sorgente** della risposta di `/impact`, non la pagina già aperta nel browser: `curl -fsS -o impatto.html "http://127.0.0.1:<porta>/impact?project=0&spec=SPEC-NNN"` (porta predefinita 4790), dopo aver aperto almeno una volta la dashboard, altrimenti risponde 503. È un solo documento interattivo e autonomo, senza link alla postazione: si riapre a server spento con scena, tabella e filtri. | Snapshot, fonti, periodo e avviso di riservatezza; nessuna richiesta di rete, nessuna azione sul progetto. |
| **PNG** | **Scarica PNG** (con JavaScript). | La vista selezionata: titolo, periodo, filtri attivi, legenda, provenienza, dati parziali e i primi dieci limiti. |
| **PDF** | **Stampa o salva PDF**: dialogo di stampa del browser. | La stessa vista; solo la tabella **Gerarchia e confronto** è ridotta alle righe del filtro, le altre sezioni restano complete. |

**Non salvare la pagina già aperta** con «Salva pagina» del browser: il DOM aperto dalla postazione è già modificato dallo script e include il link
**Torna alla dashboard** (verificato sul DOM reso da Chrome), che in un file punta a un indirizzo della postazione e non funziona. Le voci del browser che salvano il solo sorgente
(«solo HTML», «salva sorgente») non sono state provate: il comando `curl` sopra sì. In ogni caso riapri il file da disco, a server spento, e
controlla che non ci sia il link in cima.

I documenti non contengono codice sorgente né valori di configurazione. Credenziali, indirizzi e percorsi assoluti riconosciuti sono sostituiti con
`[credenziale omessa]`, `[indirizzo omesso]`, `[percorso omesso]`; il riconoscimento è per formato e può non cogliere tutto. Sono **riservati**: non vanno pubblicati né inoltrati fuori
dall'organizzazione. Prima di condividere un file, riaprilo: è la copia che leggeranno gli altri.

## 8. Esempio sintetico

Dati neutri: un hub con due repository fratelli, `alpha` e `beta`, e una spec congelata con tre task.

| Task | Repository | Piano al freeze | Che cosa è successo |
|---|---|---|---|
| T-001-01 | alpha | `app/orders.py`, `config/settings.json` | chiuso e approvato; due classi nuove (`OrderService`, `OrderRepository`) e una configurazione |
| T-001-02 | beta | `client/view.py`, `client/legacy.py` | `changes-requested`, con un rilievo bloccante aperto su `client/view.py`; consegnato anche `client/extra.py`; `legacy.py` non toccato |
| T-001-03 | alpha | `app/billing.py` | non ancora iniziato |

Aprendo **Impact Explorer 3D** sulla spec, in **Confronto** si leggono righe come queste (abbreviate):

| Repository | Percorso | Simbolo | Tipo | Piano | Osservato | Esito | Criticità |
|---|---|---|---|---|---|---|---|
| alpha | `app/orders.py` | — | file | previsto | aggiunto | riscontrato | non valutata |
| alpha | `app/orders.py` | `OrderService` | classe | n/d | aggiunto | non confrontabile | non valutata |
| alpha | `config/settings.json` | — | configurazione | previsto | aggiunto | riscontrato | non valutata |
| alpha | `app/billing.py` | — | file | previsto | n/d | non ancora riscontrato | non valutata |
| beta | `client/view.py` | — | file | previsto | aggiunto | riscontrato | **bloccante** |
| beta | `client/extra.py` | — | file | n/d | aggiunto | fuori piano | non valutata |
| beta | `client/legacy.py` | — | file | previsto | n/d | non ancora riscontrato | non valutata |

Come si legge:

- In **Freeze** compaiono solo le righe previste, con data e SHA del congelamento; aggiungere un quarto task dopo quel momento non le cambia.
- In **Confronto** `billing.py` e `legacy.py` risultano *non ancora riscontrati*; in **Stato attuale** non compaiono, perché quella vista mostra
  solo le righe osservate. Nessun conteggio li dà per fatti. Il valore
  della configurazione non appare mai, e la sua presenza non dice che la funzione sia attiva.
- `OrderService` è *non confrontabile*, non «fuori piano»: il piano dichiara file, non classi. `extra.py` è invece *fuori piano*:
  aggiunto e non previsto.
- L'unico «bloccante» è `view.py`, per il rilievo aperto del referto di T-001-02. Le altre righe sono *non valutate*: assenza di
  valutazione, non assenza di rischio.
- Poiché la spec è in corso, **Consuntivo** dice `n/d` con motivo «spec non chiusa» e l'avviso «parziale, vedere Limiti» compare
  sopra la tabella di confronto; la tabella **Totali** non ripete l'avviso.
- Con filtro Repository = `beta`, nella scena e in **Gerarchia e confronto** restano solo le righe di `beta`; Totali, Relazioni ed Esiti e
  prove restano completi; PNG e PDF dichiarano «Filtri: Repository: beta» e il numero di
  elementi mostrati su quelli totali.

La stessa fixture, e i comandi per ricrearla, sono nel [collaudo browser](collaudi/SPEC-048-browser.md).

## 9. Consultare un progetto osservato, in sola lettura

Per «progetto osservato» si intende un progetto che non è tuo e che vuoi solo **guardare** con l'Explorer, senza cambiarlo. Qualunque
progetto: la procedura non dipende dal suo contenuto.

**Principio.** Non si usa mai la postazione normale sul progetto osservato: anche un semplice refresh può sincronizzare lo stato, e la
lettura della board esegue lo script `tools/task.sh` del progetto stesso. Si lavora invece su una **copia isolata**, con strumenti presi
dalla versione 0.7.7 pubblicata e tenuti **fuori** dal progetto.

### Prerequisiti (se uno manca, fermati)

- La versione 0.7.7 è pubblicata e hai gli strumenti di quella versione.
- Hai il permesso di chi gestisce il progetto a leggerne una copia e puoi ottenerla (comprese la cronologia Git e i file non tracciati
  che ti interessano).
- Puoi lavorare in un ambiente temporaneo senza credenziali di scrittura sul progetto e senza rete verso i suoi remoti.

**L'accesso, l'isolamento o la release mancanti non valgono come successo.** Non sostituirli con un tentativo «solo per vedere» sul progetto
reale: l'esito corretto è *non eseguito*, con il motivo.

### Procedura

1. **Prova generale su dati di prova.** Prima di toccare qualcosa di reale, ripeti i passi seguenti su un progetto sintetico con il flusso
   installato. La fixture della sezione 8 da sola non basta: non contiene `tools/task.sh` e usa `AGENTIC=0` con `REPOS`. Annota sempre quali dati sono **di prova** e quali **reali**: i risultati non si mescolano.
2. **Copia isolata.** In una cartella temporanea fuori dal progetto, ricava una copia completa, per esempio `cp -a <progetto> copia`
   (include `.git` e i file non tracciati). Per un hub copia anche i repository fratelli, nella stessa
   posizione relativa, e includili in fotografia, permessi e confronto. Gli strumenti stanno in un'altra cartella (`strumenti/tools`, dalla release), mai dentro la copia.
3. **Fotografia «prima».** Registra riferimenti e rami, hash dell'indice, elenco dei file non tracciati e un digest dei contenuti. Per
   esempio, dalla copia, con `GIT_OPTIONAL_LOCKS=0` per evitare che Git scriva l'indice:

   ```bash
   export GIT_OPTIONAL_LOCKS=0 GIT_TERMINAL_PROMPT=0
   snap() { ( cd "$1" && git rev-parse HEAD && git for-each-ref \
       && git status --porcelain=v1 --untracked-files=all && shasum .git/index \
       && find . -type f -not -path './.git/*' -exec shasum {} + | sort -k2 | shasum \
       && find .git -type f | wc -l ); }
   snap copia > prima.txt
   ```

4. **Rendi la copia non scrivibile** (`chmod -R a-w copia`), da utente normale e non da root, che ignora i permessi, e lavora senza rete verso i remoti del progetto. Qualunque tentativo di scrittura
   deve fallire: non va aggirato.
5. **Avvia gli strumenti dalla loro cartella** con la copia come argomento e senza azioni di scrittura:

   ```bash
   cd strumenti
   python3 -B tools/board-view.py --readonly --no-auto-graphify --port 4791 ../copia
   ```

   Apri prima la dashboard, poi la pagina della spec da **Impact Explorer 3D** (o `http://127.0.0.1:4791/impact?project=0&spec=<ID>`) e consultala. Non installare
   né aggiornare il flusso nel progetto, non avviare fetch, grafi o hook, e non salvare esportazioni dentro la copia o il progetto.
   Se servono esportazioni, salvale altrove e trattale come riservate (sezione 7).
6. **Ferma il server, ripristina i permessi della copia** (`chmod -R u+w copia`) e ripeti la fotografia: `snap copia > dopo.txt`.
7. **Confronto prima/dopo.** `diff prima.txt dopo.txt` deve essere vuoto: stessi riferimenti e rami, stesso indice, stessi file non
   tracciati, stesso digest dei contenuti. Una differenza invalida la consultazione: fermati, segnalala e non usare i risultati.
8. **Verifica del progetto reale.** Se hai accesso al progetto originale, controlla che anche lì HEAD, riferimenti e stato siano come
   prima (stesso confronto): la copia isolata è una garanzia, non una scusa per non controllare.
9. **Registra l'esito:** versione e SHA degli strumenti, modalità (copia isolata, senza rete), esito del confronto prima/dopo, spec
   consultate, limiti incontrati e distinzione dati di prova/reali. Cancella la copia temporanea.

Nota: la copia ha `tools/task.sh` del progetto, che la postazione esegue per leggere la board. È un motivo in più per non farlo sul
progetto reale e per tenere la copia senza rete e senza scrittura. Se il progetto osservato non ha il flusso installato, la postazione lo
dichiara e non c'è nulla da consultare: non installarlo per «sbloccare» la vista.

### Che cosa si può e non si può concludere

Si può concludere ciò che le fonti locali dimostrano: piano al freeze, differenze attribuibili ai task, prove e lacune. Non si può
concludere che una funzione sia attiva, corretta o pronta per il rilascio, né sostituire il giudizio di chi conosce il progetto. Con un clone
parziale, una storia accorciata, un fratello mancante o uno squash che impedisce l'attribuzione, l'Explorer lo dice con `n/d` e un motivo:
il vuoto non è un via libera.

## 10. Limiti noti

Dal collaudo in un browser reale ([SPEC-048-browser](collaudi/SPEC-048-browser.md)); non ancora corretti:

- **Scena molto piccola a viewport stretto.** A 375 px o meno la scena è scalata a circa un quarto e il testo è di pochi pixel; si
  usa **Ingrandisci** (zoom) o la tabella equivalente, che ha gli stessi dati.
- **Scostamenti estetici dal riferimento visivo.** Il selettore non sta in alto accanto al titolo, le etichette dei blocchi sono fitte e
  le configurazioni sono tessere singole fino a sei, poi gruppi, non una griglia fitta. La funzione è completa, la resa è una replica funzionale.
- **Colonne del PDF che spezzano le parole.** Le tabelle stampate hanno molte colonne su A4 orizzontale: parole brevi (intestazioni,
  identificativi di task) possono andare a capo a metà. Il contenuto è completo.

Limiti di natura diversa, da conoscere:

- **Pagina salvata dal browser non autonoma.** Salvare la pagina aperta (DOM) include il link **Torna alla dashboard**, che da file non
  funziona; il documento autonomo si ottiene salvando il sorgente della risposta di `/impact` (sezione 7). Il link è creato dallo script solo su
  http o https: il sorgente salvato e riaperto da file non lo mostra.
- Le configurazioni riconosciute sono solo i file `.json`: YAML e altri formati compaiono come file, fuori dal totale configurazioni.
- La criticità è solo *bloccante* o *non valutata*: nessuna fonte del progetto alimenta ancora una valutazione locale.
- Se l'analisi supera 8 secondi la pagina risponde 504. Può succedere con molti task consegnati su una macchina lenta o carica: riprova a
  macchina scarica.
- A spec chiusa il codice dei repository fratelli è `n/d`, anche in Confronto.
- Solo Git locale: nessun fetch implicito; un repository fratello non risolvibile in locale resta `n/d`.
- Con squash, merge concorrenti o dati mancanti l'attribuzione al task può essere incerta; in tal caso è dichiarata.
- Il riconoscimento delle classi copre Python, Kotlin, Java e Swift in modo conservativo; il resto resta una riga di tipo file.
- Il collaudo è stato eseguito con un solo browser, senza azionare il dialogo di stampa e di salvataggio del sistema, e non ha provato il
  consuntivo a spec chiusa né griglie di configurazioni molto grandi.
- L'Explorer non installa la dashboard dal solo Markdown: serve un'installazione o un aggiornamento 0.7.7 del flusso.

## 11. Piano post-release

Generico e indipendente da qualunque progetto; non è un gate, e l'esito vive nei riferimenti Git come ogni altro dato del flusso.

1. **Coerenza della release.** Confronta versione, copie degli strumenti, distribuzione rigenerata e note con il diff dalla versione
   precedente; verifica che il prototipo `task-auto` non sia entrato nell'installer né nell'Explorer.
2. **Installazione e aggiornamento in ambienti temporanei.** Installa e aggiorna in repository di prova, mono-repo e hub; controlla che le copie
   coincidano con la factory, che la pagina si apra senza nuove chiavi, grafi, CLI o AI e che i progetti non migrino a SDD.
3. **Consultazione di prova.** Ripeti la procedura della sezione 9 su un progetto sintetico, incluso il confronto prima/dopo.
4. **Consultazione reale, solo se autorizzata.** Applica la stessa procedura a un progetto osservato, con i prerequisiti soddisfatti.
   Se accesso, isolamento o release mancano: fermati e registra *non eseguito*.
5. **Registrazione.** Annota esito, versione, limiti riscontrati e distinzione fra dati di prova e reali. I difetti nuovi diventano task o decisioni
   nel flusso del progetto che li gestisce; i difetti noti della sezione 10 restano elencati finché non sono corretti, poi la sezione va aggiornata.
6. **Revisione della guida.** Dopo ogni correzione di un limite noto, riallinea questa guida alla versione corrente.
