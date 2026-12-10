---
id: T-024-01
spec: SPEC-024
title: UI board-view.py: formatta decisioni retro e mostra presa/da quanto/stima in Chi lavora
status: done
level: base
estimate: 10m
owner: andrea/sonnet2@mac
claimed_at: 2026-12-10T14:02Z
branch: task/T-024-01-ui-board-view-py-formatta-decisioni-retr
delivered_commit: 8cca5048882efc29740d784ec7383dbe5ba3a58b
approved_commit: 8cca5048882efc29740d784ec7383dbe5ba3a58b
review_round: 1
criteria_format: ids
depends_on:
requires:
external_spec:
external_id:
created_at: 2026-12-10T14:01Z
review_mode: report
delivery_base: cb4a3b2ce627298f759ee04d11ea69528c26e481
review_report: reviews/T-024-01/round-1.json
---

# T-024-01 — UI board-view.py: formatta decisioni retro e mostra presa/da quanto/stima in Chi lavora

## Obiettivo
Formattare in italiano leggibile le decisioni `kind == "retro"` e mostrare presa in carico, tempo trascorso (`da Xm`) e stima/fine stimata anche nel box laterale `Chi lavora` (e `da Xm` in `In corso`).

## File toccati
Atomico: 1–2 file applicativi logici (≤ 10–15 min), disgiunti dagli altri task paralleli; test nuovi in file dedicati.
- `tools/board-view.py`
- `scaffold/common/tools/board-view.py`
- `tests/test-board-ui-polish.sh`

## Criteri di accettazione
- [ ] AC-1: `DECISION_TEXT` in `tools/board-view.py` gestisce `kind == "retro"` stampando un testo leggibile in italiano con l'ID spec e il percorso `docs/retrospettive/<SPEC>.md` (nessun JSON grezzo `{"kind": "retro"...}`).
- [ ] AC-2: Il box laterale `Chi lavora` mostra per ogni task attivo: `preso DD/MM HH:MM`, tempo trascorso `da Xm` (o `da Xh Ym`), e se presente `estimate`, `stima ...` + `fine ~HH:MM` (con `.late` se superata); anche `In corso` include il tempo trascorso `da ...`. Nessun `None`/`NaN`/`undefined` se `claimed_at` o `estimate` mancano.
- [ ] AC-3: `tools/board-view.py` e `scaffold/common/tools/board-view.py` sono identici byte per byte; `python3 -m py_compile tools/board-view.py`, `bash tests/test-board-ui-polish.sh`, `bash tests/test-board-estimate.sh`, `bash tests/test-board-filters.sh` e `bash tools/task.sh check` passano.

## Note

## Log
- 2026-12-10T14:02Z — andrea/sonnet2@mac — claim (era todo)
- 2026-12-10T14:02Z — andrea/sonnet2@mac — preflight ok
- 2026-12-10T14:06Z — andrea/orchestratore@mac — deliver 8cca5048882efc29740d784ec7383dbe5ba3a58b — owner andrea/sonnet2@mac — DECISION_TEXT[retro] + elapsed_text da Xm + tempistiche in Chi lavora; test-board-ui-polish + test-board-estimate + test-board-filters + check ok — persona=andrea — membro=n/d — modello=github-copilot/claude-sonnet-5.5
- 2026-12-10T14:08Z — andrea/orchestratore@mac — review approve 8cca5048882efc29740d784ec7383dbe5ba3a58b — giro 1 — revisore andrea/codex@mac — reviews/T-024-01/round-1.json — persona=andrea — membro=n/d — modello=github-copilot/gpt-5.3-codex
- 2026-12-10T14:08Z — andrea/sonnet2@mac — done
