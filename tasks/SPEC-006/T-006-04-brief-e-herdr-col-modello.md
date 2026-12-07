---
id: T-006-04
spec: SPEC-006
title: Brief e Herdr con il modello del membro scelto
status: in-progress
owner: andrea/codex@mac
claimed_at: 2026-12-07T14:42Z
branch: task/T-006-04-brief-e-herdr-col-modello
delivered_commit:
approved_commit: 
review_round:
criteria_format: ids
depends_on: T-006-02,T-000-06,T-000-07
created_at: 2026-12-06
---

# T-006-04 — Brief e Herdr con il modello del membro scelto

## Obiettivo
Il worker e il revisore partono con il client e il modello del membro assegnato.

## File toccati
- `scaffold/common/tools/task-herdr.sh`
- `scaffold/common/AGENTIC.md`
- `tests/test.sh`

## Criteri di accettazione
- [ ] AC-1: Il brief indica client e modello del membro scelto.
- [ ] AC-2: Il launcher Herdr avvia il client con quel modello; l'avvio diretto documenta lo stesso comando.
- [ ] AC-3: Test con CLI simulata: il modello passato al client è quello del membro.
- [ ] AC-4: `bash tests/test.sh` verde, nessuna regressione.

## Note

## Log
- 2026-12-07T14:42Z — andrea/codex@mac — claim (era todo)
- 2026-12-07T14:42Z — andrea/codex@mac — preflight ok
