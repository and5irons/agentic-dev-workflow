# Flusso di lavoro: Spec → Freeze → Task

Regola d'oro: **nessuno sviluppa senza una spec congelata e un task prenotato da sé.**
Tutto passa da `tools/task.sh` (su Windows: Git Bash).

Con `AGENTIC=1`, segui [il flusso agentico](AGENTIC.md) per prenotazione, worktree, consegna, revisione e chiusura.

## Questionario iniziale

Per una nuova installazione agentica, dal clone che distribuisce il flusso lancia
`bash install.sh --wizard /percorso/del/progetto` (oppure `bash tools/init-wizard.sh /percorso/del/progetto`).
Il questionario configura repository singolo, ramo base protetto o hub con repository fratelli,
e concorda rami, CI, squadra, client e modelli per livello. Usa `--dry-run` per vedere `.taskflow`
e `team.tsv` senza scriverli; con `--answers <file>` puoi ripetere una configurazione già discussa.
Una persona approva l’installazione e la squadra prima della scrittura; il wizard non fa commit né push.
Poi esegui `bash tools/task.sh check` nella radice del progetto prima di aprire la prima spec.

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
 1. SPEC (draft)        task.sh new-spec "Titolo"           → specs/SPEC-NNN-*.md
    compila: requisito funzionale · struttura · impatto sul codice · fuori scopo
 2. TASK                task.sh new-task SPEC-NNN "Titolo" [--depends T-..]
    atomici: 1 task = 1 ramo = 1 PR, criteri di accettazione verificabili (vedi «Task atomici e parallelizzabili»)
    → commit + push della spec in draft, revisione dei colleghi
 3. FREEZE              task.sh freeze SPEC-NNN             (push su develop)
    da qui la spec NON si modifica: hook e CI lo bloccano.
    Cambiano i requisiti? → nuova spec con `amends: SPEC-NNN`.
 4. PRENOTA             task.sh available ; task.sh claim T-NNN-NN
    push immediato su develop = lock. Se un collega l'ha preso un attimo prima,
    il push viene rifiutato e lo script si ferma: scegline un altro.
    Crea e ti sposta sul ramo task/…
 5. SVILUPPA            commit sul ramo quando vuoi
 6. RILASCIA            un solo comando, da qualunque punto del ramo task:
    a) finito:   task.sh finish            (commit + push + merge su develop + push + task done)
    b) ti fermi: task.sh pause "motivo"    (salva+pusha il ramo, libera il task)
       il task torna prenotabile; chi lo riprende con `claim` ritrova il tuo ramo.
    Quando tutti i task sono done la spec passa da sola a `done`.
```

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

## Comandi utili
```bash
tools/task.sh install-hooks     # una volta per clone: attiva il pre-commit
tools/task.sh list [stato]      # panoramica
tools/task.sh mine              # i miei task in corso
tools/task.sh check             # validazioni (le fa anche la CI)
```

## Regole
- Non modificare a mano `status/owner/claimed_at/branch`: usa lo script.
- Non lavorare su un task che `list` mostra in-progress di un altro. `--force` solo se concordato (es. collega assente).
- Un task tocca solo i file elencati in "File toccati"; se serve altro, parlane o apri un task nuovo.
- Task atomici: 1–2 file applicativi logici, ≤ 10–15 minuti, file disgiunti dai task paralleli, test nuovi in file dedicati.
- Ogni commit sul ramo: `T-NNN-NN: descrizione`.
