# Collaudo browser SPEC-048 — Impact Explorer 3D

Task: `T-048-17` · Livello: forte · Data: 2026-12-22 · Esecutore: worker del claim (il progetto non ha `team.tsv`: identità da `TASKFLOW_ME`, senza `--member`)

Oggetto: collaudo in un browser reale dell'Explorer (`GET /impact`), del suo HTML salvato e riaperto offline, del PNG e del PDF, su fixture Git
sintetiche e neutre. Nessun progetto reale è stato letto o modificato. L'esito è quello dei comandi riportati sotto, non un'ispezione
statica del codice.

## 1. Esito

Tutti i percorsi sono stati eseguiti su un browser reale e i comportamenti funzionali richiesti dagli AC passano. Il collaudo ha però
trovato **difetti reali del codice sotto prova**: D-1 e D-2 (viewport stretto) sono i più rilevanti, D-3…D-6 sono minori. Non sono corretti
qui, perché il perimetro del task è il solo documento: spetta a revisione e responsabile decidere se bloccano la chiusura di SPEC-048.

| AC | Criterio | Esito | Note |
|---|---|---|---|
| R1.AC3 | tabella semantica senza JavaScript; tastiera a larghezza ridotta | **superato con rilievo** | stesse righe, unità e riferimenti della scena; Tab e Invio funzionano a 375 px; rilievo D-1 (scorrimento orizzontale) |
| R1.AC4 | piani isometrici, legenda, pannello, stati senza colore (Concept C) | **superato con rilievi** | struttura e stati conformi; scostamenti estetici D-3; leggibilità a viewport stretto D-2 |
| R1.AC5 | selezione, filtri, livelli, reset, coerenza al cambio periodo | **superato** | mouse e tastiera; nessun controllo fallito nei percorsi 3 e 4 (desktop) |
| R5.AC1 | HTML autonomo, riaperto a server spento | **superato con rilievo** | zero richieste di rete, nessun dato riservato; rilievo D-5 (link morto «Torna alla dashboard») |
| R5.AC2 | PNG e PDF da vista filtrata | **superato con rilievi** | periodo, filtro, fonti, legenda e limiti presenti; rilievi D-4 e D-6 |

Criteri del task: **AC-1** (browser, versione, SHA, comandi e risultati dei cinque percorsi: desktop, viewport stretto, tastiera, filtri e
reset, tabella senza JS) è documentato nelle sezioni 2–6. **AC-2** (HTML riaperto a server spento, assenza di traffico, PNG e PDF aperti e
confrontati su periodo, filtri, fonti e leggibilità) è documentato nella sezione 7.

Conteggio dell'ultima esecuzione completa (sezione 3): con server attivo 120 controlli superati e 7 falliti, tutti a viewport stretto e
riconducibili a D-1 e D-2; riaperto offline 91 superati e 1 fallito (lo stesso D-1, nel percorso senza JavaScript a 375 px).

## 2. Ambiente e revisione provata

