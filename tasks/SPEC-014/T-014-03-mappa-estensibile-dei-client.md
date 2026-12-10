---
id: T-014-03
spec: SPEC-014
title: Mappa estensibile dei client e guida all'adozione in progetti esistenti
status: done
owner: andrea/haiku3@cloud
claimed_at: 2026-12-09T11:38Z
branch: task/T-014-03-mappa-estensibile-dei-client
depends_on: T-014-01,T-014-02
level: forte
requires:
created_at: 2026-12-09T07:57Z
approved_commit: 7875579d12c6d4b9f2f9776ba2b7d0fdf76d45dd
review_mode: report
delivered_commit: 7875579d12c6d4b9f2f9776ba2b7d0fdf76d45dd
delivery_base: 92fa14724e999a6cf0467e40655d20352dbabf5d
review_round: 2
review_report: reviews/T-014-03/round-2.json
---

# T-014-03 — Mappa estensibile dei client e guida all'adozione in progetti esistenti

## Obiettivo
I client si leggono da una mappa estendibile dal progetto e la guida spiega come adottare il flusso in un progetto esistente con tutte le opzioni di SPEC-014.

## File toccati
- `scaffold/common/tools/clients.sh`
- `tools/clients.sh`
- `scaffold/common/tools/task-herdr.sh`
- `tools/task-herdr.sh`
- `scaffold/common/tools/avvia.sh`
- `tools/avvia.sh`
- `scaffold/common/tools/task.sh`
- `tools/task.sh`
- `install.sh`
- `tests/test.sh`
- `tests/test-herdr.sh`
- `README.md`
- `scaffold/common/AGENTIC.md`
- `AGENTIC.md`
- `scaffold/common/WORKFLOW.md`
- `WORKFLOW.md`

## Criteri di accettazione
- [ ] AC-1: `tools/clients.sh` definisce comando, flag del modello e modo del prompt per `claude`, `codex`, `cursor`, `grok`; il comportamento di `task-herdr.sh` per questi client è identico a oggi (test).
- [ ] AC-2: un client aggiunto in `tools/clients.local.sh` si avvia con `task-herdr.sh` e `avvia.sh --ruolo` e si può usare in `team.tsv`; `install.sh --update` non tocca `clients.local.sh` (test).
- [ ] AC-3: `check` rifiuta in `team.tsv` un client assente dalla mappa, indicando dove aggiungerlo (test).
- [ ] AC-4: una sezione "Adottare il flusso in un progetto esistente" copre hook esistenti, convenzioni dei rami, client aggiuntivi e spec esterne, con un esempio di `.taskflow` per ciascuno.
- [ ] AC-5: ogni comando ed esempio della sezione corrisponde al comportamento reale (verificato dal revisore eseguendoli).
- [ ] AC-6: le copie in radice coincidono con lo scaffold (test di allineamento verde).
- [ ] AC-7: Build e test passano, nessuna regressione

## Note

## Log
- 2026-12-09T11:21Z — andrea/haiku3@cloud — claim (era todo)
- 2026-12-09T11:22Z — andrea/haiku3@cloud — preflight ok
- 2026-12-09T11:34Z — andrea/orchestratore@cloud — deliver d8a5cba1872b26f15f395c7b5b46f29ce1b34d7d — owner andrea/haiku3@cloud — mappa client e guida all'adozione, 625 verdi — persona=andrea — membro=n/d — modello=haiku
- 2026-12-09T11:38Z — andrea/orchestratore@cloud — review changes d8a5cba1872b26f15f395c7b5b46f29ce1b34d7d — giro 1 — revisore andrea/revisore@cloud — reviews/T-014-03/round-1.json — persona=andrea — membro=n/d — modello=sonnet
- 2026-12-09T11:38Z — andrea/orchestratore@cloud — risalita livello: base → forte dopo review changes dello SHA d8a5cba1872b26f15f395c7b5b46f29ce1b34d7d
- 2026-12-09T11:38Z — andrea/haiku3@cloud — claim (era changes-requested)
- 2026-12-09T11:38Z — andrea/haiku3@cloud — preflight ok
- 2026-12-09T11:48Z — andrea/orchestratore@cloud — deliver 7875579d12c6d4b9f2f9776ba2b7d0fdf76d45dd — owner andrea/haiku3@cloud — giro 2: guida corretta, README, test, 627 verdi — persona=andrea — membro=n/d — modello=haiku
- 2026-12-09T11:52Z — andrea/orchestratore@cloud — review approve 7875579d12c6d4b9f2f9776ba2b7d0fdf76d45dd — giro 2 — revisore andrea/revisore@cloud — reviews/T-014-03/round-2.json — persona=andrea — membro=n/d — modello=sonnet
- 2026-12-09T11:55Z — andrea/orchestratore@cloud — done
