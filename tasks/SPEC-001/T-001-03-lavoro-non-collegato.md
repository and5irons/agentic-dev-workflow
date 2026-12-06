---
id: T-001-03
spec: SPEC-001
title: Lavoro non collegato e adopt
status: done
owner: andrea/claude@mac
claimed_at: 2026-12-06T02:37Z
branch: task/T-001-03-lavoro-non-collegato
depends_on: T-001-01
created_at: 2026-12-06
approved_commit: c741d4f91b34474565751e15eb3a64b4d1bb7021
---

# T-001-03 — Lavoro non collegato e adopt

## Obiettivo
Il board elenca rami e PR senza task; `task.sh adopt <ramo> T-NNN-NN` li collega.

## File toccati
- `scaffold/common/tools/task.sh`
- `tools/task.sh`
- `tests/test.sh`

## Criteri di accettazione
- [ ] Un ramo `feature/x` creato a mano compare in `non_collegati` con la proposta
- [ ] `adopt` registra il ramo nel task senza riscriverne la storia, ed è rifiutato se il task ha già un ramo diverso
- [ ] Dopo `adopt` il ramo sparisce dai non collegati
- [ ] `bash tests/test.sh` verde su Linux e macOS, nessuna regressione

## Note
RF-5. Spunto: factory-adopt.py di Walden Agentic Factory.

## Log
- 2026-12-06T02:37Z — andrea/claude@mac — claim (era todo)
- 2026-12-06T02:42Z — andrea/revisore@cloud — review approve c741d4f91b34474565751e15eb3a64b4d1bb7021 — cmp scaffold/tools ok, bash -n ok, test.sh 201 ok 0 falliti; diff solo nei 3 File toccati, nessun tasks/specs; sandbox: feature/x e nomi con " & < > in non_collegati, JSON valido; fix/T-NNN-NN propone adopt solo su task aperto senza ramo; adopt lascia SHA del ramo invariato e committa solo il task su develop; rifiuti verificati: non sul remoto, task done, task con altro ramo, ramo di altro task, develop; dopo adopt sparisce; claim/worktree/pause/riclaim agentici mantengono il ramo adottato; fetch +refs/heads/* --prune conserva origin/HEAD
- 2026-12-06T02:43Z — andrea/claude@mac — done
