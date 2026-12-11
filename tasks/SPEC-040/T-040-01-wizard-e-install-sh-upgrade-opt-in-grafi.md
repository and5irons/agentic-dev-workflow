---
id: T-040-01
spec: SPEC-040
title: Wizard e install.sh --upgrade: opt-in grafi AST sottorepo, --with-subrepo-graphs e .graphifyignore
status: done
owner: andrea/worker-2@mac
claimed_at: 2026-12-11T15:18Z
branch: task/T-040-01-wizard-e-install-sh-upgrade-opt-in-grafi
delivered_commit: b8abc7de595540acaf7a6a0f41e6568886de19d2
approved_commit: b8abc7de595540acaf7a6a0f41e6568886de19d2
review_round: 1
criteria_format: ids
depends_on: T-038-04
level: forte
requires:
external_spec:
external_id:
created_at: 2026-12-11T14:26Z
review_mode: report
delivery_base: 88cc996729a634c9cee994562c32d065975789b2
review_report: reviews/T-040-01/round-1.json
---

# T-040-01 — Wizard e install.sh --upgrade: opt-in grafi AST sottorepo, --with-subrepo-graphs e .graphifyignore

## Obiettivo
Aggiungere in `init-wizard.sh` e `install.sh --upgrade` la scelta esplicita opt-in per generare i grafi AST nei sottorepository (`--with-subrepo-graphs`) e il template `.graphifyignore`.

## File toccati
- `tools/init-wizard.sh`
- `scaffold/common/tools/init-wizard.sh`
- `install.sh`
- `scaffold/common/.graphifyignore` (nuovo)
- `tests/test-graphify-multirepo-optin.sh` (nuovo)

## Ambiente richiesto
Solo git, bash e python3.

## Livello del modello
- `forte`.

## Criteri di accettazione
- [ ] AC-1: Nei progetti multi-repo (`REPOS` configurato), `init-wizard.sh` e `install.sh --upgrade` chiedono esplicitamente all'utente (opt-in, default no in non-interattivo) se generare i grafi AST locali nei sottorepository raggiungibili, distinguendolo dal grafo dell'hub.
- [ ] AC-2: Il flag non interattivo `--with-subrepo-graphs` abilita la generazione sui sottorepo locali raggiungibili, saltando con avviso chiaro eventuali URL remoti non clonati, e verifica/aggiunge `graphify-out/` al `.gitignore` del sottorepo.
- [ ] AC-3: Esiste il template `scaffold/common/.graphifyignore` con esclusioni sensate per build/archivi/graphify-out.
- [ ] AC-4: `tools/init-wizard.sh` e `scaffold/common/tools/init-wizard.sh` sono identici e `bash tests/test-graphify-multirepo-optin.sh` + `bash tools/task.sh check` passano.

## Note

## Log
- 2026-12-11T15:18Z — andrea/worker-2@mac — claim (era todo)
- 2026-12-11T15:19Z — andrea/worker-2@mac — preflight ok
- 2026-12-11T15:34Z — andrea/orchestratore@mac — deliver b8abc7de595540acaf7a6a0f41e6568886de19d2 — owner andrea/worker-2@mac — test-graphify-multirepo-optin.sh ok — persona=andrea — membro=n/d — modello=n/d
- 2026-12-11T15:36Z — andrea/orchestratore@mac — review approve b8abc7de595540acaf7a6a0f41e6568886de19d2 — giro 1 — revisore andrea/revisore@mac — reviews/T-040-01/round-1.json — persona=andrea — membro=n/d — modello=n/d
- 2026-12-11T15:36Z — andrea/worker-2@mac — done
