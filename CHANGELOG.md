# Changelog

## 0.7.7

- **Impact Explorer 3D (`SPEC-048`)**:
  - `tools/board-view.py` aggiunge a ogni spec il link **Impact Explorer 3D** e la rotta `GET /impact`: analisi solo su richiesta, in sola lettura, con limite di 8 secondi (oltre, `504`) e CSP per hash; nessun lavoro in più al refresh, in `board --json`, `freeze` o `finish`.
  - Nuovi moduli `tools/impact_*.py`: fonti locali (`impact_sources`), piano al freeze e chiusura dalla storia Git (`impact_history`), differenze attribuibili ai task per repository (`impact_diff`), classi Python, Kotlin, Java e Swift e configurazioni `.json` (`impact_symbols`), relazioni (`impact_links`), prove e gate (`impact_evidence`), criticità e sintesi (`impact_summary`), modello (`impact_snapshot`), pagina, scena isometrica, controlli ed esportazioni (`impact_page`, `impact_scene`, `impact_controls`, `impact_export`).
  - Periodi Freeze, Stato attuale, Confronto e Consuntivo; dati mancanti sempre `n/d` con motivo. HTML autonomo, PNG e stampa PDF a uso interno, con credenziali, indirizzi e percorsi assoluti riconosciuti sostituiti.
  - `install.sh` e `install.sh --update` distribuiscono i moduli accanto alla dashboard; nessuna chiave, migrazione, CLI, rete o dipendenza nuova. Senza i moduli il link non compare.
  - Dopo il collaudo in browser: niente taglio a 375 e 320 px, conteggi coerenti con i filtri, documento salvato senza link alla postazione (`T-048-22`); script del ritorno alla dashboard spostato in `impact_export` (`T-048-23`); lato osservato presente anche con i rami risolti dalla dashboard (`T-048-25`).
  - Limiti noti e guida in `docs/impact-explorer.md`; prove in `docs/collaudi/SPEC-048-browser.md`.
