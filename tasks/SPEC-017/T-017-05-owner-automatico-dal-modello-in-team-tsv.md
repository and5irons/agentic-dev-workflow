---
id: T-017-05
spec: SPEC-017
title: Owner automatico dal modello in team.tsv e supporto client pi
status: done
level: forte
owner: gentili76/pi@mac
claimed_at: 2026-12-10T10:23Z
branch: task/T-017-05-owner-automatico-dal-modello-in-team-tsv
depends_on:
created_at: 2026-12-10T08:12Z
approved_commit: 8521f4d5991b717b833093ca56c5b6f7e33942fc
review_mode: report
delivered_commit: 8521f4d5991b717b833093ca56c5b6f7e33942fc
delivery_base: 688e37b340f84d2c7c4517e9170219e7d9e6772f
review_round: 1
review_report: reviews/T-017-05/round-1.json
---

# T-017-05 — Owner automatico dal modello in team.tsv e supporto client pi

## Obiettivo
Aggiungere il supporto nativo al client `pi` (inclusi modelli `provider/id` come `github-copilot/...`) in `tools/clients.sh` e permettere a `task.sh claim --member <membro>` di derivare la parte agente dell'owner dal modello configurato in `team.tsv`.

## File toccati
- `tools/clients.sh`
- `scaffold/common/tools/clients.sh`
- `tools/task.sh`
- `scaffold/common/tools/task.sh`
- `tests/test-clients-pi.sh`

## Criteri di accettazione
- [ ] AC-1: `tools/clients.sh` (e copia in `scaffold/common/tools/clients.sh`) include `pi` nella mappa dei client supportati con costruzione corretta del comando (flag `--model` per modelli `provider/id`, incluso `github-copilot/...`).
- [ ] AC-2: `task.sh claim T-NNN-NN --member <membro>` (quando `team.tsv` definisce un modello per quel membro) può derivare la parte agente dell'owner dal modello configurato (sanitizzato per il formato `persona/agente@macchina`) in modo che la postazione mostri il modello effettivo; senza `--member` il comportamento resta invariato.
- [ ] AC-3: Copie radice↔scaffold identiche; `bash tests/test-clients-pi.sh` copre client `pi`, modelli `provider/id` e `claim --member`; `bash tools/task.sh check` passa.

## Note
Test isolati in `tests/test-clients-pi.sh`.

## Log
- 2026-12-10T10:23Z — gentili76/pi@mac — claim (era todo)
- 2026-12-10T10:23Z — gentili76/pi@mac — preflight ok
- 2026-12-10T10:26Z — gentili76/pi@mac — deliver 8521f4d5991b717b833093ca56c5b6f7e33942fc — owner gentili76/pi@mac — Passati test-clients-pi.sh (mock CLI, modello provider/id, owner su board, claim compatibile e fallback), test-herdr.sh e task.sh check. Suite generale non rieseguita. — persona=gentili76 — membro=n/d — modello=n/d
- 2026-12-10T10:28Z — gentili76/pi-review@mac — review approve 8521f4d5991b717b833093ca56c5b6f7e33942fc — giro 1 — revisore gentili76/pi-review@mac — reviews/T-017-05/round-1.json — persona=gentili76 — membro=n/d — modello=n/d
- 2026-12-10T10:28Z — gentili76/pi@mac — done
