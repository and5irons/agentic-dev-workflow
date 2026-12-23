# Release Notes (sintesi versione per versione)

Elenco sintetico di ciò che è stato migliorato in ogni release, con una frase per ogni novità (per il dettaglio tecnico completo vedi [CHANGELOG.md](CHANGELOG.md)).

## v0.7.7

- **Impact Explorer 3D**: ogni spec della dashboard ha un link che apre, su richiesta e in sola lettura, una pagina con scena isometrica e tabelle equivalenti su piano, stato attuale e impatto fino a classi, configurazioni e prove.
- **Quattro periodi a confronto**: Freeze (ricostruito dalla storia Git), Stato attuale, Confronto e Consuntivo (solo a spec chiusa); un dato mancante è `n/d` con il motivo, mai zero.
- **Esportazioni a uso interno**: documento HTML autonomo, PNG e stampa PDF della vista filtrata, con credenziali, indirizzi e percorsi assoluti omessi.
- **Installazione e aggiornamento senza migrazioni**: `install.sh` e `install.sh --update` distribuiscono i moduli `tools/impact_*.py`; nessuna chiave, CLI, rete o dipendenza nuova.
- **Guida dedicata**: [docs/impact-explorer.md](docs/impact-explorer.md) descrive uso, consultazione isolata di un progetto osservato e limiti noti.
- **Cambio incompatibile — `new-task` negli hub con più repository**: ora richiede `--repo <nome|hub>`; con un solo repository o con una spec `repo: hub` il valore è dedotto, e senza l'indicazione il comando si ferma subito con un errore che elenca le scelte, senza creare file né consumare numeri di task.
- **Riepilogo consumi chiudibile in dashboard**: nel tab `Consumi` il riepilogo è compatto per impostazione predefinita (riga con token netti e numero di agenti) e la scelta di apertura resta salvata nel browser, anche dopo il ricaricamento automatico.
- **Suite di test riallineata**: `tests/test.sh` è allineata al motore corrente e verde sul codice di rilascio.
- **Prototipo separato `tools/task-auto.sh`**: lancia modelli gratuiti con verifica automatica; è nei sorgenti ma non fa parte dell'Explorer, non è collegato a `task.sh` e `install.sh` non lo distribuisce.

## v0.7.6

- **Raccolta ricorsiva consumi subagenti Pi**: `task.sh` somma i log dei subagenti `pi-subagents` (worker, reviewer con modelli diversi e tentativi falliti/in timeout) senza doppi conteggi ed espone `usage_breakdown` in `board --json`.
- **Tab `Consumi` con persone case-insensitive e stima crediti trasparente**: la dashboard aggrega per modello reale e per persona case-insensitive (`macOS`→`mac`), evidenzia i `retry/timeout`, etichetta `AI credits (stima)` e segnala i task senza stima crediti invece di sommarli come `0`.
- **Subagente asincrono sempre obbligatorio**: guide, template e `task.sh claim`/`worktree` impongono l'avvio di un nuovo subagente asincrono (o Herdr) per ogni task, mantenendo la finestra di conversazione principale sempre libera.
- **Supporto esplicito `repo: hub` nei task**: i task dell'hub possono dichiarare `repo: hub` direttamente nel proprio frontmatter senza errori di validazione anche nei progetti multirepo con `REPOS`.
- **Isolamento validazioni multi-operatore (`check --spec`/`--task`)**: `transact` valida in modo bloccante solo la spec/task corrente (declassando a warning gli errori su altre spec) e ripulisce `.git/taskflow.lock` anche su `INT`/`TERM`.
- **Help uniforme `-h`/`--help` su tutti i sottocomandi**: `task.sh <comando> --help` stampa l'uso ed esce con codice `0` senza creare file né modificare lo stato.

## v0.7.5

- **AI credits e costo stimato ($) dai token**: `task.sh` calcola `cost_usd` e `credits` (`CREDIT_USD=0.01`) dai log di sessione per ogni task, ripartendo i consumi quando più task condividono in parallelo la stessa sessione.
- **Tab `Consumi` e retrospettive con AI credits e costo**: sia la dashboard (globale, per modello/macchina, per Spec e per task) sia la bozza `task.sh retro` mostrano AI credits e costo equivalente in dollari.

## v0.7.4

- **Token netti separati dalla prompt cache**: `task.sh` contabilizza `input + output + cacheWrite` in `tokens` e `cacheRead` in `cache_tokens`, rendendo i numeri del tab `Consumi` immediatamente leggibili e confrontabili.
- **Vista netti + cache nel tab `Consumi`**: la dashboard usa i token netti come misura principale su totali, spec e task, mostrando la cache letta separatamente quando disponibile.

## v0.7.3

- **Cambio tab istantaneo (`0 ms`)**: i tab della Postazione commutano direttamente lato client senza ricaricare la pagina né attendere il server.
- **Cache *stale-while-revalidate* non bloccante**: la dashboard risponde sempre subito con l'ultimo stato in memoria e aggiorna `board --json` in background.
- **Lettura Git in batch**: `_board_reviews` e `_board_retro_pending` usano un singolo `git cat-file --batch` invece di centinaia di `git show`.

## v0.7.2

