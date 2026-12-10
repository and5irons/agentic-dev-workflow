---
id: T-027-04
spec: SPEC-027
title: UI board-view.py: badge flusso rami sulle Spec e decisione backport leggibile
status: done
level: base
estimate: 15m
owner: gentili76/pi@mac
claimed_at: 2026-12-10T15:02Z
branch: task/T-027-04-ui-board-view-py-badge-flusso-rami-sulle
delivered_commit: 4fc04351d20a6f27b1b92e969ca0c1a553a2cb0f
approved_commit: 4fc04351d20a6f27b1b92e969ca0c1a553a2cb0f
review_round: 1
criteria_format: ids
depends_on: T-027-02
requires:
external_spec:
external_id:
created_at: 2026-12-10T14:15Z
review_mode: report
delivery_base: b2c48540729851ca675988d610994d83f648df15
review_report: reviews/T-027-04/round-1.json
---

# T-027-04 — UI board-view.py: badge flusso rami sulle Spec e decisione backport leggibile

## Obiettivo
Mostrare in `board-view.py` il flusso rami di ciascuna spec (`release → release + develop`, `standalone`, ecc.) e formattare in italiano leggibile le decisioni di `backport` pendenti.

## File toccati
- `tools/board-view.py`
- `scaffold/common/tools/board-view.py`
- `tests/test-board-spec-branches.sh`

## Criteri di accettazione
- [ ] AC-1: Nel box `Spec`, le spec con `base_branch`/`merge_into` personalizzati mostrano una pill chiara del flusso rami (es. `release → release, develop` oppure `standalone`); le spec standard restano pulite senza rumore.
- [ ] AC-2: `DECISION_TEXT` in `board-view.py` formatta le decisioni `kind == "backport"` in italiano leggibile (es. `Riallineare SPEC-NNN su develop (task.sh backport SPEC-NNN)`), mai come JSON grezzo.
- [ ] AC-3: `tools/board-view.py` e `scaffold/common/tools/board-view.py` identici byte per byte; `python3 -m py_compile tools/board-view.py`, `bash tests/test-board-spec-branches.sh` e `bash tools/task.sh check` passano.

## Note

## Log
- 2026-12-10T15:02Z — gentili76/pi@mac — claim (era todo)
- 2026-12-10T15:02Z — gentili76/pi@mac — preflight ok
- 2026-12-10T15:05Z — gentili76/pi@mac — deliver 4fc04351d20a6f27b1b92e969ca0c1a553a2cb0f — owner gentili76/pi@mac — Passati test-board-spec-branches.sh (incl. py_compile), task.sh check, test-board-ui-polish.sh, test-board-dep-graph.sh, test-board-develop-sync.sh e test-spec-parked.sh. test-board-multirepo-view.sh fallisce già sul ramo base: confronto CSP esatto non aggiornato; riprodotto senza le modifiche del task. — persona=gentili76 — membro=n/d — modello=n/d
- 2026-12-10T15:06Z — gentili76/pi-review@mac — review approve 4fc04351d20a6f27b1b92e969ca0c1a553a2cb0f — giro 1 — revisore gentili76/pi-review@mac — reviews/T-027-04/round-1.json — persona=gentili76 — membro=n/d — modello=n/d
- 2026-12-10T15:07Z — gentili76/pi@mac — done