| Voce | Valore |
|---|---|
| Browser | Google Chrome **159.0.8154.108** (applicazione installata) avviato con `--headless=new`; user agent `HeadlessChrome/159.0.0.0` |
| Sistema | macOS 27.3.1 (26C91), arm64 |
| Strumenti | Node v26.12.1 (WebSocket globale) sul protocollo DevTools di Chrome, nessuna libreria; Python 3.15.0 per server e fixture; Swift 6.4.4 (PDFKit) per leggere i PDF |
| Revisione provata | `74c4dffa2822f7176d32f742f42e13bcafc256f2` (`develop` dopo l'integrazione di T-048-16 e il referto di T-048-15) |
| Codice dell'Explorer | `git rev-parse HEAD:tools` = `e32c68f0c8840c6f6d18a952196edc58b4ae6ef3`; `HEAD:tools/board-view.py` = `9590585e9b31aa25a12a9f6cfb10941d0ed61f35` |
| Nota sulla revisione | le prove sono state eseguite sul ramo del task a `ab8b667`; il rebase su `74c4dff` aggiunge solo metadati (`reviews/`, file task): `git diff --stat ab8b667 74c4dff -- tools scaffold tests` è vuoto, quindi il codice provato è identico |
| Verifica del task | `bash tests/test-impact-install.sh` → `OK: test-impact-install`, codice 0 |

## 3. Metodo e comandi

Server e fixture: la dashboard reale (`tools/board-view.py`, handler `make_handler(..., readonly=True)`) gira su `127.0.0.1:8765`, con
`read_board` sostituito da uno stato fisso come nei test di route, così non si legge alcun progetto. `GET /impact` è quindi il codice di
produzione. Prima di ogni percorso si apre la home (`GET /`), che popola la cache come nell'uso reale.

Browser: Chrome con profilo temporaneo e porta di debug (`--remote-debugging-port=0`, `--user-data-dir=<tmp>`, `--disable-extensions`,
`--disable-background-networking`). Il pilota usa solo metodi DevTools standard:

- `Input.dispatchMouseEvent` e `Input.dispatchKeyEvent`: clic, Tab, Shift+Tab, Invio, Spazio, Esc, digitazione di una lettera su un menu;
- `Emulation.setDeviceMetricsOverride` (1440×900, 375×700, 320×640), `Emulation.setScriptExecutionDisabled` (JavaScript disattivato, come
  «Disable JavaScript» negli strumenti di sviluppo), `Emulation.setEmulatedVisionDeficiency` (`achromatopsia`);
- `Network.*` e `Runtime.*` per contare ogni richiesta, errore ed eccezione; `Browser.setDownloadBehavior` per il download del PNG;
  `Page.printToPDF` (foglio di stampa, sfondi disattivati come nel dialogo predefinito) per il PDF; `Network.getResponseBody` per il file HTML.

Sequenza eseguita (`run-all.sh`; tutto in `/tmp`, nulla nel repository salvo questo documento):

```bash
python3 -B harness.py <worktree> /tmp/impact-collaudo/work 8765 &        # fixture sintetica + server reale (sezione 4)
curl -s http://127.0.0.1:8765/ >/dev/null                                # popola la cache
node desktop.mjs; node filters.mjs                                       # percorsi 1 e 4
W=1440 H=900 node keyboard.mjs; W=375 H=700 node keyboard.mjs            # percorso 3
node narrow.mjs; node nojs.mjs                                           # percorsi 2 e 5
TAG=live node export.mjs                                                 # PNG, stampa/PDF, salva l'HTML ricevuto
kill <server>; curl -m 3 http://127.0.0.1:8765/                          # server spento: connessione rifiutata
URL=file:///tmp/impact-collaudo/final/impact-export.html node desktop.mjs   # poi filters, nojs, keyboard
TAG=offline node export.mjs                                              # PNG e PDF dal file riaperto offline
```

Riscontro indipendente con le opzioni di riga di comando del browser, senza pilota: `--print-to-pdf` sulla pagina servita produce un PDF a
12 pagine A4 orizzontali e `--screenshot` a 375 px produce la schermata. `--dump-dom` e `--screenshot` con
`--blink-settings=scriptEnabled=false` non producono output in questa versione di Chrome: per il percorso senza JavaScript vale quindi
l'emulazione di DevTools.

Limiti del metodo, dichiarati:

- Chrome senza interfaccia grafica: il dialogo di stampa del sistema e il «Salva con nome» non sono stati azionati. Il pulsante «Stampa o
  salva PDF» è verificato fino a `window.print()` (chiamata intercettata, conteggio 0→1); il PDF è prodotto dallo stesso motore di stampa
  con `Page.printToPDF`. Il file HTML è il corpo della risposta ricevuto dal browser, salvato com'è.
- Nei percorsi desktop, stretto e filtri i menu a tendina sono impostati con valore ed evento `change`; con la sola tastiera sono stati
  provati digitando una lettera sul menu focalizzato (percorso 3). Il menu nativo del sistema non si apre in modalità headless.
- Un solo browser (Chrome 159 su macOS): Firefox e Safari non sono stati provati.
- Le cinque anteprime di Concept C restano locali e non distribuite: il confronto usa le descrizioni portabili del design e una visione
  diretta dei file, riportata a parole nella sezione 4.
- Gli script del pilota sono temporanei e non versionati, perché il task autorizza un solo file. Qui sono riportati fixture, flusso, asserzioni
  e risultati; il pilota si ricostruisce dai metodi DevTools elencati.
- Il periodo «Consuntivo» non è stato provato a spec chiusa: la fixture ha la spec in corso, quindi il consuntivo risulta `n/d` («spec non chiusa»).

## 4. Fixture sintetica

Tre repository Git temporanei con dati neutri: l'hub `demo-hub` (ramo `develop`, `REPOS="alpha=../alpha-service beta=../beta-client"`) e due
fratelli locali `alpha-service` e `beta-client`. Spec `SPEC-001` congelata con tre task:

- `T-001-01` (alpha): chiuso e approvato; classi `OrderService` e `OrderRepository` e una configurazione JSON;
- `T-001-02` (beta): `changes-requested`, con un rilievo bloccante aperto su `client/view.py`, un file fuori piano e uno previsto e non
  ancora riscontrato;
- `T-001-03` (alpha): `todo`.

Il testo dell'obiettivo contiene apposta dati che non devono comparire nell'HTML salvato (un percorso assoluto, un indirizzo con parametro
`token`, una chiave sintetica, una password sintetica) e la configurazione contiene un valore riservato sintetico: servono a provare la
minimizzazione. Risultato: 11 righe di confronto (file e classi), 7 blocchi in scena su 3 piani (moduli, componenti, configurazioni),
criticità `bloccante` su una riga e `non valutata` sulle altre.

<details><summary>harness.py: fixture e server (eseguire con <code>GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null</code>)</summary>

```python
"""Fixture Git sintetica (hub + due repository fratelli) e server Explorer reale su 127.0.0.1.
Uso: python3 harness.py <repo-factory> <cartella-lavoro> <porta>   (resta in ascolto finché non viene terminato)"""
import importlib.util, json, shutil, sys, threading
from http.server import ThreadingHTTPServer
from pathlib import Path
from subprocess import check_output

FACTORY, WORK, PORT = Path(sys.argv[1]).resolve(), Path(sys.argv[2]).resolve(), int(sys.argv[3])
SID = 'SPEC-001'
if WORK.exists():
    shutil.rmtree(WORK)
WORK.mkdir(parents=True)


def git(root, *args):
    return check_output(['git', '-c', 'user.name=test', '-c', 'user.email=test@example.org',
                         '-c', 'core.hooksPath=/dev/null', *args], cwd=root, text=True).strip()


def write(root, path, text):
    f = root / path
    f.parent.mkdir(parents=True, exist_ok=True)
    f.write_text(text, encoding='utf-8')


def commit(root):
    git(root, 'add', '--', *(p.name for p in root.iterdir() if p.name != '.git'))
    git(root, 'commit', '-qm', 'fixture')
    return git(root, 'rev-parse', 'HEAD')


hub, alpha, beta = WORK / 'demo-hub', WORK / 'alpha-service', WORK / 'beta-client'
for r in (hub, alpha, beta):
    r.mkdir()
    git(r, 'init', '-q', '-b', 'develop')
write(hub, '.taskflow', 'BASE_BRANCH=develop\nAGENTIC=0\nREPOS="alpha=../alpha-service beta=../beta-client"\n')
write(alpha, 'README.md', 'alpha\n'); a0 = commit(alpha)
write(beta, 'README.md', 'beta\n'); b0 = commit(beta)


def task(tid, repo, files, status='todo', **fields):
    extra = ''.join(f'{k}: {v}\n' for k, v in fields.items())
    write(hub, f'tasks/{SID}/{tid}.md', f'---\nid: {tid}\nspec: {SID}\nrepo: {repo}\nstatus: {status}\n'
          f'title: Lavoro {tid}\n{extra}---\n## File toccati\n' + ''.join(f'- `{f}`\n' for f in files) + '## Criteri di accettazione\n- [ ] AC-1: criterio sintetico\n')


def manifest(status):
    date = '' if status == 'draft' else '2026-12-21T15:16Z'
    write(hub, f'specs/{SID}.md', f'---\nid: {SID}\ntitle: Esempio neutro di collaudo\nstatus: {status}\nfrozen_at: {date}\n'
          '---\n## Obiettivo\nMostrare come cambiano ordini e relativa vista cliente, con dati sintetici. Dati di prova da non esportare: '
          'percorso /Users/utente/demo/progetto, indirizzo https://example.invalid/api?token=abc123def456, '
          'chiave gh' + 'p_' + 'A1b2C3d4E5' * 4 + ' e password=segreto-sintetico-1234.\n')


manifest('draft'); commit(hub)
manifest('frozen')
T1, T2, T3 = 'T-001-01', 'T-001-02', 'T-001-03'
task(T1, 'alpha', ['app/orders.py', 'config/settings.json'])
task(T2, 'beta', ['client/view.py', 'client/legacy.py'], depends_on=T1)
task(T3, 'alpha', ['app/billing.py'], depends_on=T1)
commit(hub)
write(alpha, 'app/orders.py', 'class OrderService:\n    def total(self):\n        return 1\n\n\nclass OrderRepository:\n    pass\n')
write(alpha, 'config/settings.json', '{"valore": "riservato-sintetico"}\n')
tip_a = commit(alpha)
write(beta, 'client/view.py', 'class ListView:\n    pass\n')
write(beta, 'client/extra.py', 'class ExtraView:\n    pass\n')
tip_b = commit(beta)
task(T1, 'alpha', ['app/orders.py', 'config/settings.json'], 'done', delivered_commit=tip_a, approved_commit=tip_a,
     delivery_base=a0, review_round=1, review_report=f'reviews/{T1}/round-1.json', depends_on='')
task(T2, 'beta', ['client/view.py', 'client/legacy.py'], 'changes-requested', delivered_commit=tip_b, delivery_base=b0,
     review_round=1, review_report=f'reviews/{T2}/round-1.json', depends_on=T1)
write(hub, f'reviews/{T1}/round-1.json', json.dumps(dict(task=T1, round=1, sha=tip_a, reviewer='rev', verdict='approve',
      criteria=[dict(id='AC-1', outcome='passato', evidence='Runtime eseguito su dati sintetici')])))
write(hub, f'reviews/{T2}/round-1.json', json.dumps(dict(task=T2, round=1, sha=tip_b, reviewer='rev', verdict='changes',
      criteria=[dict(id='AC-1', outcome='fallito', evidence='Filtro non applicato')],
      quality_findings=[dict(severity='blocking', category='qualita', location='client/view.py',
                             evidence='Rilievo sintetico aperto')])))
tip_h = commit(hub)
data = dict(source=dict(ref='develop', base_ref='develop', kind='local', commit=tip_h),
            specs=[dict(id=SID, title='Esempio neutro di collaudo', status='frozen', lane='develop', tasks_total=3, tasks_done=1)],
            tasks=[dict(id=T1, spec=SID, title='Lavoro T-001-01', section='fatti', status='done', repo='alpha'),
                   dict(id=T2, spec=SID, title='Lavoro T-001-02', section='changes', status='changes-requested', repo='beta'),
                   dict(id=T3, spec=SID, title='Lavoro T-001-03', section='todo', status='todo', repo='alpha')],
            sections={}, decisions=[], repos=[dict(name='alpha', base_branch='develop'), dict(name='beta', base_branch='develop')],
            fetched_at='2026-12-21T16:00Z')
tools = FACTORY / 'tools'
spec = importlib.util.spec_from_file_location('board_view_collaudo', tools / 'board-view.py')
sys.path.insert(0, str(tools))
mod = importlib.util.module_from_spec(spec); spec.loader.exec_module(mod)
entry = dict(folder=str(hub), data=data)
mod.read_board = lambda folder: entry
cache = mod.Cache([str(hub)], 3600, auto_graphify=False)
httpd = ThreadingHTTPServer(('127.0.0.1', PORT), mod.make_handler(cache, 3600, readonly=True))
print('pronto', PORT, flush=True)
httpd.serve_forever()
```

</details>

## 5. Percorso 1 — desktop (1440×900) e confronto con Concept C

24 controlli superati, 0 falliti, per ogni apertura (live e offline). Il confronto con i cinque scenari del design è fatto a runtime
sull'Explorer aperto (schermate: sintesi, Freeze, Stato attuale, Confronto, Fascicolo).

| Scenario (design) | Descrizione di riferimento | Osservato nel browser | Esito |
|---|---|---|---|
| 1 · Sintesi | sfondo blu notte, breadcrumb e titolo, selettore in alto, scena a sinistra e scheda a destra con cosa cambia, pronto, mancante, avvertenza | breadcrumb `demo-hub / SPEC-001 / develop` e titolo; sfondo blu notte; scena (x 80–923) e pannello (x 939–1360) affiancati alla stessa quota; scheda «Sintesi» con «Risultato atteso», **Pronto**, **Manca**, **Avvertenza** | conforme, con D-3 |
| 2 · Freeze | piani separati in proiezione isometrica, blocchi previsti, etichette esterne e relazioni, tessere di configurazione in basso, data e SHA | «Freeze»: 6 di 11 righe (solo le previste); 3 piani isometrici distanziati (280 unità di viewBox ciascuno), etichette esterne con linee guida, connettori puntinati di appartenenza al modulo, tessera di configurazione nel piano inferiore; tabella «Periodi»: `Freeze \| 2026-12-21T15:16Z \| <SHA di 40 caratteri>` | conforme; vedi nota sui contorni |
| 3 · Stato | stessa geometria, progresso con riempimento e testo, attività e verifiche residue, nessuna equivalenza «configurato = attivo» | «Stato attuale»: 9 di 9 righe osservate; 8 etichette «Avanzamento: …» a testo; elenco «Residui»; avvertenza «non dimostrano l'attivazione della funzione» | conforme |
| 4 · Confronto | piano e osservato per unità, avviso ambra se parziale, accesso al consuntivo se disponibile | tabella con colonne Piano e Osservato per ogni riga, unità, fonte e SHA («file (previsto)», «aggiunto file (osservato)»); avviso «parziale, vedere Limiti» e riga ambra «Attenzione: dati parziali o non confrontabili» nella legenda della scena; consuntivo `n/d` («spec non chiusa») | conforme; consuntivo non provato |
| 5 · Fascicolo | dettaglio della funzione con condizioni, comportamento, prove e limiti; etichette reali | selezione di `alpha:app/orders.py#OrderService`: Repository, Modulo, Percorso, Simbolo, Tipo, Stadio, Piano, Osservato (fonte e SHA), Esito con motivo, Criticità con motivo, Task; 7 prove dei task collegati con link a `#prove-N`; «Compare nei livelli»; etichette derivate dal progetto, nessuna fissa | conforme |

Nota sui contorni: la legenda prevede il contorno puntinato per «previsto, non ancora riscontrato» e a tratto e punto per «non
confrontabile», ma nella fixture i blocchi singoli sono solo quelli di gruppo («Σ») e la tessera di configurazione: quei contorni non sono
stati osservati a runtime. I conteggi nelle etichette dei blocchi sono invece stati ricalcolati dalle righe di tabella (percorso 5).

Stati senza colore (R1.AC4): schermata con visione acromatica emulata (`achromatopsia`) leggibile; ogni blocco riporta segno di modifica,
badge di criticità e testo di piano, avanzamento e criticità. Criticità bloccante (`!`) e non valutata (`?`) si distinguono per simbolo. Il
numero dei blocchi decorativi non è usato come misura.

Leggibilità: a 1440 px la scena è scalata a 0,70 e il testo delle etichette dei blocchi è di 8,4 px a zoom 100% (circa 12,6 px a 150%).

Scostamenti estetici rispetto a Concept C, non bloccanti per gli AC (il design chiede una replica funzionale): (a) il selettore non è in
alto accanto al titolo ma sotto l'avviso di riservatezza e la scena inizia circa 1100 px sotto il bordo superiore, quindi la prima
schermata (900 px) mostra solo l'avviso; (b) le etichette sono blocchi fitti di quattro righe invece di titolo, sottotitolo e stato; (c) i
cubi sono piccoli e la configurazione è una sola tessera, non una griglia (la fixture ha una configurazione). La palette (blu notte, azzurro,
ambra) e la composizione a piani con pannello a destra corrispondono.

## 6. Percorsi 2–5

### Percorso 2 — viewport stretto (375×700 e 320×640, senza emulazione mobile)

| Controllo | 375 px | 320 px |
|---|---|---|
| Pannello impilato sotto la scena (colonna unica) | superato | superato |
| Tabella larga in contenitore scorrevole con focus da tastiera (`role=region`, `tabindex=0`) | superato | superato |
| Selezione blocco con zoom 300%: stato e pannello aggiornati | superato | superato |
| Filtro e reset | superato | superato |
| Tutti i comandi entro la larghezza, altezza ≥ 24 px | superato (altezza minima 32 px) | **fallito** (il menu «Livello» sporge fino a 333 px) |
| Nessuno scorrimento orizzontale della pagina | **fallito** (17 px) | **fallito** (72 px) |
| Testo SVG a zoom 100% / 300% | 3,4 px / 11,9 px | 2,9 px / 10,0 px |
| Blocco (cubo) a zoom 100% | 16 px | 13 px |

- **D-1 — scorrimento orizzontale a viewport stretto.** Sotto circa 380 px la pagina scorre in orizzontale e parte del testo è tagliata.
  Causa osservata: le 40 cifre esadecimali delle revisioni non vanno a capo (`dd` e `p` larghi circa 357–361 px dove ne restano 339 a 375 px,
  nelle sezioni «Uso interno», «Periodi», «Gerarchia e confronto» e nel pannello); a 320 px si aggiunge il menu «Livello». L'eccesso varia
  con i caratteri della revisione (font proporzionale): 4–26 px a 375 px e 59–81 px a 320 px nelle esecuzioni. Le funzioni non si perdono,
  ma R1.AC3 chiede la navigazione a larghezza ridotta senza tagli.
- **D-2 — scena illeggibile e bersagli minuscoli a viewport stretto.** A zoom 100% la scena è scalata a 0,28 (375 px) e 0,24 (320 px): testo
  di circa 3 px e cubi di 13–16 px, impossibili da leggere o colpire con il dito. Con «Ingrandisci» fino a 300% testo (circa 10–12 px) e
  selezione diventano utilizzabili. Il default non è leggibile senza lo zoom.

### Percorso 3 — tastiera (1440×900 e 375×700): 17 controlli su 17 superati a 1440 px, 16 su 17 a 375 px

| Controllo | Esito |
|---|---|
| Tab raggiunge in sequenza i comandi fino a «Torna alla sintesi» (21 Tab) | superato |
| Ordine: Scarica PNG, Stampa/PDF, periodo, filtri, livello, zoom, reset | superato |
| Focus visibile (`:focus-visible`, outline ≥ 2 px, 3 px ambra) su ogni elemento raggiunto | superato (21 su 21) |
| Tab raggiunge la regione scena (scorrevole) e un blocco della scena | superato |
| Invio sul blocco: selezione, relazioni evidenziate, dettaglio nel pannello, `aria-current` | superato |
| Esc: torna alla sintesi | superato |
| Tab raggiunge i pulsanti del pannello; Invio seleziona e porta il focus al titolo del pannello; Esc chiude | superato |
| Shift+Tab raggiunge il filtro Repository; digitando «b» il filtro diventa `beta` (5 righe) | superato |
| Invio su «Torna alla sintesi»: 11 di 11 e filtri vuoti; Spazio su «Freeze»: vista Freeze | superato |
| Nessuna trappola di focus: Tab prosegue oltre la sezione Esplora | superato |
| Nessuno scorrimento orizzontale della pagina | superato a 1440 px; **fallito a 375 px** (D-1) |

### Percorso 4 — filtri e reset (1440×900): 17 su 17 superati

| Controllo | Esito |
|---|---|
| Stato iniziale: 11 di 11 righe, filtri vuoti, zoom 100%, 3 livelli | superato |
| Repository = `beta`: 5 righe; blocchi e righe di tabella escluse realmente nascosti (`display:none`) | superato |
| Repository `beta` + Stato «fuori piano»: 1 riga | superato |
| Criticità = `bloccante`: la sola riga con rilievo aperto | superato |
| Combinazione senza risultati: 0 righe e messaggio «nessuno corrisponde: azzera i filtri» | superato |
| Isolamento del livello «Componenti»: un solo piano, solo i suoi blocchi | superato |
| Da blocco `beta/client` a classe `ListView`: selezione e dettaglio coerenti | superato |
| Cambio periodo con classe non prevista selezionata: selezione azzerata, nessun dettaglio incoerente | superato |
| Cambio periodo con riga prevista e osservata (`view.py`): selezione mantenuta (Freeze e Stato attuale) | superato |
| Riga solo prevista (`legacy.py`) selezionata da tabella, poi «Stato attuale»: selezione azzerata | superato |
| Zoom: due «Ingrandisci» → 150% | superato |
| Filtri, livello, zoom, periodo e selezione attivi, poi «Torna alla sintesi»: stato identico all'apertura | superato |

### Percorso 5 — tabella senza JavaScript (1440×900 e 375×700): 11 su 11 a 1440 px, 10 su 11 a 375 px

| Controllo | Esito |
|---|---|
| Nessuno script eseguito: barra, pannello e stato restano nascosti (`display:none`), classe `ie-active` assente | superato |
| Tabella di confronto completa: 11 righe, tutte visibili | superato |
| Le 5 tabelle (61 righe) sono identiche a quelle con JavaScript (righe, unità, fonti, SHA); l'ora di lettura di «Stato attuale» è normalizzata perché cambia a ogni richiesta | superato |
| Scena SVG statica presente con gli stessi 7 blocchi | superato |
| Conteggi «elementi», «aggiunto», «previsto» di ogni blocco coincidono con le righe di tabella | superato |
| Fonte e SHA presenti per ogni dato di piano e osservato | superato |
| Sezioni Sintesi, Periodi, Gerarchia e confronto, Totali, Relazioni, Esiti e prove, Limiti presenti | superato |
| Tab raggiunge «Gerarchia e confronto» con focus visibile; Invio porta alla tabella | superato |
| Tab raggiunge i contenitori tabella scorrevoli (`role=region`, `aria-labelledby`) con focus visibile | superato |
| Nessuno scorrimento orizzontale della pagina | superato a 1440 px; **fallito a 375 px** (D-1) |
| Con scena attiva (JavaScript) una riga della tabella è selezionabile con il clic e aggiorna il pannello | superato (percorso 1) |

## 7. HTML offline, PNG e PDF (AC-2)

**HTML salvato.** Il documento è il corpo della risposta di `GET /impact` ricevuto dal browser, salvato in
`/tmp/impact-collaudo/final/impact-export.html` (83.720 byte, SHA-256 `b05568e8973b0c96f5ca243e62ab5feafd98fd9fbbce5a2e1afe19c951caa440`).
Poi il server è stato terminato e `curl -m 3 http://127.0.0.1:8765/` ha dato connessione rifiutata. Il file è stato riaperto da `file://`:

| Controllo (file riaperto, server spento) | Esito |
|---|---|
| Richieste di rete: una sola, il file stesso; nessun errore né eccezione in console | superato |
| Esplorazione di scena e tabella: selezione con mouse e da riga, filtri, livello, periodo, reset, zoom (percorso 4) | 17 su 17 superati |
| Percorso 1, tastiera e tabella senza JavaScript sul file | 24 su 24, 17 su 17, 21 su 22 (solo D-1) |
| Avviso «Uso interno · riservato», progetto, specifica, ramo, periodo, fonti in testa | superato |
| Scansione del file: assenti il percorso assoluto di prova, l'indirizzo con `token`, la chiave e la password sintetiche, il valore di configurazione e il sorgente delle classi | superato; al loro posto `[percorso omesso]`, `[indirizzo omesso]`, `[credenziale omessa]` |
| Scansione del file: nessun URL assoluto, `<form>`, `fetch`, `XMLHttpRequest`, `WebSocket`, `@import`, `<link>`, `src=`, `url()`, percorso `/tmp`, `/private`, `/var`, `/home` | superato |
| Unico `href` non interno: `/?tab=specs` («Torna alla dashboard») | **rilievo D-5** |

**PNG** (pulsante «Scarica PNG», vista filtrata Repository = `beta`, «Stato attuale»): `impact-explorer-SPEC-001.png`, 2496×2784 px,
682.844 byte, firma PNG valida. Il file scaricato dalla pagina servita e quello dal file offline sono identici byte per byte (`cmp`).
Aperto e guardato per intero: titolo «SPEC-001 — Esempio neutro di collaudo»; progetto, specifica, ramo; periodo del piano con data e SHA;
«Confronto con» il periodo osservato con data e SHA; fonti; riga «Vista esportata: Vista: Stato attuale · 4 di 11 elementi mostrati ·
Filtri: Repository: beta»; avviso di riservatezza in ambra; i tre piani con il blocco `beta/client — 5 elementi` e le sue righe
(Modifiche, Avanzamento, Criticità: 1 bloccante); legenda completa; «Attenzione: dati parziali o non confrontabili»; sezione «Limiti».
Nessun pulsante o controllo, nessun taglio; il testo è leggibile a dimensione piena.

**PDF** (`window.print()` intercettato e `Page.printToPDF`, stessa vista filtrata): `vista-filtrata.pdf`, 693.115 byte, 11 pagine A4
orizzontali (841×594 pt), aperto con PDFKit (testo estratto e pagine rese in immagine). Pagina 1: breadcrumb, titolo, avviso, progetto,
specifica, ramo, periodi con SHA, fonti e «Vista stampata: Vista: Stato attuale · 4 di 11 elementi mostrati · Selezione: nessuna ·
Filtri: Repository: beta». Pagina 2: scena con legenda e «Attenzione: dati parziali». Pagine 3–11: sintesi, periodi, tabelle di confronto
ridotte alle righe del filtro, totali, relazioni, prove e limiti, con l'intestazione delle tabelle ripetuta a ogni pagina. Nel testo del PDF
non compaiono pulsanti («Scarica PNG», «Stampa o salva», «Ingrandisci», «Torna alla»), né i dati riservati di prova.

Confronto di periodo, filtri, fonti e leggibilità tra HTML, PNG e PDF: in tutti e tre compaiono lo stesso periodo del piano (data e SHA),
lo stesso periodo di confronto, il filtro attivo («Repository: beta»), le fonti e i limiti; il PNG e il PDF riportano lo stesso conteggio
«4 di 11 elementi mostrati» dell'Explorer.

- **D-4 — conteggi non filtrati con filtro attivo.** Con Repository = `beta` la scena nasconde i blocchi senza righe, ma le intestazioni dei
  piani («Moduli … — 11 elementi», «Componenti … — 10 elementi») e le etichette dei blocchi («beta/client — 5 elementi» con 4 righe mostrate)
  conservano i conteggi senza filtro, e il piano «Configurazioni» resta disegnato vuoto in PNG e PDF. La riga «Vista esportata» chiarisce
  «4 di 11», quindi il dato non è ambiguo ma è incoerente con la scena.
- **D-5 — link «Torna alla dashboard» nel documento salvato.** Il file contiene `href="/?tab=specs"`: da `file://` punta a una risorsa
  inesistente (link morto, non genera richieste finché non viene attivato). Non c'è un comando «Esporta HTML»: il documento si ottiene
  salvando la pagina, quindi porta con sé questo elemento di navigazione della dashboard.
- **D-6 — tabelle strette in stampa.** Nel PDF le tabelle di confronto sono a 11 colonne su pagina A4 orizzontale e le colonne brevi
  spezzano le parole (intestazioni «Repo-sitor-y», «Mo-dul-o», identificativi «T-001-02» su tre righe). Il contenuto è completo e
  leggibile ma il layout è poco curato.

## 8. Difetti e limiti riscontrati (riepilogo)

| ID | Gravità proposta | Dove | Sintesi |
|---|---|---|---|
| D-1 | media | R1.AC3, viewport stretto | revisioni da 40 caratteri non vanno a capo: scorrimento orizzontale della pagina sotto circa 380 px; a 320 px sporge anche il menu «Livello» |
| D-2 | media | R1.AC4, viewport stretto | scena a scala 0,24–0,28: testo di circa 3 px e cubi di 13–16 px a zoom 100%; utilizzabile solo con «Ingrandisci» |
| D-3 | bassa | R1.AC4, Concept C | selettore non in alto, scena sotto l'avviso; etichette fitte; configurazione come tessera singola |
| D-4 | bassa | R5.AC2 | conteggi dei piani e dei blocchi non riflettono il filtro; piano vuoto disegnato |
| D-5 | bassa | R5.AC1 | `href="/?tab=specs"` nel file salvato: link morto offline |
| D-6 | bassa | R5.AC2 | colonne strette nelle tabelle del PDF, parole spezzate |

Limiti del collaudo, da non confondere con difetti: browser unico, dialogo di stampa e «Salva con nome» non azionati, menu a tendina nativi non
aperti, consuntivo a spec chiusa e griglie di configurazione grandi non provati, script del pilota non versionati.
