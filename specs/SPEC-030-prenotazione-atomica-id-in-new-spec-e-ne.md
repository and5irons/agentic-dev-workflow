---
id: SPEC-030
title: Prenotazione atomica ID in new-spec e new-task e blocco duplicati in check
status: frozen
author: andrea/orchestratore@mac
created_at: 2026-12-10T15:21Z
frozen_at: 2026-12-10T15:22Z
amends:
target: corrente
lane_branch:
---

# SPEC-030 — Prenotazione atomica ID in new-spec e new-task e blocco duplicati in check

Origine: nel lavoro parallelo tra più sviluppatori, `new-spec` e `new-task` calcolano oggi il prossimo numero progressivo solo sul checkout locale senza prenotarlo sul remoto. Due colleghi che creano una spec nello stesso minuto producono entrambi lo stesso `SPEC-NNN` (es. doppio `SPEC-028`).

## 1. Requisito funzionale

- **RF-1 · Prenotazione atomica degli ID in `new-spec` e `new-task`.**
  - Con `PUSH=1` (e salvo eventuale flag `--no-push` / `--local` se richiesto), `new-spec` e `new-task` operano tramite `transact` sul ramo di stato:
    1. riallineano da remoto (`git pull`),
    2. calcolano il primo ID libero `SPEC-NNN` / `T-NNN-NN` dopo il pull,
    3. creano lo stub `draft` / `todo`, lo committano con `[skip ci]` e lo pushano su `$STATE_BRANCH`,
    4. se un collega ha pushato prima (push rifiutato), `transact` ritenta automaticamente riprendendo il nuovo ID libero (nessuna collisione!).
  - Con `PUSH=0` (modalità locale), il comportamento resta locale senza push.
- **RF-2 · Blocco ID duplicati in `task.sh check`.** `task.sh check` verifica che non esistano due file in `specs/` con lo stesso `id:` (`SPEC-NNN`) né due file in `tasks/` con lo stesso `id:` (`T-NNN-NN`), fallendo con un messaggio chiaro che elenca i file in conflitto.

## 2. Struttura
- `tools/task.sh`, `scaffold/common/tools/task.sh`: prenotazione atomica via `transact` in `cmd_new_spec` e `cmd_new_task` + controllo unicità ID in `cmd_check`.
- `tests/test-atomic-spec-id.sh`: test isolato con due cloni concorrenti + test `check` su ID duplicati.

## 3. Impatto sul codice
| Area / file | Nuovo / Modifica | Note |
|---|---|---|
| `tools/task.sh`, `scaffold/common/tools/task.sh` | Modifica | `transact` in `new-spec`/`new-task` + check unicità ID |
| `tests/test-atomic-spec-id.sh` | Nuovo | Test isolato concorrenza + duplicati |

## 4. Fuori scopo
- Rinumerazione automatica di spec già esistenti.

## 5. Task
| Task | Titolo | Livello | Stima | Dipende da |
|---|---|---|---|---|
| T-030-01 | Prenotazione atomica ID con transact in new-spec/new-task e check ID duplicati | base | 20m | T-029-01 |
