# Flusso di lavoro: Spec → Freeze → Task

Regola d'oro: **nessuno sviluppa senza una spec congelata e un task prenotato da sé.**
Tutto passa da `tools/task.sh` (su Windows: Git Bash).

Con `AGENTIC=1`, segui [il flusso agentico](AGENTIC.md) per prenotazione, worktree, consegna, revisione e chiusura.

## Questionario iniziale

Per una nuova installazione agentica, dal clone che distribuisce il flusso lancia
`bash install.sh --wizard /percorso/del/progetto` (oppure `bash tools/init-wizard.sh /percorso/del/progetto`).
Il questionario imposta come default lo **Spec-Driven Development nativo** (`SPEC_ENGINE=sdd`, zero dipendenze
esterne; opzionali `--spec-engine walden` o `--spec-engine legacy`), configura repository singolo, ramo base
protetto o hub con repository fratelli, e concorda rami, CI, squadra, client e modelli per livello. Usa `--dry-run`
per vedere `.taskflow` e `team.tsv` senza scriverli; con `--answers <file>` puoi ripetere una configurazione già
discussa. Su progetti esistenti privi di `SPEC_ENGINE`, `install.sh --upgrade` mantiene `legacy` e propone
l’attivazione opt-in di `sdd` (o `walden`).
Una persona approva l’installazione e la squadra prima della scrittura; il wizard non fa commit né push.
Poi esegui `bash tools/task.sh check` nella radice del progetto prima di aprire la prima spec.

Un collega che si unisce a un progetto già configurato **non riesegue `install.sh`**: aggiorna il ramo base (`git pull`), esegue `bash tools/task.sh install-hooks` e `bash tools/task.sh check`, verifica gli eventuali percorsi dei repo fratelli in `.taskflow` (`REPOS`) e avvia `bash tools/avvia.sh`. Il prompt pronto è nel `README.md`, sezione «Per la tua AI».

## Rami
- `main` — release stabili.
- `develop` — integrazione. Qui vivono anche le prenotazioni dei task (commit di metadati).
- `task/T-NNN-NN-slug` — un ramo per task, PR verso `develop`.

### Modalità locale (più agenti nella stessa cartella)
Se `.taskflow` ha `PUSH=0` e `BRANCHES=0` (installazione con `--local`):
- `freeze`, `claim`, `finish`, `pause`, `release` fanno **solo commit locali** su `develop`: niente push automatici,
  niente pipeline a ogni prenotazione. Due operazioni contemporanee sono serializzate da `.git/taskflow.lock`:
  se due agenti prenotano lo stesso task, il secondo si ferma. **Si pusha quando si vuole.**
- Niente rami: si lavora tutti su `develop`. Il lock sui file sono i "File toccati" del task + le dipendenze.
- Ogni agente usa un suo nome owner: `export TASKFLOW_ME=claude-code` (o `codex`, `andrea`…).
- Chiudere: `task.sh finish T-NNN-NN -- file1 file2` → committa **solo** quei file (+ le spunte nel file del task) e chiude.
  Sospendere: `task.sh pause T-NNN-NN "motivo" -- file…`.
- Mai `git add -A`, `git add .`, `git commit -a`, `git stash`, `git checkout -- .`, `git reset --hard`: tocchi il lavoro dell'altro agente.

## Ciclo

