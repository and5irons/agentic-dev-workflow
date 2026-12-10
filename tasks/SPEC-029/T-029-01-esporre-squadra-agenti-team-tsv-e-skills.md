---
id: T-029-01
spec: SPEC-029
title: Esporre squadra/agenti (team.tsv) e skills dei task in board --json
status: done
level: forte
estimate: 10m
owner: andrea/sonnet@mac
claimed_at: 2026-12-10T15:28Z
branch: task/T-029-01-esporre-squadra-agenti-team-tsv-e-skills
delivered_commit: 91cb0cfe4067f3e71f374177873eb821e2bec814
approved_commit: 91cb0cfe4067f3e71f374177873eb821e2bec814
review_round: 2
criteria_format: ids
depends_on:
requires:
external_spec:
external_id:
created_at: 2026-12-10T14:55Z
review_mode: report
delivery_base: aef11b122090f35edeb5de3394adfef0f228c67c
review_report: reviews/T-029-01/round-2.json
---

# T-029-01 — Esporre squadra/agenti (team.tsv) e skills dei task in board --json

## Obiettivo
Esporre in `task.sh board --json` il blocco `team` letto da `team.tsv` (preset, stato conferma, membri con modello/livelli/capacità/skill) e il campo `skills` su ciascun task.

## File toccati
- `tools/task.sh`
- `scaffold/common/tools/task.sh`
- `tests/test-board-team-skills.sh`

## Criteri di accettazione
- [ ] AC-1: `task.sh board --json` espone `"team": {"present": bool, "confirmed": bool, "confirmed_by": "...", "preset": "...", "members": [...]}` letto da `$sref:team.tsv` (con `present: false, members: []` se `team.tsv` manca).
- [ ] AC-2: `task.sh board --json` espone `"skills": [...]` su ogni task leggendo il campo opzionale `skills:` dal front matter del task (separato da virgole; `[]` se assente) e integrando eventuali skill del membro corrispondente in `team.tsv` senza duplicati.
- [ ] AC-3: `tools/task.sh` e `scaffold/common/tools/task.sh` identici byte per byte; `bash -n tools/task.sh`, `bash tests/test-board-team-skills.sh` e `bash tools/task.sh check` passano.

## Note

## Log
- 2026-12-10T15:18Z — andrea/sonnet@mac — claim (era todo)
- 2026-12-10T15:18Z — andrea/sonnet@mac — preflight ok
- 2026-12-10T15:23Z — andrea/orchestratore@mac — deliver 2e79ce7c341fc8ce64d36b1a0745b255d03f44e6 — owner andrea/sonnet@mac — team (team.tsv) + skills per task in board --json; test-board-team-skills + check ok — persona=andrea — membro=n/d — modello=github-copilot/claude-sonnet-5.5
- 2026-12-10T15:28Z — andrea/orchestratore@mac — review changes 2e79ce7c341fc8ce64d36b1a0745b255d03f44e6 — giro 1 — revisore andrea/codex@mac — reviews/T-029-01/round-1.json — persona=andrea — membro=n/d — modello=github-copilot/gpt-5.3-codex
- 2026-12-10T15:28Z — andrea/orchestratore@mac — risalita livello: base → forte dopo review changes dello SHA 2e79ce7c341fc8ce64d36b1a0745b255d03f44e6
- 2026-12-10T15:28Z — andrea/sonnet@mac — claim (era changes-requested)
- 2026-12-10T15:30Z — andrea/orchestratore@mac — deliver 91cb0cfe4067f3e71f374177873eb821e2bec814 — owner andrea/sonnet@mac — giro 2: match skill anche su owner persona/modello-sanitizzato@macchina e client (default); test-board-team-skills + check ok — persona=andrea — membro=n/d — modello=github-copilot/claude-sonnet-5.5
- 2026-12-10T15:33Z — andrea/orchestratore@mac — review approve 91cb0cfe4067f3e71f374177873eb821e2bec814 — giro 2 — revisore andrea/codex@mac — reviews/T-029-01/round-2.json — persona=andrea — membro=n/d — modello=github-copilot/gpt-5.3-codex
- 2026-12-10T15:34Z — andrea/sonnet@mac — done
