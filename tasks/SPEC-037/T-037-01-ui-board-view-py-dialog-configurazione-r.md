---
id: T-037-01
spec: SPEC-037
title: UI board-view.py: dialog configurazione rami per-repo e override flussi pre-freeze
status: done
level: forte
estimate: 25m
owner: andrea/opus@mac
claimed_at: 2026-12-11T07:34Z
branch: task/T-037-01-ui-board-view-py-dialog-configurazione-r
delivered_commit: a8a1943326867fbdea0b9e30c44f293913cd0b9d
approved_commit: a8a1943326867fbdea0b9e30c44f293913cd0b9d
review_round: 1
criteria_format: ids
depends_on: T-035-04,T-036-01
requires:
external_spec:
external_id:
created_at: 2026-12-10T17:17Z
review_mode: report
delivery_base: 6da26affea0316984d9d93c3942dbb8144a4c966
review_report: reviews/T-037-01/round-1.json
---

# T-037-01 — UI board-view.py: dialog configurazione rami per-repo e override flussi pre-freeze

## Obiettivo
Permettere dalla dashboard (via dialog CSRF-safe opt-in) di configurare i rami permanenti per singolo repo (`BRANCH_STORE_<r>`, `BRANCH_RELEASE_<r>`, `BRANCH_DEV_<r>`, `HOTFIX_MERGE_INTO_<r>`) e di rifinire `base_branch`/`merge_into` per repo nel dialog pre-freeze.

## File toccati
- `tools/board-view.py`
- `scaffold/common/tools/board-view.py`
- `tests/test-board-v06-config.sh`

## Criteri di accettazione
- [ ] AC-1: Nel box `Repo fratelli` (con opt-in azioni abilitato), un dialog CSRF-safe permette di salvare in `.taskflow` i rami permanenti del singolo repo dopo validazione `task.sh check`; senza opt-in il `POST` è rifiutato.
- [ ] AC-2: Nel dialog pre-freeze di una spec `draft` multi-repo, è possibile aggiornare `base_branch`/`merge_into` per repo prima di avviare il freeze asincrono.
- [ ] AC-3: Copie radice↔scaffold identiche; `python3 -m py_compile tools/board-view.py`, `bash tests/test-board-v06-config.sh` e `bash tools/task.sh check` passano.

## Note

## Log
- 2026-12-11T07:34Z — andrea/opus@mac — claim (era todo)
- 2026-12-11T07:34Z — andrea/opus@mac — preflight ok
- 2026-12-11T07:51Z — andrea/orchestratore@mac — deliver a8a1943326867fbdea0b9e30c44f293913cd0b9d — owner andrea/opus@mac — dialog Configura rami per-repo (POST /action/repo-branches) + override flussi per-repo nel dialog pre-freeze (POST /action/spec-flow), atomici con check/rollback e commit/push; test-board-v06-config + backport + freeze + check ok — persona=andrea — membro=n/d — modello=github-copilot/claude-opus-5.5
- 2026-12-11T07:56Z — andrea/orchestratore@mac — review approve a8a1943326867fbdea0b9e30c44f293913cd0b9d — giro 1 — revisore andrea/codex@mac — reviews/T-037-01/round-1.json — persona=andrea — membro=n/d — modello=github-copilot/gpt-5.3-codex
- 2026-12-11T07:57Z — andrea/opus@mac — done
