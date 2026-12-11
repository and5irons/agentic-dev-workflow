---
id: SPEC-038
title: Stabilità motore v0.6.2: sync_base, pulizia worktree/rami, hook, gate fattibilità test e graphify gitignore
status: frozen
author: and5irons@andferriw2
created_at: 2026-12-11T14:21Z
frozen_at: 2026-12-11T14:28Z
amends: SPEC-023
target: corrente
lane_branch:
---

# SPEC-038 — Stabilità motore v0.6.2: sync_base, pulizia worktree/rami, hook, gate fattibilità test e graphify gitignore

Origine: prima prova reale multi-repo su un progetto multi-repo (`v0.6.1`, `SPEC-000` hotfix `TKT-1234`), insieme ai rilievi operativi emersi in parallelo su `v0.6.1`.

## 1. Requisito funzionale

- **RF-1 · `sync_base()` e `sync_code()` sicuri contro `FETCH_HEAD` multipli e `STATE_BRANCH` vuoto.**
  - Risolvere esplicitamente il ramo target (`"${STATE_BRANCH:-$BASE_BRANCH}"` per `sync_base`, `"$BASE_BRANCH"` per `sync_code`) ed eseguire `git fetch -q "$REMOTE" "refs/heads/$br:refs/remotes/$REMOTE/$br"` + `git rebase --autostash "refs/remotes/$REMOTE/$br"` (o pull equivalente non ambiguo), eliminando l'errore `fatal: Cannot rebase onto multiple branches` quando `FETCH_HEAD` contiene più ref o il tracking locale è non standard.
- **RF-2 · Verifica e gestione di `graphify-out/` in `.gitignore` durante `--upgrade` e `POST /action/graphify`.**
  - In `install.sh --upgrade` e prima/dopo `POST /action/graphify` in `board-view.py`, verificare con `git check-ignore -q graphify-out` se la directory generata è ignorata da Git nel progetto target.
  - Se `graphify-out/` non è ignorato, aggiungerlo in modo idempotente al `.gitignore` (o, in modalità sola lettura/senza permesso di scrittura, segnalarlo chiaramente prima che `require_clean()` blocchi `freeze`/`claim`), evitando che il checkout resti sporco.
- **RF-3 · Pulizia automatica obbligatoria di TUTTE le worktree e i rami dopo il completamento di merge e backport.**
  - Modificare `_finish_remove_worktree()` affinché consideri **pulita** una worktree quando `git status --porcelain` (senza `--ignored`) è vuoto: file ignorati da `.gitignore` come `build/`, `local.properties` o symlink locali non devono bloccare la rimozione.
  - Quando `git status --porcelain` è vuoto, rimuovere la worktree con `worktree remove --force`, eliminare il branch locale (`git branch -d/-D` solo dopo verifica che il tip sia antenato del ramo integrato) e quello remoto.
  - Al completamento di tutti i merge/backport previsti (anche da `task.sh backport` e `task.sh prune-branches`), ripulire eventuali worktree e branch residui legati ai task completati della spec.
- **RF-4 · File locali non versionati nelle worktree (symlink/hook) e override rami per-repo guidato.**
  - Aggiungere in `.taskflow` il supporto opzionale a `WORKTREE_SYMLINKS` / `WORKTREE_SYMLINKS_<repo>` (lista di percorsi relativi separati da spazio da linkare dal checkout principale del repo alla nuova worktree in `cmd_worktree`), mantenendo la compatibilità con l'hook esistente `tools/hooks.local/post-worktree.sh`.
  - Rendere esplicita e guidata la verifica/override dei rami per-repo (`base_branch` / `merge_into`) al momento della presa in carico o dell'avvio worktree dentro una macro-specifica multi-repo (es. hotfix Android `release → release, develop` e iOS senza `release` configurato), preservando un'unica macro-specifica sull'hub.
- **RF-5 · `install-hooks --append` per concatenare `.githooks` esistenti.**
  - Estendere `task.sh install-hooks` con l'opzione `--append` che, quando `core.hooksPath` punta a una directory esistente (es. `.githooks`), accoda in modo idempotente `bash tools/hooks/pre-commit || exit $?` al `pre-commit` esistente (creandolo eseguibile se assente) senza sovrascrivere gli hook del progetto.
- **RF-6 · Gate preliminare di fattibilità build/test prima del consumo di token.**
  - Aggiornare `tasks/_TEMPLATE.md`, `scaffold/common/tasks/_TEMPLATE.md`, `AGENTIC.md` e `scaffold/common/AGENTIC.md` introducendo un passo obbligatorio pre-implementazione: verificare che build e suite di test siano effettivamente eseguibili nell'ambiente corrente prima di modificare codice o consumare token (fermandosi e segnalando il blocco se manca la toolchain, es. Xcode non aggiornato).
