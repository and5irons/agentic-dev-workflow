---
id: T-006-02
spec: SPEC-006
title: Livelli e persona@macchina in team.tsv, who-can --mine
status: in-progress
owner: andrea/claude@mac
claimed_at: 2026-12-06T09:07Z
branch: task/T-006-02-livelli-e-squadre
delivered_commit:
approved_commit: 
review_round:
criteria_format: ids
depends_on: T-003-04,T-006-01
created_at: 2026-12-06
---

# T-006-02 — Livelli e persona@macchina in team.tsv, who-can --mine

## Obiettivo
Ogni membro della squadra ha persona, macchina e livelli; ciascuno vede la propria squadra.

## File toccati
- `scaffold/common/team.tsv`
- `scaffold/stacks/`
- `scaffold/common/tools/task.sh`
- `tests/test.sh`

## Criteri di accettazione
- [ ] AC-1: `team.tsv` ha le colonne `persona@macchina` e `livelli`; `check` le valida.
- [ ] AC-2: `who-can` esclude i membri `base` per i task `forte`; `--mine` limita alla squadra della persona corrente.
- [ ] AC-3: Analisi e revisione non sono assegnabili a un membro solo `base`.
- [ ] AC-4: `bash tests/test.sh` verde, nessuna regressione.

## Note

## Log
- 2026-12-06T09:07Z — andrea/claude@mac — claim (era todo)
