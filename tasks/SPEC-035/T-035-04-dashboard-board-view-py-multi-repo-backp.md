---
id: T-035-04
spec: SPEC-035
title: Dashboard board-view.py multi-repo, backport_pending e test E2E
status: done
owner: andrea/opus@mac
claimed_at: 2026-12-11T07:14Z
branch: task/T-035-04-dashboard-board-view-py-multi-repo-backp
delivered_commit: eea161a7a89b08e4675f60070ca090c4bbce4f8d
approved_commit: eea161a7a89b08e4675f60070ca090c4bbce4f8d
review_round: 1
criteria_format: ids
depends_on: T-035-03
level: forte
requires: git, python3
external_spec:
external_id:
created_at: 2026-12-10T16:52Z
estimate: 30m
review_mode: report
delivery_base: 97c318185aae5a06a5c15ddaf56a020c376a88de
review_report: reviews/T-035-04/round-1.json
---

# T-035-04 — Dashboard board-view.py multi-repo, backport_pending e test E2E

## Obiettivo
Estendere la dashboard (`board-view.py`) per mostrare il dettaglio per repository delle macro-spec, i rami base/merge, i `backport_pending` in *Decisioni tue* e l'azione CSRF-safe di esecuzione backport, con test dedicati.

## File toccati
- `tools/board-view.py` e `scaffold/common/tools/board-view.py`
- `tests/test-board-multirepo-backport.sh` *(nuovo)*

## Ambiente richiesto
- `git`: fixture hub + repo fratelli.
- `python3`: server HTTP `board-view.py` e verifiche endpoint/HTML.

## Livello del modello
- `forte`: aggiorna rendering HTML puro (zero JS, `html.escape`), JSON `/status.json` e endpoint `POST` CSRF-safe in `board-view.py`.

## Criteri di accettazione
- [ ] AC-1: Per ogni spec e task, la dashboard mostra `repo`, `base_branch`, `merge_into`, `owner` e `backport_pending` (raggruppando o evidenziando per repo nelle macro-spec e nel dettaglio pre-freeze).
- [ ] AC-2: I task con `backport_pending` compaiono in *Decisioni tue* con indicazione del repo e dei rami mancanti; in modalità sola lettura nessun `POST` è accettato (`405`).
- [ ] AC-3: Con flag di scrittura abilitato (`--allow-freeze` / azioni consentite), il pulsante backport invia `POST /action/backport` protetto da token CSRF + verifica `Host`/`Origin`/`Referer` locale, esegue `task.sh backport`, invalida la cache e aggiorna lo stato.
- [ ] AC-4: `tools/board-view.py` e `scaffold/common/tools/board-view.py` sono identici; `bash tests/test.sh` e `tests/test-board-multirepo-backport.sh` passano.

## Note

## Log
- 2026-12-10T18:21Z — valerio-svg/pi@mac — claim (era todo)
- 2026-12-10T18:21Z — valerio-svg/pi@mac — preflight ok: git python3
- 2026-12-10T18:35Z — andrea/orchestratore@mac — rilascio concordato (Valerio fermo, subentra Andrea)
- 2026-12-11T07:14Z — andrea/opus@mac — claim (era todo)
- 2026-12-11T07:14Z — andrea/opus@mac — preflight ok: git python3
- 2026-12-11T07:27Z — andrea/orchestratore@mac — deliver eea161a7a89b08e4675f60070ca090c4bbce4f8d — owner andrea/opus@mac — vista multi-repo per macro-spec, rami permanenti per repo, backport_pending in Decisioni tue, POST /action/backport asincrono CSRF-safe e test E2E ok — persona=andrea — membro=n/d — modello=github-copilot/claude-opus-5.5
- 2026-12-11T07:32Z — andrea/orchestratore@mac — review approve eea161a7a89b08e4675f60070ca090c4bbce4f8d — giro 1 — revisore andrea/codex@mac — reviews/T-035-04/round-1.json — persona=andrea — membro=n/d — modello=github-copilot/gpt-5.3-codex
- 2026-12-11T07:32Z — andrea/opus@mac — done
