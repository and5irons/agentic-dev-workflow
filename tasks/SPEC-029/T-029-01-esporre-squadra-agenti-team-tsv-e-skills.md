---
id: T-029-01
spec: SPEC-029
title: Esporre squadra/agenti (team.tsv) e skills dei task in board --json
status: in-progress
level: base
estimate: 20m
owner: andrea/sonnet@mac
claimed_at: 2026-12-10T15:18Z
branch: task/T-029-01-esporre-squadra-agenti-team-tsv-e-skills
delivered_commit:
approved_commit: 
review_round:
criteria_format: ids
depends_on:
requires:
external_spec:
external_id:
created_at: 2026-12-10T14:55Z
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
