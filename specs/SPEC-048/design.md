# SPEC-048 — Impact Explorer 3D v0.7.7 · Design

## Architettura

### Confine e ingresso

`tools/board-view.py` mantiene la dashboard leggera: solo un link per spec (anche negli elenchi storici), nuova scheda indipendente, ritorno esplicito. Nel `do_GET` di `make_handler`, `GET /impact?project=<indice>&spec=<ID>` riusa guardia Host, cartelle configurate, snapshot disponibile e validazione tipo `/spec-doc`, senza richiedere `sdd`. Rifiutare parametri ambigui, progetto/ID sconosciuto o non appartenente al progetto. Nessun path, SHA o comando da query. Nessun token operativo nella pagina; funziona anche con postazione readonly.

Lettura differita solo nel thread della richiesta (`ThreadingHTTPServer`), mai da render home, refresh della cache, `board --json`, `freeze` o `finish`. Non trattenere lock della cache durante l'analisi; se manca lo snapshot mostrare indisponibilità e riprova. Limitare concorrenza, tempo complessivo, dimensioni e quantità di oggetti; niente code illimitate. Un modulo non disponibile, un timeout o un grafo rotto non devono impedire avvio e uso della dashboard. Nessun cambio di formato o comando Taskflow.

### Lettura, attribuzione e aggregazione

Moduli Python standard locali `tools/impact_*.py`, specchiati in `scaffold/common/tools/`; test dedicati `tests/test-impact-*.sh`. Il confine di scambio è un modello in memoria, non un nuovo file nel progetto:

1. `impact_sources` normalizza una copia dello snapshot (`source.ref`, `source.commit`, spec, task), fonti versionate e radici locali consentite. Identità `(progetto, spec, repo, modulo, path relativo, simbolo qualificato)`; per ogni fatto: periodo, tipo, valore o null, unità, completezza/motivo, riferimenti (repo, revisione, task, AC, referto o documento). Niente aggregati fra progetti. In mono usare il repository corrente; in hub distinguere `repo: hub`, fratelli locali configurati, basi e ramo di stato anche separato dal codice. Repo non risolvibile non viene sostituito dall'hub. Legacy: manifest e task; SDD: anche requisiti, design, `covers`; Walden: soli riferimenti e documenti locali consentiti, mai eseguire la CLI.
2. `impact_history` risale dalla revisione di stato lungo la storia del manifest: verificare il passaggio effettivo da bozza a frozen confrontando genitore e commit, coerente con `frozen_at`; il messaggio di commit è solo indizio. Leggere a quello SHA manifest, documenti e task di allora. Non applicare config, grafi o task odierni al piano. Non inventare SHA del codice fratello da quello dell'hub. A chiusura individuare analogamente il passaggio a done; gestire rinomina, storia incompleta o conflittuale senza ricostruzioni arbitrarie.
3. `impact_diff` legge gli oggetti locali associati ai task e alle revisioni dimostrate: distinguere SHA consegnato/approvato e prova di integrazione. Verificare base e intervallo, appartenenza e destinazione del merge/PR; isolare il delta del task, non l'intero diff di develop dal freeze. Se squash, merge concorrente o dati mancanti rendono incerta l'attribuzione, riportare il limite. Non leggere il working tree come prova di consegna. Deduplicare sovrapposizioni conservando tutti i task; per il netto confrontare estremi dimostrati senza sommare i giri di review.
4. `impact_symbols` confronta dichiarazioni qualificate e corpi prima/dopo (anche dal lato cancellato). Coprire casi non ambigui Python con `ast` e classi comuni Kotlin/Java/Swift con riconoscimento locale conservativo e fixture; non spacciare una corrispondenza testuale incerta per inventario completo. Una rinomina dimostrata resta tracciata, non due classi certe. Configurazioni riconosciute per percorso/tipo documentato, contate in file univoci, senza esporne i valori. File non classificati restano visibili come tali.
5. `impact_links` distingue `depends_on`, relazioni dichiarate e archi tecnici locali documentati. Solo grafi già presenti e compatibili con repo/revisione; dati non databili separati dalle prove. Modulo interno non equivale a repo; indicare raggruppamenti da percorso come tali. Evitare cicli e duplicati, mai lanciare Graphify.
6. `impact_evidence` collega `covers`, AC locali, referti per giro e SHA, esiti, conferme quando richieste, PR e verifiche di blocco. Distingue mancante, fallito, superato, non applicabile e validità non verificabile. Nessuna deduzione di test runtime da una build o da un semplice `done`. `impact_summary` formula risposte da obiettivi documentati e stati, senza AI. Criticità locale esplicita o da rilievo bloccante pertinente ancora aperto; altrimenti non valutata. Esporre motivo, sorgente e ambito, non estendere un rischio del task a ogni classe senza legame.
7. `impact_snapshot` compone Sintesi, Freeze, Stato attuale, Confronto e Consuntivo. Durante il lavoro esporre residui e scostamenti parziali senza etichettarli finali; `ready` su corsia non è `done`. Alla chiusura fissare consuntivo e riferimenti al commit di fine, marcando eventuali fonti mancanti. Allineare per identità, unità, copertura e periodo: distinguere nuovo fuori piano da piano non noto. Solo insiemi completi consentono zero o delta numerico. Mostrare subtotali parziali come tali, con denominatore solo se noto.

