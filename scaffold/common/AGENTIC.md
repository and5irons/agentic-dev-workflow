# Flusso agentico con collaboratori remoti

Per una nuova installazione, usa `install.sh --agentic`. Per un progetto già configurato,
usa `install.sh --update --agentic`. Commit e push dell'aggiornamento sul ramo di integrazione
lo rendono disponibile agli altri cloni. La modalità richiede `PUSH=1`, `BRANCHES=1` e
l'accesso Git in scrittura al ramo di integrazione per chi prenota, registra i verdetti o integra.

## Ruoli e contesto

| Ruolo | Input e responsabilità |
|---|---|
| Specialista | Regole del progetto, architettura e decisioni versionate. Redige spec, task, criteri osservabili e comandi di verifica. Riusa un profilo di dominio, per esempio `mobile-dev` su KMP. |
| Orchestratore | Spec, dipendenze, prenotazioni e log su Git. Coordina task indipendenti, assegna worktree e chiama il revisore. Ricostruisce la coda da Git dopo un cambio di client. |
| Worker | Sessione nuova per un task, con spec, file, criteri e worktree. Committa le modifiche, esegue le verifiche e consegna lo SHA con l'esito. |
| Revisore | Sessione nuova per ogni verdetto. Legge spec, criteri e diff dello SHA, ripete le verifiche rilevanti e registra l'esito con un'identità distinta dall'owner. |

Il contesto che deve sopravvivere a una sessione va nei file del progetto, nel log del task
o nel messaggio del commit. Per un passaggio sono sufficienti ID, ramo, SHA, esito delle verifiche
e prossimo passo. Chi cambia solo client mantiene il proprio `TASKFLOW_ME` e riapre il task
in una nuova sessione dopo aver fermato lo scrittore precedente. Usa valori distinti per owner
e revisore. `TASKFLOW_ME` è un'etichetta del flusso. I permessi sono quelli del remoto Git.

## Un task dall'apertura alla revisione

Usa un clone per persona. Tieni il checkout del ramo base pulito per gestire i metadati.
In ciascun esempio sostituisci ID, identità, SHA e percorso del task.

1. Dal checkout del ramo base, l'owner prenota e crea la worktree.

   ```bash
   export TASKFLOW_ME=andrea
   bash tools/task.sh claim T-000-01
   bash tools/task.sh worktree T-000-01 /percorso/assoluto/T-000-01
   ```

2. Nella worktree, il worker committa i file del task e pubblica il commit con
   `bash tools/task.sh submit T-000-01`. Il checkout deve essere pulito. Conserva nelle
   note di consegna i comandi e gli esiti reali delle verifiche. Spec, file dei task e
   `.taskflow` si gestiscono dal ramo base.
3. Il revisore recupera il ramo pubblicato e verifica lo SHA consegnato, anche da un altro clone.
   Può usare una worktree separata a quello SHA per eseguire le prove. Dal proprio checkout
   del ramo base registra il verdetto. Usa `changes` con i rilievi se servono correzioni.

   ```bash
   TASKFLOW_ME=giulia bash tools/task.sh review T-000-01 "SHA_COMPLETO" approve "RF-1 verificato, ./gradlew :feature:check superato"
   ```

4. L'owner esegue `bash tools/task.sh finish T-000-01` dal checkout del ramo base.
   Il comando integra lo SHA approvato e pubblica il codice e lo stato `done` insieme.
   Se lo SHA sul ramo è cambiato, serve una nuova revisione. Il ramo del task resta disponibile
   per consultare i commit. La revisione registra le prove dichiarate dal revisore.
   I controlli sull'intero ramo integrato vanno eseguiti dalla CI o secondo le regole del progetto.

## Passaggio di consegne

Il worker si ferma dopo aver fatto commit e `submit` dalla worktree. L'owner esegue
`bash tools/task.sh pause T-000-01 "verificato X, resta Y"` dal ramo base. Il collega
esegue `claim` e `worktree` dal suo clone e riparte dal ramo pubblicato. Il nuovo claim
azzera il verdetto precedente. Lavorare contemporaneamente è previsto su task indipendenti,
con una sola sessione che scrive per ramo.

## Herdr

Herdr è facoltativo. Da un terminale Herdr puoi aprire una sessione nuova per il worker o il
revisore. Il launcher richiede Herdr e `jq` e passa `TASKFLOW_ME` alla sessione, se impostato.

```bash
TASKFLOW_ME=andrea bash tools/task-herdr.sh /percorso/assoluto/T-000-01 worker-t00001 claude \
  "Lavora su T-000-01. Leggi la spec e AGENTIC.md, poi consegna lo SHA con submit."
```

Il revisore può lanciare `codex` con un proprio `TASKFLOW_ME`, un checkout separato e
un prompt che includa lo SHA da verificare. Chiudi il pane dopo consegna o verdetto.
Per vedere una worktree raggruppata sotto il clone principale puoi anche usare
`herdr worktree open --cwd /percorso/del/clone --path /percorso/assoluto/T-000-01`
e avviare l'agente nel pane. La [skill ufficiale](https://herdr.dev/tui/docs/agent-skill/)
spiega come osservare e gestire le sessioni. Git conserva prenotazioni, codice e verdetti. Lo stato di un pane
indica la disponibilità dell'agente durante il lavoro. Un collega con il solo accesso Git può
usare la stessa procedura dal suo terminale.

Un progetto con ramo base protetto che accetta solo PR richiede un adattamento. Questa modalità
scrive sul ramo di integrazione per prenotazioni, verdetti e chiusure.
