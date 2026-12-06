---
id: T-003-03
spec: SPEC-003
title: preflight e blocco in worktree
status: in-progress
owner: andrea/claude@mac
claimed_at: 2026-12-06T08:04Z
branch: task/T-003-03-preflight
delivered_commit:
approved_commit: 
review_round:
criteria_format: ids
depends_on: T-003-02,T-000-02
created_at: 2026-12-06
---

# T-003-03 — preflight e blocco in worktree

## Obiettivo
Prima di lavorare, il task verifica di avere l'ambiente che richiede.

## File toccati
- `scaffold/common/tools/task.sh`
- `tests/test.sh`

## Criteri di accettazione
- [ ] AC-1: `task.sh preflight T-NNN-NN` esegue le sonde del task ed elenca cosa manca con i suggerimenti.
- [ ] AC-2: In modalità agentica `worktree` esegue il preflight e non apre il checkout se manca una capacità.
- [ ] AC-3: L'esito, ok o ko con le capacità mancanti, finisce nel log del task con owner e macchina.
- [ ] AC-4: Con un preflight ko il comando elenca i membri di `team.tsv` che dichiarano le capacità mancanti.
- [ ] AC-5: `--skip-preflight "motivo"` è accettato solo con il motivo, che va nel log.
- [ ] AC-6: `bash tests/test.sh` verde, nessuna regressione.

## Note
RF-3. La postazione (SPEC-001) legge l'esito dal log.

## Log
- 2026-12-06T08:04Z — andrea/claude@mac — claim (era todo)
