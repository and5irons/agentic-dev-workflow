# Agentic Dev Workflow

Skill autonoma per coordinare sviluppo umano e agentico su un repository Git condiviso. Ogni task ha una worktree, ogni consegna uno SHA e ogni revisione una sessione nuova. Puoi usare Claude Code per sviluppare, Codex per revisionare e lasciare che un collega lavori da un altro clone con Cursor o con il suo editor.

## Per la tua AI

Incolla questo prompt in Claude Code, Codex o Cursor, aperto nella cartella del tuo progetto.
L'AI controlla gli strumenti, clona questo repository, esamina il progetto **senza modificarlo** e ti propone come installare il flusso; installa solo dopo il tuo OK.
Non installa programmi di sistema, non fa commit né push, non congela spec, non avvia agenti e non prenota task: quelle decisioni restano tue.

```text
Installa e avvia nel mio progetto il flusso Agentic Dev Workflow (spec → freeze → task, con revisione indipendente e prenotazione via Git).

1. Controlla che git e bash funzionino; segnala se ci sono anche python3, gh o glab, herdr. Se manca git o bash, fermati e dimmelo: non installare nulla da solo.
2. Clona https://github.com/and5irons/agentic-dev-workflow in ~/agentic-dev-workflow (se esiste già, aggiornalo con git pull). Leggi README.md, WORKFLOW.md e AGENTIC.md.
3. Esamina il mio progetto senza cambiare nulla: remoto e hosting (GitHub o GitLab), ramo di integrazione (develop se esiste), tecnologia. Proponimi: modalità (classica, locale per più agenti nella stessa cartella, o agentica con worktree e revisione), ramo base, CI, stack (godot o generic), e il comando install.sh esatto. Aspetta il mio OK.
4. Dopo l'OK esegui l'installer dalla cartella clonata sul mio progetto. Poi bash tools/task.sh install-hooks e bash tools/task.sh check. Non fare commit né push senza che io lo chieda.
5. Prepara con me SPEC-000 di avvio con tools/task.sh new-spec e new-task: obiettivo, requisiti osservabili, task atomici con i file toccati e criteri verificabili. Lasciala in draft: il freeze lo faccio io.
6. Non avviare agenti e non prenotare task. Chiudi con: cosa hai installato, la modalità scelta, cosa manca, e i comandi per partire (bash tools/task.sh board, available, claim, worktree).
```

