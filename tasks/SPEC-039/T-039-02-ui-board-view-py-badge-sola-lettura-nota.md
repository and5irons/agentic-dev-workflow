---
id: T-039-02
spec: SPEC-039
title: UI board-view.py: badge sola lettura, nota Graphify locale e pillola/link external_id
status: done
owner: andrea/worker-1@mac
claimed_at: 2026-12-11T16:06Z
branch: task/T-039-02-ui-board-view-py-badge-sola-lettura-nota
delivered_commit: 261b1c668c7f7015d89075230b5df47758bf8d76
approved_commit: 261b1c668c7f7015d89075230b5df47758bf8d76
review_round: 1
criteria_format: ids
depends_on: T-038-04,T-039-01
level: base
requires:
external_spec:
external_id:
created_at: 2026-12-11T14:26Z
review_mode: report
delivery_base: 15396c5f2f3fa1094379127d2365066b2a2a0858
review_report: reviews/T-039-02/round-1.json
---

# T-039-02 — UI board-view.py: badge sola lettura, nota Graphify locale e pillola/link external_id

## Obiettivo
Aggiungere in `board-view.py` il badge di modalità sola lettura quando manca `--allow-freeze`, la nota sul carattere locale di Graphify e la pillola/link `external_id` su Spec e Task.

## File toccati
- `tools/board-view.py`
- `scaffold/common/tools/board-view.py`
- `tests/test-board-v062-ux.sh` (nuovo)

## Ambiente richiesto
Solo git, bash e python3.

## Livello del modello
- `base`.

## Criteri di accettazione
- [ ] AC-1: Senza `--allow-freeze`, l'intestazione della dashboard mostra un badge/avviso discreto che spiega la modalità sola lettura e come abilitare configurazione rami, grafo e freeze (`--allow-freeze`).
- [ ] AC-2: La card *Knowledge Graph (Graphify)* mostra la nota informativa sul grafo locale non versionato su Git.
- [ ] AC-3: Le righe Spec e Task mostrano una pillola dedicata per `external_id` (es. `SIP-1492702`); se `external_id_url` è configurato e valido (`http://` o `https://`), la pillola è un link cliccabile sicuro (`target="_blank" rel="noopener"`).
- [ ] AC-4: `tools/board-view.py` e `scaffold/common/tools/board-view.py` sono identici e `bash tests/test-board-v062-ux.sh` + `bash tools/task.sh check` passano.

## Note

## Log
- 2026-12-11T16:06Z — andrea/worker-1@mac — claim (era todo)
- 2026-12-11T16:06Z — andrea/worker-1@mac — preflight ok
- 2026-12-11T16:19Z — andrea/orchestratore@mac — deliver 261b1c668c7f7015d89075230b5df47758bf8d76 — owner andrea/worker-1@mac — test-board-v062-ux.sh e test-board-graphify.sh ok — persona=andrea — membro=n/d — modello=n/d
- 2026-12-11T16:19Z — andrea/orchestratore@mac — review approve 261b1c668c7f7015d89075230b5df47758bf8d76 — giro 1 — revisore andrea/revisore@mac — reviews/T-039-02/round-1.json — persona=andrea — membro=n/d — modello=n/d
- 2026-12-11T16:20Z — andrea/worker-1@mac — done
