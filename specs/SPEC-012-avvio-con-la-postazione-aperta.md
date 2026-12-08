---
id: SPEC-012
title: Avvio con la postazione aperta
status: frozen
author: andrea/claude@mac
created_at: 2026-12-08T11:25Z
frozen_at: 2026-12-08T22:40Z
amends: SPEC-001
target: corrente
lane_branch:
---

# SPEC-012 — Avvio con la postazione aperta

## 1. Requisito funzionale

Quando la persona avvia il lavoro della fattoria, la postazione deve essere già aperta: vede subito chi lavora, cosa
è in revisione e cosa aspetta lei, senza ricordarsi un secondo comando.

- **RF-1 · Un comando di avvio.** `tools/avvia.sh` (dalla cartella del progetto) controlla i prerequisiti di base
  (git, remoto raggiungibile, `check` verde), avvia la pagina della postazione in background se non è già attiva su
  quella porta e la apre nel browser, poi stampa cosa fare dopo (lavorabili, decisioni tue). Ripeterlo non avvia una
  seconda pagina.
- **RF-2 · Avvio dei ruoli.** Con `--ruolo <ruolo> --member <membro>` (o le opzioni di `task-herdr.sh`) avvia anche
  l'agente, dopo aver aperto la postazione. `task-herdr.sh`, se lanciato da solo, apre la postazione se non è attiva
  (disattivabile con `--no-board`).
- **RF-3 · Fermare e stato.** `tools/avvia.sh --stop` ferma la pagina avviata in background; `--stato` dice se è
  attiva e su quale indirizzo. Il processo e il suo log stanno sotto la cartella comune di Git (non nel lavoro).
- **RF-4 · Più progetti e remoto.** Con più cartelle apre una sola pagina con tutte le schede; se la macchina non ha
  un browser (sessione SSH) stampa l'indirizzo e il comando del tunnel SSH invece di provarci.
- **RF-5 · README.** Il caso d'uso "parto a lavorare" del README diventa `bash tools/avvia.sh`.

## 2. Struttura
Uno script bash nello scaffold, installato in `tools/`; usa `board-view.py` così com'è (solo Python standard).

## 3. Impatto sul codice
| Area / file | Nuovo / Modifica | Note |
|---|---|---|
| `scaffold/common/tools/avvia.sh`, `tools/avvia.sh` | Nuovo | avvio |
| `scaffold/common/tools/task-herdr.sh`, `tools/task-herdr.sh` | Modifica | postazione all'avvio |
| `install.sh` | Modifica | installa avvia.sh |
| `README.md` | Modifica | caso d'uso |
| `tests/test.sh` | Modifica | avvio idempotente, stop, stato, senza browser |

## 4. Fuori scopo
Ottimizzazione dei costi (spec successiva); avvio automatico all'accensione della macchina.

## 5. Task
| Task | Titolo | Dipende da |
|---|---|---|
| T-012-01 | tools/avvia.sh con postazione, stop e stato | — |
| T-012-02 | Postazione all'avvio dei ruoli e README | T-012-01 |