```
 1. SPEC (draft, SDD)   task.sh new-spec "Titolo"
    con SPEC_ENGINE=sdd (default): crea manifest specs/SPEC-NNN-*.md +
    specs/SPEC-NNN/requirements.md (EARS: R1.AC1 + Acceptance check:) + design.md (5 sezioni)
    approvazione umana per fase: task.sh approve-phase SPEC-NNN requirements|design
 2. TASK                task.sh new-task SPEC-NNN "Titolo" [--depends T-..] [--covers "R1.AC1, R1.AC2"] [--repo <nome|hub>]
    atomici e autonomi: 1 task = 1 ramo = 1 PR, criteri verificabili (vedi «Task atomici e parallelizzabili»)
    validazione + approvazione: task.sh validate-spec SPEC-NNN [--json] ; task.sh approve-phase SPEC-NNN tasks
    → commit + push della spec in draft, revisione dei colleghi
 3. FREEZE              task.sh freeze SPEC-NNN             (push su develop)
    in SDD verifica validate-spec, fasi approvate e copertura AC (bypass: --skip-sdd-check "<motivo>")
    da qui la spec NON si modifica: hook e CI lo bloccano.
    Cambiano i requisiti? → nuova spec con `amends: SPEC-NNN`.
 4. PRENOTA             task.sh available ; task.sh claim T-NNN-NN
    push immediato su develop = lock. Se un collega l'ha preso un attimo prima,
    il push viene rifiutato e lo script si ferma: scegline un altro.
    Crea e ti sposta sul ramo task/…
 5. SVILUPPA            commit sul ramo quando vuoi (tracciabilità: task.sh trace SPEC-NNN)
 6. RILASCIA            un solo comando, da qualunque punto del ramo task:
    a) finito:   task.sh finish            (commit + push + merge su develop + push + task done)
    b) ti fermi: task.sh pause "motivo"    (salva+pusha il ramo, libera il task)
       il task torna prenotabile; chi lo riprende con `claim` ritrova il tuo ramo.
    Quando tutti i task sono done la spec passa da sola a `done` e la bozza di retrospettiva
    include il riepilogo `trace` (copertura AC → Task → Referto).
```

## Spec-Driven Development nativo (`SPEC_ENGINE=sdd`, default) e adapter Walden

In `.taskflow`, `SPEC_ENGINE` seleziona il motore delle specifiche:

- **`SPEC_ENGINE=sdd` (default per i nuovi progetti):** Spec-Driven Development nativo in puro Markdown + Git,
  senza dipendenze esterne.
  - `task.sh new-spec "Titolo"` genera il manifest `specs/SPEC-NNN-<slug>.md` (stato, politica rami, target,
    stato fasi `phase_requirements`, `phase_design`, `phase_tasks`), `specs/SPEC-NNN/requirements.md` e
    `specs/SPEC-NNN/design.md`.
  - **`requirements.md` in notazione EARS:** usa ID stabili (`R1`, `R1.AC1`, `NFR1`, `C1`), enunciati EARS
    (`The system SHALL`, `WHEN ..., the system SHALL`, `WHILE ..., the system SHALL`, `WHERE ..., the system SHALL`,
    `IF ..., THEN the system SHALL`), una riga `Acceptance check:` per ogni `R*.AC*` e la sezione *Fuori scopo*.
  - **`design.md` canonico:** 5 sezioni (*Architettura*, *Alternative considerate*, *Rischi e tradeoff*,
    *Piano di verifica*, *Copertura requisiti*).
  - **Validazione, approvazione fasi e gate di `freeze`:**
    - `task.sh validate-spec SPEC-NNN [--json] [--phase requirements|design|tasks]` verifica presenza, notazione EARS,
      `Acceptance check:`, unicità degli ID, sezioni di `design.md` e mappatura `covers:` dei task.
    - `task.sh approve-phase SPEC-NNN requirements|design|tasks` è un'operazione umana (identità persona senza `/agente`)
      che sigilla progressivamente le fasi nel manifest della spec.
    - `task.sh freeze SPEC-NNN` esegue la validazione SDD, verifica le 3 fasi approvate e che ogni `R*.AC*` sia coperto
      da almeno un task (bypass esplicito registrato nel log: `--skip-sdd-check "<motivo>"`).
  - **Tracciabilità nativa:** `task.sh trace SPEC-NNN [--json|--markdown]` produce la matrice
    `R*.AC* → Task (T-NNN-NN) → Stato & Referto di revisione`, segnalando eventuali buchi (AC scoperti, task senza
    `covers:`, AC non verificati). `task.sh brief` include automaticamente `requirements.md`, `design.md` e gli AC
    coperti dal task; `finish` sull'ultimo task include il riepilogo `trace` in `docs/retrospettive/SPEC-NNN.md`.
