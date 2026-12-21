# SPEC-048 — Impact Explorer 3D v0.7.7 · Requisiti

## Contesto e obiettivo

Un PM vuole capire cosa cambia per chi usa il prodotto, che cosa è pronto e che cosa manca. Chi sviluppa o verifica deve poter risalire dalla stessa risposta ai componenti, alle modifiche e alle prove. Un piano non dimostra un risultato, una configurazione aggiornata non dimostra che la funzione sia attiva.

## Requisiti funzionali

### R1 — Dal risultato al dettaglio (Concept C)

- **R1.AC1**: WHEN si attiva «Impact Explorer 3D» su una specifica, the system SHALL aprire una pagina separata per quel progetto e quella spec senza perdere lo stato della dashboard.
  - Acceptance check: Aprire da due progetti con lo stesso ID, anche per draft e done; titolo, ramo e contesto corretti, ritorno alla tab invariata.
- **R1.AC2**: The system SHALL presentare in Sintesi il risultato atteso in linguaggio PM, quanto è pronto, quanto manca e le riserve, distinguendo obiettivi da effetti dimostrati.
  - Acceptance check: Su una fixture con sola configurazione integrata, leggere origine dell'obiettivo e attività residue senza dichiarare attiva o rilasciata la funzionalità.
- **R1.AC3**: IF la scena non è utilizzabile, THEN the system SHALL offrire anche senza JavaScript una tabella semantica con gli stessi dati, fonti, limiti e stati, selezionabile anche con scena attiva.
  - Acceptance check: Disabilitare JS e confrontare righe, unità e riferimenti con la vista grafica; navigare da tastiera a larghezza ridotta.
- **R1.AC4**: The system SHALL rappresentare l'impatto su piani isometrici distanziati, con componenti, tessere di configurazione, relazioni, legenda testuale e pannello di lettura contestuale nello stile Concept C.
  - Acceptance check: Confrontare a runtime i cinque scenari visuali del design; il numero dei blocchi decorativi non è usato come misura e gli stati si distinguono senza colore.
- **R1.AC5**: WHEN si seleziona una vista, funzione o blocco con mouse o tastiera, the system SHALL aggiornare focus, relazioni e dettaglio, consentendo di filtrare, esplorare gli strati e tornare alla sintesi.
  - Acceptance check: Passare da funzione a repository, modulo, classe e prova, isolare un livello, poi azzerare; selezione coerente anche cambiando periodo.

### R2 — Tempo e verità dei dati

- **R2.AC1**: The system SHALL associare ogni conteggio o affermazione a progetto, spec, fonte, istante o revisione, unità e qualità del dato (previsto, osservato, parziale o non disponibile).
  - Acceptance check: Con fonte assente leggere «n/d» con motivo, con insieme completo vuoto leggere zero; nessun totale completo da sottoinsiemi o unità diverse.
- **R2.AC2**: WHEN si consulta Freeze, the system SHALL ricostruire il piano dalla transizione storica a frozen in Git, non dai file attuali né dalla sola data.
  - Acceptance check: Modificare task e aggiungerne uno dopo il freeze in una fixture Git: il piano e lo SHA restano quelli originali; cronologia troncata o ambigua e draft danno un motivo di indisponibilità.
- **R2.AC3**: WHEN si consulta Stato attuale, the system SHALL separare lavoro previsto, consegnato, approvato e integrato alla revisione osservata, usando per il codice soltanto differenze attribuibili ai task nel rispettivo repository.
  - Acceptance check: Includere un commit estraneo, un ramo eliminato e un fratello mancante: nessuna modifica estranea, fonte locale verificabile o limite esplicito; approvato non equivale a integrato.
- **R2.AC4**: WHEN si consulta Confronto, the system SHALL distinguere previsto, riscontrato, aggiunto, non ancora riscontrato e non confrontabile, offrendo il consuntivo di chiusura solo con evidenza storica di fine spec.
  - Acceptance check: Prima della chiusura confronto parziale, dopo done consuntivo stabile anche con commit successivi; scarti solo a unità e perimetro comparabili, mai sottrarre n/d.

### R3 — Mappa tecnica

- **R3.AC1**: The system SHALL distinguere progetto, repository (hub incluso), modulo, file e simbolo, mantenendo identità separate per omonimi e collegamenti ai task originali.
  - Acceptance check: Stesso percorso e nome in due repository e modulo condiviso interno a uno: due identità distinte, nessun repository fittizio.
- **R3.AC2**: The system SHALL classificare classi nuove, modificate ed eliminate da prove prima/dopo, separando file di configurazione e file non classificabili.
  - Acceptance check: Fixture con più classi nello stesso file, una invariata, eliminazione, rinomina, JSON e linguaggio ignoto: nessun conteggio per equivalenza file/classe, limiti dichiarati.
