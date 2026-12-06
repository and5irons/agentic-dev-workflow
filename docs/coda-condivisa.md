# Coda condivisa via Git

Il ramo `develop` del repository privato [agentic-dev-workflow](https://github.com/and5irons/agentic-dev-workflow/tree/develop)
contiene SPEC-000, task e prenotazioni. Ogni collaboratore lavora con il proprio clone e
usa `TASKFLOW_ME` per identificarsi nel registro del task. I cambi di stato diventano
visibili agli altri dopo la pubblicazione su `develop`.

Per leggere la coda da un clone su `develop`:

```bash
git pull --ff-only origin develop
bash tools/task.sh list
```

Il pannello di monitoraggio legge solo la ref remota `origin/develop` dopo il fetch.
Può essere lasciato aperto senza cambiare checkout e senza avviare un agente.
Ogni collaboratore può usare il client che preferisce. Per consultare la coda
basta l'accesso in lettura al repository. Per prenotare e pubblicare lavoro
servono i permessi Git previsti per il ruolo.

Il bootstrap usa i comandi agentici disponibili nella versione 0.1.0.
La SPEC resta in bozza fino al freeze umano. Le modifiche al codice, gli
stati di revisione e le regole di integrazione del pilota seguono SPEC-000.
