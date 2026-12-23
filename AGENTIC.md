# Flusso agentico con collaboratori remoti

Per una nuova installazione, usa `install.sh --agentic`. Per un progetto già configurato,
usa `install.sh --update --agentic`. Commit e push dell'aggiornamento sul ramo di integrazione
lo rendono disponibile agli altri cloni. La modalità richiede `PUSH=1`, `BRANCHES=1` e
l'accesso Git in scrittura al ramo di integrazione per chi prenota, registra i verdetti o integra.

Un collega che si unisce a un progetto già configurato non riesegue `install.sh`: aggiorna il ramo base
(`git pull`), esegue `bash tools/task.sh install-hooks` e `bash tools/task.sh check`, verifica gli eventuali
percorsi dei repo fratelli in `.taskflow` (`REPOS`) e avvia `bash tools/avvia.sh`; poi decide se aggiungere il proprio
membro in `team.tsv` prima di congelare o prenotare.

## Riprendere da Git

Apri il repository al ramo di integrazione e allinea il clone quando lavori con un
remoto. Il file del task sul ramo di integrazione registra owner, ramo, stato,
`delivered_commit`, `approved_commit`, `review_round`, referto e log.
`TASKFLOW_ME` identifica l’operatore. I permessi si assegnano nel remoto Git
o tramite la separazione fra checkout di controllo e checkout di lavoro.

| Ruolo | Da leggere all’avvio | Risultato da lasciare |
|---|---|---|
| Specialista | `AGENTS.md`, `.taskflow`, spec pertinenti in `specs/`, `docs/decisioni.md` e, per un’evolutiva, `docs/retrospettive/README.md` e le schede collegate | Con `SPEC_ENGINE=sdd` (default): `specs/SPEC-NNN/requirements.md` (notazione EARS `R1.AC1` + `Acceptance check:`), `specs/SPEC-NNN/design.md` (5 sezioni), task atomici autonomi in `tasks/SPEC-NNN/T-NNN-NN-*.md` con `covers:` e criteri osservabili; verifica con `task.sh validate-spec SPEC-NNN [--json]` e `task.sh trace SPEC-NNN`. Prima del freeze collega ogni lezione pertinente a un criterio, al piano di test o a una decisione, citando la scheda e la sua evidenza. |
| Orchestratore | `bash tools/task.sh available`, `list` e `list in-review`, file dei task sotto `tasks/`, referti sotto `reviews/<task>/` e decisioni versionate | Ricostruisci dipendenze, prenotazioni, consegne e giri consumati. Prepara il brief, registra consegna e referto sul ramo base e integra lo SHA approvato. |
| Worker | Brief, spec congelata, file del task e worktree assegnata; gate preliminare obbligatorio di fattibilità build/test nell’ambiente corrente | Commit sul ramo del task, SHA completo pubblicato, esito delle prove mirate e verifiche rinviate al blocco (oppure segnalazione immediata del blocco se build/test non sono eseguibili). |
| Revisore | Brief, spec congelata, file del task, diff e worktree separata allo SHA consegnato | Referto JSON per criterio con evidenze indipendenti. Il profilo `agents/reviewer.md` nel sorgente della skill descrive la sequenza di verifica. |

Un progetto appena installato non ha `docs/decisioni.md` né `docs/retrospettive/`:
se mancano, saltali, non crearli di tua iniziativa e registra l’assenza nel brief
dell’evolutiva. Li crea una persona, o `bash tools/task.sh retro SPEC-NNN`
quando prepara la prima retrospettiva.
Se un progetto nuovo è ancora privo di retrospettive, registralo nel brief
dell’evolutiva. L’approvazione delle fasi SDD (`task.sh approve-phase SPEC-NNN requirements|design|tasks`,
che richiede un’identità persona senza `/agente`), il freeze (con eventuale bypass
`--skip-sdd-check "<motivo>"`), la decisione su un giro oltre il budget, la verifica
manuale con autorizzazione a merge/push quando è attivo `REQUIRE_HUMAN_TEST=1`
e il merge su `main` spettano a una persona abilitata. Un profilo di ruolo descrive
responsabilità e contesto tecnico. L’autorità deriva dai permessi operativi.