- **R3.AC3**: WHERE esistono dipendenze documentate o grafi locali compatibili, the system SHALL mostrare direzione, tipo e fonte distinguendo dipendenze dei task da relazioni tecniche.
  - Acceptance check: Provare ciclo, grafo assente, obsoleto e malformato; il piano resta navigabile senza generare grafi o assumere indipendenza.

### R4 — Evidenze e chiusura

- **R4.AC1**: The system SHALL collegare criteri, task, SHA, referti, prove, verifiche di blocco e conferme richieste, indicando cosa manca alla chiusura e cosa non è verificabile.
  - Acceptance check: Con referto su SHA superato, test fallito, AC scoperto o conferma obbligatoria assente, mostrare lacune distinte e mai un via libera; gate disattivato non risulta mancante.
- **R4.AC2**: The system SHALL mostrare criticità, motivo e fonte indipendentemente dal tipo di modifica e dallo stato di avanzamento.
  - Acceptance check: Classe nuova senza valutazione e classe modificata con rilievo bloccante: rispettivamente «non valutata» e «bloccante»; eliminazione da sola non implica alta criticità.

### R5 — Condivisione interna

- **R5.AC1**: WHEN si esporta HTML, the system SHALL produrre un unico documento interattivo autonomo per uso interno, con snapshot, fonti e avviso di riservatezza, privo di dipendenze di rete e azioni sul progetto.
  - Acceptance check: Riaprire il file offline con server spento, esplorare scena e tabella; zero richieste esterne, niente token, percorsi assoluti, sorgenti o valori di configurazione grezzi.
- **R5.AC2**: WHEN si sceglie PNG o PDF, the system SHALL rendere esportabile la vista selezionata con titolo, periodo, legenda, provenienza e limiti tramite immagine scaricabile o stampa in PDF del browser.
  - Acceptance check: Aprire PNG e PDF reali da vista filtrata e verificare leggibilità, dati parziali espliciti e assenza di tagli o controlli inutili.

### R6 — Isolamento e distribuzione

- **R6.AC1**: The system SHALL eseguire l'analisi soltanto su richiesta, in sola lettura, senza rallentare il percorso ordinario della dashboard o condizionare il workflow.
  - Acceptance check: Durante lettura lenta verificare risposte di home e state-hash prima del suo completamento; nessuna analisi su refresh o comandi task, nessuna scrittura o sincronizzazione dell'Explorer.
- **R6.AC2**: IF una fonte è indisponibile, eccessiva o non sicura, THEN the system SHALL limitare il lavoro e isolare l'errore senza leggere fuori perimetro né interpretare contenuti come comandi o markup.
  - Acceptance check: Timeout, ID non valido, collegamento esterno alla radice, testo HTML e dati sovradimensionati: errore controllato o vista parziale, dashboard ancora utilizzabile.
- **R6.AC3**: The system SHALL funzionare nella factory e dopo installazione o upgrade, su mono-repo e hub, con spec legacy, SDD e Walden locale, senza migrazione obbligatoria.
  - Acceptance check: Installare e aggiornare in repository temporanei; confrontare copie scaffold, verificare avvio e pagina senza nuove chiavi, grafi, CLI Walden o AI.

### R7 — Preparazione release e riscontro sul campo

- **R7.AC1**: The system SHALL distribuire la versione 0.7.7 con guida, note sintetiche, changelog e artefatti coerenti, senza integrare il prototipo task-auto nella funzione o nell'installer.
  - Acceptance check: Confrontare VERSION, copie tools, dist rigenerata e note con il diff da v0.7.6; distinguere esplicitamente il prototipo preesistente.
- **R7.AC2**: The system SHALL superare la verifica di blocco su codice integrato prima della promozione umana.
  - Acceptance check: T-048-21 passato e `block-check --status` valido per gli stessi input; riscontro UI reale allegato a T-048-17.
- **R7.AC3**: WHEN v0.7.7 è pubblicata, the system SHALL consentire il collaudo in sola lettura della SPEC-NNN progetto osservato senza modificare progetto osservato.
  - Acceptance check: Solo dopo la pubblicazione, T-048-22 documenta versione, fonti, risultati e limiti anonimizzati, con confronto prima/dopo immutato; accesso mancante non vale come successo.

## Requisiti non funzionali

- **NFR1**: The system SHALL degradare localmente senza introdurre dipendenze runtime oltre a quelle della postazione esistente.
  - Acceptance check: R6.AC1–R6.AC3 in ambiente senza rete, CDN, accelerazione 3D o servizi AI.

## Vincoli

- **C1**: Nessun nuovo gate operativo introdotto dall'Explorer. Rimangono autoritativi Git e il motore Taskflow; le indicazioni UI non autorizzano merge o release.

## Fuori scopo

- Scritture su progetti osservati, migrazioni, generazione grafi, scansione remota, inferenza AI obbligatoria, previsioni di costo o durata, modifiche a task-auto, automazione della pubblicazione e personalizzazioni progetto osservato nel prodotto.
