# Changelog

## 0.6.1

- Fix comando CLI Graphify: `board-view.py` (`POST /action/graphify`) e `install.sh --with-graphify` ora invocano `graphify update .` (che genera e aggiorna `graphify-out/graph.json`, `graph.html` e `GRAPH_REPORT.md` senza bisogno di API key LLM) al posto di `graphify` / `graphify --update`.
- Aggiunto `graphify-out/` a `.gitignore` per mantenere il checkout Git pulito dopo la creazione del grafo.

## 0.6.0

- **Multi-repo e flussi branch per repository (`SPEC-015`, `SPEC-026`, `SPEC-027`, `SPEC-035`)**:
  - Supporto completo `hub-multi-repo` (`REPOS`, `repo:`, worktree nei repo fratelli) e `FINISH_MODE=pr` su `STATE_BRANCH != BASE_BRANCH`.
  - Rami permanenti per singolo repository (`BRANCH_STORE_<r>`, `BRANCH_RELEASE_<r>`, `BRANCH_DEV_<r>`, `HOTFIX_MERGE_INTO_<r>`), risoluzione per-task di `base_branch` e `merge_into` in base a `spec_type` (`standard`, `hotfix`, `standalone`, `custom`), comando `task.sh backport` e blocco chiusura macro-spec finché i `backport_pending` sono aperti.
  - Vista dashboard per macro-spec raggruppata per repo, grafo SVG inline delle dipendenze cross-repo, sezione *Backport e conferme su Hub* in *Decisioni tue* e azione asincrona CSRF-safe `POST /action/backport`.
- **Configurazione rami per-repo dalla dashboard e Knowledge Graph (`SPEC-037`)**:
  - Dialog **`Configura rami`** per ogni repo nel box `Repo fratelli` (`POST /action/repo-branches`) con salvataggio atomico in `.taskflow`, verifica `task.sh check` e rollback automatico in caso di errore; correzione `base_branch`/`merge_into` per repo nel dialog pre-freeze (`POST /action/spec-flow`).
  - Card **`Knowledge Graph (Graphify)`** in `board-view.py` con conteggi nodi/archi, data ultimo aggiornamento, avviso di obsolescenza e pulsanti asincroni CSRF-safe **`Crea grafo (graphify)`** / **`Aggiorna grafo`** (`POST /action/graphify`).
  - Rilevamento e creazione iniziale opzionale di `graphify` in `tools/init-wizard.sh` (`--with-graphify` e domanda interattiva) e `install.sh --upgrade`.
- **Dashboard leggibile, reattiva e completa (`SPEC-018`..`020`, `SPEC-022`, `SPEC-024`, `SPEC-029`, `SPEC-032`, `SPEC-033`, `SPEC-036`)**:
  - Dialog ampio CSS `:target` (`Leggi spec`, HTML puro CSP-safe senza `<script>`) e `POST /action/freeze` asincrono non bloccante con badge **`In congelamento…`** e gestione `BrokenPipeError`.
  - Box `Agenti e squadra` da `team.tsv` con skill per task, stima (`estimate:` max 2h) e orari (`claimed_at`, `estimated_end`, durata), viste/filtri multi-autore sui `fatti`, stato `parked` per sviluppi futuri e sezioni richiudibili.
- **Coordinamento parallelo, igiene e onboarding (`SPEC-017`, `SPEC-021`, `SPEC-023`, `SPEC-030`, `SPEC-034`)**:
  - Prenotazione atomica degli ID in `new-spec` e `new-task` tramite `transact` + controllo duplicati in `task.sh check`.
  - Pulizia automatica dei branch locali e remoti al `finish` / `integration_sync` + `task.sh prune-branches [--dry-run]`.
  - Questionario guidato `tools/init-wizard.sh`, `install.sh --upgrade` (sinonimo di `--update`) e flusso documentato prima installazione vs collega che si unisce senza rilanciare `install.sh` (`README.md`, `WORKFLOW.md`, `AGENTIC.md`).

## 0.3.0

- Corsie future con `lane-sync` e `promote` (gate umano), collaudate end-to-end.
- `tools/avvia.sh`: postazione in background con `--stato` e `--stop`; si apre anche all'avvio dei ruoli.
- Worktree in `../<repo>.worktrees/`, rimosse al finish se pulite; `check` sulle dipendenze della spec.
- `retro` con bozza, candidati riusa/crea e misure per livello e modello.
- Copie in radice allineate allo scaffold e verificate da un test.

## 0.2.0

- Referto di revisione per criterio con budget di giri e decisione umana oltre il secondo.
- Squadra per tecnologia (`install.sh --team`), livelli `base|forte`, `who-can`.
- Corsie per le evolutive future e verifiche di blocco.

## 0.1.0

- Skill autonoma derivata da spec-task-workflow 1.2.0.
- Worktree per task, consegna via Git, revisione indipendente sullo SHA e integrazione del commit approvato.
- Passaggio tra cloni con `submit → pause → claim → worktree`.
- Launcher Herdr per aprire sessioni nuove con Claude Code, Codex, Cursor Agent CLI e Grok Build.
