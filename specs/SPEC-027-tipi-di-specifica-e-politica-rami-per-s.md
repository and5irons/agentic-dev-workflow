---
id: SPEC-027
title: Tipi di specifica e politica rami per spec (base_branch, merge_into, standalone, backport)
status: frozen
author: andrea/orchestratore@mac
created_at: 2026-12-10T14:15Z
frozen_at: 2026-12-10T14:15Z
amends:
target: corrente
lane_branch:
---

# SPEC-027 — Tipi di specifica e politica rami per spec (base_branch, merge_into, standalone, backport)

Origine: in progetti reali con più rami permanenti (es. `master` = store, `release` = test, `develop` = sviluppi futuri, più demo/esperimenti), non tutte le specifiche partono da `develop` né vanno mergiate solo su `develop`. Occorre poter definire tipo, ramo di partenza e rami di destinazione direttamente alla creazione della specifica e configurare i rami permanenti nel questionario iniziale.

## 1. Requisito funzionale

- **RF-1 · Campi politica rami nelle spec e `new-spec` guidato.**
  - Le spec supportano tre campi opzionali nel front matter (vuoti = default classico `BASE_BRANCH`, retrocompatibilità 100%):
    - `spec_type:` (`standard` | `hotfix` | `standalone` | `custom`),
    - `base_branch:` (ramo di partenza della spec, es. `release`, `develop`, `master`, o ramo specifico),
    - `merge_into:` (lista separata da virgole dei rami di destinazione, es. `develop`, `release, develop`, oppure `none` per spec standalone che restano sul proprio ramo).
  - `task.sh new-spec "Titolo"` supporta i flag `--type`, `--base`, `--merge-into` e `--wizard` (mini-questionario interattivo che chiede tipo di specifica, ramo di partenza e destinazioni finali).
  - `task.sh worktree` crea il ramo del task partendo da `base_branch` della spec quando dichiarato (invece che sempre da `BASE_BRANCH`).
- **RF-2 · Integrazione e riallineamento (`finish` e `backport`).**
  - In `finish`:
    - se `merge_into` è `none` (spec `standalone`), il task si chiude sul ramo della spec/task senza fare merge su `develop`;
    - se `merge_into` contiene un solo ramo, integra su quel ramo;
    - se `merge_into` contiene più rami (es. `release, develop`), `finish` integra sul primo ramo (`release`) e registra il riallineamento pendente sui rami secondari (`develop`), esposto come decisione in `board` e risolvibile con `task.sh backport SPEC-NNN` (o `task.sh backport T-NNN-NN`).
- **RF-3 · Questionario iniziale (`init-wizard.sh`).** Aggiungere al wizard la configurazione dei rami permanenti del progetto (es. `BRANCH_DEV`, `BRANCH_RELEASE`, `BRANCH_STORE`) e la politica di default per i fix di collaudo (`release -> release, develop`).
- **RF-4 · Visibilità in dashboard (`board-view.py`).** Mostrare su ogni spec il flusso rami (`release → release + develop`, `standalone`, ecc.) e le eventuali decisioni di backport pendenti in italiano leggibile.

## 2. Struttura
- `tools/task.sh`, `scaffold/common/tools/task.sh`: campi spec, `new-spec --wizard/--type/--base/--merge-into`, `worktree` su `base_branch`, `finish` su `merge_into`, `backport`, decisioni in `board`.
- `tools/init-wizard.sh`, `scaffold/common/tools/init-wizard.sh`: sezione rami permanenti e politica fix.
- `tools/board-view.py`, `scaffold/common/tools/board-view.py`: badge flusso rami su Spec e testo leggibile per decisioni `backport`.
- Test dedicati: `tests/test-spec-branches.sh`, `tests/test-spec-backport.sh`, `tests/test-board-spec-branches.sh`.

## 3. Impatto sul codice
| Area / file | Nuovo / Modifica | Note |
|---|---|---|
| `tools/task.sh`, `scaffold/common/tools/task.sh` | Modifica | `spec_type`/`base_branch`/`merge_into`, `new-spec`, `worktree`, `finish`, `backport` |
| `tools/init-wizard.sh`, `scaffold/common/tools/init-wizard.sh` | Modifica | Rami permanenti e politica fix nel questionario |
| `tools/board-view.py`, `scaffold/common/tools/board-view.py` | Modifica | Flusso rami su Spec e decisione `backport` |
| `tests/test-spec-*.sh`, `tests/test-board-spec-branches.sh`, `tests/test-init-wizard.sh` | Nuovo/Modifica | Copertura isolata |

## 4. Fuori scopo
- Risoluzione automatica dei conflitti di cherry-pick/merge durante il backport (in caso di conflitto `backport` si ferma e lascia la risoluzione manuale).

## 5. Task
| Task | Titolo | Livello | Stima | Dipende da |
|---|---|---|---|---|
| T-027-01 | Campi spec_type/base_branch/merge_into, new-spec --wizard e worktree su base_branch | forte | 35m | — |
| T-027-02 | finish su merge_into (standalone e multi-ramo) e comando task.sh backport | forte | 35m | T-027-01 |
| T-027-03 | Questionario init-wizard.sh: rami permanenti e politica fix release -> develop | base | 20m | T-027-01 |
| T-027-04 | UI board-view.py: badge flusso rami sulle Spec e decisione backport leggibile | base | 15m | T-027-02 |
