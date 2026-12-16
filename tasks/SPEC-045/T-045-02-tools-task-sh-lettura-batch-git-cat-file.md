---
id: T-045-02
spec: SPEC-045
title: tools/task.sh: lettura batch git cat-file --batch in board_reviews e board_retro_pending + SKILL.single.md
status: done
owner: andrea/worker-1@mac
claimed_at: 2026-12-16T09:49Z
branch: task/T-045-02-tools-task-sh-lettura-batch-git-cat-file
delivered_commit: 85afc99fc1297928a9e35e0a4dd12b7bdc932531
approved_commit: 85afc99fc1297928a9e35e0a4dd12b7bdc932531
review_round: 1
criteria_format: ids
depends_on: T-045-01
covers:
level: forte
requires:
external_spec:
external_id:
walden_feature:
walden_task:
created_at: 2026-12-16T09:46Z
review_mode: report
delivery_base: 16c3c51fd855c9c7a0d2baa885ce6379d1c384c4
model: gemini-4-neon
tokens: 1085062
review_report: reviews/T-045-02/round-1.json
review_model: gemini-4-neon
---

# T-045-02 — tools/task.sh: lettura batch git cat-file --batch in board_reviews e board_retro_pending + SKILL.single.md

## Obiettivo
Sostituire i loop di subprocess `git show` in `_board_reviews` e `_board_retro_pending` in `tools/task.sh` con lettura batch via `git cat-file --batch`, allineare `scaffold/common/` e rigenerare `dist/SKILL.single.md`.

## File toccati
- `tools/task.sh`
- `scaffold/common/tools/task.sh`
- `dist/SKILL.single.md`
- `tests/test-board-performance.sh`

## Ambiente richiesto
Senza `requires:` il task chiede solo git e shell. Altrimenti una riga per capacità, con il motivo:
- `android-emulator`: es. i test strumentali girano su un AVD.

## Verifica preliminare fattibilità
Gate obbligatorio pre-implementazione: prima di scrivere codice o consumare token, il worker verifica che build e suite di test richieste dal task siano effettivamente eseguibili nell'ambiente corrente. Se manca la toolchain o un prerequisito bloccante (es. Xcode non aggiornato o SDK assente), si ferma subito e segnala il blocco senza modificare file.

## Livello del modello
- `forte`: perché serve un modello forte (es. area nuova, scelte di progetto). Scrivi `level: base` se il lavoro è
  meccanico e i criteri bastano a guidarlo: costa meno token.

## Criteri di accettazione
- [ ] AC-1: `_board_reviews` e `_board_retro_pending` usano lettura batch (`git cat-file --batch`) invece di un subprocess `git show` per ogni file, producendo output identico.
- [ ] AC-2: `scaffold/common/tools/task.sh` è identico a `tools/task.sh` e `dist/SKILL.single.md` è rigenerato.
- [ ] AC-3: `task.sh check`, `tests/test-board-performance.sh`, `tests/test-board-version-and-quality.sh` e `tests/test-consumption-tracking.sh` passano senza regressioni.

## Note

## Log
- 2026-12-16T09:49Z — andrea/worker-1@mac — claim (era todo)
- 2026-12-16T09:50Z — andrea/worker-1@mac — preflight ok
- 2026-12-16T09:52Z — andrea/worker-1@mac — deliver 85afc99fc1297928a9e35e0a4dd12b7bdc932531 — owner andrea/worker-1@mac — Lettura batch git cat-file --batch in board_reviews e board_retro_pending + SKILL.single.md — persona=andrea — membro=n/d — modello=gemini-4-neon — token=1085062
- 2026-12-16T09:52Z — and5irons@andferriw2 — review approve 85afc99fc1297928a9e35e0a4dd12b7bdc932531 — giro 1 — revisore andrea/reviewer@mac — reviews/T-045-02/round-1.json — persona=andrea — membro=n/d — modello=gemini-4-neon
- 2026-12-16T09:52Z — andrea/worker-1@mac — done