## Brief portabile fra client

Usa questo formato in testo semplice. Nel passaggio tra client, copia lo stesso
brief e apri il checkout indicato. I percorsi nella tabella dei ruoli e nel brief
sono relativi alla radice del progetto, quindi ogni macchina può risolverli dal
proprio clone. Quando cambia lo SHA, lo stato o il prossimo passo, ricostruisci
il brief leggendo il repository e il registro del task.

```text
Ruolo e profilo:
Repository e ramo d’integrazione:
Identità TASKFLOW_ME:
Membro assegnato da team.tsv (se usato):
Client scelto:
Modello richiesto (se esplicito):
Spec congelata e decisioni rilevanti:
Task, dipendenze e file autorizzati:
Ramo e checkout assegnato (percorso nel clone o della worktree):
SHA completo di partenza per il worker:
SHA completo della base per il diff e SHA consegnato per il revisore:
Giro atteso e referti precedenti (per una revisione):
Specifica esterna collegata (external_spec / external_id di spec e task, se presenti):
Criteri (ID, comportamento atteso, evidenza richiesta):
Verifiche del task (criterio, comando, ambiente, risultato atteso):
Verifiche di blocco (ID del task dedicato, comando o pipeline, stato):
Retrospettive pertinenti (scheda e criterio, prova o decisione aggiornata):
Esito del passaggio e prossimo passo:
```

L’orchestratore può compilare file, criteri, ramo e collegamento con
`bash tools/task.sh brief T-NNN-NN [worker|revisore]`.
In modalità `SPEC_ENGINE=sdd`, `brief` include automaticamente i percorsi
`specs/SPEC-NNN/requirements.md` e `specs/SPEC-NNN/design.md`, gli AC dichiarati
in `covers:` con testo EARS e `Acceptance check:` e i comandi di verifica.

Per prove di blocco non assegnate scrivi «nessuna verifica di blocco assegnata».
Se la spec indica una prova di blocco senza un task identificato, chiedi
all’orchestratore di indicarne l’ID prima di considerare la prova delegata.
Il worker esegue le prove mirate, il revisore le replica e l’orchestratore
accoda le prove ampie sul blocco integrato. Un check obbligatorio di blocco
fallito o mancante resta aperto per il gate verso `main`.

Scegli client e modello separatamente per ogni ruolo. Per esempio, apri Codex
o Claude Code nella stessa worktree assegnata e incolla lo stesso brief,
senza importare le chat. Se ometti il modello, usa il default del client.
Se il modello esplicito manca, chiedi una scelta prima dell’avvio. Nel report
del ruolo indica il modello effettivo quando il client lo comunica. Per il
worker va nella nota di consegna, per il revisore in `evidence` di un criterio
del referto. Quando il dato manca, scrivi «modello effettivo non disponibile».

## Preparare la retrospettiva del giro

Quando una spec si chiude (`finish` dell’ultimo task: stato `done`, oppure
`ready` su una corsia futura), il flusso genera automaticamente la bozza
in `docs/retrospettive/SPEC-NNN.md` (includendo il riepilogo di tracciabilità
`task.sh trace SPEC-NNN` per le spec SDD) e aggiorna l’indice
`docs/retrospettive/README.md`, senza comandi in più. L’operazione è
idempotente e non sovrascrive una scheda già rivista a mano. Finché una
persona non conferma o scarta le proposte registrandole in
`docs/decisioni.md`, la postazione mostra `retrospettiva da rivedere: SPEC-NNN`
tra le *decisioni*.

Puoi comunque eseguire `bash tools/task.sh retro SPEC-NNN` a mano per
rigenerare la bozza, `--metrics` per leggere i tempi in TSV e
`--pilot <file TSV>` per aggiungere le misure del client.
La bozza cita i preflight falliti, le categorie di revisione e i passi
manuali ripetuti. In ogni rilievo del referto, il revisore aggiunge
`categoria=nome` al campo `evidence`. La stessa categoria aiuta a
raggruppare descrizioni diverse dello stesso problema. Registra i passi
manuali con `manuale=nome` nel log o nelle note del task. I candidati propongono prima il riuso di risorse pertinenti.
Registra una decisione in `docs/decisioni.md` (se il file manca, crealo con un
titolo e una riga di spiegazione) citando il riferimento
riportato nella bozza. Per conservare una scheda curata a mano rimuovi il
commento iniziale che la identifica come bozza generata.

