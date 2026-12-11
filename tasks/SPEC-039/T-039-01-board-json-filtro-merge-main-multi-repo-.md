---
id: T-039-01
spec: SPEC-039
title: board --json: filtro merge_main multi-repo, EXTERNAL_ID_URL e chiusura per macro-spec
status: done
owner: andrea/worker-1@mac
claimed_at: 2026-12-11T15:48Z
branch: task/T-039-01-board-json-filtro-merge-main-multi-repo
delivered_commit: 4c4f41b6f29a5e5406e7f45c5dc9a978ff35e7c2
approved_commit: 4c4f41b6f29a5e5406e7f45c5dc9a978ff35e7c2
review_round: 1
criteria_format: ids
depends_on: T-038-03
level: forte
requires:
external_spec:
external_id:
created_at: 2026-12-11T14:26Z
review_mode: report
delivery_base: ffc49e8dda5dacb4d8734979cee29387cd279bd7
review_report: reviews/T-039-01/round-1.json
---

# T-039-01 — board --json: filtro merge_main multi-repo, EXTERNAL_ID_URL e chiusura per macro-spec

## Obiettivo
Aggiornare `task.sh board --json` per sopprimere `merge_main` di default nei progetti multi-repo (`REPOS`), esporre `external_id_url` e gli aggregati di chiusura per macro-spec/repo.

## File toccati
- `tools/task.sh`
- `scaffold/common/tools/task.sh`
- `tests/test-board-json-v062.sh` (nuovo)

## Ambiente richiesto
Solo git, bash e python3.

## Livello del modello
- `forte`.

## Criteri di accettazione
- [ ] AC-1: In `board --json`, se `REPOS` è valorizzato e `SHOW_MERGE_MAIN` non è `1`, la decisione `merge_main` non viene emessa; resta emessa su mono-repo o con `SHOW_MERGE_MAIN=1`.
- [ ] AC-2: `board --json` espone `external_id_url` letto da `.taskflow` (`EXTERNAL_ID_URL`) e per ogni spec attiva/in corso espone l'avanzamento aggregato per repo e la lista di elementi mancanti alla chiusura (task non `done`, review pendenti, backport pendenti).
- [ ] AC-3: `tools/task.sh` e `scaffold/common/tools/task.sh` sono identici e `bash tests/test-board-json-v062.sh` + `bash tools/task.sh check` passano.

## Note

## Log
- 2026-12-11T15:48Z — andrea/worker-1@mac — claim (era todo)
- 2026-12-11T15:48Z — andrea/worker-1@mac — preflight ok
- 2026-12-11T16:05Z — andrea/orchestratore@mac — deliver 4c4f41b6f29a5e5406e7f45c5dc9a978ff35e7c2 — owner andrea/worker-1@mac — test-board-json-v062.sh e regressioni board ok — persona=andrea — membro=n/d — modello=n/d
- 2026-12-11T16:05Z — andrea/orchestratore@mac — review approve 4c4f41b6f29a5e5406e7f45c5dc9a978ff35e7c2 — giro 1 — revisore andrea/revisore@mac — reviews/T-039-01/round-1.json — persona=andrea — membro=n/d — modello=n/d
- 2026-12-11T16:05Z — andrea/worker-1@mac — done