- **Continuità integrale dei task atomici autonomi:** in tutti i motori i task restano file autonomi
  `tasks/SPEC-NNN/T-NNN-NN-*.md` con claim Git, worktree, `repo:`, `depends_on:`, `level:`, `requires:`, `skills:`,
  `estimate:`, `covers:` (lista ID `R*.AC*` passata via `new-task --covers "R1.AC1, R1.AC2"`), revisione indipendente
  e `finish`.
- **Adapter opzionale Walden (`SPEC_ENGINE=walden` o `new-spec --walden-feature <slug>`):** per progetti che usano già
  la CLI `walden` (`>= v0.10.4`), rilevata dalla sonda `tools/probes/walden.sh` (in `PATH` o `$HOME/.local/bin/walden`).
  - `new-spec` collega/inizializza `.walden/specs/<slug>/` (`walden_feature:` + `external_spec:`);
  - `task.sh sync-walden-tasks SPEC-NNN` importa in modo idempotente i leaf task di Walden in task autonomi
    `tasks/SPEC-NNN/T-NNN-NN-*.md` preservando i campi operativi (`repo:`, `depends_on:`, `level:`, ecc.), e
    `task.sh new-task SPEC-NNN "Titolo" --walden-task <leaf-id>` permette di collegare un singolo task;
  - `freeze` valida via `walden status --json` + `walden validate --all --json` (bypass `--skip-walden-check "<motivo>"`);
  - `finish` integra evidenze e verifica via CLI Walden (`walden task complete`/`verify`/`trace`/`release check`).
  - **Vincoli di sicurezza:** la factory **non installa né scarica mai** automaticamente la CLI `walden`, e **non modifica
    mai a mano** i file sotto `.walden/` (tutto passa dalla CLI `walden`).
- **Fallback `SPEC_ENGINE=legacy`:** spec a file singolo `specs/SPEC-NNN-*.md` (usabile anche su singola spec con
  `new-spec --legacy`). Sui progetti esistenti privi di `SPEC_ENGINE` in `.taskflow` vale `legacy` per piena
  retrocompatibilità; `install.sh --upgrade` mantiene `legacy` e propone l'attivazione opt-in di `sdd` o `walden`.

## Evolutive per una versione futura

In modalità agentica, congela con `bash tools/task.sh freeze SPEC-NNN --target futura`
quando l’analisi è pronta e la versione è ancora da decidere. Per una versione
già identificata usa il suo nome come target. Dal ramo base, `available --lane futura`
mostra i task parcheggiati. Quando decidi di svilupparli, prenotazione e revisione
seguono il flusso agentico. `finish` integra il codice approvato in `lane/…` e
aggiorna lo stato dei task su `develop`. Chiusi tutti i task, la spec è `ready`.

Quando la versione è decisa, l’orchestratore esegue
`bash tools/task.sh lane-sync SPEC-NNN` dal ramo base aggiornato. Se il merge
segnala conflitti, risolvili sulla corsia e ripeti il controllo. Una persona
abilitata esegue `bash tools/task.sh promote SPEC-NNN --into develop` (oppure
`--into release/<versione>`). Con tutti i task chiusi e la corsia allineata,
il comando integra l’intera evolutiva in un merge e registra la spec come
`done` con target `corrente`. La promozione verso un ramo `release/…` lascia
il codice su quel ramo e aggiorna in `develop` lo stato della spec.

## Task atomici e parallelizzabili
Un task piccolo si prenota, si sviluppa e si rivede in fretta, e non blocca i colleghi.
- **Dimensione**: 1–2 file applicativi logici per task, con effort breve (≤ 10–15 minuti dove possibile).
  Se servono più file o più tempo, spezza il lavoro in più task.
