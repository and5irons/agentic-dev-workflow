---
id: SPEC-034
title: README e guida: flusso completo e prompt di onboarding per il secondo collega
status: frozen
author: andrea/orchestratore@mac
created_at: 2026-12-10T16:49Z
frozen_at: 2026-12-10T16:54Z
amends:
target: corrente
lane_branch:
---

# SPEC-034 — README e guida: flusso completo e prompt di onboarding per il secondo collega

Origine: esperienza reale di installazione su un progetto multi-repo (`hub` + repo fratelli). Quando il primo sviluppatore installa `agentic-dev-workflow` e pubblica `.taskflow`/`tools/`/`specs/` su `develop`, manca nel `README.md` (e nelle guide) una sezione chiara sul flusso per il **secondo collega che si unisce al progetto**, per evitare che rilanci `install.sh` inutilmente e per dargli un prompt pronto per la sua AI.

## 1. Requisito funzionale

- **RF-1 · Flusso distinto tra prima installazione e ingresso di un collega.** `README.md` distingue chiaramente:
  1. **Prima installazione sul progetto** (una sola persona esegue `install.sh --wizard` o `install.sh ...` e pusha su `develop`),
  2. **Collega che si unisce a un progetto già configurato** (NON deve rieseguire `install.sh`: aggiorna `develop`, attiva gli hook locali, verifica i percorsi dei repo fratelli se hub multi-repo, avvia la postazione e decide se aggiungere il proprio membro/client in `team.tsv`).
- **RF-2 · Prompt pronto da copiare "Per un collega che si unisce al progetto".** Nella sezione "Per la tua AI" del `README.md` è presente un prompt pronto e copiabile (parametrico su nome repo/hub e versione) che fa eseguire all'AI i 5 passi sicuri **senza fare commit, push, freeze o claim**:
  1. Verificare di essere su ramo base pulito (`develop`) e aggiornare con `git pull`.
  2. Attivare gli hook locali con `bash tools/task.sh install-hooks` e verificare con `bash tools/task.sh check`.
  3. *(Se hub multi-repo)* Controllare che i percorsi dei repo fratelli in `.taskflow` corrispondano alla propria cartella locale; se qualcuno manca o ha un percorso diverso, segnalarlo senza modificare nulla.
  4. Avviare la dashboard con `bash tools/avvia.sh` e restituire l'URL locale.
  5. Fare un breve riepilogo della/e spec e dei task (`bash tools/task.sh list`) e chiedere se aggiungere il proprio membro/client in `team.tsv` prima di congelare o prenotare task.
- **RF-3 · Richiamo coerente in `WORKFLOW.md` e `AGENTIC.md`.** `WORKFLOW.md` e `AGENTIC.md` (radice e copie in `scaffold/common/`, identiche byte per byte) richiamano brevemente la regola "chi si unisce a un progetto già configurato non riesegue `install.sh`: fa `git pull`, `install-hooks`, `check`, controlla eventuali `REPOS` locali e avvia `avvia.sh`".

## 2. Struttura
- `README.md`
- `WORKFLOW.md` e `scaffold/common/WORKFLOW.md`
- `AGENTIC.md` e `scaffold/common/AGENTIC.md`

## 3. Impatto sul codice
| Area / file | Nuovo / Modifica | Note |
|---|---|---|
| `README.md` | Modifica | Sezione flusso completo + prompt pronto "Per un collega che si unisce al progetto" |
| `WORKFLOW.md`, `scaffold/common/WORKFLOW.md` | Modifica | Richiamo breve ingresso collega |
| `AGENTIC.md`, `scaffold/common/AGENTIC.md` | Modifica | Richiamo breve ingresso collega |

## 4. Fuori scopo
- Modifiche agli script `install.sh` o `tools/task.sh`.

## 5. Task
| Task | Titolo | Livello | Stima | Dipende da |
|---|---|---|---|---|
| T-034-01 | Documenta flusso completo e prompt onboarding collega in README, WORKFLOW e AGENTIC | base | 15m | — |
