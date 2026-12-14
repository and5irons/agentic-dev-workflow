---
id: T-042-06
spec: SPEC-042
title: Dashboard (board --json e board-view.py): stepper fasi SDD/Walden, copertura trace e lettura documenti
status: done
owner: andrea/worker-2@mac
claimed_at: 2026-12-14T21:44Z
branch: task/T-042-06-dashboard-board-json-e-board-view-fasi-sdd-walden
delivered_commit: 26aa50289539b7f5e0dc772dcd07e467bee9fe26
approved_commit: 26aa50289539b7f5e0dc772dcd07e467bee9fe26
review_round: 1
criteria_format: ids
depends_on: T-042-03, T-042-04
level: forte
requires:
estimate: 45m
external_spec:
external_id:
created_at: 2026-12-14T16:19Z
review_mode: report
delivery_base: c05a426edc8fc33ce0e8b946ec54060d223239e7
review_report: reviews/T-042-06/round-1.json
---

# T-042-06 — Dashboard (board --json e board-view.py): stepper fasi SDD/Walden, copertura trace e lettura documenti

## Obiettivo
Esporre in `task.sh board --json` e visualizzare nella dashboard `board-view.py` un modello normalizzato delle fasi SDD/Walden (`requirements`, `design`, `tasks`), della copertura `trace` e la lettura sicura dei documenti nel dialog di dettaglio spec.

## File toccati
- `tools/task.sh`
- `scaffold/common/tools/task.sh`
- `tools/board-view.py`
- `scaffold/common/tools/board-view.py`
- `tests/test-board-sdd.sh` (nuovo)

## Ambiente richiesto
Solo git, bash e python3 (test con spec `sdd` native, spec `legacy` e spec con adapter `walden` via stub).

## Verifica preliminare fattibilità
Verificare che `bash`, `git` e `python3` siano eseguibili nell'ambiente corrente prima di modificare file.

## Livello del modello
- `forte`: schema JSON normalizzato tra motore nativo `sdd` e adapter `walden`, senza regressioni sulla UI a tab `v0.6.4`.

## Criteri di accettazione
- [ ] AC-1: `task.sh board --json` espone `spec_engine` a livello root e, per ogni spec SDD o Walden, un oggetto normalizzato `sdd` con `engine` (`sdd`|`walden`), stato delle 3 fasi (`requirements`, `design`, `tasks`), `ready_to_freeze` e riepilogo `trace` (`total_ac`, `covered_ac`, `verified_ac`, `holes`), degradando pulitamente se `walden` manca nel `PATH`.
- [ ] AC-2: `board-view.py` mostra sulle spec SDD/Walden uno stepper compatto (`Req · Des · Tasks`) e il badge di copertura AC (`covered/total`, segnalando eventuali buchi).
- [ ] AC-3: Il dialog di dettaglio di una spec SDD o Walden consente di leggere in sola lettura `requirements.md` e `design.md` (da `specs/SPEC-NNN/` o `.walden/specs/<feature>/`) con validazione rigorosa del percorso (nessun path traversal).
- [ ] AC-4: `tools/task.sh` ↔ `scaffold/common/tools/task.sh` e `tools/board-view.py` ↔ `scaffold/common/tools/board-view.py` sono identici; `bash tests/test-board-sdd.sh` e `bash tools/task.sh check` passano.

## Note

## Log
- 2026-12-14T21:44Z — andrea/worker-2@mac — claim (era todo)
- 2026-12-14T21:44Z — andrea/worker-2@mac — preflight ok
- 2026-12-14T21:44Z — andrea/worker-2@mac — preflight ok
- 2026-12-14T22:37Z — andrea/orchestratore@mac — deliver 26aa50289539b7f5e0dc772dcd07e467bee9fe26 — owner andrea/worker-2@mac — test-board-sdd.sh 13/13, test-board-v064-ui.sh e task.sh check ok — persona=andrea — membro=n/d — modello=n/d
- 2026-12-14T23:10Z — andrea/orchestratore@mac — review approve 26aa50289539b7f5e0dc772dcd07e467bee9fe26 — giro 1 — revisore andrea/revisore@mac — reviews/T-042-06/round-1.json — persona=andrea — membro=n/d — modello=n/d
- 2026-12-14T23:11Z — andrea/worker-2@mac — done
