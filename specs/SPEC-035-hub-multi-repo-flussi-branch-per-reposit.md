---
id: SPEC-035
title: Hub multi-repo: flussi branch per repository, backport e governo da dashboard
status: frozen
author: valerio-svg@mac
created_at: 2026-12-10T16:50Z
frozen_at: 2026-12-10T16:59Z
amends:
target: corrente
lane_branch:
---

# SPEC-035 — Hub multi-repo: flussi branch per repository, backport e governo da dashboard

Origine: `docs/proposta-hub-multirepo-flussi-branch.md`. In una configurazione `hub-multi-repo`, un singolo macro-requisito sull'hub coordina lavorazioni prenotate su più repository fratelli, ciascuno con i propri rami permanenti (store/prod, release/test, sviluppo corrente e branch separati).

## 1. Requisito funzionale

- **RF-1 · Rami permanenti per repository in `.taskflow`:**
  - Supportare le chiavi `BRANCH_STORE_<repo>`, `BRANCH_RELEASE_<repo>`, `BRANCH_DEV_<repo>` e `HOTFIX_MERGE_INTO_<repo>` per ogni repository dichiarato in `REPOS`.
  - Fallback alla chiave globale (`BRANCH_STORE`, `BRANCH_RELEASE`, `BRANCH_DEV`, `HOTFIX_MERGE_INTO`) o a `BASE_BRANCH_<repo>` se assente.
  - `init-wizard.sh` raccoglie e anteprima le chiavi per-repo in modalità `hub-multi-repo`; `task.sh check` ne valida nomi ramo e coerenza con `REPOS`.
- **RF-2 · Politica branch per-task derivata da `spec_type` + `repo:` (con override):**
  - Supportare campi opzionali `base_branch:` e `merge_into:` nel front matter dei task.
  - Se omessi sul task, risolverli automaticamente da `spec_type` della spec e dalle chiavi `_<repo>` del repository del task (`standard` → `BRANCH_DEV_<r>`; `hotfix` → `BRANCH_RELEASE_<r>` + `HOTFIX_MERGE_INTO_<r>`; `standalone` → `base_branch` esplicito, `merge_into: none`; `custom` → espliciti).
  - `worktree`, `deliver`, `review` e `finish` leggono prima la risoluzione per-task (poi fallback a spec e config repo).
- **RF-3 · Comando `task.sh backport` e conferma chiusura su hub:**
  - Al `finish` di un task con `merge_into` multi-ramo, il codice viene integrato nel ramo primario del repo fratello e i rami residui vengono registrati in `backport_pending` sul task nell'hub.
  - Introdurre `bash tools/task.sh backport T-NNN-NN [--into <ramo> | --all]` che esegue merge/cherry-pick (o PR se `FINISH_MODE_<repo>=pr`) sui rami secondari del fratello, aggiorna log e `backport_pending` sull'hub.
  - La macro-spec passa a `done` (con retrospettiva) solo quando tutti i task e tutti i `backport_pending` sono chiusi e confermati sull'hub.
- **RF-4 · Governo del flusso dalla Dashboard (`board-view.py`):**
  - Vista macro-spec raggruppata per `repo:`, con evidenza per ogni task di `repo`, `base_branch`, `merge_into`, `owner` e `backport_pending`.
  - Dettaglio pre-freeze arricchito con il riepilogo dei rami base/merge risolti per ogni repo.
  - Sezione *Backport e conferme su Hub* in *Decisioni tue* con evidenza dei backport pendenti e azione CSRF-safe opt-in (coerente con `--allow-freeze`).
- **RF-5 · Verifiche end-to-end:**
  - Test isolati e integrazione in `tests/` con hub + due repo fratelli con rami permanenti distinti (es. `release`/`develop` vs `develop-4.0.n`/`develop`), verificando `check`, `worktree`, `finish`, `backport`, chiusura spec e `board-view.py`.

## 2. Struttura
- `tools/task.sh`, `scaffold/common/tools/task.sh`: validazione chiavi `_<repo>`, risoluzione per-task di `base_branch`/`merge_into`, comando `backport` e gate su `backport_pending` per la chiusura spec.
- `tools/init-wizard.sh`, `scaffold/common/tools/init-wizard.sh`: supporto chiavi `_<repo>` nel wizard `hub-multi-repo`.
- `tools/board-view.py`, `scaffold/common/tools/board-view.py`: vista macro-spec per repo, campi rami/backport e azioni CSRF-safe.
- `tests/`: test dedicati per config per-repo, risoluzione per-task, `backport` multi-repo e dashboard.

## 3. Impatto sul codice

| Area / file | Nuovo / Modifica | Note |
|---|---|---|
| `tools/task.sh`, `scaffold/common/tools/task.sh` | Modifica | Chiavi `_<repo>`, risoluzione per-task, comando `backport`, blocco chiusura spec con `backport_pending` |
| `tools/init-wizard.sh`, `scaffold/common/tools/init-wizard.sh` | Modifica | Chiavi permanenti per-repo nel wizard `hub-multi-repo` |
| `tools/board-view.py`, `scaffold/common/tools/board-view.py` | Modifica | Vista macro-spec multi-repo, `backport_pending` in *Decisioni tue* e azioni CSRF-safe |
| `tests/test-hub-multirepo-branches.sh` | Nuovo | Test E2E hub + 2 repo fratelli con flussi branch distinti e backport |
| `tests/test-board-multirepo-backport.sh` | Nuovo | Test dashboard vista multi-repo, `backport_pending` e sicurezza CSRF |

**Rischi:** mantenere 100% retrocompatibilità con mono-repo, `protected-pr` e `hub-multi-repo` senza chiavi `_<repo>`, e mantenere allineate le copie in `tools/` e `scaffold/common/tools/`.

## 4. Fuori scopo
- JavaScript client-side o apertura della dashboard su interfacce non-localhost.
- Risoluzione automatica di conflitti Git complessi durante il backport (in caso di conflitto `backport` si ferma in modo pulito segnalando il conflitto).

## 5. Task

| Task | Titolo | Livello | Dipende da |
|---|---|---|---|
| `T-035-01` | Rami permanenti per-repo in .taskflow, init-wizard e task.sh check | forte | — |
| `T-035-02` | Risoluzione base_branch e merge_into per-task da spec_type e repo | forte | `T-035-01` |
| `T-035-03` | Comando task.sh backport e conferma chiusura spec su hub | forte | `T-035-02` |
| `T-035-04` | Dashboard board-view.py multi-repo, backport_pending e test E2E | forte | `T-035-03` |