### Concept C e uscite

Riferimento di composizione: le cinque anteprime locali `~/Desktop/spec-3d-previews/SPEC-NNN/`, non da distribuire. Replica funzionale generica, non una pagina dedicata a progetto osservato:

| Riferimento | Esperienza da verificare |
|---|---|
| `01-sintesi.png` | Sfondo blu notte, breadcrumb progetto/spec/ramo e titolo, selettore in alto, scena a sinistra e scheda PM a destra: cosa cambia, pronto, mancante, avvertenza. |
| `02-freeze.png` | Piani separati in proiezione isometrica, blocchi previsti in contorno, etichette esterne e relazioni, tessere di configurazione in basso, data e SHA. |
| `03-stato.png` | Stessa geometria, evidenza del progresso con riempimento e testo, elenco di attività e verifiche residue, nessuna equivalenza «configurato = attivo». |
| `04-confronto.png` | Piano e osservato leggibili per unità, avviso ambra se parziale, accesso al consuntivo se disponibile. |
| `05-fascicolo.png` | Dettaglio della funzione selezionata con condizioni, comportamento, prove e limiti; etichette reali dal progetto, non «FSE» fisso. |

`impact_page` genera HTML semantico, tabella equivalente e stili responsive. `impact_scene` usa SVG locale, senza WebGL, con piani per componenti, moduli condivisi e configurazioni se presenti; raggruppare insiemi grandi con etichetta, non inventare tessere. Legenda e provenienza in basso. `impact_controls` aggiunge selezione, isolamento, espansione, zoom/reset, filtri repo/stato/criticità, focus visibile e pannello sincronizzato. Forma e testo distinguono aggiunta/modifica/rimozione, badge separato per criticità e stato. Nessun dato essenziale solo in hover. In schermo stretto impilare pannello e scena.

`impact_export` produce HTML autonomo con dati minimizzati, stili e interazioni locali, niente URL operativi o richieste di rete. Escape per contesto (HTML, SVG e JSON incorporato), niente markup da sorgenti, nessun accesso al filesystem dal documento. Evidenziare «uso interno», periodo e filtri. PNG da SVG e canvas locali con testo e legenda inclusi; PDF tramite foglio di stampa e dialogo del browser. Solo download o stampa espliciti dell'utente, mai file creati dal server.

## Alternative considerate

- Includere il calcolo nel JSON della board o salvare snapshot al freeze: penalizza ogni operazione e non ricostruisce lo storico preesistente. Preferire Git locale su richiesta.
- Motore WebGL/CDN, AI o grafo obbligatorio: impediscono uso offline e installazioni minime. SVG, HTML e JS nativi con tabella server-side bastano per gli strati interattivi.
- Conteggio da nomi di file o somma di commit: non dimostra classi o integrazione. Preferire una lacuna spiegata.

## Rischi e tradeoff

- Git locale soltanto, niente fetch implicito nemmeno in clone parziale, checkout, hook, aggiornamenti di indice, scritture cache nel progetto o esecuzione di script del repository. Argomenti separati, controlli di radice e tipo, niente symlink in uscita; limitare anche output e tempo dei sottoprocessi. Le azioni preesistenti della dashboard non vanno richiamate dall'Explorer.
- Mantenere la reattività di SPEC-045 (latenza storica al cambio tab) e l'opt-in di SPEC-040 (grafo dell'hub non rappresentativo dei fratelli). Regressione dedicata T-048-15. Per installazioni precedenti mantenere dati e configurazione, niente migrazione a SDD.
- `git diff --stat v0.7.6..5187f61`: unico file `tools/task-auto.sh`, prototipo dei commit `609589c` e `5187f61`, non nello scaffold. Un merge integrale di develop lo porterebbe anche su main. Non modificarlo, avviarlo, distribuirlo nell'installer o annunciarlo come funzionalità. Prima del merge una persona deve decidere esplicitamente il perimetro del tag (inclusione nel solo sorgente o separazione con intervento autorizzato distinto); non riscrivere storia.

