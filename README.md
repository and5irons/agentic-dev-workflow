# Agentic Dev Workflow

Skill autonoma per coordinare sviluppo umano e agentico su un repository Git condiviso. Ogni task ha una worktree, ogni consegna uno SHA e ogni revisione una sessione nuova. Puoi usare Claude Code per sviluppare, Codex per revisionare e lasciare che un collega lavori da un altro clone con Cursor o con il suo editor.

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