- **Correzione hub multi-repo (`T-048-26`) — CAMBIO INCOMPATIBILE**:
  - In un hub con più repository in `REPOS`, `task.sh new-task` richiede ora `--repo <nome|hub>` (anche `--repo=<nome>`) e scrive `repo:` nel task. Senza l'indicazione il comando termina con errore non zero che elenca i repository dichiarati e `hub`, a monte: nessun file, nessun commit e nessun numero di task consumato (prima lasciava un task che `check` e il pre-commit rifiutavano a posteriori).
  - Il valore è dedotto senza `--repo` quando `REPOS` dichiara un solo repository (il comando dice quale ha scelto) o quando la spec è `repo: hub` (il task resta dell'hub). `--repo` con nome non dichiarato, vuoto o senza valore, oppure in un progetto senza `REPOS`, fallisce con messaggio chiaro; senza `REPOS` nulla cambia.
  - Migrazione: script e test che nei flussi hub con più repository aggiungevano `repo:` a mano dopo `new-task` vanno aggiornati passando `--repo`.
- **Dashboard: riepilogo consumi chiudibile (`T-048-27`)**:
  - Nel tab `Consumi` il «Riepilogo consumi» è un `<details class="consumption-summary">` nativo, compatto (chiuso) per impostazione predefinita, con riga di sintesi di token netti totali e numero di agenti/macchine; il contenuto resta nel DOM, completo e con testi escapati.
  - Lo stato aperto/chiuso è salvato in `localStorage` da `/board.js` (con `try/catch`, quindi senza errori se lo storage è negato) e ripristinato anche dopo il ricaricamento automatico; nessuno script inline, CSP e altri tab invariati.
- **Suite di test (`T-048-24`)**: `tests/test.sh` riallineata al motore corrente; la suite completa è verde (713 controlli, 0 falliti) e la verifica di blocco `T-048-21` è registrata sullo SHA di rilascio.
- **Prototipo `tools/task-auto.sh`, separato dall'Explorer**:
  - Lancia un brief con modelli gratuiti (`agy`, `grok`, `codex`) e verifica automatica; è arrivato con i commit `e28c9ba` e `6a0197f`. Resta nei sorgenti, non è collegato a `task.sh`, non è distribuito da `install.sh` né incluso in `dist/`.
- **Manutenzione**:
  - Rimossi dalla factory i riferimenti a progetti specifici, con la storia riscritta e gli SHA citati nei documenti riallineati; bytecode Python tolto dal repository ed escluso da `.gitignore`.

## 0.7.6

- **Consumi subagenti Pi, modelli reali e chiarezza AI credits**:
  - `_usage_mark_baseline` e `_usage_consume_delta` in `tools/task.sh` scansionano ricorsivamente anche i log dei subagenti `pi-subagents` (`<session>/<run-id>/run-*/session.jsonl`), attribuendoli al task per `cwd`/ID, includendo tentativi falliti/in timeout (`failed_runs`) e separando fase `worker` e `review` (rilevando il modello reale del revisore, es. Opus).
  - Salvati nel frontmatter `usage_breakdown:` (per `(ruolo, modello)`) e `credit_source:` (`estimated`/`provider`), esposti in `board --json` con `credit_usd_rate`.
  - Il tab **`Consumi`** in `board-view.py` aggrega i modelli reali da `usage_breakdown`, aggiunge il riepilogo **Per persona** case-insensitive (`Andrea`/`andrea`) con normalizzazione `macOS`→`mac`, mostra i badge `retry/timeout`, etichetta `AI credits (stima)` (configurabile via `CREDIT_USD`) e segnala i task senza stima crediti senza sommarli come `0`.
- **Subagenti asincroni obbligatori e finestra principale sempre libera**:
  - `AGENTS.md`, `AGENTIC.md`, `SKILL.md`, `CLAUDE.md` (inclusi gli scaffold) e i promemoria di `task.sh claim`/`worktree` impongono di delegare sempre worker, revisori e analisi a un nuovo subagente asincrono (`async: true` / `pi-subagents`) o a Herdr, lasciando la finestra di conversazione principale sempre libera per riscontri immediati.
- **Isolamento validazioni multi-operatore, supporto `repo: hub` nei task, `-h`/`--help` e lock cleanup**:
  - `tools/task.sh` accetta `repo: hub` esplicitamente nel frontmatter di qualsiasi task anche su hub con `REPOS` configurati (`task_repo()`).
  - Aggiunti `check --spec SPEC-NNN` e `check --task T-NNN-NN`: `commit_transition` isola automaticamente le transazioni sulla singola spec (errori su altre spec/task emessi solo come warning `⚠`), mantenendo `task.sh check` globale rigoroso.
  - Gestione uniforme di `-h`/`--help` su tutti i sottocomandi senza creare file né avviare `transact`, e `trap` su `EXIT`/`INT`/`TERM` per rimuovere sempre `.git/taskflow.lock`.

## 0.7.5

- **Consumi: AI credits e costo stimato ($) derivati dai token (`SPEC-047`)**:
  - `_usage_mark_baseline` e `_usage_consume_delta` in `tools/task.sh` leggono `usage.cost.total` (pi) / `totalCostUSD` (Claude Code), calcolano il delta di costo del singolo task (ripartendolo proporzionalmente se più task condividono attivamente la stessa sessione in parallelo) e derivano gli **AI credits** (`d_cost / CREDIT_USD`, default `CREDIT_USD=0.01`).
  - `deliver`, `review` e `release --done` salvano `cost_usd:` e `credits:` nel frontmatter del task; `board --json` li espone insieme a `tokens` (netti) e `cache_tokens`.
  - Il tab **`Consumi`** in `board-view.py` mostra **AI credits** e **costo stimato ($)** nel riepilogo globale (inclusi breakdown per modello e agente/macchina), per Spec generale e per singolo task.
  - `task.sh retro` include nella bozza `docs/retrospettive/SPEC-NNN.md` il riepilogo totale di **AI credits** e **costo stimato ($)** della spec.

## 0.7.4

- **Consumi: separazione tra token netti e prompt cache (`SPEC-046`)**:
  - `_usage_mark_baseline` e `_usage_consume_delta` in `tools/task.sh` separano i **token netti** (`input + output + cacheWrite`, salvati in `tokens`) dai token riletti dalla prompt cache (`cacheRead`, salvati nel campo opzionale `cache_tokens`).
  - `board --json` espone sia `tokens` sia `cache_tokens`; il tab `Consumi` in `board-view.py` mostra i token netti come misura principale (totale globale, totale per Spec, dettaglio per task e barre percentuali) affiancando la cache letta come informazione separata.

## 0.7.3

- **Performance dashboard: cambio tab istantaneo e cache non bloccante (`SPEC-045`)**:
  - `BOARD_JS` in `tools/board-view.py` commuta i tab lato client (`.portal-active-<tab>` + `history.replaceState`) in **0 ms** senza ricaricare la pagina, mantenendo il fallback link `href` e la CSP `script-src 'self'`.
  - `Cache.get()` adotta la strategia *stale-while-revalidate*: restituisce immediatamente lo snapshot in memoria (`< 10 ms`) ed esegue il refresh di `task.sh board --json` in un thread in background, eliminando le attese di ~11s durante la navigazione.
  - `_board_reviews` e `_board_retro_pending` in `tools/task.sh` leggono gli oggetti Git in un singolo `git cat-file --batch` anziché in loop di subprocess `git show`.

## 0.7.2

- **Raccolta automatica di modelli e token per singolo task (`SPEC-044`)**:
  - `task.sh deliver`, `review` e `release --done` rilevano automaticamente il modello dall'ambiente (`PI_MODEL`, `TASKFLOW_MODEL`, `CLAUDE_MODEL`, `ANTHROPIC_MODEL`, `CODEX_MODEL`, `OPENAI_MODEL`) quando `--model` non è esplicito.
  - `task.sh claim` salva un checkpoint locale della sessione (`PI_SESSION_FILE`) in `.git/taskflow-usage/` e `deliver`/`review`/`release` calcolano il delta reale dei token del singolo task senza doppio conteggio e senza inventare dati quando la sorgente manca.
  - `task.sh board --json` espone anche `reviewer` insieme a `owner`, `model`, `review_model` e `tokens`.
- **Tab dedicato `Consumi` e pulizia header in dashboard (`SPEC-044`)**:
  - Nuovo tab `Consumi` (`?tab=consumi`) in `board-view.py` con riepilogo globale (token totali, task misurati/non misurati, ripartizione per modello e per agente/macchina) e vista gerarchica **Spec → singoli Task** con barre proporzionali e `n/d` per i task privi di misura.
  - Rimossa la pillola ridondante `● online` dalla testata del progetto (resta solo l'avviso in caso di offline) e mantenuta una sola pillola versione nell'header principale.
- **Check automatico nuove release GitHub alla prima apertura CLI (`SPEC-044`)**:
  - `task.sh` e `avvia.sh` confrontano `tools/VERSION` con l'ultima release su GitHub (`and5irons/agentic-dev-workflow`) stampando un avviso non bloccante su stderr con cache locale TTL 24h (`.git/taskflow-update-check`), esclusione da output `--json`/CI, disattivazione via `TASKFLOW_NO_UPDATE_CHECK=1` e degradazione silenziosa offline.
- **Release note sintetiche versione per versione (`SPEC-044`)**:
  - Creato `RELEASE_NOTES.md` (una frase per ogni item migliorato dalla `v0.1.0` alla `v0.7.2`), linkato in `README.md`, e rigenerato `dist/SKILL.single.md`.

## 0.7.1

- **Versione della factory sempre visibile in Postazione (`SPEC-043`)**:
  - Introdotto `tools/VERSION` (e `scaffold/common/tools/VERSION`) sincronizzato con `VERSION` alla radice e distribuito con policy `always` da `install.sh` e `install.sh --upgrade`.
  - `task.sh board --json` espone `factory_version`; `board-view.py` mostra sempre la versione della factory nell'header principale della Postazione e nella testata di ogni progetto monitorato.
- **Gate di qualità del codice nella fase di revisione indipendente (`SPEC-043`)**:
  - Esteso in modo retrocompatibile `review-report.schema.json` e `validate_review_report` in `tools/task.sh` con il campo opzionale `quality_findings` (`severity`: `blocking|advisory`, `category`: `qualita|complessita|duplicazione|dead-code|architettura`, `location`, `evidence`): `verdict: "changes"` è ora valido anche quando tutti gli `AC-*` funzionali sono `passato` se esiste almeno un rilievo `blocking`; `verdict: "approve"` richiede tutti gli `AC-*` `passato` e zero rilievi `blocking` (gli `advisory` non bloccano). Tutti i referti storici privi di `quality_findings` restano 100% validi.
  - `task.sh brief <task> revisore` stampa automaticamente la checklist di qualità (proporzionalità/semplicità, nessuna duplicazione, nessun dead code, coerenza modello di stato/architettura locale, distinzione `blocking` sul diff vs `advisory` senza bloccare codice preesistente fuori scope). Aggiornati `AGENTIC.md`, `agents/reviewer.md` e template SDD/task.
  - `task.sh retro` aggrega le categorie dei `quality_findings` bloccanti nei giri `changes`; `board --json` e `board-view.py` espongono e distinguono visivamente sui task se un `changes` è dovuto a qualità/design, a fallimento funzionale o a entrambi.
- **Autonomia del task dopo il check iniziale (post-claim)**:
  - `task.sh brief <task> worker`, `AGENTIC.md`, `AGENTS.md` e i profili agente (`mobile-dev`, `ios-dev` + Codex `.toml`) formalizzano il front-load di tutti i check e permessi all'avvio del task (`claim`/`worktree`), lasciando poi procedere in autonomia l'intero ciclo (`implementazione → test → submit → deliver → review → eventuali fix → finish`) senza interruzioni intermedie all'utente, salvo blocchi reali, escalation a budget esaurito o gate umano finale `REQUIRE_HUMAN_TEST=1`.

## 0.7.0

- **Spec-Driven Development nativo di default (`SPEC_ENGINE=sdd`, `SPEC-042`) — zero dipendenze esterne, task autonomi invariati**:
  - Nuovo parametro `SPEC_ENGINE=sdd|walden|legacy` in `.taskflow`: **`sdd` è il default** per i nuovi progetti (`init-wizard.sh` e `install.sh`), mentre i progetti esistenti privi della chiave restano in modalità `legacy` per piena retrocompatibilità (con attivazione opt-in in `install.sh --upgrade`).
  - Nuovi template SDD canonici (`specs/_TEMPLATE_REQUIREMENTS.md` con ID stabili `R1`/`R1.AC1`, 5 forme **EARS**, `Acceptance check:`, `NFR1`, `C1`, *Fuori scopo*; `specs/_TEMPLATE_DESIGN.md` con le 5 sezioni canoniche e tabella *Copertura requisiti*). `task.sh new-spec` crea il manifest operativo `specs/SPEC-NNN-*.md` + `specs/SPEC-NNN/{requirements,design}.md` (anche in transazione atomica `PUSH_META=1`, con `--legacy` per singola spec).
  - Nuovi comandi **`task.sh validate-spec SPEC-NNN [--json]`**, **`task.sh approve-phase SPEC-NNN requirements|design|tasks`** (in ordine, sola identità persona) e gate SDD su **`task.sh freeze`** (con bypass esplicito tracciato `--skip-sdd-check "<motivo>"`) e `task.sh check`.
  - **Tracciabilità nativa `task.sh trace SPEC-NNN [--json|--markdown]`** e campo `covers:` nei task atomici autonomi (`new-task --covers "R1.AC1,..."`): mappa `R*.AC* → Task → Stato & Referto`, segnala esplicitamente i buchi (`uncovered_acs`, `unknown_acs`, `unverified_acs`), arricchisce `task.sh brief` con testo EARS e `Acceptance check:` e include la matrice `trace` alla chiusura della spec (`finish`) e nella bozza di retrospettiva `docs/retrospettive/SPEC-NNN.md`.
- **Adapter opzionale Walden (`SPEC_ENGINE=walden` o `--walden-feature <slug>`)**:
  - Nuova sonda `tools/probes/walden.sh` (rileva `walden` in `PATH` o `$HOME/.local/bin/walden` e verifica `walden version --json >= v0.10.4` senza mai installare o scaricare la CLI automaticamente).
  - Supporto completo a `new-spec --walden-feature`, gate `freeze` via `walden status/validate --json` (bypass `--skip-walden-check`), importazione/sincronizzazione idempotente dei leaf task in task autonomi tramite **`task.sh sync-walden-tasks SPEC-NNN`** e `new-task --walden-task <leaf-id>` (preservando `repo:`, `depends_on:`, `level:`, `requires:`, `skills:`, `estimate:`, `status:`, `owner:`), e chiusura/verifica evidenze + `walden trace`/`release check` read-only in `finish` senza mai modificare a mano file sotto `.walden/`.
- **Dashboard (`board --json` e `board-view.py`)**:
  - `task.sh board --json` espone `spec_engine` a livello root e un oggetto normalizzato `sdd` (`engine`, `phases`, `ready_to_freeze`, `trace`) per spec SDD e Walden (con degradazione pulita se `walden` non è nel `PATH`).
  - `board-view.py` mostra sulle spec uno **stepper compatto `Req · Des · Tasks`**, il badge di copertura AC con evidenza dei buchi e la lettura sicura in sola lettura (`GET /spec-doc` + dialog, protetto contro path traversal e symlink esterni) di `requirements.md`, `design.md` (e `tasks.md` per Walden).
- **Documentazione e bundle singolo**:
  - Aggiornati `AGENTIC.md`, `WORKFLOW.md`, `AGENTS.md`, `SKILL.md`, `README.md`, copie `scaffold/common/` e rigenerato `dist/SKILL.single.md`.

## 0.6.4

- **Restyling UI a portale della dashboard (`board-view.py`)**:
  - Architettura a portale con 6 tab navigabili via URL (`Board`, `Spec & Grafo` con il *Grafo dipendenze* in cima, `Repo & Rami` in griglia a 2 colonne, `Completati`, `Team & Strumenti`, `Vista completa`), persistenza via `?tab=<chiave>`, toolbar di progetto con filtri repo e badge online/offline.
  - **`Configura rami` sempre visibile** in sola lettura (dalla toolbar di progetto e da *Repo fratelli*) con riepilogo delle chiavi configurate.
- **Aggiornamento solo su cambio dati (`/state-hash` + `/board.js`)**:
  - Rimosso `<meta http-equiv="refresh">`: la dashboard interroga `GET /state-hash` tramite script statico same-origin `GET /board.js` (zero script inline, CSP `script-src 'self'; connect-src 'self'`) e ricarica la pagina **solo quando cambia davvero lo stato**; se un dialog è aperto o un input ha il focus mostra un banner discreto senza interrompere.
- **Modalità sola lettura di default e aggiornamento automatico di Graphify**:
  - `tools/avvia.sh` avvia la dashboard in sola lettura (`--readonly`) di default (con `--every 15` per l'intervallo cache lato server), senza banner di avviso né form manuali in UI.
  - Il Knowledge Graph (`graphify`) viene generato e aggiornato **automaticamente in background** quando installato e indietro rispetto all'ultimo task chiuso (`--no-auto-graphify` per disabilitarlo).
- **Modelli usati e token consumati sui task chiusi (`task.sh` + `board-view.py`)**:
  - `task.sh deliver`, `review` e `release --done` salvano `model`, `review_model` e `tokens` (opzione `--tokens <N>`, cumulati) nel frontmatter YAML e nel `## Log` del task; `task.sh board --json` li espone (con fallback dai log storici).
  - Il tab **`Completati`** della dashboard mostra una barra riepilogativa con **token totali** e **ripartizione per modello**, più pillole dedicate per modello, modello di revisione e token su ogni task completato.

## 0.6.3

- **Default `MAX_WORKERS=100` per nuovi progetti e installazioni**:
  - Aggiornato il valore di default di `MAX_WORKERS` da `2` a `100` in `scaffold/common/.taskflow`, `tools/init-wizard.sh`, `tools/task.sh` (fallback quando la chiave è assente in `.taskflow`) e `README.md`, così ogni nuovo progetto e installazione parte con fino a 100 worker attivi invece di fermarsi a 2.

## 0.6.2

- **Stabilità motore, worktree e pulizia rami (`SPEC-038`)**:
  - `sync_base()` e `sync_code()` usano `git fetch` + `git rebase --autostash` espliciti sul ramo risolto (`${STATE_BRANCH:-$BASE_BRANCH}`), eliminando `fatal: Cannot rebase onto multiple branches` con `FETCH_HEAD` multipli o `STATE_BRANCH` vuoto.
  - `task.sh adopt` risolve `repo:` in modalità hub multi-repo (`REPOS`) operando sul checkout del repository fratello.
  - Mutex `.git/taskflow.lock` con PID (`pid`): rileva e rimuove automaticamente i lock orfani di processi terminati.
  - Pulizia automatica obbligatoria di worktree (anche con artefatti gitignored come `build/` o `local.properties`) e branch locali/remoti al termine di `finish`, `backport` e `prune-branches`.
  - Supporto `WORKTREE_SYMLINKS` / `WORKTREE_SYMLINKS_<repo>` in `.taskflow`, `task.sh install-hooks --append` idempotente per concatenare `.githooks` esistenti e verifica guidata dei rami per-repo nelle macro-specifiche hotfix.
  - Gestione idempotente di `graphify-out/` nel `.gitignore` in `install.sh --upgrade` e `POST /action/graphify`.
  - Diagnostica chiara di porta occupata in `tools/avvia.sh` (porta, PID occupante best-effort, suggerimento `--port <N>`) e gate preliminare di fattibilità build/test in `tasks/_TEMPLATE.md` e `AGENTIC.md`.
- **Dashboard UX multi-repo (`SPEC-039`)**:
  - Nuova card **«Specifiche in corso»** con avanzamento aggregato per repository (`by_repo`) e checklist puntuale di cosa manca alla chiusura (`missing_to_close`).
  - Soppressione di default della decisione `merge_main` nei progetti multi-repo (`REPOS`, opt-in tramite `SHOW_MERGE_MAIN=1`).
  - Badge visibile in intestazione quando la dashboard gira in sola lettura (senza `--allow-freeze`), nota informativa sul carattere locale del Knowledge Graph e pillola `external_id` su Spec e Task con link opzionale sicuro (`EXTERNAL_ID_URL`).
- **Knowledge Graph multi-repo opt-in e apertura diretta su browser (`SPEC-040`)**:
  - Scelta esplicita **opt-in** in `init-wizard.sh` e `install.sh --upgrade` (`--with-subrepo-graphs`) per generare i grafi AST locali nei sottorepository, con template `scaffold/common/.graphifyignore`.
  - Stato per-repo e azioni opt-in CSRF-safe nella card Graphify della dashboard, con **pulsante diretto «Apri grafo»** (`/graphify/html?project=0&repo=<nome>`) per aprire uno per uno i `graph.html` dell'hub e dei sottorepository nel browser.
  - Documentazione del flusso as-is compatto verificato dal codice (`WORKFLOW.md`, `README.md`): codice fonte di verità senza riscrivere spec congelate, flusso branch `develop → develop`.
- **Gate test manuale umano e qualità revisione UI (`SPEC-041`)**:
  - Parametro `REQUIRE_HUMAN_TEST=1` in `.taskflow`, comando `task.sh confirm-test`, blocco in `finish` (con bypass esplicito `--skip-human-test "<motivo>"`), decisione `confirm_test` in `board --json` e pulsante CSRF-safe **«Conferma test manuale»** in dashboard.
  - Profili agente (`reviewer.md`, `ios-dev.md`, `mobile-dev.md` e Codex TOML) e guide `AGENTIC.md`/`AGENTS.md` aggiornati con obbligo di ispezione completa file/helper/extension UI, distinzione verifica statica vs runtime e separazione deliver/review vs merge umano.

## 0.6.1

- Fix comando CLI Graphify: `board-view.py` (`POST /action/graphify`) e `install.sh --with-graphify` ora invocano `graphify update .` (che genera e aggiorna `graphify-out/graph.json`, `graph.html` e `GRAPH_REPORT.md` senza bisogno di API key LLM) al posto di `graphify` / `graphify --update`.
- Aggiunto `graphify-out/` a `.gitignore` per mantenere il checkout Git pulito dopo la creazione del grafo.

## 0.6.0

- **Multi-repo e flussi branch per repository (`SPEC-015`, `SPEC-026`, `SPEC-027`, `SPEC-035`)**:
  - Supporto completo `hub-multi-repo` (`REPOS`, `repo:`, worktree nei repo fratelli) e `FINISH_MODE=pr` su `STATE_BRANCH != BASE_BRANCH`.
  - Rami permanenti per singolo repository (`BRANCH_STORE_<r>`, `BRANCH_RELEASE_<r>`, `BRANCH_DEV_<r>`, `HOTFIX_MERGE_INTO_<r>`), risoluzione per-task di `base_branch` e `merge_into` in base a `spec_type` (`standard`, `hotfix`, `standalone`, `custom`), comando `task.sh backport` e blocco chiusura macro-spec finché i `backport_pending` sono aperti.
  - Vista dashboard per macro-spec raggruppata per repo, grafo SVG inline delle dipendenze cross-repo, sezione *Backport e conferme su Hub* in *Decisioni tue* e azione asincrona CSRF-safe `POST /action/backport`.
- **Configurazione rami per-repo dalla dashboard e Knowledge Graph (`SPEC-037`)**:
  - Dialog **`Configura rami`** per ogni repo nel box `Repo fratelli` (`POST /action/repo-branches`) con salvataggio atomico in `.taskflow`, verifica `task.sh check` e rollback automatico in caso di errore; correzione `base_branch`/`merge_into` per repo nel dialog pre-freeze (`POST /action/spec-flow`).
  - Card **`Knowledge Graph (Graphify)`** in `board-view.py` con conteggi nodi/archi, data ultimo aggiornamento, avviso di obsolescenza e pulsanti asincroni CSRF-safe **`Crea grafo (graphify)`** / **`Aggiorna grafo`** (`POST /action/graphify`).
  - Rilevamento e creazione iniziale opzionale di `graphify` in `tools/init-wizard.sh` (`--with-graphify` e domanda interattiva) e `install.sh --upgrade`.
- **Dashboard leggibile, reattiva e completa (`SPEC-018`..`020`, `SPEC-022`, `SPEC-024`, `SPEC-029`, `SPEC-032`, `SPEC-033`, `SPEC-036`)**:
  - Dialog ampio CSS `:target` (`Leggi spec`, HTML puro CSP-safe senza `<script>`) e `POST /action/freeze` asincrono non bloccante con badge **`In congelamento…`** e gestione `BrokenPipeError`.
  - Box `Agenti e squadra` da `team.tsv` con skill per task, stima (`estimate:` max 2h) e orari (`claimed_at`, `estimated_end`, durata), viste/filtri multi-autore sui `fatti`, stato `parked` per sviluppi futuri e sezioni richiudibili.
- **Coordinamento parallelo, igiene e onboarding (`SPEC-017`, `SPEC-021`, `SPEC-023`, `SPEC-030`, `SPEC-034`)**:
  - Prenotazione atomica degli ID in `new-spec` e `new-task` tramite `transact` + controllo duplicati in `task.sh check`.
  - Pulizia automatica dei branch locali e remoti al `finish` / `integration_sync` + `task.sh prune-branches [--dry-run]`.
  - Questionario guidato `tools/init-wizard.sh`, `install.sh --upgrade` (sinonimo di `--update`) e flusso documentato prima installazione vs collega che si unisce senza rilanciare `install.sh` (`README.md`, `WORKFLOW.md`, `AGENTIC.md`).

## 0.3.0

- Corsie future con `lane-sync` e `promote` (gate umano), collaudate end-to-end.
- `tools/avvia.sh`: postazione in background con `--stato` e `--stop`; si apre anche all'avvio dei ruoli.
- Worktree in `../<repo>.worktrees/`, rimosse al finish se pulite; `check` sulle dipendenze della spec.
- `retro` con bozza, candidati riusa/crea e misure per livello e modello.
- Copie in radice allineate allo scaffold e verificate da un test.

## 0.2.0

- Referto di revisione per criterio con budget di giri e decisione umana oltre il secondo.
- Squadra per tecnologia (`install.sh --team`), livelli `base|forte`, `who-can`.
- Corsie per le evolutive future e verifiche di blocco.

## 0.1.0

- Skill autonoma derivata da spec-task-workflow 1.2.0.
- Worktree per task, consegna via Git, revisione indipendente sullo SHA e integrazione del commit approvato.
- Passaggio tra cloni con `submit → pause → claim → worktree`.
- Launcher Herdr per aprire sessioni nuove con Claude Code, Codex, Cursor Agent CLI e Grok Build.
