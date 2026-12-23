---
name: agentic-dev-workflow
description: Imposta o usa il flusso Spec → Freeze → Task con prenotazione via Git. Supporta team remoti, orchestrazione di agenti con worktree, passaggi di consegne e revisione indipendente del commit.
---

# Agentic Dev Workflow

Regola: nessuno sviluppa senza **spec congelata** e **task prenotato da sé**. Il lock è un commit pushato
sul ramo di integrazione: se due colleghi prenotano insieme, il secondo push è rifiutato e lo script si ferma.
Gira su macOS (bash 3.2), Linux, Windows (Git Bash). Il motore è `scaffold/common/tools/task.sh` in questa skill;
la documentazione per gli umani è nel `README.md` e, una volta installata, in `WORKFLOW.md` del progetto.

## Modalità A — Inizializzare un progetto

1. Ispeziona il repo: `git remote -v`, `git branch -a`. Ramo di integrazione = `develop` se esiste, altrimenti
   chiedi (o `main`). Hosting GitHub → `--ci github`, GitLab → `--ci gitlab`.
2. Esegui l'installer **dalla cartella di questa skill**, sul progetto:
   `bash <cartella-skill>/install.sh --agentic --stack godot|generic --base <ramo> --ci github|gitlab|none [--spec-engine sdd|walden|legacy] <progetto>`
   (`--spec-engine sdd` è il **default** per i nuovi progetti: Spec-Driven Development nativo in puro Markdown + Git, zero dipendenze esterne; `walden` attiva l'adapter opzionale se la CLI è già presente; `legacy` usa spec a file singolo)
   (`--local` se più agenti lavorano nella stessa cartella dello stesso PC: niente push automatici né rami)
   (`--agentic` per worktree separate e revisione del commit prima di integrare)
   (stack `godot`: `.gdignore`, `.godot/` in `.gitignore`, template e regole Godot; `generic` per il resto).
   Se la skill non ha i file su disco, clona il repo della skill e usa il suo `install.sh`.
3. Adatta: nei template e in `CLAUDE.md` sostituisci gli esempi con i moduli/path e le piattaforme del progetto
   (per Android/KMP: moduli Gradle invece di scene/nodi).
4. Crea `SPEC-000` di bootstrap con i task reali del setup (build/export, CI, branding) usando
   `new-spec` / `new-task`, poi compila i contenuti.
5. Verifica: `bash tools/task.sh check` → `list`. Collauda, se puoi, con un remoto bare e due cloni.
6. Non committare né pushare senza che l'utente lo chieda. Se `.github/workflows/` non è scrivibile, metti il
   file in `tools/ci/` e di' all'utente di spostarlo. Aggiornare un progetto già installato: `install.sh --upgrade`
   (o `--update`; su progetti privi di `SPEC_ENGINE` mantiene `legacy` e propone l'attivazione opt-in di `sdd` o `walden`).

## Modalità B — Lavorare nel flusso

Per progetti con `AGENTIC=1` in `.taskflow`, usa la modalità C per prenotazione, consegna e chiusura.

- **Spec (default `SPEC_ENGINE=sdd`)**: `tools/task.sh new-spec "Titolo"` crea il manifest `specs/SPEC-NNN-*.md`,
  `specs/SPEC-NNN/requirements.md` (notazione EARS: `R1.AC1` + `Acceptance check:`, *Fuori scopo*) e
  `specs/SPEC-NNN/design.md` (5 sezioni canoniche). Valida con `tools/task.sh validate-spec SPEC-NNN [--json]` e
  sigilla ogni fase (operazione umana) con `tools/task.sh approve-phase SPEC-NNN requirements|design|tasks`.
  In `SPEC_ENGINE=legacy` (o `new-spec --legacy`) la spec resta un singolo file `specs/SPEC-NNN-*.md`. Prima del
  freeze committa e pusha.
- **Task atomici autonomi**: `new-task SPEC-NNN "Titolo" [--depends T-..,T-..] [--covers "R1.AC1, R1.AC2"] [--repo <nome|hub>]` (`--repo` serve negli hub con `REPOS` di più repository).
  1 task = 1 file autonomo `tasks/SPEC-NNN/T-NNN-NN-*.md` = 1 ramo = 1 PR, ≤ 1 giorno, "File toccati" precisi,
  criteri verificabili, claim/worktree/review/finish invariati. Due task sullo stesso file → dipendenza esplicita o accorpali.
- **Freeze e tracciabilità**: `freeze SPEC-NNN` in SDD verifica `validate-spec`, le 3 fasi approvate e la copertura
  di ogni `R*.AC*` (bypass registrato: `--skip-sdd-check "<motivo>"`). Dopo il freeze la spec non si tocca (hook + CI):
  cambio requisiti = nuova spec `amends:`. La matrice `R*.AC* → Task → Stato & Referto` si consulta con
  `tools/task.sh trace SPEC-NNN [--json|--markdown]`.
- **Adapter opzionale Walden (`SPEC_ENGINE=walden` o `new-spec --walden-feature <slug>`)**: sonda
  `tools/probes/walden.sh` (`walden >= v0.10.4`), import idempotente dei leaf task con `sync-walden-tasks SPEC-NNN`
  (o `new-task --walden-task <leaf-id>`), `freeze` via CLI Walden (`--skip-walden-check "<motivo>"`) ed evidenze in
  `finish`. Non installare o scaricare **mai** la CLI automaticamente e non modificare **mai** a mano i file in `.walden/`.
- **Prenotare**: `available` → `claim T-NNN-NN` (solo su conferma dell'utente; da `develop`).
- **Chiudere**: `finish` dal ramo del task — commit, push, merge su develop, push, task `done`. Un solo comando.
- **Sospendere**: `pause "motivo"` — salva e pusha il ramo, libera il task; chi lo riprende con `claim` lo ritrova.
- `finish`/`pause` su un task non tuo si fermano prima di toccare develop; `--force` solo se l'utente dice che è concordato.
- **Modalità locale** (`.taskflow` con `PUSH=0 BRANCHES=0`, installer `--local`): più agenti nella stessa cartella.
  Lock = commit locale serializzato da `.git/taskflow.lock`, niente push né rami; usa sempre il tuo
  `TASKFLOW_ME=<nome-agente>`; chiudi con `finish T-NNN-NN -- <solo i tuoi file>`; mai `git add -A`/`stash`/`reset --hard`;
  non pushare (lo fa l'utente quando vuole). Su zsh elenca i file per esteso: `F="a b"; git add $F` non si spezza.
- Mai modificare a mano `status/owner/claimed_at/branch` o il blocco `## Log`.
- Prima di `finish`: spunta nel file del task solo i criteri davvero verificati, gli altri restano aperti con una nota.

## Modalità C — Orchestrare agenti e collaboratori remoti

Riprendi il ruolo assegnato usando la guida [AGENTIC.md](scaffold/common/AGENTIC.md),
installata anche nella radice del progetto. Contiene le fonti versionate per ricostruire
il contesto e il brief portabile (`task.sh brief T-NNN-NN [worker|revisore]`, che in
`SPEC_ENGINE=sdd` include automaticamente `requirements.md`, `design.md` e gli AC `covers:`)
con criteri, checkout, SHA, prove del task, prove di blocco e scelta di client e modello.
Per un’evolutiva lo specialista parte dall’indice delle retrospettive, struttura la spec
nel flusso SDD a 3 fasi (`requirements → design → tasks`, validata con `validate-spec` e
approvata per fase da una persona con `approve-phase`) e collega le lezioni pertinenti al
nuovo lavoro; alla chiusura dell’ultimo task `finish` include il riepilogo `trace` nella
bozza di retrospettiva.

Il worker pubblica con `submit` dalla worktree. L’orchestratore delega **sempre**
worker, revisori e analisi a **subagenti asincroni** (`subagent` con `async: true` /
`pi-subagents`) o a una sessione **Herdr** (`tools/task-herdr.sh`), mantenendo la
finestra di conversazione principale sempre libera per eventuali riscontri immediati
dell’utente senza finire in coda. Registra con `deliver` lo SHA consegnato, prepara una
sessione nuova per il revisore e importa il referto per criterio. Per il revisore usa
anche il profilo [reviewer](agents/reviewer.md).
Quando lo SHA è approvato l’orchestratore integra sul ramo base con `finish <id>`.

## Problemi comuni

| Errore | Causa e rimedio |
|---|---|
| `Push rifiutato … (n/3)` | Normale: qualcuno ha pushato prima. Lo script riallinea da solo; se fallisce 3 volte, `git pull --rebase` su develop e riprova. |
| `Conflitto nel merge con develop` (in `finish`) | Sul ramo del task: `git merge develop`, risolvi, committa, rilancia `finish`. |
| `Operazione da fare su 'develop'` | `claim`/`freeze`/`release` vanno lanciati da develop: committa sul ramo, `git switch develop`. |
| `File nuovi non committati in specs/ o tasks/` | Committa e pusha spec e task in draft prima di `freeze` o `claim`. |
| `X: unbound variable` su macOS | Bash 3.2: una variabile seguita da un carattere non ASCII (es. `$br…`). Usa sempre `${br}`. |
| `.lock` sotto `.git` dopo un errore | Un git interrotto: se nessun git è in corso, togli il file `.lock` indicato. |
| Hook non scatta | Ogni clone: `bash tools/task.sh install-hooks`. |
| `Un'altra operazione task.sh è in corso` | Modalità locale: l'altro agente sta prenotando/chiudendo. Riprova; se è rimasto appeso, `rmdir .git/taskflow.lock`. |

Test della skill: `bash tests/test.sh` (remoto locale, due colleghi, corsa sul claim).