- **File disgiunti**: progetta i task di una spec in modo che gli elenchi di "File toccati" non si sovrappongano,
  così colleghi e agenti lavorano in parallelo senza conflitti. Se due task devono toccare lo stesso file,
  dichiara la dipendenza con `--depends` e integrali in sequenza.
- **Test in file dedicati**: metti i test nuovi in un file proprio (es. `tests/test-<tema>.sh`) invece di
  accodarli sempre alla stessa suite monolitica: è il punto in cui i task paralleli confliggono più spesso.

## Stati
| Spec | significato | Task | significato |
|---|---|---|---|
| `draft` | in scrittura, modificabile | `todo` | libero |
| `frozen` | congelata, task prenotabili | `in-progress` | prenotato (owner, branch, claimed_at) |
| `done` | tutti i task chiusi | `suspended` | lasciato a metà, libero, il ramo esiste |
| | | `done` | chiuso |

Il blocco `## Log` di ogni task tiene la storia di claim / sospensioni / chiusure.

## Tre configurazioni: dove vive lo stato e dove si integra il codice

Il default non cambia. Le altre due si attivano solo in `.taskflow` (SPEC-015).

### 1. Mono-repo (default)
Stato e codice sullo stesso repo; `claim`, `deliver` e `finish` fanno push su `develop`.
```
BASE_BRANCH=develop
REMOTE=origin
BRANCH_PREFIX=task/
PUSH=1
BRANCHES=1
AGENTIC=1
```

### 2. Ramo base protetto (solo PR approvate)
`develop` accetta soltanto pull request. Lo stato del flusso (claim, consegne, referti, chiusure) va su un ramo
separato, `STATE_BRANCH`, che nessuna protezione blocca; il codice arriva su `develop` con una PR aperta da `finish`.
Installazione: `bash install.sh --agentic --state-branch taskflow/state --finish-mode pr --base develop /percorso`.
```
BASE_BRANCH=develop
STATE_BRANCH=taskflow/state
FINISH_MODE=pr
PUSH=1
BRANCHES=1
AGENTIC=1
```
- `STATE_BRANCH` deve essere diverso dal ramo base (evita `main`, `master`, `lane/`). Il primo comando di stato lo crea
  dal ramo base; finché non esiste `check` lo segnala.
- `finish` non pusha su `develop`: pubblica il ramo `integra/…` con lo SHA approvato e apre la PR via `gh`/`glab`.
  Senza `gh`/`glab` stampa l'URL da aprire a mano. Il task passa a `integrating` con il link della PR.
- PR unita → `task.sh sync` (o `board`/`block-check`) porta il task a `done` sul ramo di stato.
  PR chiusa senza merge → il task torna `in-review` con una decisione in postazione.
- Il merge della PR resta una decisione umana o della CI del progetto.

### 3. Hub con repository fratelli
Spec, task, referti e postazione stanno in un repo hub; il codice sta in uno o più repo fratelli.
```
BASE_BRANCH=develop
AGENTIC=1
REPOS="mobile=../app-mobile web=git@github.com:org/web.git"
BASE_BRANCH_mobile=main
FINISH_MODE_mobile=pr
FINISH_MODE_web=pr
```
- `REPOS` è `nome=percorso-o-URL`; il nome ha lettere, cifre e `_`, e non può essere `hub`. Richiede `AGENTIC=1`.
- Ogni task dichiara `repo: <nome>` nel front matter. Una spec con `repo: hub` indica che i suoi task senza `repo:`
  sono dell'hub. In un hub, un task senza `repo:` è segnalato da `check`.
