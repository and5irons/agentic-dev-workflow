---
id: T-037-03
spec: SPEC-037
title: Wizard e install.sh --upgrade: rilevamento e creazione iniziale Graphify
status: done
level: base
estimate: 15m
owner: andrea/sonnet@mac
claimed_at: 2026-12-11T07:22Z
branch: task/T-037-03-wizard-e-install-sh-upgrade-rilevamento
delivered_commit: b31971f237d2efcf55f7e7187af0188fcf5decd0
approved_commit: b31971f237d2efcf55f7e7187af0188fcf5decd0
review_round: 1
criteria_format: ids
depends_on:
requires: git
external_spec:
external_id:
created_at: 2026-12-11T07:21Z
review_mode: report
delivery_base: 60bc5068f0127213ac453bfd88199e2a2733d073
review_report: reviews/T-037-03/round-1.json
---

# T-037-03 — Wizard e install.sh --upgrade: rilevamento e creazione iniziale Graphify

## Obiettivo
Integrare in `tools/init-wizard.sh` (radice e scaffold) e `install.sh` (in particolare `--upgrade` e `--wizard`) il rilevamento del Knowledge Graph (`graphify-out/graph.json`) e la possibilità di creare il grafo subito all'inizializzazione o durante l'aggiornamento di progetti esistenti.

## File toccati
- `install.sh`
- `tools/init-wizard.sh`
- `scaffold/common/tools/init-wizard.sh`
- `tests/test-graphify-init.sh` *(nuovo)*

## Criteri di accettazione
- [ ] AC-1: `tools/init-wizard.sh` supporta `--with-graphify` (e in modalità interattiva propone la creazione iniziale del grafo se `graphify` è disponibile nel `PATH` e `graphify-out/graph.json` manca); se `graphify` non è installato, non fallisce e stampa un avviso non bloccante con il comando/riferimento per installarlo.
- [ ] AC-2: `install.sh --upgrade` (e `--with-graphify` opzionale) rileva lo stato di `graphify-out/graph.json` nel progetto target: se presente segnala che il grafo esiste (con suggerimento `graphify --update`), se assente segnala come crearlo (o lo esegue se richiesto con `--with-graphify` e `graphify` è nel `PATH`), preservando tutta la retrocompatibilità senza errori quando `graphify` manca.
- [ ] AC-3: `tools/init-wizard.sh` e `scaffold/common/tools/init-wizard.sh` sono identici byte per byte (`diff -u` exit 0); `bash -n install.sh tools/init-wizard.sh`, `bash tests/test-graphify-init.sh` (con mock `graphify` in `PATH` e senza `graphify`) e `bash tools/task.sh check` passano.

## Note

## Log
- 2026-12-11T07:22Z — andrea/sonnet@mac — claim (era todo)
- 2026-12-11T07:22Z — andrea/sonnet@mac — preflight ko: manca bash — durata_s=0
- 2026-12-11T07:23Z — andrea/sonnet@mac — preflight ok: git
- 2026-12-11T07:28Z — andrea/orchestratore@mac — deliver b31971f237d2efcf55f7e7187af0188fcf5decd0 — owner andrea/sonnet@mac — init-wizard.sh e install.sh --upgrade/--with-graphify con rilevamento/creazione non bloccante Graphify; test-graphify-init + test-init-wizard + check ok — persona=andrea — membro=n/d — modello=github-copilot/claude-sonnet-5.5
- 2026-12-11T07:31Z — andrea/orchestratore@mac — review approve b31971f237d2efcf55f7e7187af0188fcf5decd0 — giro 1 — revisore andrea/codex@mac — reviews/T-037-03/round-1.json — persona=andrea — membro=n/d — modello=github-copilot/gpt-5.3-codex
- 2026-12-11T07:31Z — andrea/sonnet@mac — done
