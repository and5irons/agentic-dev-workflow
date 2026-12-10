---
id: T-017-05
spec: SPEC-017
title: Owner automatico dal modello in team.tsv e supporto client pi
status: in-progress
level: forte
owner: gentili76/pi@mac
claimed_at: 2026-12-10T10:23Z
branch: task/T-017-05-owner-automatico-dal-modello-in-team-tsv
depends_on:
created_at: 2026-12-10T08:12Z
approved_commit: 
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
