# Agentic Dev Workflow

Skill autonoma per coordinare sviluppo umano e agentico su un repository Git condiviso. Ogni task ha una worktree, ogni consegna uno SHA e ogni revisione una sessione nuova. Puoi usare Claude Code per sviluppare, Codex per revisionare e lasciare che un collega lavori da un altro clone con Cursor o con il suo editor.

> Novità versione per versione (una frase per item): vedi [RELEASE_NOTES.md](RELEASE_NOTES.md) · Dettaglio completo: [CHANGELOG.md](CHANGELOG.md).

## Per la tua AI

Incolla questo prompt in Claude Code, Codex, Cursor o pi, aperto nella cartella del tuo progetto.
L'AI controlla gli strumenti, clona questo repository, esamina il progetto **senza modificarlo** e ti propone come installare il flusso; installa solo dopo il tuo OK.
Non installa programmi di sistema, non fa commit né push, non congela spec, non avvia agenti e non prenota task: quelle decisioni restano tue.

```text
Installa e avvia nel mio progetto il flusso Agentic Dev Workflow (spec → freeze → task, con revisione indipendente e prenotazione via Git).

1. Controlla git, bash e python3 (richiesto per il wizard); segnala se ci sono anche gh, glab o Herdr. Se manca un prerequisito, dimmelo e non installare programmi di sistema.
2. Clona https://github.com/and5irons/agentic-dev-workflow in ~/agentic-dev-workflow (se esiste già, aggiornalo con git pull). Leggi README.md, WORKFLOW.md e AGENTIC.md.
3. Esamina progetto, remoto, hosting e tecnologia senza cambiare nulla. Prima di scegliere la configurazione, chiedimi:
   - È un solo repo o un hub con repo fratelli? Per ciascun fratello: nome, percorso/URL, ramo base e integrazione via merge o PR.
   - Qual è il ramo base? È protetto e accetta solo PR? Serve un ramo di stato separato? Quali template e filtri dei rami, CI, politica di push e limite di worker voglio?
   - Quale preset (generic, godot, kmp, web) e quali persone/macchine formano la squadra? Quali client e modelli voglio per i task base, i task forte e il revisore indipendente?
4. Per una nuova installazione agentica mostra l'anteprima con install.sh --wizard <progetto> --dry-run (con --answers <file> se prepari le risposte). Fammi vedere .taskflow, team.tsv e il comando esatto: non applicare nulla finché non approvo installazione e squadra. Se preferisco la modalità classica o locale senza worktree, proponimi invece i flag manuali dell'installer.
5. Dopo l'OK applica la configurazione scelta, poi esegui bash tools/task.sh check dalla radice del progetto. Rispetta gli hook già configurati. Non fare commit né push senza che io lo chieda.
6. Prepara con me SPEC-000 di avvio con tools/task.sh new-spec e new-task: obiettivo, requisiti osservabili, task atomici con i file toccati e criteri verificabili. Lasciala in draft: il freeze lo faccio io.
7. Non avviare agenti e non prenotare task. Chiudi con: cosa hai installato, la modalità scelta, cosa manca, e i comandi per partire (bash tools/task.sh board, available, claim, worktree).
```

### Prima installazione e ingresso di un collega

Sono due momenti diversi, con due prompt diversi:

1. **Prima installazione sul progetto.** Una sola persona esegue `install.sh --wizard` (o `install.sh ...` con i flag manuali) con il prompt qui sopra, controlla `.taskflow`, `team.tsv`, `tools/` e `specs/`, e li pubblica sul ramo base (`develop`).
2. **Un collega che si unisce a un progetto già configurato.** **Non deve rilanciare `install.sh`**: `.taskflow`, `team.tsv`, `tools/` e `specs/` sono già nel repository. Gli bastano `git pull`, gli hook locali, la verifica dei percorsi dei repo fratelli (solo per un hub multi-repo) e l'avvio della postazione. Usa il prompt seguente, aperto nella cartella del progetto (o dell'hub). Sostituisci `<REPO-O-HUB>` con il nome del repo o dell'hub e `<VERSIONE>` con la versione del flusso in uso (o `develop`).

#### Per un collega che si unisce a un progetto già configurato

```text
Mi unisco al progetto <REPO-O-HUB>, già configurato con il flusso Agentic Dev Workflow <VERSIONE>. Non rieseguire install.sh: tutto è già nel repository. Non fare commit, push, freeze né claim, non avviare agenti e non modificare nessun file: esegui solo questi passi e fermati a ogni problema.

1. Verifica di essere sul ramo base (develop) con l'albero pulito (git status, git branch --show-current) nel repo o nell'hub, poi aggiornalo con git pull. Se il ramo è un altro o ci sono modifiche, dimmelo e non cambiare nulla.
2. Attiva gli hook locali con bash tools/task.sh install-hooks, poi verifica con bash tools/task.sh check. Riportami l'esito.
3. (Solo se è un hub multi-repo.) Leggi REPOS in .taskflow e controlla che il percorso di ogni repo fratello corrisponda a una cartella locale esistente. Se uno manca o ha un percorso diverso dal mio, segnalamelo senza modificare nulla.
4. Avvia la dashboard con bash tools/avvia.sh e restituiscimi l'URL locale (di norma http://127.0.0.1:4790/).
5. Fai un breve riepilogo delle spec e dei task con bash tools/task.sh list, poi chiedimi se devo aggiungere il mio membro/client in team.tsv prima di congelare spec o prenotare task.
```

