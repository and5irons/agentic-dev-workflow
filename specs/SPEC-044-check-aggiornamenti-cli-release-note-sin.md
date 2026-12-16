---
id: SPEC-044
title: Check aggiornamenti CLI, release note sintetiche e report Consumi token/modelli per spec
status: frozen
author: and5irons@andferriw2
created_at: 2026-12-16T08:31Z
frozen_at: 2026-12-16T08:38Z
amends:
target: corrente
lane_branch:
external_spec:
external_id:
walden_feature:
---

# SPEC-044 — Check aggiornamenti CLI, release note sintetiche e report Consumi token/modelli per spec

> Bozza per la prossima release (es. `v0.7.2` / `v0.8.0`). **Non ancora congelata né avviata.**

## 1. Requisito funzionale

- **RF-1 · Controllo automatico di nuove release su GitHub alla prima apertura da CLI.**
  - Alla prima apertura / invocazione da CLI (es. `tools/task.sh` o `tools/avvia.sh`), verificare se la versione locale installata (`tools/VERSION`) corrisponde all'ultima release pubblicata su GitHub (`and5irons/agentic-dev-workflow`).
  - Se è disponibile una versione più recente, mostrare un avviso chiaro e non bloccante (con comando suggerito `install.sh --upgrade` e sintesi della release se disponibile).
  - Prevedere cache locale con TTL (es. una volta al giorno / per sessione) per non rallentare i comandi successivi, timeout breve e degradazione silenziosa in assenza di rete o in CI/ambienti offline.

- **RF-2 · Release note sintetiche versione per versione (una frase per item).**
  - Introdurre e mantenere un documento / elenco di release note sintetiche in cui **ogni item è descritto con una sola frase**, ordinato di versione in versione, così da vedere a colpo d'occhio cosa è migliorato tra una release e la successiva.
  - Rendere consultabili le release note sintetiche anche in modo rapido (es. dal changelog/release doc e, opzionalmente, in dashboard o nell'avviso di aggiornamento CLI).

- **RF-3 · Report consumi (token e modelli) funzionante e tab dedicato `Consumi` in dashboard.**
  - **Fix della logica di conteggio e raccolta**: attualmente i dati di modello e token sui task chiusi risultano assenti/non popolati perché `--model` e `--tokens` dipendono da passaggio manuale opzionale e non vengono raccolti in modo affidabile. Occorre investigare e risolvere la pipeline di rilevamento/registrazione (es. lettura automatica da variabili d'ambiente del client/sessione come `PI_*` / Claude / Codex / `team.tsv`, estrazione dai log di sessione dove disponibili, propagazione automatica in `deliver`, `review` e `finish`, distinguendo chiaramente misure reali da dati non osservabili `n/d`).
  - **Aggregazione per Spec generale e dettaglio per singolo task (modello + agente/macchina)**: in `task.sh board --json` esporre il riepilogo consumi raggruppato per **Spec** (es. `SPEC-002` totale `10k token`) con il dettaglio dei **singoli task** (es. `T-002-01` → `4.000 token`, `T-002-02` → `1.000 token`, ecc.), indicando per ogni task **modello usato** (worker e revisore) e **identità agente / persona@macchina** (`owner` / `reviewer`), così da individuare sia chi/quale task ha consumato di più e con quale modello, sia eventuali anomalie dovute a configurazioni errate sulla macchina di un singolo collega anziché al modello in sé.
  - **Tab dedicato `Consumi` in `board-view.py`**: aggiungere un tab `Consumi` nella dashboard che mostri il report gerarchico per Spec generale (totale spec + breakdown per modello e per agente/macchina) espandibile sui singoli task, funzionante sia su repo singolo sia su hub multi-repo (macro-spec).

## 2. Struttura (indicativa, da rifinire prima del freeze)
- `tools/task.sh`, `tools/avvia.sh` (+ copie `scaffold/common/tools/`): check versione GitHub con cache/TTL, fix raccolta automatica modello/token, aggregazione consumi per spec in `board --json`.
- `tools/board-view.py` (+ `scaffold/common/tools/board-view.py`): nuovo tab `Consumi` raggruppato per spec + dettaglio task (e vista release note se inclusa).
- `docs/release/` o `RELEASE_NOTES.md`: release note sintetiche (una frase per item, versione per versione).
- Test dedicati in `tests/` per check aggiornamenti (con mock HTTP/offline), raccolta/aggregazione token e tab `Consumi`.

## 3. Impatto sul codice
Da dettagliare in fase di design prima del freeze.

## 4. Fuori scopo
- Aggiornamento automatico silenzioso dei file della factory senza azione dell'utente (il check CLI segnala la nuova release, l'upgrade resta esplicito con `install.sh --upgrade`).
- Stime arbitrarie o inventate di token quando la misura reale non è osservabile dal client/sessione (in quel caso va indicato `n/d`).

## 5. Task
Generati con `tools/task.sh new-task SPEC-044 "..."`:
1. `T-044-01` — Raccolta automatica modello e delta token per task (checkpoint sessione `PI_SESSION_FILE`, env modello, `reviewer` e aggregazione `consumption` in `board --json`) + test
2. `T-044-02` — Tab dedicato `Consumi` in `board-view.py`: riepilogo per modello e agente/macchina + vista gerarchica Spec → Task + test
3. `T-044-03` — Check automatico nuove release GitHub alla prima apertura CLI (`task.sh` / `avvia.sh`) con cache/TTL e degradazione offline + test
4. `T-044-04` — Release note sintetiche `RELEASE_NOTES.md` (una frase per item versione per versione), allineamento `scaffold/common/` e rigenerazione `dist/SKILL.single.md`
