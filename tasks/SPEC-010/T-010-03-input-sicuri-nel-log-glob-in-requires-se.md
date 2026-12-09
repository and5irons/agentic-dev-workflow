---
id: T-010-03
spec: SPEC-010
title: Input sicuri nel log, glob in requires, segnaposto in team.tsv
status: in-progress
owner: luca/claude@mac
claimed_at: 2026-12-09T13:58Z
branch: task/T-010-03-input-sicuri-nel-log-glob-in-requires-se
depends_on: T-010-01
created_at: 2026-12-08T11:21Z
approved_commit: 
---

# T-010-03 — Input sicuri nel log, glob in requires, segnaposto in team.tsv

## Obiettivo
Il testo libero non può spezzare i file dei task e i controlli di team.tsv e requires sono stretti.

## File toccati
- `scaffold/common/tools/task.sh`
- `tools/task.sh`
- `tests/test.sh`

## Criteri di accettazione
- [ ] AC-1: Un a capo o un carattere di controllo in un motivo o in una nota finisce nel log come spazio; il front matter e `check` restano integri (test con `---` e `status: done` nel testo).
- [ ] AC-2: `check` non espande glob in `requires` (test con `*`).
- [ ] AC-3: A squadra confermata `check` rifiuta `tu@macchina` indicando il membro.

## Note

## Log
- 2026-12-09T13:58Z — luca/claude@mac — claim (era todo)
- 2026-12-09T13:58Z — luca/claude@mac — preflight ok
