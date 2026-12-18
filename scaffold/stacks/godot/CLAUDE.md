# Istruzioni per agenti AI (Claude Code, ecc.)

Progetto Godot 4, GDScript, renderer `gl_compatibility`, target Web + Android + iOS.
Il flusso è in `WORKFLOW.md` ed è vincolante anche per te.
Con `AGENTIC=1` in `.taskflow`, segui le istruzioni di `AGENTIC.md` per il tuo ruolo.
**Regola obbligatoria (subagenti asincroni):** per ogni task preso in carico (implementazione, revisione o analisi) fai partire **sempre** un nuovo **subagente asincrono** (`async: true` / `pi-subagents`) oppure una sessione dedicata **Herdr** (`tools/task-herdr.sh`) nella worktree del task. La finestra di conversazione principale deve rimanere **sempre libera** così che eventuali riscontri immediati dell'utente non vadano mai in coda.

Prima di scrivere codice:
1. `bash tools/task.sh mine` — lavora solo su un task in-progress dell'utente corrente.
   Se non ce n'è, proponi `available` e chiedi quale prenotare; prenota con `claim` solo su conferma.
2. Leggi il task e la sua spec. La spec congelata è il contratto: non modificarla.
   Se un requisito non torna, fermati e proponi una nuova spec `amends:`.
3. Tocca solo i file in "File toccati". Spunta i criteri di accettazione nel file del task sul ramo.
4. Finito: `bash tools/task.sh finish` (commit + push + merge + task done). Ti fermi: `bash tools/task.sh pause "motivo"`.

Mai a mano: campi `status/owner/claimed_at/branch` e il blocco `## Log`. Usa `tools/task.sh`.
Scrivere spec/task: `new-spec` / `new-task`, compilare tutte le sezioni, task atomici (≤ 1 giorno).

Codice: GDScript tipizzato, una scena = uno script omonimo, niente feature che non vadano su Web
(thread, filesystem arbitrario); input sempre sia tastiera/mouse che touch.
