---
id: T-028-02
spec: SPEC-028
title: UI board-view.py: box Agenti/squadra disponibili e pill skill nei task
status: todo
level: base
estimate: 20m
owner:
claimed_at:
branch:
delivered_commit:
approved_commit:
review_round:
criteria_format: ids
depends_on: T-028-01
requires:
external_spec:
external_id:
created_at: 2026-12-10T14:55Z
---

# T-028-02 — UI board-view.py: box Agenti/squadra disponibili e pill skill nei task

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
