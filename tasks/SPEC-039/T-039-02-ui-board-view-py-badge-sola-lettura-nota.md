---
id: T-039-02
spec: SPEC-039
title: UI board-view.py: badge sola lettura, nota Graphify locale e pillola/link external_id
status: in-progress
owner: andrea/worker-1@mac
claimed_at: 2026-12-11T16:06Z
branch: task/T-039-02-ui-board-view-py-badge-sola-lettura-nota
delivered_commit:
approved_commit: 
review_round:
criteria_format: ids
depends_on: T-038-04,T-039-01
level: base
requires:
external_spec:
external_id:
created_at: 2026-12-11T14:26Z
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
