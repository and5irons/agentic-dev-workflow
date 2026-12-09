---
id: SPEC-014
title: Genericità dell'installazione: hook, rami, client e spec esterne
status: draft
author: andrea/claude@cloud
created_at: 2026-12-09T07:56Z
frozen_at:
amends:
target: corrente
lane_branch:
---

# SPEC-014 — Genericità dell'installazione: hook, rami, client e spec esterne

Origine: segnalazione esterna sulla genericità del flusso in ecosistemi reali (punti 3–7). I punti 1–2 (multi-repo e
ramo base protetto) sono in SPEC-015. Principio: **il default non cambia**; ogni adattamento è una configurazione
esplicita, controllata da `check`.

## 1. Requisito funzionale

- **RF-1 · Hook esistenti rispettati.** `install.sh` legge `git config --get core.hooksPath` prima di cambiarlo.
  Se è vuoto o già `tools/hooks` si comporta come oggi. Se punta altrove (`.githooks`, Husky, Lefthook…) non lo
  sovrascrive: avvisa e stampa la riga da aggiungere al `pre-commit` esistente per richiamare `tools/hooks/pre-commit`.
  `--hooks-path tools/hooks` forza il cambio in modo esplicito.
- **RF-2 · Nome dei rami configurabile.** Oltre a `BRANCH_PREFIX` (già presente), `.taskflow` accetta
  `BRANCH_TEMPLATE` con i segnaposto `{prefix}`, `{id}`, `{slug}`, `{spec}`, `{date}` (es.
  `{date}-{slug}` o `feat/{id}-{slug}`). Default: `{prefix}{id}-{slug}`, cioè il nome di oggi. Il task si ritrova
  dal campo `branch:` del file del task, mai interpretando il nome del ramo. `check` rifiuta un template senza
  `{id}` né `{slug}` e nomi non validi per git.
- **RF-3 · Client estensibili.** I client noti (`claude`, `codex`, `cursor`, `grok`) diventano voci di una mappa in
  `tools/clients.sh` (comando, flag del modello, modo di passare il prompt). Un progetto aggiunge i propri in
  `tools/clients.local.sh` (non sovrascritto dagli aggiornamenti). `task-herdr.sh`, `avvia.sh --ruolo` e `team.tsv`
  accettano qualunque client della mappa; `check` rifiuta in `team.tsv` un client sconosciuto. La guida spiega come
  aggiungere un client e il suo profilo agente.
- **RF-4 · Spec esterne collegate.** Spec e task accettano i campi opzionali `external_spec:` (percorso o URL della
  specifica di origine, es. `.walden/specs/…`, un ADR, un ticket) e `external_id:`. La spec del flusso può limitarsi a
  criteri di accettazione e tabella dei task, rimandando all'esterno per il resto. Brief del worker, revisore e
  postazione mostrano il collegamento. Il flusso non copia né modifica la fonte esterna.
- **RF-5 · Asimmetrie dell'installer.**
  - Ramo di release: `--release-branch <nome>`, altrimenti rilevato da `origin/HEAD` o dall'esistenza di
    `main`/`master`; la CI installata usa quel nome invece di `main` fisso.
  - `AGENTS.md` esistente riceve la sezione del flusso una sola volta con lo stesso marcatore usato per `CLAUDE.md`.
    `CLAUDE.md` si crea solo se esiste già, se la squadra usa il client `claude`, o con `--claude-md`.
  - Il prompt guidato del README propone `--team kmp|godot|web|generic` oltre a `--stack`.

## 2. Struttura
Installer, motore (`task.sh` per il nome dei rami e i campi esterni), launcher (`task-herdr.sh`, `avvia.sh`),
nuova mappa `tools/clients.sh`, CI dello scaffold, guida e README.

## 3. Impatto sul codice
| Area / file | Nuovo / Modifica | Note |
|---|---|---|
| `install.sh` | Modifica | hook, ramo di release, AGENTS/CLAUDE.md |
| `scaffold/ci/github/.github/workflows/taskflow.yml` | Modifica | ramo di release parametrico |
| `scaffold/common/tools/task.sh`, `tools/task.sh` | Modifica | `BRANCH_TEMPLATE`, campi `external_*`, check |
| `scaffold/common/tools/clients.sh`, `tools/clients.sh` | Nuovo | mappa dei client |
| `scaffold/common/tools/task-herdr.sh`, `avvia.sh` e copie | Modifica | client dalla mappa |
| `scaffold/common/AGENTIC.md`, `README.md`, template spec/task | Modifica | guida |
| `tests/test.sh`, `tests/test-herdr.sh` | Modifica | un test per ogni RF, default invariato |

Rischi: `BRANCH_TEMPLATE` tocca claim, worktree, finish e board; serve un test che riprovi l'intero giro con un
template diverso. Le copie in radice vanno aggiornate insieme allo scaffold.

## 4. Fuori scopo
Multi-repo e ramo base protetto (SPEC-015). Importare o sincronizzare automaticamente spec esterne. Profili agente
pronti per client diversi da Claude Code e Codex (si documenta come aggiungerli).

## 5. Task
| Task | Titolo | Dipende da |
|---|---|---|
| T-014-01 | Installer: hook esistenti, ramo di release, AGENTS.md e CLAUDE.md | — |
| T-014-02 | Nome dei rami da BRANCH_TEMPLATE | — |
| T-014-03 | Mappa estensibile dei client | — |
| T-014-04 | Spec e task collegati a fonti esterne | T-014-02 |
| T-014-05 | Guida e README per l'adozione in progetti esistenti | T-014-01, T-014-02, T-014-03, T-014-04 |
