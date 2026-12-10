---
id: SPEC-021
title: Questionario guidato di inizializzazione: multi-repo, team, rami e modelli
status: frozen
author: andrea/orchestratore@mac
created_at: 2026-12-10T10:29Z
frozen_at: 2026-12-10T10:35Z
amends:
target: corrente
lane_branch:
---

# SPEC-021 — Questionario guidato di inizializzazione: multi-repo, team, rami e modelli

Origine: l'adozione di `agentic-dev-workflow` su progetti reali (mono-repo, rami base protetti, ecosistemi Hub + repo fratelli, team multi-persona e client/modelli eterogenei) richiede oggi di comporre manualmente molti flag di `install.sh` e variabili di `.taskflow`/`team.tsv`. Serve un questionario iniziale guidato che raccolga il contesto e configuri tutto in modo coerente.

## 1. Requisito funzionale

- **RF-1 · Questionario interattivo guidato (`tools/init-wizard.sh` e `install.sh --wizard`).** Uno script eseguibile interattivo (e richiamabile da `install.sh --wizard <target>`) guida l'utente passo-passo con default sensati e rilevamento automatico del repo:
  1. **Struttura del repository**:
     - mono-repo standard (`BASE_BRANCH`, `FINISH_MODE=merge`),
     - ramo base protetto con PR (`STATE_BRANCH`, `FINISH_MODE=pr`),
     - Hub + repository fratelli (`REPOS="nome=percorso-o-URL ..."`, con `BASE_BRANCH_<nome>` e `FINISH_MODE_<nome>` per ciascun repo).
  2. **Rami, guard CI e politica push**: ramo base, template branch (`BRANCH_TEMPLATE`), rami long-lived da ignorare in postazione (`IGNORE_BRANCHES`), CI (`github`/`gitlab`/`none`), politica di push (`PUSH` / `PUSH_META` / `PUSH_CODE`), `MAX_WORKERS`.
  3. **Team, client e modelli per complessità**: scelta dello stack/preset (`kmp`/`godot`/`web`/`generic`), persone/macchine del team, client usati (`claude`, `codex`, `pi`, ecc.) e assegnazione dei modelli per ruolo/livello (`base`, `forte`, revisore indipendente).
  4. **Anteprima e conferma**: mostra il riepilogo completo delle scelte (`.taskflow`, `team.tsv` proposto e comando/azioni), chiede conferma esplicita prima di scrivere i file e supporta `--dry-run` e `--answers <file>` (input chiave=valore non interattivo per esecuzioni ripetibili e test automatici).
- **RF-2 · Integrazione in `README.md` e prompt di avvio per AI.** `README.md` e `WORKFLOW.md` documentano il questionario iniziale (`install.sh --wizard` / `tools/init-wizard.sh`) e aggiornano la sezione "Per la tua AI" in modo che anche un agente AI che configura un nuovo progetto guidi l'utente con le stesse domande strutturate prima di applicare modifiche.

## 2. Struttura
- `tools/init-wizard.sh` e `scaffold/common/tools/init-wizard.sh`: script interattivo + modalità `--answers` / `--dry-run`.
- `install.sh`: supporto flag `--wizard` che invoca `init-wizard.sh` e applica la configurazione scelta.
- `README.md`, `WORKFLOW.md`, `scaffold/common/WORKFLOW.md`: guida e prompt AI allineati al questionario.
- `tests/test-init-wizard.sh`: test automatici dedicati per tutti e 3 gli scenari (mono-repo, ramo protetto, hub multi-repo) + validazione con `task.sh check`.

## 3. Impatto sul codice
| Area / file | Nuovo / Modifica | Note |
|---|---|---|
| `tools/init-wizard.sh`, `scaffold/common/tools/init-wizard.sh` | Nuovo | Questionario interattivo + `--answers` + `--dry-run` |
| `install.sh` | Modifica | Opzione `--wizard` |
| `tests/test-init-wizard.sh` | Nuovo | Suite isolata sui 3 scenari e generazione `.taskflow` + `team.tsv` |
| `README.md`, `WORKFLOW.md`, `scaffold/common/WORKFLOW.md` | Modifica | Documentazione del wizard e prompt AI |

## 4. Fuori scopo
- Interfaccia web per il wizard (resta CLI interattiva portabile Bash/macOS/Linux).
- Commit o push automatici dei file generati dal wizard (l'utente rivede e committa).

## 5. Task
| Task | Titolo | Livello | Stima | Dipende da |
|---|---|---|---|---|
| T-021-01 | Wizard interattivo tools/init-wizard.sh e install.sh --wizard | forte | 45m | — |
| T-021-02 | Documentazione wizard in README e prompt di avvio AI | base | 15m | T-021-01 |
