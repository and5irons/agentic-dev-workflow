---
id: T-038-01
spec: SPEC-038
title: sync_base/sync_code sicuri, cmd_adopt multi-repo e lock PID stantio
status: in-progress
owner: andrea/worker-1@mac
claimed_at: 2026-12-11T14:29Z
branch: task/T-038-01-sync-base-sync-code-sicuri-cmd-adopt-mul
delivered_commit:
approved_commit: 
review_round:
criteria_format: ids
depends_on: 
level: forte
requires:
external_spec:
external_id:
created_at: 2026-12-11T14:26Z
---

# T-038-01 — sync_base/sync_code sicuri, cmd_adopt multi-repo e lock PID stantio

## Obiettivo
Rendere `sync_base()`/`sync_code()` immuni a `FETCH_HEAD` multipli e `STATE_BRANCH` vuoto, supportare `cmd_adopt` su repo fratelli (`REPOS`) e rilevare/ripulire lock PID stantii in `.git/taskflow.lock`.

## File toccati
- `tools/task.sh`
- `scaffold/common/tools/task.sh`
- `tests/test-sync-adopt-lock.sh` (nuovo)

## Ambiente richiesto
Solo git, bash e python3.

## Livello del modello
- `forte`.

## Criteri di accettazione
- [ ] AC-1: `sync_base()` risolve esplicitamente `${STATE_BRANCH:-$BASE_BRANCH}` (e `sync_code()` risolve `$BASE_BRANCH`) usando `git fetch` + `git rebase --autostash` sul ref remoto esplicito, senza fallire con `Cannot rebase onto multiple branches` anche quando `FETCH_HEAD` ha più ref o `STATE_BRANCH=''`.
- [ ] AC-2: `cmd_adopt` legge `repo:` dal task file e, quando valorizzato (modalità hub `REPOS`), verifica il ramo (`ls-remote` / `rev-parse`) nel checkout del repository fratello anziché sull'hub.
- [ ] AC-3: `lock()` scrive il PID del processo in `.git/taskflow.lock/pid`; se trova un lock esistente il cui PID non è più vivo (`! kill -0`), lo ripulisce con avviso e prosegue invece di bloccarsi.
- [ ] AC-4: `tools/task.sh` e `scaffold/common/tools/task.sh` sono identici e `bash tests/test-sync-adopt-lock.sh` + `bash tools/task.sh check` passano.

## Note

## Log
- 2026-12-11T14:29Z — andrea/worker-1@mac — claim (era todo)
- 2026-12-11T14:29Z — andrea/worker-1@mac — preflight ok
