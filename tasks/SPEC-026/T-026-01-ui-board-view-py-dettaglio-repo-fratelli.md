---
id: T-026-01
spec: SPEC-026
title: UI board-view.py: dettaglio Repo fratelli, pill repo su Spec, Chi lavora e filtro ?repo=
status: done
level: base
estimate: 25m
owner: andrea/sonnet2@mac
claimed_at: 2026-12-10T14:15Z
branch: task/T-026-01-ui-board-view-py-dettaglio-repo-fratelli
delivered_commit: 9df1218f25c91ed18c11f59d36a51d2849d3f42d
approved_commit: 9df1218f25c91ed18c11f59d36a51d2849d3f42d
review_round: 1
criteria_format: ids
depends_on:
requires:
external_spec:
external_id:
created_at: 2026-12-10T14:15Z
review_mode: report
delivery_base: 4bc3cb9ebc2e53d25f05e70ce02c776e6737d1b9
review_report: reviews/T-026-01/round-1.json
---

# T-026-01 — UI board-view.py: dettaglio Repo fratelli, pill repo su Spec, Chi lavora e filtro ?repo=

## Obiettivo
Arricchire la vista multi-repo di `board-view.py` mostrando branch e worker attivi nei `Repo fratelli`, repo impattati su ogni `Spec`, repo/branch in `Chi lavora` e filtro rapido `?repo=` persistente al refresh.

## File toccati
Atomico: 1–2 file applicativi logici, disgiunti dagli altri task paralleli; test nuovi in file dedicati.
- `tools/board-view.py`
- `scaffold/common/tools/board-view.py`
- `tests/test-board-multirepo-view.sh`

## Criteri di accettazione
- [ ] AC-1: Nel box `Repo fratelli`, ogni repo mostra conteggi task (`in corso`, `in revisione`, `lavorabili`, `bloccati`) e i branch attivi con relativo `owner`; nel box `Spec` compaiono le pill dei repo impattati; in `Chi lavora` compaiono anche `repo` e `branch` del task quando presenti.
- [ ] AC-2: Quando `repos` non è vuoto, una barra di filtro `?repo=` (`Tutti`, `hub`, e ciascun repo) filtra le sezioni dei task mantenendo i parametri `done_sort`/`done_author` nei link e preservandosi al meta-refresh (HTML puro, nessun `<script>`, valori invalidi ignorati in sicurezza).
- [ ] AC-3: `tools/board-view.py` e `scaffold/common/tools/board-view.py` identici byte per byte; `python3 -m py_compile tools/board-view.py`, `bash tests/test-board-multirepo-view.sh` e `bash tools/task.sh check` passano.

## Note

## Log
- 2026-12-10T14:15Z — andrea/sonnet2@mac — claim (era todo)
- 2026-12-10T14:15Z — andrea/sonnet2@mac — preflight ok
- 2026-12-10T14:20Z — andrea/orchestratore@mac — deliver 9df1218f25c91ed18c11f59d36a51d2849d3f42d — owner andrea/sonnet2@mac — vista multi-repo: dettaglio Repo fratelli, pill repo su Spec, repo/branch in Chi lavora, filtro ?repo=; test-board-multirepo-view + regressioni board + check ok — persona=andrea — membro=n/d — modello=github-copilot/claude-sonnet-5.5
- 2026-12-10T14:28Z — andrea/orchestratore@mac — review approve 9df1218f25c91ed18c11f59d36a51d2849d3f42d — giro 1 — revisore andrea/codex@mac — reviews/T-026-01/round-1.json — persona=andrea — membro=n/d — modello=github-copilot/gpt-5.3-codex
- 2026-12-10T14:28Z — andrea/sonnet2@mac — done