## Piano di verifica

- Test mirati nei task, fixture Git temporanee mono e multi con due ID uguali, ramo di stato separato, task post-freeze, storia incompleta, omonimi, prove obsolete e dati mancanti. Per UI distinguere controlli statici e collaudo browser reale T-048-17, verificare download offline. Allineare develop e ripetere prove prima di deliver, revisore indipendente per SHA e `categoria=nome` nei rilievi ([SPEC-000](../../docs/retrospettive/SPEC-000.md), F3/F7). Separare prerequisiti fisici e test sintetici (F4/A-5).
- Dopo install e upgrade temporanei, verificare uguaglianza copie e assenza di task-auto nei progetti installati. `python3 tools/build-single.py` rigenera la distribuzione secondo il suo elenco reale (oggi non incorpora la dashboard); non promettere installazione della UI dal solo Markdown.
- T-048-21 obbligatorio su develop integrato: `bash tools/task.sh block-check T-048-21 --env git-python3-bash -- bash -ec 'for t in tests/test-impact-*.sh tests/test-board-performance.sh tests/test-board-sdd.sh tests/test-board-in-progress-specs.sh tests/test.sh; do bash "$t"; done'`. Ripetere con `--status` dopo l'ID prima di main. Non fare claim ordinario del blocco. Se cambiano input o ambiente, ripetere la prova. La registrazione di blocco non è un referto di review: leggere il risultato con `--status` anche se `trace` non lo conta tra gli AC verificati. Verificare note, diff, gate e tag con persona abilitata; niente pubblicazione automatica.
- **Solo dopo pubblicazione verificata di v0.7.7**, T-048-22, non prerequisito del tag. Usare strumenti del tag in ambiente temporaneo e copia isolata da sorgente progetto osservato in sola lettura (hub e fratelli autorizzati, preservare storia e mappature relative, impedire accesso in scrittura e rete). Non avviare la dashboard normale direttamente su progetto osservato: anche il refresh può sincronizzare stato. Niente install/upgrade, fetch, grafi, hook, modifiche o export in progetto osservato. Identificare la un progetto osservato, non quella della factory. Verificare i cinque percorsi contro fonti reali, non i numeri dei PNG; confrontare prima/dopo riferimenti, indice e contenuti inclusi non tracciati. Conservare soltanto esiti minimizzati nella factory, distinguendo dati di prova e reali, comandi, versioni, SHA autorizzati e limiti ([SPEC-003](../../docs/retrospettive/SPEC-003.md), T-003-07 giri 1–3 e [decisioni](../../docs/decisioni.md) del 10 dicembre). Se accesso, isolamento o release mancano, fermarsi. La spec si chiude dopo il riscontro, non si attende la sua chiusura per il tag.

## Copertura requisiti

| Requisito / AC | Componente | Verifica (T-048-) |
|---|---|---|
| R1.AC1 | board-view | 14, due progetti |
| R1.AC2 | summary | 07, risultato non dedotto da config |
| R1.AC3 | page | 09, 17, senza JS |
| R1.AC4 | scene | 10, 17, Concept C |
| R1.AC5 | controls | 11, 17, tastiera |
| R2.AC1, R3.AC1 | sources | 01, identità e n/d |
| R2.AC2 | history | 02, timeline Git |
| R2.AC3 | diff | 03, commit estraneo |
| R2.AC4 | snapshot | 08, stabilità dopo done |
| R3.AC2 | symbols | 04, classi e JSON |
| R3.AC3 | links | 05, grafo parziale |
| R4.AC1 | evidence | 06, SHA e gate |
| R4.AC2 | summary | 07, rilievi e tipo indipendenti |
| R5.AC1, R5.AC2 | export | 12, 13, 17, offline e stampa |
| R6.AC1, R6.AC2 | isolamento | 14, 15, richieste concorrenti |
| R6.AC3, NFR1, C1 | installer e scaffold | 16, ambienti temporanei |
| R7.AC1 | documentazione e bundle | 18–20, diff e rigenerazione |
| R7.AC2 | prove integrate | 21, block-check |
| R7.AC3 | procedura e prova esterna | 18, 22, evidenze distinte |
