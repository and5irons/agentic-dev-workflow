---
id: SPEC-041
title: Gate test manuale umano e qualità revisione UI v0.6.2
status: frozen
author: and5irons@andferriw2
created_at: 2026-12-11T14:25Z
frozen_at: 2026-12-11T14:29Z
amends:
target: corrente
lane_branch:
---

# SPEC-041 — Gate test manuale umano e qualità revisione UI v0.6.2

Origine: feedback operativo su `v0.6.1` (`docs/feedback-v0.6.1.md`, punti 1 e 2). Introduce un gate configurabile di test manuale umano prima di `finish` e rafforza le istruzioni dei profili agente per prevenire bug runtime su modifiche UI.

## 1. Requisito funzionale

- **RF-1 · Gate configurabile di test manuale umano (`REQUIRE_HUMAN_TEST=1` in `.taskflow`).**
  - Aggiungere il parametro opzionale `REQUIRE_HUMAN_TEST=0|1` (default `0`, per retrocompatibilità) in `.taskflow` e la lettura in `tools/task.sh`.
  - Quando `REQUIRE_HUMAN_TEST=1`, dopo una revisione approvata (`verdict: approve`), `task.sh finish` rifiuta l'integrazione finché non è registrata la conferma del test manuale umano sul commit approvato (`manual_test_commit` / `manual_test_by` nel frontmatter del task).
  - Introdurre il comando `task.sh confirm-test <task> [nota]` che registra l'esito positivo del test manuale umano sul commit approvato (o `task.sh finish <task> --skip-human-test "<motivo>"` solo su istruzione esplicita dell'utente, registrato nel log del task).
  - Esporre in `task.sh board --json` la decisione pendente di conferma test manuale per i task approvati in attesa di verifica umana, e in `board-view.py` (con `--allow-freeze`) il pulsante CSRF-safe per confermare il test manuale.
- **RF-2 · Profili agente e review: ispezione completa file/helper e distinzione verifica statica vs runtime.**
  - Aggiornare `agents/reviewer.md`, `scaffold/common/agents/ios-dev.md`, `scaffold/common/agents/mobile-dev.md` (e i profili Codex generati), oltre a `AGENTIC.md` / `scaffold/common/AGENTIC.md` e `AGENTS.md` / `scaffold/common/AGENTS.md`:
    - obbligo di leggere per intero i file modificati e ispezionare **tutti gli helper, classi base ed extension** chiamati nello stesso file, anche sulle righe invariate dal diff;
    - nei referti di revisione sui criteri UI, dichiarare esplicitamente se la verifica è stata solo statica/build oppure eseguita anche a runtime;
    - separare chiaramente la responsabilità di *deliver + review* (agente) dalla responsabilità di *verifica manuale + autorizzazione a merge/push* (umano) quando `REQUIRE_HUMAN_TEST=1`.

## 2. Struttura
- `tools/task.sh`, `scaffold/common/tools/task.sh` (`REQUIRE_HUMAN_TEST`, `confirm-test`, controllo in `cmd_finish`, esposizione in `board --json`)
- `tools/board-view.py`, `scaffold/common/tools/board-view.py` (decisione e pulsante CSRF-safe `Conferma test manuale`)
- `agents/reviewer.md`, `scaffold/common/agents/*.md`, `AGENTIC.md`, `AGENTS.md` (+ `scaffold/common/`)
- `tests/test-human-test-gate.sh`

## 3. Impatto sul codice
| Area / file | Nuovo / Modifica | Note |
|---|---|---|
| `tools/task.sh`, `scaffold/common/tools/task.sh` | Modifica | `REQUIRE_HUMAN_TEST`, `cmd_confirm_test`, gate in `cmd_finish` + `--skip-human-test`, `board --json` |
| `tools/board-view.py`, `scaffold/common/tools/board-view.py` | Modifica | Decisione `confirm_test` e azione CSRF-safe |
| `agents/reviewer.md`, `scaffold/common/agents/*`, `AGENTIC.md`, `AGENTS.md` | Modifica | Regole ispezione helper/extension, verifica statica vs runtime, separazione deliver/review vs finish umano |
| `tests/test-human-test-gate.sh` | Nuovo | Test isolati per `REQUIRE_HUMAN_TEST=0/1`, `confirm-test`, `--skip-human-test` e dashboard |

## 4. Fuori scopo
- Esecuzione automatica di simulatori/dispositivi fisici da `task.sh`.

## 5. Task
Generati con `tools/task.sh new-task SPEC-041 "..."` in tagli atomici:
1. `T-041-01` — `REQUIRE_HUMAN_TEST`, comando `task.sh confirm-test`, gate in `finish` e stato in `board --json` + test
2. `T-041-02` — Dashboard `board-view.py`: decisione e azione CSRF-safe `Conferma test manuale` + test
3. `T-041-03` — Profili agente (`reviewer`, `ios-dev`, `mobile-dev`) e guide `AGENTIC.md`/`AGENTS.md`: ispezione helper UI e separazione test manuale
