---
id: T-010-03
spec: SPEC-010
title: Input sicuri nel log, glob in requires, segnaposto in team.tsv
status: done
owner: luca/claude@mac
claimed_at: 2026-12-09T13:58Z
branch: task/T-010-03-input-sicuri-nel-log-glob-in-requires-se
depends_on: T-010-01
created_at: 2026-12-08T11:21Z
approved_commit: 2475541cefa78755618f9ae77698920226b2b7d4
review_mode: report
delivered_commit: 2475541cefa78755618f9ae77698920226b2b7d4
delivery_base: 5dae355243b65722f1f2736774454f736d871f2e
review_round: 1
review_report: reviews/T-010-03/round-1.json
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
- 2026-12-09T14:15Z — luca/orchestratore@mac — deliver 2475541cefa78755618f9ae77698920226b2b7d4 — owner luca/claude@mac — Suite: 650 ok, 3 falliti godot4 (fix su branch separato). AC-1, AC-2, AC-3 verificati con test dedicati. — persona=luca — membro=n/d — modello=n/d
- 2026-12-09T14:25Z — luca/orchestratore@mac — review approve 2475541cefa78755618f9ae77698920226b2b7d4 — giro 1 — revisore revisore/claude@mac — reviews/T-010-03/round-1.json — persona=revisore — membro=n/d — modello=n/d
- 2026-12-09T14:30Z — luca/orchestratore@mac — done
