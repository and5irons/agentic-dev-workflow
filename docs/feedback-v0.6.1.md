# Feedback operativi su v0.6.1

Raccolta dei feedback emersi dall'uso sul campo della versione `v0.6.1` di `agentic-dev-workflow`, da valutare per le prossime release.

---

## 1. Gate di test manuale umano prima di `finish` / push

### Problema osservato
Con `AGENTIC=1` e `FINISH_MODE=merge`, dopo una revisione approvata l'agente può eseguire `finish` (merge + push sui rami condivisi) basandosi solo su build e test automatici/statici. Su modifiche UI o integrazioni che richiedono verifica a runtime su dispositivo o ambiente reale, questo può far finire un crash sui rami condivisi prima che un umano abbia provato la modifica.

### Comportamento desiderato
- **Default sicuro / opt-in configurabile in `.taskflow`**, es. `REQUIRE_HUMAN_TEST=1` (o policy dedicata):
  - Dopo `deliver` e `review` con verdetto `approve`, il task non passa a `finish` in autonomia, ma si ferma in attesa di conferma umana (es. stato `awaiting-manual-test` o flag sul task).
  - Il comando `task.sh finish` rifiuta l'integrazione finché un umano non ha registrato l'esito del test manuale (da CLI, es. `task.sh confirm-test T-NNN-NN`, oppure tramite pulsante dedicato nella dashboard con `--allow-freeze`).
  - L'esecuzione di test/integrazione da parte dell'agente o il bypass del gate è consentito **solo su istruzione esplicita dell'utente** (es. flag dedicato registrato nel log del task).
- Separare chiaramente nei template `AGENTIC.md` / `AGENTS.md` la responsabilità di *deliver + review* (agente) dalla responsabilità di *verifica manuale + autorizzazione al merge/push* (umano).

---

## 2. Profili agente e review: verifica helper/extension e stato runtime su modifiche UI

### Problema osservato
Durante la code review di modifiche UI (font, Dynamic Type, layout, lifecycle), il revisore tende a concentrarsi sulle sole righe modificate nel diff senza ispezionare i metodi helper/extension o le classi base chiamate nelle righe invariate dello stesso file. Se un helper preesistente applica un'operazione incompatibile con la nuova modifica (es. doppio scaling di font o doppio binding), il bug passa inosservato a compile-time e genera crash a runtime.

### Comportamento desiderato
- Aggiornare i template dei profili agente (`reviewer` / `worker` in `agents/` e `scaffold/`):
  - Obbligo di leggere i file modificati per intero e ispezionare **tutti gli helper, classi base ed extension** chiamati nello stesso file, anche sulle righe non toccate dal diff.
  - Nel referto di revisione (o nelle evidenze dei criteri UI), dichiarare esplicitamente se la verifica è stata solo statica/build oppure eseguita anche a runtime.

---

## 3. `task.sh adopt` su repository fratelli (modalità hub multi-repo)

### Problema osservato
Quando un task dichiara `repo: <nome>` (repo fratello in `REPOS`) ed è prenotato con `--no-branch`, il comando `task.sh adopt <ramo> T-NNN-NN` verifica l'esistenza del ramo sul repository dell'hub invece che sul repository fratello configurato in `REPOS`, fallendo anche quando il ramo è già stato pubblicato sul remoto del repo fratello.

### Comportamento desiderato
- In `cmd_adopt`, risolvere `repo` dal task file e, se valorizzato, eseguire `git ls-remote` / `git rev-parse` nel checkout del repo fratello (analogamente a quanto già fatto in `worktree`, `submit` e `finish`).

---

## 4. Gestione lock stantio (`.git/taskflow.lock`) e porta occupata in `avvia.sh`

### Problema osservato
- Se un'esecuzione precedente di `task.sh` si interrompe bruscamente (es. timeout o terminazione), `.git/taskflow.lock` resta appeso bloccando tutti i comandi successivi con errore generico, senza distinguere un processo attivo da un lock orfano.
- In `avvia.sh`, se la porta di default (`4790`) è occupata da un processo `board-view.py` avviato da un checkout non più esistente o spostato, l'avvio fallisce rimandando al file di log senza indicare quale PID/checkout occupa la porta.

### Comportamento desiderato
- Salvare il PID nel lock di `task.sh` (o verificare se il proprietario è ancora vivo) per rilevare e segnalare/ripulire in modo sicuro i lock orfani.
- In `avvia.sh`, in caso di `Address already in use`, mostrare un messaggio diagnostico chiaro con la porta occupata e il suggerimento di `--port <N>` o la verifica del processo esistente.

---

## 5. `task.sh finish` + `sync_base` con `git pull --rebase` su repo con tracking non standard

### Problema osservato
In alcuni casi `task.sh finish` integra correttamente il commit approvato sul repo fratello e lo pusha, ma il successivo `sync_base` sull'hub fallisce con `fatal: Cannot rebase onto multiple branches` (lasciando il task ancora aperto anche se il merge sul repo fratello è già avvenuto, e obbligando a rieseguire `finish --verify`).

### Comportamento desiderato
- Usare `git fetch "$REMOTE" "$branch"` + `git rebase "$REMOTE/$branch"` (o `--ff-only`) esplicito invece di `git pull --rebase` generico, evitando ambiguità dovute alla configurazione locale dei branch o di IDE esterni (es. chiavi `vscode-merge-base`).