Repository: [github.com/and5irons/agentic-dev-workflow](https://github.com/and5irons/agentic-dev-workflow) (pubblico).
Servono `git` 2.23 o successivo (per `git switch`) e `bash`, anche la 3.2 di macOS; su Windows Git Bash. `python3` serve solo per alcuni strumenti facoltativi, `gh` o `glab` e Herdr sono facoltativi.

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
- **Comandi:** dal ramo base `claim T-000-01` e `worktree T-000-01 ../T-000-01`; nella worktree commit e `submit T-000-01`; il revisore, con un'altra identità, `review T-000-01 <SHA> approve|changes "prove"`; l'owner `finish T-000-01` integra solo lo SHA approvato.
- **Nella postazione:** *in corso* con ramo e stato di pubblicazione; in `task.sh list` la consegna mostra l'approvazione. *In arrivo:* il limite di worker attivi (`MAX_WORKERS`, T-000-02) e lo stato *in revisione* alla consegna, che libera lo slot (T-000-03).

### 4. Colleghi su macchine diverse

- **Quando:** tu e un collega (o i vostri agenti) lavorate da computer diversi sullo stesso repository.
- **Installazione:** come nei casi 1 o 3; ogni clone esegue una volta `bash tools/task.sh install-hooks`.
- **Comandi:** ogni prenotazione è un push sul ramo di integrazione: se due persone prenotano lo stesso task, vince la prima. Per passare un task a metà: `submit` dalla worktree, `pause T-000-01 "cosa resta"` dal ramo base, poi il collega `claim` e `worktree` e riparte dallo stesso SHA.
- **Nella postazione:** ognuno vede gli stessi task e gli stessi owner, perché lo stato viene dal remoto. Gli owner sono nel formato `persona/agente@macchina` (es. `andrea/claude@mac`, da `TASKFLOW_PERSON`, `TASKFLOW_AGENT` e `TASKFLOW_MACHINE`, oppure tutto insieme con `TASKFLOW_ME`); i commit di soli metadati portano `[skip ci]`, così prenotazioni e verdetti non fanno partire la CI.

### 5. Un'evolutiva per una versione futura — *in arrivo* (SPEC-002)

- **Quando:** un'evolutiva va analizzata (ed eventualmente sviluppata) adesso, ma non deve entrare nel `develop` corrente: andrà in una versione non ancora decisa.
- **Come funzionerà:** la spec ha `target: futura`; al freeze ottiene un ramo di corsia `lane/SPEC-NNN-…`, dove si integrano i suoi task. I suoi task non compaiono nei lavorabili di default (`available --lane futura` per vederli). `lane-sync` porta dentro `develop`; `promote` (gate umano) integra la corsia in blocco quando la versione è decisa.

### 6. Un task che richiede un ambiente particolare — *in arrivo* (SPEC-003)

- **Quando:** il task ha bisogno di un emulatore Android, di Xcode, di Godot… e non vuoi che un agente consumi token su un lavoro che non può finire.
- **Come funzionerà:** lo specialista scrive nel task `requires: android-emulator, jdk17`; `worktree` esegue le sonde e non parte se manca qualcosa, indicando chi nella squadra ha quella capacità. La squadra (`team.tsv`: ruolo, profilo, client, modello, skill) si sceglie per tecnologia all'installazione e va confermata da una persona. A fine giro `task.sh retro` misura il tempo sprecato e propone di riusare o creare skill e agenti.

## La postazione: dove vedere lo stato

```bash
bash tools/task.sh board          # riepilogo leggibile
bash tools/task.sh board --json   # gli stessi dati, per script e pagine
```

`board` fa un `git fetch` e legge spec e task **dal ramo di integrazione remoto**, non dal tuo checkout: vedi anche
le prenotazioni dei colleghi su altre macchine. Senza rete usa l'ultima versione nota e lo dichiara. Un esempio reale,
da questo repository:

```text
Postazione — origin/develop (remote)
Aggiornato: 2026-12-06T02:09Z
Worker attivi: 4 su 2 (nessuno slot libero)
  decisione: merge su main — 14 commit in attesa

in_corso
  T-000-02   andrea/codex@mac   Worktree locali, prenotazione e cap dei worker
  T-001-04   andrea/claude@mac  Pagina locale board-view.py
  T-001-06   andrea/claude@mac  Owner persona/agente@macchina e commit di metadati senza CI
  T-005-01   andrea/claude@mac  Casi d'uso e postazione nel README
```

| Sezione | Cosa contiene |
|---|---|
| lavorabili | spec congelata, dipendenze chiuse e (in modalità agentica) uno slot worker libero |
| in_corso | prenotati: owner, ramo, se il ramo è pubblicato e quando è stato toccato |
| in_revisione / da_correggere | consegne in attesa di verdetto o con rilievi, con il giro di revisione |
| bloccati | con il motivo: la dipendenza aperta, la spec ancora in bozza, oppure `slot` |
| decisioni | ciò che aspetta una persona: freeze, escalation dopo due giri respinti, promozione di una corsia, merge su `main` |
| altro | task con uno stato che questa versione non conosce: segnalati, non nascosti |

### Pagina web

```bash
python3 tools/board-view.py --open                      # questo progetto, apre il browser
python3 tools/board-view.py --every 10 ../app ../backend   # più progetti nella stessa pagina
```

Apre `http://127.0.0.1:4790/` (`--port` per cambiarla, `--port 0` per una porta libera qualsiasi). La pagina mostra,
per ogni progetto: ramo e stato della rete (online o ultima versione nota), worker attivi sul limite, i contatori e le
colonne *in corso*, *lavorabili adesso*, *in revisione*, *da correggere*, *bloccati* con il motivo, e le *decisioni
tue* (freeze, escalation, promozione di corsia, merge su `main`). È in sola lettura e si aggiorna da sola ogni 20
secondi (`--every`, da 1 a 3600); lo stesso contenuto in JSON è su `/status.json`. Risponde solo da questa macchina
(127.0.0.1 o localhost) e usa solo Python 3 con la libreria standard: niente da installare. Una cartella senza il
flusso compare come scheda d'errore, senza fermare le altre.

## Attivazione nel progetto

Da questa cartella, per un progetto nuovo:

```bash
bash install.sh --agentic --base develop --ci github /percorso/del/progetto
```

Per aggiornare un progetto con il flusso spec/task già installato:

```bash
bash install.sh --update --agentic /percorso/del/progetto
```

L'installer copia gli strumenti nel progetto e abilita la modalità agentica in `.taskflow`.
L'aggiornamento diventa disponibile agli altri cloni quando viene pubblicato sul ramo di integrazione.
Usa `--base` per scegliere quel ramo e `--ci gitlab` o `--ci none` quando appropriato.
La modalità richiede che gli operatori possano scrivere sul ramo di integrazione.

## Flusso del team

1. Lo **specialista** prepara la spec e i task con criteri verificabili.
2. L'**orchestratore** prenota i task pronti e prepara una worktree per ciascuno.
3. Ogni **worker** parte in una sessione nuova, committa il lavoro e lo pubblica con `submit`.
4. Il **revisore** legge i requisiti e il diff dello SHA, ripete le verifiche pertinenti e registra il verdetto.
5. Il responsabile integra il commit approvato. Con `submit → pause → claim → worktree` può passare il lavoro a un collega prima della chiusura.

La [guida operativa](scaffold/common/AGENTIC.md) contiene i comandi e il passaggio a metà task. Git
conserva la coda, l'ownership, il codice e i verdetti indipendentemente dal client.

## Herdr

Da un terminale Herdr, lo script `tools/task-herdr.sh` apre un workspace e avvia l'agente scelto nel checkout del task.
Supporta `claude`, `codex`, `cursor` e `grok`. Il launcher richiede `jq` e il client scelto disponibile
nell'ambiente Herdr. Lo stesso flusso Git è utilizzabile anche da una normale shell.

## Verifica e licenza

Esegui `bash tests/test.sh` per collaudare il flusso con due cloni e un remoto Git locale.
Questa skill deriva da spec-task-workflow 1.2.0 e mantiene la sua [licenza MIT](LICENSE).