- `new-task SPEC-NNN "Titolo" --repo <nome|hub>` scrive `repo:` alla creazione. Senza `--repo` il repository è dedotto
  se `REPOS` ne dichiara uno solo o se la spec è `repo: hub` (il task resta dell'hub, nessun campo); con più
  repository `new-task` si ferma con un errore che li elenca, prima di creare file o commit. `--repo` senza `REPOS`
  è un errore. Con `--walden-task` vale la stessa regola e un `repo:` già presente non viene sovrascritto.
- `BASE_BRANCH_<nome>` e `FINISH_MODE_<nome>` valgono per quel repo; senza, valgono `BASE_BRANCH` e `FINISH_MODE`.
- `worktree` apre il checkout del repo del task (clone locale se manca); `submit`, `deliver`, `review` e `finish`
  operano su rami e SHA di quel repo. Dallo stesso fratello si lancia sempre `tools/task.sh` dell'hub.
- `list`, `board` e `board --json` hanno la colonna/campo `repo`.
- Le configurazioni si combinano: un hub con `STATE_BRANCH` e `FINISH_MODE=pr`.

## Knowledge Graph multi-repo opt-in e documentazione as-is compatta

Nei progetti hub multi-repo (`REPOS` configurato), eseguire Graphify solo sui `.md` dell'hub produce grafi frammentati con molti componenti sconnessi. Per una navigazione cross-repo efficace a consumo minimo di token:

- **Scelta esplicita opt-in (mai automatica):** la generazione dei **grafi AST locali** (`graphify-out/`, 0 token LLM) nei sottorepository di codice avviene solo su richiesta esplicita dell'utente — via prompt interattivo in `init-wizard.sh` o `install.sh --upgrade`, flag non interattivo `--with-subrepo-graphs`, oppure azione dedicata nella dashboard (`board-view.py`). I repo remoti non ancora clonati localmente vengono saltati con avviso; `graphify-out/` va mantenuto nel `.gitignore` locale per non sporcare il checkout.
- **Filtro con `.graphifyignore`:** sia nell'hub sia nei sottorepository usa `.graphifyignore` per escludere artefatti di build, archivi storici, file generati e `graphify-out/`, riducendo rumore e componenti sconnessi.
- **Documentazione as-is compatta verificata dal codice e grafo unificato nell'hub:** mantieni nell'hub una documentazione *as-is* compatta per ogni sottorepository, verificata direttamente dal codice sorgente (architettura, moduli, interfacce, dipendenze). Il grafo unificato nell'hub collega questi documenti ai sottorepo e riduce il consumo di token nelle lavorazioni successive.
- **Regole di verità:** il codice del sottorepository è fonte di verità per la documentazione *as-is*. L'aggiornamento documentale **non riscrive mai automaticamente le specifiche approvate o congelate**: eventuali divergenze tra codice e spec approvate/congelate vanno solo segnalate (per aprire eventualmente una nuova spec con `amends:`).
- **Flusso branch per l'intervento documentale:** l'aggiornamento della documentazione *as-is* segue sempre il flusso **`develop → develop`**, senza propagazione automatica su `release`/`master`.

## Comandi utili
```bash
tools/task.sh install-hooks                              # una volta per clone: attiva il pre-commit
tools/task.sh validate-spec SPEC-NNN [--json]            # valida requirements.md (EARS), design.md e covers:
tools/task.sh approve-phase SPEC-NNN requirements|design|tasks  # approvazione umana fase SDD
tools/task.sh trace SPEC-NNN [--json|--markdown]         # matrice AC → Task → Stato & Referto
tools/task.sh sync-walden-tasks SPEC-NNN                 # (opzionale) sincronizza leaf task da Walden
tools/task.sh list [stato]                               # panoramica
tools/task.sh mine                                       # i miei task in corso
tools/task.sh check                                      # validazioni (le fa anche la CI)
```

## Regole
- Non modificare a mano `status/owner/claimed_at/branch`: usa lo script.
- Non lavorare su un task che `list` mostra in-progress di un altro. `--force` solo se concordato (es. collega assente).
- Un task tocca solo i file elencati in "File toccati"; se serve altro, parlane o apri un task nuovo.
- Task atomici: 1–2 file applicativi logici, ≤ 10–15 minuti, file disgiunti dai task paralleli, test nuovi in file dedicati.
- Ogni commit sul ramo: `T-NNN-NN: descrizione`.
