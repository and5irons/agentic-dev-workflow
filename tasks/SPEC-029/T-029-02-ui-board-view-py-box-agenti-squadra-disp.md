---
id: T-029-02
spec: SPEC-029
title: UI board-view.py: box Agenti/squadra disponibili e pill skill nei task
status: done
level: base
estimate: 5m
owner: andrea/sonnet@mac
claimed_at: 2026-12-10T16:02Z
branch: task/T-029-02-ui-board-view-py-box-agenti-squadra-disp
delivered_commit: d07b7de85374ed2f2903d46beb9895d2fd926acf
approved_commit: d07b7de85374ed2f2903d46beb9895d2fd926acf
review_round: 2
criteria_format: ids
depends_on: T-029-01
requires:
external_spec:
external_id:
created_at: 2026-12-10T14:55Z
review_mode: report
delivery_base: 4e3148d54bd97c968cbe5d2b795784dd206ca4e5
review_report: reviews/T-029-02/round-2.json
---

# T-029-02 — UI board-view.py: box Agenti/squadra disponibili e pill skill nei task

## Obiettivo
Mostrare nella dashboard `board-view.py` gli agenti disponibili della squadra (`team.tsv`, con preset/stato/modello/skill) e le skill usate nei singoli task.

## File toccati
- `tools/board-view.py`
- `scaffold/common/tools/board-view.py`
- `tests/test-board-team-skills.sh`

## Criteri di accettazione
- [ ] AC-1: `board-view.py` renderizza un box `Agenti e squadra` che mostra preset/stato (`confermata`/`in bozza`, o avviso pulito se `team.tsv` non presente) e ogni agente con ruolo, profilo, `client/modello`, livelli, capacità e pill `skill` (es. `kmp`, `mobile-dev`, `graphify`).
- [ ] AC-2: Sulle righe dei task (`task_line`) compaiono pill compatte per ogni skill presente in `t.get("skills")` (tutto escapato con `html.escape`, nessun `<script>`, nessun errore se `team` o `skills` mancano).
- [ ] AC-3: `tools/board-view.py` e `scaffold/common/tools/board-view.py` identici byte per byte; `python3 -m py_compile tools/board-view.py`, `bash tests/test-board-team-skills.sh` e `bash tools/task.sh check` passano.

## Note

## Log
- 2026-12-10T15:35Z — andrea/sonnet@mac — claim (era todo)
- 2026-12-10T15:35Z — andrea/sonnet@mac — preflight ok
- 2026-12-10T15:46Z — andrea/orchestratore@mac — deliver c97383e3e0b0a422f243299e4bc7fac61db27c2b — owner andrea/sonnet@mac — UI board-view.py: box Agenti e squadra + pill skill nei task e Chi lavora; test-board-team-skills + test-board-dep-graph + check ok — persona=andrea — membro=n/d — modello=github-copilot/claude-sonnet-5.5
- 2026-12-10T15:51Z — andrea/orchestratore@mac — review approve c97383e3e0b0a422f243299e4bc7fac61db27c2b — giro 1 — revisore andrea/codex@mac — reviews/T-029-02/round-1.json — persona=andrea — membro=n/d — modello=github-copilot/gpt-5.3-codex
- 2026-12-10T16:01Z — andrea/sonnet@mac — suspended: riallineamento merge SPEC-028 su board-view.py
- 2026-12-10T16:02Z — andrea/sonnet@mac — claim (era suspended)
- 2026-12-10T16:02Z — andrea/orchestratore@mac — deliver d07b7de85374ed2f2903d46beb9895d2fd926acf — owner andrea/sonnet@mac — riallineamento merge SPEC-028 (2 righe open_board_section + render_team); test-board-team-skills + py_compile + check ok — persona=andrea — membro=n/d — modello=github-copilot/claude-sonnet-5.5
- 2026-12-10T16:04Z — andrea/orchestratore@mac — review approve d07b7de85374ed2f2903d46beb9895d2fd926acf — giro 2 — revisore andrea/codex@mac — reviews/T-029-02/round-2.json — persona=andrea — membro=n/d — modello=github-copilot/gpt-5.3-codex
- 2026-12-10T16:04Z — andrea/sonnet@mac — done