- **RF-7 · `task.sh adopt` su repository fratelli (modalità hub multi-repo).**
  - In `cmd_adopt`, leggere il campo `repo:` del task file e, se valorizzato (repo fratello in `REPOS`), verificare l'esistenza del ramo (`git ls-remote` / `git rev-parse`) nel checkout del repository fratello invece che sull'hub.
- **RF-8 · Lock stantio (`.git/taskflow.lock`) con PID e diagnostica porta occupata in `avvia.sh`.**
  - Salvare il PID del processo proprietario dentro `.git/taskflow.lock/pid` (o file di metadati del lock) in `lock()` e verificare con `kill -0` se il proprietario è ancora vivo: se il lock è orfano (PID non più attivo), rimuoverlo automaticamente con un avviso chiaro invece di bloccare indefinitamente i comandi successivi.
  - In `avvia.sh` (e `scaffold/common/tools/avvia.sh`), se la porta richiesta (es. `4790`) è già occupata (`Address already in use`), mostrare un messaggio diagnostico chiaro che indichi porta, eventuale PID/comando occupante (se rilevabile con `lsof`/`ss`) e il suggerimento di `--port <N>` o della verifica del processo esistente.

## 2. Struttura
- `tools/task.sh`, `scaffold/common/tools/task.sh`
- `tools/avvia.sh`, `scaffold/common/tools/avvia.sh`
- `tools/board-view.py`, `scaffold/common/tools/board-view.py`
- `install.sh`
- `tasks/_TEMPLATE.md`, `scaffold/common/tasks/_TEMPLATE.md`
- `AGENTIC.md`, `scaffold/common/AGENTIC.md`
- `tests/test-sync-and-cleanup.sh`, `tests/test-worktree-symlinks-and-hooks.sh`, `tests/test-graphify-gitignore.sh`, `tests/test-adopt-lock-avvia.sh`

## 3. Impatto sul codice
| Area / file | Nuovo / Modifica | Note |
|---|---|---|
| `tools/task.sh`, `scaffold/common/tools/task.sh` | Modifica | `sync_base`/`sync_code`, `_finish_remove_worktree` + pulizia post-backport, `WORKTREE_SYMLINKS_<repo>`, `install-hooks --append`, `cmd_adopt` multi-repo, lock PID stantio |
| `tools/avvia.sh`, `scaffold/common/tools/avvia.sh` | Modifica | Diagnostica chiara per porta occupata (`--port <N>`, PID occupante) |
| `install.sh`, `tools/board-view.py`, `scaffold/common/tools/board-view.py` | Modifica | Check e gestione `.gitignore` per `graphify-out/` |
| `tasks/_TEMPLATE.md`, `AGENTIC.md` (+ `scaffold/common/`) | Modifica | Gate preliminare di fattibilità build/test |
| `tests/test-sync-and-cleanup.sh`, `tests/test-worktree-symlinks-and-hooks.sh`, `tests/test-graphify-gitignore.sh`, `tests/test-adopt-lock-avvia.sh` | Nuovo | Test isolati per ogni RF |

Rischi:
- `worktree remove --force` deve essere invocato **solo** dopo aver verificato `git status --porcelain` vuoto (nessuna modifica tracciata né file untracked non ignorato), per non perdere mai lavoro non committato.
- Allineamento rigoroso tra `tools/` e `scaffold/common/tools/` (verificato da test dedicati).

## 4. Fuori scopo
- Nuove viste dashboard (coperte da `SPEC-039`).
- Generazione opt-in dei grafi nei sottorepo e documentazione as-is (coperti da `SPEC-040`).
- Gate di test manuale umano (`REQUIRE_HUMAN_TEST`) e qualità revisione UI (coperti da `SPEC-041`).

## 5. Task
Generati con `tools/task.sh new-task SPEC-038 "..."` in tagli atomici e parallelizzabili:
1. `T-038-01` — `sync_base()`/`sync_code()` sicuri contro `FETCH_HEAD` multipli, `cmd_adopt` multi-repo e lock PID stantio + test
2. `T-038-02` — Pulizia automatica worktree (ignorando artefatti gitignored) e branch locali/remoti dopo merge e backport + test
3. `T-038-03` — `WORKTREE_SYMLINKS_<repo>`, verifica guidata rami per-repo e `install-hooks --append` + test
4. `T-038-04` — Gestione `.gitignore` per `graphify-out/` in `install.sh --upgrade` e `POST /action/graphify` + test
5. `T-038-05` — Diagnostica porta occupata in `avvia.sh` e gate preliminare fattibilità build/test in template e `AGENTIC.md` + test