### Squadra multi-client, variante a un solo client e modelli

I preset `--team kmp|godot|web|generic` configurano una squadra multi-client
come standard. Chi usa un solo abbonamento può installare la variante
`bash /percorso/agentic-dev-workflow/install.sh --agentic --team <stack> --client claude /percorso/progetto`:
tutti i membri usano `claude` con modello calibrato per ruolo (forte per
specialista e revisore, medio `base, forte` per i worker, leggero solo `base`
per i task meccanici), così i modelli più costosi si riservano ad analisi,
scomposizione e revisione. Anche con un solo client, il revisore usa sempre
un’identità distinta dall’owner e una sessione nuova per ogni giro.

## Eseguire una verifica condivisa

Lo specialista assegna un task di verifica con `block_profile:` e le dipendenze
del blocco. Quando `task.sh available` lo mostra come lavorabile, l’orchestratore
esegue `task.sh block-check T-NNN-NN --env <ambiente> -- <comando>` dal ramo base.
Il comando registra l’esito sul task e può riusare una prova valida con gli
stessi input. Prima del merge umano verso `main`, esegui lo stesso comando
con `--status` per ogni verifica di blocco obbligatoria.

## Un task dall’apertura alla revisione

1. Dal checkout pulito del ramo base, l’orchestratore usa l’identità del writer
   per `bash tools/task.sh claim <task>` e
   `bash tools/task.sh worktree <task>` apre `../<repo>.worktrees/<task>`.
   Per usare un’altra cartella, passa il percorso dopo l’ID. Fornisce al worker il brief
   con SHA di partenza e file autorizzati. **Avvia sempre il worker (e successivamente il
   revisore) come subagente asincrono (`subagent` con `async: true` / `pi-subagents`)
   oppure tramite sessione Herdr dedicata (`tools/task-herdr.sh`)**: la finestra di
   conversazione principale deve restare **sempre libera** per dare riscontro immediato
   all’utente senza finire in coda. Per ogni task apre una sessione nuova.
2. Nella worktree, **prima di scrivere codice o consumare token**, il worker esegue
   il **check iniziale unico (front-load di permessi e verifiche)**: verifica
   `preflight`/`requires`, che build e suite di test richieste siano effettivamente
   eseguibili nell’ambiente corrente, la policy dei rami / `REQUIRE_HUMAN_TEST` ed
   eventuali ambiguità bloccanti della spec. Se manca la toolchain, un permesso o un
   prerequisito bloccante (es. Xcode non aggiornato), si ferma subito all’inizio e
   raccoglie in un colpo solo ciò che serve senza modificare file.
   **Autonomia fino al termine (post-claim)**: una volta che la spec è congelata e
   il check iniziale del task è superato, il flusso procede **in piena autonomia senza
   chiedere conferme intermedie all’utente** su implementazione, esecuzione test,
   commit dei file autorizzati, `bash tools/task.sh submit <task>`, `deliver`,
   revisione indipendente, eventuali giri di correzione su `changes-requested`
   (entro il budget giri) e `finish` (quando `REQUIRE_HUMAN_TEST=0`). Le uniche
   interruzioni ammesse durante il task sono: blocco tecnico/toolchain non risolvibile,
   ambiguità reale di requisito, esaurimento del budget di revisione
   (`authorize-review`) oppure il gate umano finale (`REQUIRE_HUMAN_TEST=1`).
   Restituisce SHA completo e nota. I metadati in `specs/`, `tasks/` e
   `.taskflow` si gestiscono dal ramo di integrazione.
3. Dal ramo base l’orchestratore registra la consegna e libera lo slot del worker.

   ```bash
   bash tools/task.sh deliver <task> <SHA> <owner> "Comandi eseguiti ed esiti"
   ```