Repository: [github.com/and5irons/agentic-dev-workflow](https://github.com/and5irons/agentic-dev-workflow) (pubblico).
Servono `git` 2.23 o successivo (per `git switch`) e `bash`, anche la 3.2 di macOS; su Windows Git Bash. Il wizard richiede anche `python3`. `gh`, `glab` e Herdr sono facoltativi.

## Configurazione guidata

Dal clone di **agentic-dev-workflow**, usa il wizard per una nuova installazione agentica in un progetto già inizializzato con Git. Il progetto non deve avere già `.taskflow` o `team.tsv`.

```bash
bash install.sh --wizard /percorso/del/progetto
# In alternativa, invoca direttamente lo stesso questionario:
bash tools/init-wizard.sh /percorso/del/progetto
```

Il questionario imposta come default lo **Spec-Driven Development nativo** (`SPEC_ENGINE=sdd`, puro Markdown + Git, zero dipendenze esterne; opzionali `--spec-engine walden` o `--spec-engine legacy`), distingue fra `mono-repo`, `protected-pr` (ramo base protetto, stato separato e integrazione via PR) e `hub-multi-repo` (hub con repo fratelli). Ti chiede rami, CI, squadra, client e modelli per lavorazioni `base`, `forte` e revisione. Mostra il comando d’installazione, `.taskflow` e `team.tsv` prima di chiedere conferma. Non esegue commit o push e non modifica le protezioni configurate sul remoto.

- **`--dry-run`** mostra l’anteprima senza scrivere file o creare rami. Funziona con il questionario interattivo o con un file di risposte.
- **`--answers <file>`** usa risposte non interattive in formato `CHIAVE=valore`, con commenti su righe che iniziano con `#`. Il file viene letto come dati, non eseguito; alle chiavi omesse si applicano i default (`SPEC_ENGINE=sdd`). Consulta `bash tools/init-wizard.sh --help` per le chiavi, comprese `SPEC_ENGINE`, `REPOS`, `BASE_BRANCH_<repo>` e `FINISH_MODE_<repo>` per l’hub (con `SPEC_ENGINE=walden` esiste anche `--init-walden`, attivo solo se la CLI `walden` è già installata).

Esempio `risposte.env` per un progetto locale:

```ini
STRUCTURE=mono-repo
CI=none
PUSH=0
TEAM=generic
PERSON=ada@mac
CLIENT_BASE=pi
MODEL_BASE=default
CONFIRM=yes
```

```bash
bash install.sh --wizard /percorso/del/progetto --answers risposte.env --dry-run
# Solo dopo aver controllato anteprima e squadra:
bash install.sh --wizard /percorso/del/progetto --answers risposte.env
```

In modalità non interattiva, `CONFIRM=yes` approva sia l’installazione sia la squadra; con `--dry-run` non applica comunque nulla. Dopo l’installazione esegui `bash tools/task.sh check` dalla radice del progetto. Per un ramo protetto porta la configurazione sul ramo di stato indicato prima di gestire spec e task. Per un progetto già configurato usa le opzioni manuali dell’installer, non il wizard.

## Per iniziare a lavorare

```bash
bash tools/avvia.sh
```

È il primo comando di ogni giornata, dalla cartella del progetto: controlla Git, il remoto e `check`, avvia la
[postazione](#la-postazione-dove-vedere-lo-stato) in background (una sola, anche se lo ripeti), la apre nel browser e
dice cosa fare dopo. Da una sessione SSH stampa l'indirizzo e il comando del tunnel. La postazione sta su
`http://127.0.0.1:4790/` (`--port` per cambiarla); `bash tools/avvia.sh --stato` dice se è attiva e `--stop` la ferma.
Per avviare anche un ruolo: `bash tools/avvia.sh --ruolo revisore --member <membro>`.

## Quale caso è il tuo

Il flusso è sempre lo stesso: **spec → task → freeze → prenotazione → lavoro → chiusura**, e lo stato vive in Git.
Cambia come lavorano le persone e gli agenti. Scegli la riga che ti somiglia; i dettagli sono in
[`WORKFLOW.md`](scaffold/common/WORKFLOW.md) e nella [guida agentica](scaffold/common/AGENTIC.md).

Quello che è segnato *in arrivo* è già specificato e congelato, ma non ancora integrato in `develop`.

### 1. Da solo, un task alla volta

- **Quando:** lavori tu, con o senza un'AI accanto, un task per volta.
- **Installazione:** `bash install.sh --base develop --ci github /percorso/progetto`
- **Comandi:** `task.sh new-spec "Titolo"` → `new-task SPEC-000 "Titolo"` → `freeze SPEC-000` → `claim T-000-01` → `finish` (o `pause "motivo"`).
- **Nella postazione:** il task passa da *lavorabili* a *in corso* con il tuo nome, poi a *fatti*.

### 2. Più agenti nella stessa cartella

- **Quando:** sullo stesso computer, nella stessa cartella, lavorano più agenti (per esempio Claude Code e Codex) e non vuoi rami né un push a ogni passo.
- **Installazione:** `bash install.sh --local /percorso/progetto`
- **Comandi:** ogni agente ha il suo nome, `export TASKFLOW_ME=claude-code`; poi `claim T-000-01`, lavoro sui soli file del task, `finish T-000-01 -- file1 file2` (committa solo quei file). Il push lo fai tu quando vuoi: una sola pipeline.
- **Nella postazione:** lo stato viene dal ramo locale; due prenotazioni simultanee dello stesso task: vince la prima.

### 3. Agenti in parallelo, con revisione indipendente

- **Quando:** più worker in parallelo, ognuno nel suo checkout, e nessuno integra il proprio lavoro senza la revisione di un altro.
- **Installazione:** `bash install.sh --agentic --base develop --ci github /percorso/progetto`
- **Comandi:** dal ramo base `claim T-000-01` e `worktree T-000-01 ../T-000-01`; nella worktree commit e `submit T-000-01`; dal ramo base `deliver T-000-01 <SHA completo> <owner> "nota"` registra la consegna; il revisore, con un'altra identità, scrive il referto in JSON e lo registra con `review T-000-01 --report referto.json`; l'owner `finish T-000-01` integra solo lo SHA approvato.
- **Limite di worker:** `MAX_WORKERS` in `.taskflow` (da 1 a 100, default 100) conta i task in corso; con il limite pieno i task pronti restano *bloccati* con motivo `slot`. Le worktree funzionano anche senza remoto (`install.sh --local --agentic`).
- **Verifiche:** `finish T-000-01 --verify <comando>` esegue le prove mirate sul merge quando cambia la base applicativa. Per una build condivisa, il task dipendente usa `task.sh block-check T-NNN-NN --env <ambiente> -- <comando>` e controlla la prova con `--status`.
- **Prima di aprire il checkout** `worktree` esegue il *preflight* delle capacità richieste dal task (caso 6).
- **Consegna:** `deliver` convalida owner e SHA, porta il task *in revisione* e libera lo slot del worker; ripeterla con lo stesso SHA non cambia nulla. `review` e `finish` accettano il task in revisione solo per lo SHA consegnato (resta possibile anche `submit` → `review` → `finish` senza `deliver`).
- **Referto per criterio:** il file segue `review-report.schema.json` (installato nel progetto): task, giro, SHA completo consegnato, revisore e, per ogni criterio `AC-N` del task, esito (`passato`, `fallito`, `non verificabile`) con l'evidenza. `approve` vale solo se tutti i criteri sono `passato`. Un referto incompleto, firmato dall'owner, su un altro SHA o su un giro sbagliato è rifiutato senza toccare nulla; referto e metadati entrano nello stesso commit (`reviews/T-000-01/round-N.json`). Il vecchio `review T-… <SHA> approve|changes "prove"` resta solo per i task non ancora consegnati con `deliver`.
- **Giri e escalation:** un referto `changes` porta il task *da correggere*; l'owner lo riprende con `claim`, corregge e riconsegna. Il budget è di due referti: dopo il secondo, nuovi giri richiedono una decisione umana registrata con `authorize-review T-000-01 "decisione"`, valida per un solo giro. Interruzioni e passaggi di mano (`pause` e `claim` di un collega) non azzerano il conteggio.
- **Nella postazione:** *in corso* con ramo e stato di pubblicazione, poi *in revisione* con lo SHA consegnato, *da correggere* dopo un referto negativo; tra le decisioni compare l'escalation; in `task.sh list` la consegna mostra giro e approvazione.

### 4. Colleghi su macchine diverse

- **Quando:** tu e un collega (o i vostri agenti) lavorate da computer diversi sullo stesso repository.
- **Installazione:** come nei casi 1 o 3; ogni clone esegue una volta `bash tools/task.sh install-hooks`.
- **Comandi:** ogni prenotazione è un push sul ramo di integrazione: se due persone prenotano lo stesso task, vince la prima. Per passare un task a metà: `submit` dalla worktree, `pause T-000-01 "cosa resta"` dal ramo base, poi il collega `claim` e `worktree` e riparte dallo stesso SHA. Un ramo nato fuori dal flusso (`feature/x` creato a mano) compare nella postazione tra i *non collegati*: `adopt feature/x T-000-01` lo collega al task senza riscriverne la storia.
- **Nella postazione:** ognuno vede gli stessi task e gli stessi owner, perché lo stato viene dal remoto. Gli owner sono nel formato `persona/agente@macchina` (es. `andrea/claude@mac`, da `TASKFLOW_PERSON`, `TASKFLOW_AGENT` e `TASKFLOW_MACHINE`, oppure tutto insieme con `TASKFLOW_ME`); i commit di soli metadati portano `[skip ci]`, così prenotazioni e verdetti non fanno partire la CI.

### 5. Un'evolutiva per una versione futura (SPEC-002)

- **Quando:** un'evolutiva va analizzata (ed eventualmente sviluppata) adesso, ma non deve entrare nel `develop` corrente: andrà in una versione non ancora decisa.
- **Già disponibile:** `freeze SPEC-001 --target futura` (o un nome di versione, es. `--target 2.0`) registra il target e crea il ramo di corsia `lane/SPEC-001-…` partendo da `develop`. I suoi task non compaiono in `available`: si vedono con `available --lane futura` (o `--all`), e `list` ha la colonna *corsia*. `check` rifiuta target sconosciuti e dipendenze dalla corrente verso una corsia. La postazione segnala una corsia indietro rispetto a `develop` o in conflitto previsto.
- **Flusso agentico:** `claim` prenota il task, `worktree` parte dalla corsia e `finish` integra lo SHA approvato nel ramo `lane/…`. `develop` riceve lo stato del task. Quando tutti i task della spec futura sono chiusi, la spec passa a `ready` (T-002-02).
- **Promozione:** quando la versione è decisa, `bash tools/task.sh lane-sync SPEC-001` allinea la corsia a `develop`. Una persona abilitata integra l’intera evolutiva con `bash tools/task.sh promote SPEC-001 --into develop` o sceglie un ramo `release/…`. La spec passa da `ready` a `done` con target `corrente`. [Guida alle evolutive future](scaffold/common/WORKFLOW.md#evolutive-per-una-versione-futura).

### 6. Un task che richiede un ambiente particolare, la squadra e il modello — in parte *in arrivo* (SPEC-003, SPEC-006)

- **Quando:** il task ha bisogno di un emulatore Android, di Xcode, di Godot… e non vuoi che un agente consumi token su un lavoro che non può finire.
- **Già disponibile:** lo specialista scrive nel task `requires: android-emulator, jdk17` e, nella sezione *Ambiente richiesto*, il perché; `check` rifiuta capacità che non hanno una sonda. Il catalogo in `tools/probes/` copre `git`, `network:<host>`, `python3`, `node`, `jdk<N>`, `android-sdk`, `android-emulator`, `adb-device`, `xcode`, `ios-simulator`, `godot4`, `gh`, `glab`, `herdr`, `walden` (opzionale); il progetto aggiunge o sostituisce le sue in `tools/probes.local/`. `task.sh preflight T-000-01` esegue le sonde e dice cosa manca e come procurarlo; in modalità agentica `worktree` lo esegue da solo e non apre il checkout se manca qualcosa (`--skip-preflight "motivo"` per saltarlo, con il motivo nel log). L'esito finisce nel log del task con chi e dove.
- **Squadra per tecnologia:** all'installazione `--team kmp|godot|web|generic` (anche dopo, con `--update --team …`) scrive in `team.tsv` una squadra proposta: per ogni membro `persona@macchina`, ruolo, profilo, client, modello, effort, skill, capacità dichiarate e livelli (`base`, `forte` o entrambi). Senza `--team` non c'è squadra e nessun vincolo. È una proposta: finché una persona non compila la riga `# confermato:` (es. `# confermato: andrea 2026-12-06`), `check` fallisce e la modalità agentica non assegna task. `check` controlla anche colonne, capacità con sonda, livelli, e che specialista e revisore siano `forte`. Con lo stack kmp arriva il profilo `mobile-dev` per Claude Code (`.claude/agents/`) e Codex (`.codex/agents/`). Se un preflight fallisce, elenca chi nella squadra dichiara la capacità mancante.
- **Livello del modello:** ogni task dichiara `level: base` (lavoro meccanico, criteri chiari: costa meno token) o `level: forte` (analisi, scelte di progetto; è il default). `list` ha la colonna *livello* e la postazione il campo `level`. `task.sh who-can T-000-01` elenca i membri che coprono `requires:` e il livello del task (un task `forte` esclude chi è solo `base`); `--mine` mostra solo la tua squadra.
- **Modello e avvio:** un task `base` respinto passa a `forte`. Il launcher dello scaffold legge client e modello da `team.tsv` con `--member` e avvia lo stesso brief da Herdr o con `--direct` (T-006-03, T-006-04).
- **Metriche:** `task.sh retro SPEC-000 --metrics` riporta lavoro, attese e tempo sprecato. `--pilot <TSV>` aggiunge i dati misurati dal client, incluso il coordinamento (T-003-05).
- ***In arrivo:*** la bozza di retrospettiva con candidati di miglioramento (T-003-06) e le misure per livello e modello (T-006-05).

### 7. Ramo base protetto e repository fratelli (SPEC-015)

- **Quando:** `develop` accetta solo pull request approvate, oppure il codice sta in repository diversi da quello dei task.
- **Configurazioni:** mono-repo (default), ramo protetto (`STATE_BRANCH` + `FINISH_MODE=pr`), hub con fratelli (`REPOS` e `repo:` nel task), ciascuna con il suo `.taskflow` d'esempio nella [guida](scaffold/common/WORKFLOW.md#tre-configurazioni-dove-vive-lo-stato-e-dove-si-integra-il-codice).
- **Installazione:** `bash install.sh --agentic --state-branch taskflow/state --finish-mode pr --base develop /percorso/progetto`.

## Spec-Driven Development nativo (`SPEC_ENGINE=sdd`, default) e adapter Walden

Nei nuovi progetti la factory adotta come **default lo Spec-Driven Development nativo (`SPEC_ENGINE=sdd`)** in puro Markdown + Git, con **zero dipendenze esterne**, preservando integralmente i **task atomici autonomi** di Taskflow:

- **Spec a 3 fasi (`requirements → design → tasks`):** `task.sh new-spec "Titolo"` crea il manifest `specs/SPEC-NNN-<slug>.md` (stato e fasi `phase_requirements`, `phase_design`, `phase_tasks`), `specs/SPEC-NNN/requirements.md` in **notazione EARS** (ID `R1`, `R1.AC1`, `NFR1`, `C1`, enunciati `The system SHALL` / `WHEN ...` / `WHILE ...` / `WHERE ...` / `IF ..., THEN ...`, una riga `Acceptance check:` per ogni AC e *Fuori scopo*) e `specs/SPEC-NNN/design.md` (5 sezioni canoniche: *Architettura*, *Alternative considerate*, *Rischi e tradeoff*, *Piano di verifica*, *Copertura requisiti*).
- **Validazione, approvazione fasi e gate di `freeze`:**
  - `bash tools/task.sh validate-spec SPEC-NNN [--json]` valida `requirements.md`, `design.md` e la mappatura `covers:` dei task;
  - `bash tools/task.sh approve-phase SPEC-NNN requirements|design|tasks` (operazione umana, identità persona senza `/agente`) sigilla progressivamente le fasi nel manifest;
  - `bash tools/task.sh freeze SPEC-NNN` verifica validazione SDD, tutte le fasi approvate e copertura completa degli AC (bypass registrato nel log: `--skip-sdd-check "<motivo>"`).
- **Tracciabilità nativa:** `bash tools/task.sh trace SPEC-NNN [--json|--markdown]` ricostruisce la matrice `R*.AC* → Task (T-NNN-NN) → Stato & Referto di revisione`, evidenziando eventuali buchi. `task.sh brief` include automaticamente `requirements.md`, `design.md` e gli AC `covers:` del task; alla chiusura dell'ultimo task, `finish` inserisce il riepilogo `trace` in `docs/retrospettive/SPEC-NNN.md`.
- **Continuità integrale dei task atomici autonomi:** ogni task resta un file autonomo `tasks/SPEC-NNN/T-NNN-NN-*.md` (creato con `new-task SPEC-NNN "Titolo" --covers "R1.AC1, R1.AC2"`, più `--repo <nome|hub>` negli hub con `REPOS`), con claim Git, worktree, `repo:`, `depends_on:`, `level:`, `requires:`, `skills:`, `estimate:`, revisione indipendente e `finish`.
- **Adapter opzionale Walden (`SPEC_ENGINE=walden` o `new-spec --walden-feature <slug>`):** per progetti che già usano la CLI `walden` (`>= v0.10.4`), verificata dalla sonda `tools/probes/walden.sh`. Supporta `task.sh sync-walden-tasks SPEC-NNN` (import idempotente dei leaf task in task autonomi Taskflow), `new-task --walden-task <leaf-id>`, validazione in `freeze` (`walden status --json` + `walden validate --all --json`, bypass `--skip-walden-check "<motivo>"`) ed evidenze in `finish` via CLI Walden. **La CLI `walden` non viene mai installata o scaricata automaticamente e i file sotto `.walden/` non vengono mai modificati a mano.**
- **Fallback `SPEC_ENGINE=legacy`:** spec a file singolo `specs/SPEC-NNN-*.md` (o `new-spec --legacy`). I progetti esistenti privi di `SPEC_ENGINE` restano in modalità `legacy` senza migrazioni forzate; `install.sh --upgrade` mantiene `legacy` e propone l'attivazione opt-in di `sdd` (o `walden`).

## Knowledge Graph multi-repo opt-in e documentazione as-is compatta

Nei progetti hub multi-repo (`REPOS` configurato), indicizzare solo i `.md` dell'hub produce molti componenti sconnessi. Il flusso integra Graphify e la documentazione cross-repo con queste regole (dettagli in [`WORKFLOW.md`](scaffold/common/WORKFLOW.md#knowledge-graph-multi-repo-opt-in-e-documentazione-as-is-compatta)):

- **Grafi AST nei sottorepository solo opt-in (mai automatici):** la creazione dei grafi AST locali (`graphify-out/`, 0 token LLM) nei sottorepo di codice è sempre una scelta esplicita dell'utente (`init-wizard.sh`, `install.sh --upgrade`, flag `--with-subrepo-graphs` o azione dedicata nella postazione), separata dal grafo dell'hub e con `graphify-out/` nel `.gitignore` locale.
- **Esclusioni con `.graphifyignore`:** usa `.graphifyignore` nell'hub e nei sottorepo per escludere artefatti di build, archivi storici, file generati e `graphify-out/`, riducendo rumore e componenti sconnessi.
- **Documentazione as-is compatta e grafo unificato nell'hub:** ogni sottorepo ha una documentazione *as-is* compatta verificata dal codice; il grafo unificato nell'hub collega i sottorepo riducendo il consumo di token nelle lavorazioni successive.
- **Codice come fonte di verità, spec congelate intoccabili:** il codice è fonte di verità per la documentazione *as-is*, senza mai riscrivere automaticamente le specifiche approvate o congelate (eventuali divergenze vanno solo segnalate).
- **Flusso branch documentale:** gli interventi sulla documentazione *as-is* seguono sempre **`develop → develop`**, senza propagazione automatica su `release`/`master`.

## La postazione: dove vedere lo stato

```bash
bash tools/task.sh board          # riepilogo leggibile
bash tools/task.sh board --json   # gli stessi dati, per script e pagine
```

`board` fa un `git fetch` e legge spec e task **dal ramo di integrazione remoto**, non dal tuo checkout: vedi anche
le prenotazioni dei colleghi su altre macchine. Senza rete usa l'ultima versione nota e lo dichiara. Con `gh` o `glab` disponibili mostra PR e CI. Con un server Herdr raggiungibile mostra anche gli agenti locali. Un esempio reale,
da questo repository (omesse le sezioni vuote, parte dei bloccati e i *fatti*):

```text
Postazione — origin/develop (remote)
Aggiornato: 2026-12-06T08:14Z
Worker attivi: 2 su 2 (nessuno slot libero)
  decisione: merge su main — 77 commit in attesa

in_corso
  T-000-03   andrea/codex@mac   Consegna ripetibile con deliver
  T-007-01   andrea/claude@mac  README fedele allo stato, immagine e accesso alla postazione

bloccati
  T-000-04                      Referto per criterio e budget di revisione  (aspetta T-000-03)
  T-001-05                      Strati facoltativi: PR/CI e Herdr  (aspetta slot)
  T-002-04                      lane-sync e dati di divergenza  (aspetta T-002-02)
```

| Sezione | Cosa contiene |
|---|---|
| lavorabili | spec congelata, dipendenze chiuse e (in modalità agentica) uno slot worker libero |
| in_corso | prenotati: owner, ramo, se il ramo è pubblicato e quando è stato toccato |
| in_revisione / da_correggere | consegne registrate con `deliver` in attesa del referto; task con un referto negativo, con il giro di revisione |
| bloccati | con il motivo: la dipendenza aperta, la spec ancora in bozza, oppure `slot` |
| fatti | task chiusi |
| decisioni | ciò che aspetta una persona: freeze, escalation dopo due giri respinti, retrospettiva da rivedere (`SPEC-NNN`), promozione di una corsia, merge su `main` |
| attenzione | prenotazione senza commit, ramo mai pubblicato o fermo, verdetto su uno SHA superato, due task attivi sugli stessi file, corsia indietro o in conflitto; soglie in ore in `.taskflow` (`ATTN_CLAIM_HOURS`, `ATTN_PUBLISH_HOURS`, `ATTN_IDLE_HOURS`) |
| non_collegati | rami che nessun task dichiara, con la proposta: `adopt <ramo> T-…` o un task nuovo |
| altro | task con uno stato che questa versione non conosce: segnalati, non nascosti |

### Pagina web

![Pagina della postazione: in alto ramo, stato della rete e worker attivi sul limite; sei contatori (in corso, lavorabili adesso, in revisione, da correggere, bloccati, decisioni tue); sotto le colonne con i task e i loro owner, e a destra le decisioni che aspettano una persona, chi lavora e l'avanzamento di ogni spec.](docs/img/postazione.png)

La stessa postazione, in una pagina del browser che si aggiorna da sola. È in sola lettura e usa solo Python 3 con la
libreria standard: niente da installare. `board --json` espone `spec_engine` e, per ogni spec SDD o Walden, l'oggetto
`sdd` (stato fasi `requirements`/`design`/`tasks`, `ready_to_freeze` e conteggi `trace`); nella pagina web ogni spec
mostra lo stepper compatto (`Req · Des · Tasks`), il riepilogo copertura AC e il visualizzatore in sola lettura di
`requirements.md` e `design.md`.

#### Come raggiungerla

1. **Avviala** dalla cartella del progetto, dopo l'installazione:
   ```bash
   bash tools/avvia.sh
   ```
   Il comando la avvia in background, stampa l'indirizzo e apre il browser. Per tenerla in primo piano in un terminale:
   `python3 tools/board-view.py --open`.
2. **Apri** `http://127.0.0.1:4790/`. Se la porta è occupata: `--port 4791`, oppure `--port 0` per una porta libera
   qualsiasi (l'indirizzo esatto lo stampa il comando).
3. **Più progetti nella stessa pagina:** passa le cartelle, una scheda per progetto:
   ```bash
   python3 tools/board-view.py --open ../app ../backend
   ```
   Una cartella senza il flusso compare come scheda d'errore, senza fermare le altre.
4. **Aggiornamento:** `avvia.sh` usa 120 secondi di default (`--every N`, da 1 a 3600; `board-view.py` avviato da solo usa 20 s). Dalla dashboard si può mettere in pausa o cambiare l'intervallo di refresh (`?refresh=off` / `?refresh=N`); gli stessi dati in JSON sono su `/status.json`.
5. **Per fermarla:** `bash tools/avvia.sh --stop` (o `Ctrl+C` se l'hai avviata in primo piano).
6. **Da un'altra macchina** (il portatile mentre gli agenti girano sul Mac mini, per esempio): la pagina risponde solo
   su 127.0.0.1 e localhost, di proposito. Non aprirla in rete: usa un tunnel SSH dal computer da cui vuoi guardare,
   poi apri `http://127.0.0.1:4790/` lì.
   ```bash
   ssh -N -L 4790:127.0.0.1:4790 utente@macchina-con-il-progetto
   ```

### Impact Explorer 3D

Da ogni spec della postazione il link **Impact Explorer 3D** apre, in una nuova scheda e solo su richiesta, una vista in sola lettura
dell'impatto della spec: piano al freeze, stato attuale, confronto e consuntivo, con classi, configurazioni, criticità e dati mancanti dichiarati.
Si può esportare per uso interno (HTML, PNG, PDF). Non scrive nel progetto e non autorizza merge o release. Guida operativa,
consultazione in sola lettura di un progetto osservato, limiti noti e piano post-release: [`docs/impact-explorer.md`](docs/impact-explorer.md).

## Attivazione nel progetto

Da questa cartella, per un progetto nuovo:

```bash
bash install.sh --agentic --base develop --ci github /percorso/del/progetto
```

Con la squadra multi-client proposta per la tecnologia del progetto (standard, da confermare, vedi caso 6):

```bash
bash install.sh --agentic --team kmp --base develop --ci github /percorso/del/progetto
```

Variante con un solo client (`--client claude`, tutti i membri su Claude con modello calibrato per ruolo):

```bash
bash install.sh --agentic --team kmp --client claude --base develop --ci github /percorso/del/progetto
```

Per aggiornare un progetto con il flusso spec/task già installato (aggiungi `--team …` per proporre la squadra; sui
progetti privi di `SPEC_ENGINE` mantiene `legacy` con scelta opt-in per `--spec-engine sdd` o `walden`):

```bash
bash install.sh --upgrade --agentic /percorso/del/progetto
```

Nei nuovi progetti `install.sh` imposta `SPEC_ENGINE=sdd` di default (puoi passare `--spec-engine walden` o
`--spec-engine legacy`). L'installer copia gli strumenti nel progetto e abilita la modalità agentica in `.taskflow`.
Crea `CLAUDE.md` con la sezione del flusso anche senza squadra; per chi non usa Claude Code c'è `--no-claude-md`, che non crea né tocca `CLAUDE.md` mentre `AGENTS.md` riceve comunque la sezione.
`task.sh install-hooks` non sovrascrive un `core.hooksPath` già impostato altrove: stampa la riga da aggiungere al pre-commit esistente, e `--force` forza il cambio.
L'aggiornamento diventa disponibile agli altri cloni quando viene pubblicato sul ramo di integrazione.
Usa `--base` per scegliere quel ramo e `--ci gitlab` o `--ci none` quando appropriato.
La modalità richiede che gli operatori possano scrivere sul ramo di integrazione.

## Flusso del team

### Ciclo completo: avvio, task, chiusura e retrospettiva

1. **Avvio:** `bash tools/avvia.sh` apre la postazione in sola lettura su `http://127.0.0.1:4790/` (per fermarla: `bash tools/avvia.sh --stop`).
2. **Spec e task (default `SPEC_ENGINE=sdd`):** lo **specialista** prepara `requirements.md` (notazione EARS `R1.AC1` + `Acceptance check:`), `design.md` e i task atomici autonomi con `--covers`, verifica con `validate-spec` e `trace`, mentre una persona approva le fasi e congela:
   ```bash
   bash tools/task.sh new-spec "Titolo"
   bash tools/task.sh new-task SPEC-NNN "Titolo" --covers "R1.AC1, R1.AC2"
   bash tools/task.sh validate-spec SPEC-NNN
   bash tools/task.sh approve-phase SPEC-NNN requirements
   bash tools/task.sh approve-phase SPEC-NNN design
   bash tools/task.sh approve-phase SPEC-NNN tasks
   bash tools/task.sh freeze SPEC-NNN
   bash tools/task.sh trace SPEC-NNN
   ```
3. **Giro dei task:** l'**orchestratore** prenota i task pronti (`bash tools/task.sh available`) e apre una worktree per ciascuno; ogni **worker** lavora in una sessione nuova, committa e pubblica; il **revisore** (identità diversa e sessione nuova) verifica lo SHA consegnato e registra il referto; l'owner integra:
   ```bash
   bash tools/task.sh claim T-NNN-NN
   bash tools/task.sh worktree T-NNN-NN
   # nella worktree: commit sui file autorizzati, poi
   bash tools/task.sh submit T-NNN-NN
   # dal ramo base:
   bash tools/task.sh deliver T-NNN-NN <SHA> <owner> "comandi eseguiti ed esiti"
   bash tools/task.sh review T-NNN-NN --report referto.json
   bash tools/task.sh finish T-NNN-NN
   ```
   Con `submit → pause → claim → worktree` il lavoro può passare a un collega prima della chiusura.
4. **Chiusura della spec e retrospettiva automatica:** quando `finish` integra l'ultimo task della spec, questa passa a `done` (o `ready` su una corsia futura) e il flusso genera o aggiorna automaticamente la bozza in `docs/retrospettive/SPEC-NNN.md` e l'indice `docs/retrospettive/README.md`, senza comandi in più. L'operazione è idempotente e non sovrascrive una scheda già curata a mano (`bash tools/task.sh retro SPEC-NNN [--metrics]` resta disponibile per rieseguirla o leggere le metriche TSV).
5. **Revisione delle proposte in `docs/decisioni.md`:** finché una persona non conferma o scarta le proposte della bozza registrandole in `docs/decisioni.md`, la postazione mostra `retrospettiva da rivedere: SPEC-NNN` nella sezione *decisioni*. Le spec successive della stessa area partono leggendo quella retrospettiva.

### Squadra multi-client, variante a un solo client e scelta dei modelli

- **Standard (multi-client):** i preset `--team kmp|godot|web|generic` propongono una squadra multi-client (es. Claude Code e Codex) così sviluppo e revisione usano anche client diversi.
- **Variante a un solo client (`--client claude`):** per chi ha un solo abbonamento, `bash install.sh --agentic --team <stack> --client claude /percorso/progetto` genera un `team.tsv` da confermare con tutti i membri su `claude`. L'indipendenza della revisione resta invariata: revisore con identità diversa dall'owner e sessione nuova per ogni giro.
- **Scegliere i modelli per consumare meno:** riserva il modello **forte** (es. `opus`) ad analisi, scomposizione (`specialista`) e `revisore`; usa un modello **medio** (es. `sonnet`, livelli `base, forte`) per i worker generici; assegna i task meccanici con criteri chiari (`level: base`) a un worker **leggero** (es. `haiku`). Se un task `base` viene respinto in revisione, sale automaticamente a `forte`.

La [guida operativa](scaffold/common/AGENTIC.md) contiene tutti i comandi, il passaggio a metà task e i dettagli della retrospettiva. Git
conserva la coda, l'ownership, il codice e i verdetti indipendentemente dal client.

## Herdr

Da un terminale Herdr, lo script `tools/task-herdr.sh` apre un workspace e avvia l'agente scelto nel checkout del task.
Supporta `claude`, `codex`, `cursor` e `grok`; altri client si aggiungono in `tools/clients.local.sh` con `client_define`, come spiegato in [AGENTIC.md](scaffold/common/AGENTIC.md#client-aggiuntivi). Il launcher richiede `jq` e il client scelto disponibile
nell'ambiente Herdr. Lo stesso flusso Git è utilizzabile anche da una normale shell.

Avviando un ruolo, la postazione si apre prima dell'agente: con `bash tools/avvia.sh --ruolo <nome> --member <membro>`
oppure direttamente con `task-herdr.sh`, che la apre se non è già attiva (`--no-board` per saltarla).

## Verifica e licenza

Esegui `bash tests/test.sh` per collaudare il flusso con due cloni e un remoto Git locale.
Questa skill deriva da spec-task-workflow 1.2.0 e mantiene la sua [licenza MIT](LICENSE).
