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