4. L’orchestratore prepara una nuova sessione di revisione in un checkout separato
   allo SHA esatto e dà al revisore un’identità distinta dall’owner. Il revisore
   consulta spec, criteri e diff dalla base indicata, leggendo per intero i file
   modificati e ispezionando tutti gli helper, classi base ed extension chiamati
   anche sulle righe non toccate dal diff. Riesegue le prove pertinenti
   in uno spazio di verifica temporaneo con il sorgente in sola lettura.
   Restituisce il referto, indicando per ogni criterio `passato`, `fallito` o
   `non verificabile`, con comando ed esito, evidenza osservata o motivo del blocco;
   sui criteri UI dichiara esplicitamente se la verifica è stata solo statica/build
   oppure eseguita anche a runtime.
   Usa gli ID esistenti, oppure `AC-1`, `AC-2` e così via nell’ordine dei criteri
   per i task storici privi di ID. Usa lo schema `review-report.schema.json`
   nel progetto installato oppure `scaffold/common/review-report.schema.json`
   nel repository della skill. Il referto contiene `task`, `round`, `sha`, `reviewer`,
   `criteria` (con `id`, `outcome`, `evidence`), l’array opzionale `quality_findings`
   (oggetti con `severity` in `blocking|advisory`, `category` in
   `qualita|complessita|duplicazione|dead-code|architettura`, `location` `file[:righe]`
   ed `evidence`) e `verdict`.
   **Gate di qualità del codice**: sul perimetro del diff verifica sempre
   (1) proporzionalità e semplicità (niente flag mutabili sparsi, stati/coroutine
   ridondanti o astrazioni inutili), (2) nessuna duplicazione introdotta,
   (3) nessun dead code, (4) coerenza del modello di stato e dell’architettura
   locale (unica fonte di verità, niente mix reattivo/imperativo incoerente).
   Usa `severity: "blocking"` solo per rilievi concreti introdotti dal diff del task
   e `severity: "advisory"` per suggerimenti opzionali o debito preesistente fuori
   scope (mai bloccare su codice non toccato dal task).
   Usa `approve` solo se tutti i criteri sono `passato` **e** non esistono
   `quality_findings` con `severity: "blocking"`; altrimenti usa `changes`
   (anche quando tutti gli `AC-*` funzionali sono `passato` ma esiste almeno un
   rilievo di qualità `blocking`).
5. L’orchestratore importa il referto dal ramo base con
   `bash tools/task.sh review <task> --report <file-json>`.
   Se il task è `changes-requested`, una correzione richiede un nuovo `claim`
   e una nuova consegna. A budget esaurito, serve una decisione umana da
   registrare con `authorize-review <task> "decisione"`.
6. **Separazione tra deliver + review (agente) e verifica manuale + merge/push (umano)**:
   con `REQUIRE_HUMAN_TEST=1` in `.taskflow`, l’agente si ferma dopo
   *deliver + review* (consegna, revisione indipendente e registrazione del referto
   approvato). La **verifica manuale** e l’**autorizzazione a merge/push** spettano
   all’umano: prima dell’integrazione, una persona verifica il risultato e registra
   la conferma sul commit approvato con
   `bash tools/task.sh confirm-test <task> [nota]` (o dal pulsante dedicato in
   postazione). Solo dopo questa conferma — oppure quando `REQUIRE_HUMAN_TEST=0` —
   l’orchestratore integra sul ramo base con `bash tools/task.sh finish <task>`,
   con l’identità dell’owner richiesta dal comando. Il bypass
   `bash tools/task.sh finish <task> --skip-human-test "<motivo>"` è consentito
   **solo su istruzione esplicita dell’utente** e viene registrato nel log del task.
   Se la punta del ramo è cambiata dopo l’approvazione, prepara una nuova consegna
   e revisione (e una nuova conferma del test manuale se richiesta).
   A integrazione riuscita, `finish` rimuove la worktree locale del task se è
   pulita e accessibile. Se contiene modifiche o file locali, stampa il percorso
   e la conserva. Esegui `git worktree prune` solo dalla macchina che vede
   i percorsi effettivi delle worktree.
   Le prove di blocco si eseguono sul codice integrato secondo gli ID del brief.

## Passaggio di consegne

