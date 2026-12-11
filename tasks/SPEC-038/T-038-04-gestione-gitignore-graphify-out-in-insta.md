---
id: T-038-04
spec: SPEC-038
title: Gestione .gitignore graphify-out in install.sh --upgrade e POST /action/graphify
status: done
owner: andrea/worker-2@mac
claimed_at: 2026-12-11T14:29Z
branch: task/T-038-04-gestione-gitignore-graphify-out-in-insta
delivered_commit: 15cacd10d3dc04ca68cfe5c7d01d9af2bd5bad88
approved_commit: 15cacd10d3dc04ca68cfe5c7d01d9af2bd5bad88
review_round: 1
criteria_format: ids
depends_on: 
level: base
requires:
external_spec:
external_id:
created_at: 2026-12-11T14:26Z
review_mode: report
delivery_base: 8952d0eeb640d8f42c11ab547e72144ff082611d
review_report: reviews/T-038-04/round-1.json
---

# T-038-04 — Gestione .gitignore graphify-out in install.sh --upgrade e POST /action/graphify

## Obiettivo
Assicurare che `install.sh --upgrade` e `POST /action/graphify` in `board-view.py` verifichino se `graphify-out/` è ignorato da Git e lo gestiscano senza sporcare `git status`.

## File toccati
- `install.sh`
- `tools/board-view.py`
- `scaffold/common/tools/board-view.py`
- `tests/test-graphify-gitignore.sh` (nuovo)

## Ambiente richiesto
Solo git, bash e python3.

## Livello del modello
- `base`.

## Criteri di accettazione
- [ ] AC-1: `install.sh --upgrade` (e `--update`) controlla `git check-ignore -q graphify-out` nel progetto target; se non è ignorato, aggiunge `graphify-out/` a `.gitignore` in modo idempotente (o segnala chiaramente l'azione eseguita).
- [ ] AC-2: In `board-view.py`, prima/dopo `POST /action/graphify`, verifica `git check-ignore -q graphify-out`; se non è ignorato, aggiunge `graphify-out/` a `.gitignore` (o mostra un avviso chiaro nella card se non scrivibile) evitando che `require_clean()` blocchi `freeze`/`claim`.
- [ ] AC-3: `tools/board-view.py` e `scaffold/common/tools/board-view.py` sono identici e `bash tests/test-graphify-gitignore.sh` + `bash tools/task.sh check` passano.

## Note

## Log
- 2026-12-11T14:29Z — andrea/worker-2@mac — claim (era todo)
- 2026-12-11T14:29Z — andrea/worker-2@mac — preflight ok
- 2026-12-11T14:42Z — andrea/orchestratore@mac — deliver 15cacd10d3dc04ca68cfe5c7d01d9af2bd5bad88 — owner andrea/worker-2@mac — test-graphify-gitignore.sh e test-board-graphify.sh ok — persona=andrea — membro=n/d — modello=n/d
- 2026-12-11T14:49Z — andrea/orchestratore@mac — review approve 15cacd10d3dc04ca68cfe5c7d01d9af2bd5bad88 — giro 1 — revisore andrea/revisore@mac — reviews/T-038-04/round-1.json — persona=andrea — membro=n/d — modello=n/d
- 2026-12-11T14:50Z — andrea/worker-2@mac — done
