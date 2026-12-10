---
id: SPEC-029
title: Postazione: squadra, agenti disponibili e skill usate nei task
status: frozen
author: andrea/orchestratore@mac
created_at: 2026-12-10T14:55Z
frozen_at: 2026-12-10T15:15Z
amends:
target: corrente
lane_branch:
---

# SPEC-029 — Postazione: squadra, agenti disponibili e skill usate nei task

Origine: feedback diretto sull'uso della dashboard (`http://127.0.0.1:4790/`). Prima della release `v0.5.0`, è utile vedere a colpo d'occhio nella postazione quale squadra/preset è configurato (`team.tsv`, es. `kmp`, `web`, `godot`, `generic`), quali agenti/membri sono disponibili (con ruolo, client, modello, livelli e skill) e quali skill stanno venendo usate nei singoli task.

## 1. Requisito funzionale

- **RF-1 · Squadra e skill in `board --json`.**
  - `task.sh board --json` legge `team.tsv` (dallo stato remoto `$sref:team.tsv` se presente) ed espone un blocco `team`:
    - `present` (bool), `confirmed` (bool), `confirmed_by` (stringa da `# confermato:` se presente), `preset` (eventuale stack/preset da commento `# preset:`/`# squadra:` o inferito se presente),
    - `members`: elenco dei membri con `member`, `person_machine`, `role`, `profile`, `client`, `model`, `effort`, `skills` (lista), `capabilities` (lista), `levels` (lista).
  - I task supportano il campo opzionale `skills:` nel front matter (lista separata da virgole, es. `skills: walden, irt-android-kmp-cmp-dev, graphify`); `board --json` espone `skills` per ciascun task (combinando il campo `skills:` del task con le skill del membro corrispondente in `team.tsv` se presente e compatibile).
- **RF-2 · Visualizzazione in dashboard (`board-view.py`).**
  - Un box dedicato **`Agenti e squadra`** (o **`Squadra disponibile`**) mostra il preset/stato della squadra (`confermata` / `in bozza` / `nessun team.tsv`) e la lista degli agenti disponibili con ruolo, profilo, `client/modello`, livelli (`base`/`forte`), capacità e **skill**.
  - Sulle righe dei task (`task_line` e `Chi lavora` dove pertinente), quando un task ha `skills` valorizzate, mostra le relative pill compatte (`skill <nome>`).

## 2. Struttura
- `tools/task.sh`, `scaffold/common/tools/task.sh`: parsing `team.tsv` e campo `skills:` nei task in `board --json`.
- `tools/board-view.py`, `scaffold/common/tools/board-view.py`: box `Squadra e agenti` + pill `skill` sui task (HTML puro CSP-safe, zero `<script>`).
- Test isolati: `tests/test-board-team-skills.sh`.

## 3. Impatto sul codice
| Area / file | Nuovo / Modifica | Note |
|---|---|---|
| `tools/task.sh`, `scaffold/common/tools/task.sh` | Modifica | Blocco `team` e `tasks[].skills` in `board --json` |
| `tools/board-view.py`, `scaffold/common/tools/board-view.py` | Modifica | Box `Agenti e squadra` + pill `skill` sui task |
| `tests/test-board-team-skills.sh` | Nuovo | Test isolato JSON + rendering HTML |

## 4. Fuori scopo
- Modifica interattiva di `team.tsv` dalla dashboard (resta in sola lettura).

## 5. Task
| Task | Titolo | Livello | Stima | Dipende da |
|---|---|---|---|---|
| T-029-01 | Esporre squadra/agenti (team.tsv) e skills dei task in board --json | base | 20m | — |
| T-029-02 | UI board-view.py: box Agenti/squadra disponibili e pill skill nei task | base | 20m | T-029-01 |
