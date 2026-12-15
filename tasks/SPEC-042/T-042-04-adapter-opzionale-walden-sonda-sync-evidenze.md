---
id: T-042-04
spec: SPEC-042
title: Adapter opzionale Walden: sonda walden.sh, new-spec/freeze Walden, sync-walden-tasks ed evidenze in finish
status: done
owner: andrea/worker-2@mac
claimed_at: 2026-12-14T20:58Z
branch: task/T-042-04-adapter-opzionale-walden-sonda-sync-evidenze
delivered_commit: 628eb272b3fc5bebc54b042a8091591b97450dd0
approved_commit: 628eb272b3fc5bebc54b042a8091591b97450dd0
review_round: 1
criteria_format: ids
depends_on: T-042-02
level: forte
requires:
estimate: 50m
external_spec:
external_id:
created_at: 2026-12-14T16:19Z
review_mode: report
delivery_base: e077844c759656de9b4e0348c6c674d4cac5019d
review_report: reviews/T-042-04/round-1.json
---

# T-042-04 — Adapter opzionale Walden: sonda walden.sh, new-spec/freeze Walden, sync-walden-tasks ed evidenze in finish

## Obiettivo
Implementare l'adapter opzionale per Walden (`SPEC_ENGINE=walden` o per singola spec con `--walden-feature <slug>`) così che i progetti che adottano la CLI `walden` possano integrarla nel flusso a task autonomi senza imporre Walden come dipendenza core.

## File toccati
- `tools/probes/walden.sh` (nuovo)
- `scaffold/common/tools/probes/walden.sh` (nuovo)
- `tools/task.sh`
- `scaffold/common/tools/task.sh`
- `specs/_TEMPLATE.md`
- `scaffold/common/specs/_TEMPLATE.md`
- `tasks/_TEMPLATE.md`
- `scaffold/common/tasks/_TEMPLATE.md`
- `tests/test-walden-adapter.sh` (nuovo)

## Ambiente richiesto
Solo git, bash e python3 (i test usano uno stub `walden` isolato nel `PATH`).

## Verifica preliminare fattibilità
Verificare che `bash`, `git` e `python3` siano eseguibili nell'ambiente corrente prima di modificare file.

## Livello del modello
- `forte`: integrazione CLI JSON Walden (`feature init`, `status`, `validate`, `task complete`/`verify`, `trace`, `release check`) + parsing leaf task idempotente senza mai modificare file `.walden/` a mano.

## Criteri di accettazione
- [ ] AC-1: `tools/probes/walden.sh` (identico a `scaffold/common/tools/probes/walden.sh`) rileva `walden` in `PATH` o `$HOME/.local/bin/walden` e verifica `walden version --json >= v0.10.4`; `walden` è riconosciuto in `CAPABILITIES` di `task.sh`. Nessun comando installa o scarica mai `walden`.
- [ ] AC-2: Con `SPEC_ENGINE=walden` o `new-spec --walden-feature <slug>`, `new-spec` crea/collega `.walden/specs/<slug>/` tramite `walden feature init` e compila `walden_feature:` + `external_spec:` nel manifest; `freeze` verifica che le 3 fasi Walden siano approvate e fresche via `walden status --json` e `walden validate --all --json` (bypass `--skip-walden-check "<motivo>"`).
- [ ] AC-3: `task.sh sync-walden-tasks SPEC-NNN` e `new-task --walden-task <leaf-id>` generano/sincronizzano in modo idempotente task autonomi `T-NNN-NN-*.md` (popolando `walden_feature:`, `walden_task:`, `covers:` e comandi `Verification:`) senza sovrascrivere `repo:`, `depends_on:`, `level:`, `requires:`, `skills:`, `estimate:`, `status:`, `owner:`.
- [ ] AC-4: In `finish`, se il task ha `walden_task:` valorizzato, aggiorna/verifica l'evidenza tramite CLI Walden (`walden task complete` / `verify --task`) e sull'ultimo task esegue in sola lettura `walden trace` + `walden release check --json`, senza mai modificare `.walden/` a mano. `tools/task.sh` e `scaffold/common/tools/task.sh` sono identici; `bash tests/test-walden-adapter.sh` + `bash tools/task.sh check` passano.

## Note

## Log
- 2026-12-14T20:58Z — andrea/worker-2@mac — claim (era todo)
- 2026-12-14T20:58Z — andrea/worker-2@mac — preflight ok
- 2026-12-14T20:59Z — andrea/worker-2@mac — preflight ok
- 2026-12-14T21:38Z — andrea/orchestratore@mac — deliver 628eb272b3fc5bebc54b042a8091591b97450dd0 — owner andrea/worker-2@mac — merge pulito su develop, test-walden-adapter.sh 126/126 e test-sdd-trace-brief-finish.sh 89/89 ok — persona=andrea — membro=n/d — modello=n/d
- 2026-12-14T21:43Z — andrea/orchestratore@mac — review approve 628eb272b3fc5bebc54b042a8091591b97450dd0 — giro 1 — revisore andrea/revisore@mac — reviews/T-042-04/round-1.json — persona=andrea — membro=n/d — modello=n/d
- 2026-12-14T21:43Z — andrea/worker-2@mac — done
