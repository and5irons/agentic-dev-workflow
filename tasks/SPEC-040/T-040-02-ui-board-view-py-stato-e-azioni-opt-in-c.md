---
id: T-040-02
spec: SPEC-040
title: UI board-view.py: stato e azioni opt-in CSRF-safe per grafi sottorepository
status: done
owner: andrea/worker-1@mac
claimed_at: 2026-12-11T17:01Z
branch: task/T-040-02-ui-board-view-py-stato-e-azioni-opt-in-c
delivered_commit: 903dba02759eb9581b2bc6c5080cf0078f9faac5
approved_commit: 903dba02759eb9581b2bc6c5080cf0078f9faac5
review_round: 1
criteria_format: ids
depends_on: T-039-03,T-040-01
level: forte
requires:
external_spec:
external_id:
created_at: 2026-12-11T14:26Z
review_mode: report
delivery_base: 29f78aaeec54591c51d31c868caf566a575efd3b
review_report: reviews/T-040-02/round-1.json
---

# T-040-02 — UI board-view.py: stato e azioni opt-in CSRF-safe per grafi sottorepository

## Obiettivo
Estendere la card Knowledge Graph in `board-view.py` per mostrare lo stato dei grafi di ciascun sottorepository e offrire azioni opt-in CSRF-safe di generazione/aggiornamento.

## File toccati
- `tools/board-view.py`
- `scaffold/common/tools/board-view.py`
- `tests/test-board-graphify-multirepo.sh` (nuovo)

## Ambiente richiesto
Solo git, bash e python3.

## Livello del modello
- `forte`.

## Criteri di accettazione
- [ ] AC-1: Quando `REPOS` è configurato, la card Graphify mostra lo stato del grafo dell'hub e una riga per ciascun sottorepository locale (presente/assente, nodi/archi, ultimo aggiornamento; indicazione chiara se URL remoto non clonato).
- [ ] AC-2: Con `--allow-freeze`, espone un'azione asincrona CSRF-safe (`POST /action/graphify` con `repo=<nome>`) per generare/aggiornare su richiesta il grafo AST del singolo sottorepository, garantendo che `graphify-out/` sia ignorato in quel repo.
- [ ] AC-3: Senza azione esplicita dell'utente nessun grafo sottorepo viene generato automaticamente.
- [ ] AC-4: `tools/board-view.py` e `scaffold/common/tools/board-view.py` sono identici e `bash tests/test-board-graphify-multirepo.sh` + `bash tools/task.sh check` passano.

## Note

## Log
- 2026-12-11T17:01Z — andrea/worker-1@mac — claim (era todo)
- 2026-12-11T17:01Z — andrea/worker-1@mac — preflight ok
- 2026-12-11T17:18Z — andrea/orchestratore@mac — deliver 903dba02759eb9581b2bc6c5080cf0078f9faac5 — owner andrea/worker-1@mac — test-board-graphify-multirepo.sh e test-board-graphify.sh ok — persona=andrea — membro=n/d — modello=n/d
- 2026-12-11T17:18Z — andrea/orchestratore@mac — review approve 903dba02759eb9581b2bc6c5080cf0078f9faac5 — giro 1 — revisore andrea/revisore@mac — reviews/T-040-02/round-1.json — persona=andrea — membro=n/d — modello=n/d
- 2026-12-11T17:18Z — andrea/worker-1@mac — done
