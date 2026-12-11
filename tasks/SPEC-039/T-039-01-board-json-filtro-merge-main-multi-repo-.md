---
id: T-039-01
spec: SPEC-039
title: board --json: filtro merge_main multi-repo, EXTERNAL_ID_URL e chiusura per macro-spec
status: in-progress
owner: andrea/worker-1@mac
claimed_at: 2026-12-11T15:48Z
branch: task/T-039-01-board-json-filtro-merge-main-multi-repo
delivered_commit:
approved_commit: 
review_round:
criteria_format: ids
depends_on: T-038-03
level: forte
requires:
external_spec:
external_id:
created_at: 2026-12-11T14:26Z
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