- **Raccolta automatica di modelli e token**: `task.sh` rileva automaticamente il modello dall'ambiente e calcola il delta reale dei token per singolo task dalla sessione senza doppio conteggio.
- **Tab dedicato `Consumi` in dashboard**: nuova vista gerarchica Spec → singoli Task con totale spec, modello worker/revisore, agente/macchina (`owner`/`reviewer`) e barre proporzionali.
- **Controllo aggiornamenti da CLI**: alla prima apertura di `task.sh` o `avvia.sh`, un controllo non bloccante con cache 24h verifica su GitHub se esiste una nuova release.
- **Header dashboard ripulito**: rimosso il badge ridondante `● online` (resta solo l'avviso in caso di offline) e mantenuta una sola pillola versione in alto.
- **Release note sintetiche**: introdotto questo documento `RELEASE_NOTES.md` con una frase per ogni item migliorato di versione in versione.

## v0.7.1

- **Versione factory visibile in dashboard**: `tools/VERSION` viene distribuito anche con `install.sh --upgrade` e la versione è sempre visibile nell'header della Postazione.
- **Gate di qualità del codice nella revisione**: i referti supportano `quality_findings` (`blocking`/`advisory`) permettendo `verdict: "changes"` per problemi di qualità anche quando tutti gli `AC-*` funzionali sono verdi.
- **Checklist qualità nel brief revisore e dashboard**: `task.sh brief <task> revisore` include la checklist qualità, `retro` aggrega le categorie ricorrenti e la dashboard distingue i `changes` per qualità da quelli funzionali.
- **Autonomia post-claim dei task**: tutti i check e i permessi vengono concentrati all'inizio della presa in carico, lasciando poi procedere il task in autonomia fino alla chiusura.

## v0.7.0

- **Spec-Driven Development nativo di default (`SPEC_ENGINE=sdd`)**: requisiti in notazione EARS e design canonico in puro Markdown + Git con zero dipendenze esterne, mantenendo invariati i task atomici autonomi.
- **Validazione, approvazione fasi e tracciabilità nativa**: nuovi comandi `validate-spec`, `approve-phase` e `trace` per mappare `AC → Task → Referto` e segnalare eventuali buchi.
- **Adapter opzionale Walden**: supporto completo a `SPEC_ENGINE=walden` con sonda ambiente, sincronizzazione idempotente dei leaf task (`sync-walden-tasks`) e controlli read-only senza modificare `.walden/`.
- **Stepper SDD/Walden in dashboard**: la Postazione mostra lo stato delle fasi `Req · Des · Tasks`, la copertura AC e consente la lettura sicura dei documenti in dialog.

## v0.6.4

- **Restyling a portale della dashboard**: la Postazione è organizzata in tab navigabili via URL (`Board`, `Spec & Grafo`, `Repo & Rami`, `Completati`, `Team & Strumenti`, `Vista completa`).
- **Live refresh solo su cambio dati**: eliminato il reload periodico fisso grazie al polling su `/state-hash` e al ricaricamento solo quando cambia davvero lo stato.
- **Sola lettura di default e auto-Graphify**: `avvia.sh` parte in `--readonly` di default e aggiorna automaticamente in background il Knowledge Graph quando necessario.
- **Modelli e token sui task completati**: salvataggio di `model`, `review_model` e `tokens` nei metadati del task e riepilogo compatto nel tab `Completati`.

## v0.6.3

- **Default `MAX_WORKERS=100`**: alzato il limite predefinito dei worker concorrenti da `2` a `100` per tutti i nuovi progetti e installazioni.

## v0.6.2

- **Stabilità motore, worktree e pulizia rami**: rebase sicuro su `STATE_BRANCH`/`BASE_BRANCH`, lock con rilevamento PID stantio e rimozione automatica di worktree e rami dopo merge e backport.
- **Card «Specifiche in corso» multi-repo**: avanzamento aggregato per repository e checklist puntuale di cosa manca per chiudere ciascuna macro-spec.
- **Knowledge Graph multi-repo opt-in**: scelta esplicita in wizard/upgrade per generare i grafi AST dei sottorepository e pulsante diretto «Apri grafo» per ciascun repo in dashboard.
- **Gate di test manuale umano e review UI**: nuovo flag `REQUIRE_HUMAN_TEST=1` con `task.sh confirm-test` (e pulsante in dashboard) e regole rafforzate di ispezione completa helper/UI nei profili agente.

## v0.6.1

- **Fix comando Graphify e igiene Git**: aggiornata l'invocazione a `graphify update .` senza bisogno di API key LLM e aggiunta di `graphify-out/` al `.gitignore`.

## v0.6.0

- **Flussi multi-repo e rami per repository**: rami permanenti configurabili per singolo repo (`store`/`release`/`develop`), `spec_type`, `task.sh backport` e grafo dipendenze SVG cross-repo.
- **Configurazione rami e Graphify dalla dashboard**: dialog `Configura rami` con salvataggio atomico in `.taskflow` e card `Knowledge Graph (Graphify)` con azioni CSRF-safe.
- **UX dashboard e prenotazione atomica ID**: dialog ampio `Leggi spec`, freeze asincrono non bloccante, prenotazione atomica degli ID in `new-spec`/`new-task` e wizard guidato `init-wizard.sh`.

## v0.3.0

- **Corsie future e launcher `avvia.sh`**: introdotti `lane-sync`, `promote` con gate umano e avvio in background della postazione con `--stato` e `--stop`.
- **Worktree dedicate e retrospettive automatiche**: worktree isolate in `../<repo>.worktrees/`, bozze di retrospettiva con candidati riusa/crea e misure per livello/modello.

## v0.2.0

- **Referti per criterio e squadra per tecnologia**: introdotti referti JSON per criterio con budget di giri, preset `--team`, livelli `base|forte` e `who-can`.

## v0.1.0

- **Prima release della skill autonoma**: worktree per task, consegna via Git, revisione indipendente su SHA, passaggio tra cloni e launcher Herdr multi-client.