Il worker si ferma dopo aver fatto commit e `submit` dalla worktree. L'owner esegue
`bash tools/task.sh pause T-000-01 "verificato X, resta Y"` dal ramo base. Il collega
esegue `claim` e `worktree` dal suo clone e riparte dal ramo pubblicato. Il nuovo claim
azzera il verdetto precedente. Lavorare contemporaneamente è previsto su task indipendenti,
con una sola sessione che scrive per ramo.

## Avvio diretto e Herdr

Salva il brief portabile in un file di testo. Usa il checkout assegnato e la
stessa identità operativa su entrambi i percorsi. Dal ramo base usa
`task.sh who-can T-NNN-NN --mine` per scegliere un membro compatibile.
Il worker o revisore usa la propria identità e indica il nome della riga
nel `team.tsv` confermato del checkout.

```bash
TASKFLOW_ME=andrea/codex@mac bash tools/task-herdr.sh \
  /percorso/assoluto/T-000-01 worker-t00001 --member sviluppatore \
  --brief /percorso/brief.txt --direct
```

Nel repository che distribuisce la skill, usa il launcher in `scaffold/common/tools/task-herdr.sh`.
Nei progetti installati è disponibile il percorso dell’esempio.

Da un terminale gestito da Herdr usa lo stesso comando senza `--direct`.
Il launcher legge client e modello dal membro scelto e li scrive in testa al
brief insieme al nome del membro. Il valore `default` conserva il default del
client. Herdr crea un workspace nel checkout e inoltra lo stesso brief dopo
il rilevamento dell’agente. Herdr e `jq` servono solo in questa modalità.

In un IDE apri lo stesso checkout, incolla il brief e imposta client e
modello dalla stessa riga della squadra. Senza `team.tsv` puoi passare il client
in posizione dopo il nome della sessione e usare `--model` per sceglierlo.
Il launcher supporta `codex`, `claude`, `cursor` e `grok`.
Se avvio o invio falliscono in Herdr, usa il riferimento al pane mostrato
dall’errore per leggere l’output nativo del client. Un modello esplicito
rifiutato richiede una nuova scelta. Controlla se il client è ancora attivo
prima di riprovare, e riusa checkout e brief dalla prenotazione corrente.

L’avvio usa un checkout esistente. `blocked` e `done` in Herdr indicano lo stato
del client. Usa `bash tools/task.sh list` e il file del task sul ramo
d’integrazione per ricostruire prenotazione, consegna e verdetto. Un retry
dell’avvio continua dalla prenotazione esistente.

Per verificare i parametri senza credenziali usa `bash tests/test-herdr.sh`
dal repository della skill. Nel pilota con un terminale Herdr registra
`herdr --version`, i client disponibili nel `PATH` e l’esito di
`herdr agent list` e `herdr agent get <nome>` dopo ciascun avvio. Se il
rilevamento differisce fra client, registra lo stato e l’evidenza del pane.
La [guida ai comandi](https://herdr.dev/tui/docs/cli-reference/) descrive
avvio, rilevamento ed errori del socket.

## Tre configurazioni: mono-repo, ramo protetto e hub con fratelli

Con `AGENTIC=1`, `.taskflow` sceglie dove vive lo stato del flusso e come si integra il codice (SPEC-015):

1. **Mono-repo (default):** stato e codice sullo stesso repo; `claim`, `deliver`, `review` e `finish` scrivono su `BASE_BRANCH` (`develop`).
2. **Ramo base protetto (`STATE_BRANCH` + `FINISH_MODE=pr`):** se `develop` accetta solo PR approvate, lo stato del flusso vive su `STATE_BRANCH` (es. `taskflow/state`, creato al primo comando di stato) e `finish` pubblica il ramo `integra/<ID>`, apre la PR via `gh`/`glab` e porta il task in `integrating`. A PR unita, `bash tools/task.sh sync` (o `board`/`block-check`) chiude il task in `done` sul ramo di stato e rimuove la worktree.
   ```bash
   # .taskflow (ramo base protetto)
   BASE_BRANCH=develop
   STATE_BRANCH=taskflow/state
   FINISH_MODE=pr
   PUSH=1
   BRANCHES=1
   AGENTIC=1
   ```
3. **Hub con repository fratelli (`REPOS`):** spec, task, referti e postazione stanno nell'hub; il codice sta nei repo dichiarati in `REPOS`. Ogni task dichiara `repo: <nome>` (`new-task --repo <nome|hub>` lo scrive alla creazione; una spec con `repo: hub` vale per i task dell'hub); `worktree` apre il checkout del fratello e dalla worktree si invoca sempre `tools/task.sh` dell'hub. Per integrare su `main`/`master` occorre `FINISH_MODE_<nome>=pr`.
   ```bash
   # .taskflow (hub + fratelli)
   BASE_BRANCH=develop
   AGENTIC=1
   REPOS="mobile=../app-mobile web=git@github.com:org/web.git"
   BASE_BRANCH_mobile=main
   FINISH_MODE_mobile=pr
   ```

