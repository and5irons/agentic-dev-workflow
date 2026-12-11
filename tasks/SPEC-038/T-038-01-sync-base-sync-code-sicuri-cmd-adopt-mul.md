---
id: T-038-01
spec: SPEC-038
title: sync_base/sync_code sicuri, cmd_adopt multi-repo e lock PID stantio
status: done
owner: andrea/worker-1@mac
claimed_at: 2026-12-11T14:29Z
branch: task/T-038-01-sync-base-sync-code-sicuri-cmd-adopt-mul
delivered_commit: 6247504d767425e3dd0414f8894c46d1fdfb8946
approved_commit: 6247504d767425e3dd0414f8894c46d1fdfb8946
review_round: 1
criteria_format: ids
depends_on: 
level: forte
requires:
external_spec:
external_id:
created_at: 2026-12-11T14:26Z
review_mode: report
delivery_base: 865fe75662cbcf0a6ff495b0444016160ee99018
review_report: reviews/T-038-01/round-1.json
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
- 2026-12-11T14:42Z — andrea/orchestratore@mac — deliver 6247504d767425e3dd0414f8894c46d1fdfb8946 — owner andrea/worker-1@mac — test-sync-adopt-lock.sh ok — persona=andrea — membro=n/d — modello=n/d
- 2026-12-11T14:49Z — andrea/orchestratore@mac — review approve 6247504d767425e3dd0414f8894c46d1fdfb8946 — giro 1 — revisore andrea/revisore@mac — reviews/T-038-01/round-1.json — persona=andrea — membro=n/d — modello=n/d
- 2026-12-11T14:49Z — andrea/worker-1@mac — done
