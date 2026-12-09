---
id: SPEC-015
title: Ramo base protetto e progetti multi-repo
status: frozen
author: andrea/claude@cloud
created_at: 2026-12-09T07:56Z
frozen_at: 2026-12-09T08:04Z
amends:
target: corrente
lane_branch:
---

# SPEC-015 — Ramo base protetto e progetti multi-repo

Origine: segnalazione esterna, punti 1–2 (bloccanti). Oggi stato del flusso (spec, task, referti) e codice integrato
vivono sullo stesso ramo `develop` dello stesso repo, con push diretti. Questa spec separa **dove vive lo stato** da
**dove si integra il codice**, e lascia che il codice stia in repository fratelli. Il default resta quello di oggi.

## 1. Requisito funzionale

- **RF-1 · Ramo di stato separato.** `.taskflow` accetta `STATE_BRANCH` (default: `$BASE_BRANCH`, comportamento
  invariato). Se impostato (es. `taskflow/state`), claim, deliver, review, decisioni e chiusure si committano lì;
  postazione, `available`, `board --json` e i lock leggono da lì. Il ramo di stato non contiene codice applicativo
  da integrare: il primo uso lo crea dal base. `check` verifica che esista e che le spec/task non divergano dal base
  in modo incoerente.
- **RF-2 · Finish con pull request.** `FINISH_MODE=merge|pr` (default `merge`). Con `pr`, `finish` non fa push su
  `$BASE_BRANCH`: prepara il ramo di integrazione dello SHA approvato (con le prove `--verify` sul merge), lo pubblica
  e apre o aggiorna la PR verso `$BASE_BRANCH` via `gh`/`glab` (API REST). Il task passa a `integrating` con il link
  della PR. Quando la PR risulta unita (rilevato da `block-check`/`board` o da `task.sh sync`), il task va a `done` sul
  ramo di stato. PR chiusa senza merge → il task torna `in-review` con una decisione in postazione. Senza `gh`/`glab`
  il comando stampa l'URL per aprirla a mano.
- **RF-3 · Hub e repository fratelli.** `.taskflow` dell'hub dichiara i repository applicativi:
  `REPOS="mobile=../app-mobile web=git@…:org/web.git"`. Un task dichiara `repo: <nome>` (default: il repo corrente,
  come oggi). Spec, task, referti e postazione restano nell'hub; `worktree` apre il checkout del repo dichiarato
  (clone locale se manca, nella cartella dedicata di T-010-05); `submit`, `deliver`, `review` e `finish` operano su
  rami e SHA di quel repo, con `FINISH_MODE` e `BASE_BRANCH` per repo (`BASE_BRANCH_mobile=main`).
- **RF-4 · Dipendenze e postazione cross-repo.** Le dipendenze tra task di repo diversi funzionano come oggi.
  `list`, `board` e `board --json` hanno la colonna/campo `repo`; la postazione mostra PR e CI per repo quando
  disponibili. Un task senza `repo:` in un hub con `REPOS` è segnalato da `check` se la spec non indica l'hub come
  destinazione.
- **RF-5 · Collaudo e guida.** Un collaudo reale documentato: (a) repo con `develop` protetto (solo PR approvate) e
  `STATE_BRANCH` + `FINISH_MODE=pr`; (b) un hub con due repo fratelli, un task per repo, fino alla chiusura della spec.
  La guida spiega le tre configurazioni (mono-repo come oggi, ramo protetto, hub + fratelli).

## 2. Struttura
Motore `task.sh`: sincronizzazione e lock sul ramo di stato, finish in modalità PR, risoluzione del repo di un task,
worktree e consegna su repo esterni. Postazione (`board-view.py`) per lo stato da `STATE_BRANCH` e il campo `repo`.

## 3. Impatto sul codice
| Area / file | Nuovo / Modifica | Note |
|---|---|---|
| `scaffold/common/tools/task.sh`, `tools/task.sh` | Modifica | `STATE_BRANCH`, `FINISH_MODE`, `REPOS`, `repo:` |
| `scaffold/common/tools/board-view.py` e copia | Modifica | stato dal ramo di stato, colonna repo |
| `install.sh` | Modifica | opzioni `--state-branch`, `--finish-mode` |
| `scaffold/common/AGENTIC.md`, `WORKFLOW.md`, `README.md` e copie | Modifica | tre configurazioni |
| `tests/test.sh` | Modifica | giro completo nelle tre configurazioni, default invariato |

Rischi: è la modifica più profonda del motore dopo la modalità agentica. Tocca sincronizzazione, lock e finish: i
task vanno in sequenza (stesso file) e con livello `forte`. Il collaudo (a) richiede un repo GitHub di prova con
protezione del ramo, a cura della persona.

## 4. Fuori scopo
Monorepo con più progetti in sottocartelle. Integrazione con issue tracker. Merge automatico delle PR: resta una
decisione umana o della CI del progetto.

## 5. Task
| Task | Titolo | Dipende da |
|---|---|---|
| T-015-01 | Ramo di stato separato (STATE_BRANCH) | — |
| T-015-02 | Finish con pull request (FINISH_MODE=pr) | T-015-01 |
| T-015-03 | Hub con repository fratelli: REPOS, campo repo e worktree | T-015-02 |
| T-015-04 | Consegna, revisione e finish su repo fratelli; postazione per repo | T-015-03 |
| T-015-05 | Collaudo reale e guida delle tre configurazioni | T-015-04 |