Vedi anche la guida in [`WORKFLOW.md`](WORKFLOW.md#tre-configurazioni-dove-vive-lo-stato-e-dove-si-integra-il-codice) e il [collaudo reale](docs/collaudi/SPEC-015.md) nel repository della skill.

## Adottare il flusso in un progetto esistente

Il default non cambia: ogni adattamento è una riga o un file esplicito, e `bash tools/task.sh check` lo controlla.
Gli esempi sono stati eseguiti su un progetto di prova con `install.sh` di questa versione. `install.sh` sta nel repo
del flusso, non nel progetto: nei comandi sotto `/percorso/agentic-dev-workflow/install.sh` è il suo percorso, e il
progetto da adottare è la cartella corrente (`.`).

### Hook già configurati

`install.sh` legge `core.hooksPath` prima di cambiarlo. Se è vuoto o già `tools/hooks`, lo imposta. Se punta altrove
(`.githooks`, Husky, Lefthook…) non lo tocca e stampa la riga da aggiungere al pre-commit esistente:

```bash
bash /percorso/agentic-dev-workflow/install.sh --ci none .
# ⚠ core.hooksPath è già ".githooks": non lo cambio, per non disattivare i hook esistenti.
#   Aggiungi questa riga al pre-commit già in uso in .githooks:
#     bash tools/hooks/pre-commit || exit $?
#   Oppure rilancia con --hooks-path tools/hooks per forzare il cambio.
```

Per forzare il cambio, con una scelta esplicita: `bash /percorso/agentic-dev-workflow/install.sh --hooks-path tools/hooks .`.
Il percorso degli hook sta in `git config core.hooksPath`, non in `.taskflow`.

### Convenzioni dei rami

In `.taskflow` la riga `BRANCH_TEMPLATE` decide il nome del ramo al claim. Segnaposto: `{prefix}`, `{id}`, `{slug}`,
`{spec}`, `{date}`. Il default è `{prefix}{id}-{slug}`. Il template deve contenere `{id}` o `{slug}`, altrimenti `check`
lo rifiuta.

```bash
# .taskflow
BRANCH_TEMPLATE='feat/{id}-{slug}'
```

Con questa riga, `bash tools/task.sh claim T-000-01` crea `feat/T-000-01-checkout-carta`. Il task ritrova il suo ramo dal
campo `branch:` del file del task, non dal nome del ramo.

Il ramo di release si sceglie con l'installer, che lo scrive nella CI:
`bash /percorso/agentic-dev-workflow/install.sh --ci github --release-branch master .` fa partire la CI su
`[develop, master]`. Senza l'opzione, il nome viene da `origin/HEAD`, poi da `main` o `master` se esistono.

### Client aggiuntivi

I client noti sono `claude`, `codex`, `cursor` e `grok`, nella mappa `tools/clients.sh`. Un client del progetto va in
`tools/clients.local.sh`, che `install.sh --update` non tocca mai. Ogni voce ha nome, comando, flag del modello, modo del
prompt (oggi solo `arg`) e, facoltativo, un comando di ripiego:

```bash
# tools/clients.local.sh
client_define aider aider-cli --model arg
```

L'esempio usa `aider-cli` come comando fittizio: sostituiscilo con il comando reale del client. Poi il nome va in `team.tsv`
nella colonna `client` della riga del membro, oppure si passa come agente:

```bash
bash tools/task-herdr.sh "$PWD" revisore --member revisore --brief brief.txt --direct
bash tools/avvia.sh --ruolo revisore --agente aider --direct --brief brief.txt
```

`task.sh check` rifiuta un client assente dalla mappa e indica dove aggiungerlo. `-` o vuoto significa nessun client agente.
Il launcher passa il nome del client a Herdr con `--kind`: Herdr deve riconoscerlo. Prova prima con `--direct`.
Il profilo di ruolo non viene generato dal launcher. Per Claude Code e Codex i profili stanno in `.claude/agents/` e
`.codex/agents/`, se lo stack li installa; per un altro client va scritto nel formato di quel client.

### Motore delle specifiche (`SPEC_ENGINE=sdd|walden|legacy`) e adapter Walden

- **Default nuovi progetti (`SPEC_ENGINE=sdd`):** Spec-Driven Development nativo in puro Markdown + Git, senza
  dipendenze esterne. `new-spec` crea il manifest `specs/SPEC-NNN-<slug>.md`, `specs/SPEC-NNN/requirements.md`
  (notazione EARS con ID `R1.AC1` e `Acceptance check:`) e `specs/SPEC-NNN/design.md`. I task restano integralmente
  **task atomici autonomi** (`tasks/SPEC-NNN/T-NNN-NN-*.md` con `--covers "R1.AC1, R1.AC2"`, claim Git, worktree,
  revisione indipendente e `finish`). Prima del freeze si esegue `task.sh validate-spec SPEC-NNN [--json]` e una
  persona approva le fasi con `task.sh approve-phase SPEC-NNN requirements|design|tasks`; `freeze` verifica
  validazione, fasi approvate e copertura AC (bypass `--skip-sdd-check "<motivo>"`). La matrice completa è sempre
  leggibile con `task.sh trace SPEC-NNN [--json|--markdown]`.
- **Adapter opzionale Walden (`SPEC_ENGINE=walden` o `new-spec --walden-feature <slug>`):** per chi usa già la CLI
  `walden` (`>= v0.10.4`), rilevata dalla sonda `tools/probes/walden.sh`. `new-spec` collega `.walden/specs/<slug>/`,
  `task.sh sync-walden-tasks SPEC-NNN` importa in modo idempotente i leaf task di Walden in task autonomi Taskflow
  (oppure `new-task --walden-task <leaf-id>`), `freeze` valida via `walden status --json` + `walden validate --all --json`
  (`--skip-walden-check "<motivo>"`), e `finish` aggiorna/verifica le evidenze tramite CLI Walden. La CLI `walden`
  **non viene mai installata o scaricata automaticamente** e i file sotto `.walden/` **non vanno mai modificati a mano**.
- **Fallback `SPEC_ENGINE=legacy`:** progetti esistenti privi di `SPEC_ENGINE` restano in modalità `legacy` senza
  migrazioni forzate; `install.sh --upgrade` mantiene `legacy` e propone l’attivazione opt-in di `sdd` (o `walden`).

### Spec esterne collegate

Spec e task accettano due campi facoltativi nel front matter, `external_spec` (percorso o URL della fonte) ed
`external_id`. Li scrivi nella spec del flusso e nel task del flusso, non nella fonte esterna: il flusso non copia né
modifica la fonte. Esempio nella spec `SPEC-000` e nel task `T-000-01`, con un ID proprio per il task:

```yaml
# specs/SPEC-000-pagamenti.md
external_spec: .walden/specs/pagamenti.md
external_id: WAL-12

# tasks/SPEC-000/T-000-01-checkout-carta.md
external_id: WAL-12-b
```

Il brief mostra i collegamenti della spec e del task:

```bash
bash tools/task.sh brief T-000-01 worker
# Specifica esterna della spec: WAL-12 .walden/specs/pagamenti.md
# Specifica esterna del task: WAL-12-b
```

### CLAUDE.md

Con `--no-claude-md`, `install.sh` non crea né modifica `CLAUDE.md`, per chi non usa Claude Code. Un `AGENTS.md` esistente
riceve comunque la sezione del flusso, una sola volta: `bash /percorso/agentic-dev-workflow/install.sh --no-claude-md .`.

### Verifica dell'adozione

```bash
bash tools/task.sh check    # validazioni, anche team.tsv e BRANCH_TEMPLATE
bash tools/task.sh mine     # i tuoi task in corso
```
