---
id: T-006-04
spec: SPEC-006
title: Brief e Herdr con il modello del membro scelto
status: done
owner: andrea/codex@mac
claimed_at: 2026-12-07T14:42Z
branch: task/T-006-04-brief-e-herdr-col-modello
delivered_commit: f473ee79f7d34d0568ce8f92bc183e2cfc6d53fa
approved_commit: f473ee79f7d34d0568ce8f92bc183e2cfc6d53fa
review_round: 1
criteria_format: ids
depends_on: T-006-02,T-000-06,T-000-07
created_at: 2026-12-06
review_mode: report
delivery_base: 4d24a122ca018afd9b3606bbec8e85d0403c0e02
review_report: reviews/T-006-04/round-1.json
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
- 2026-12-07T14:47Z — andrea/codex@mac — deliver f473ee79f7d34d0568ce8f92bc183e2cfc6d53fa — owner andrea/codex@mac — bash tests/test.sh su macOS Bash 3.2: 467 ok, 0 falliti. Client e modello da team.tsv confermato per Herdr e avvio diretto, brief con membro e modello richiesto; default trattato come default del client. AGENTIC.md radice riallineato. In questo repo il nuovo launcher è quello dello scaffold, come precisato nella guida.
- 2026-12-08T08:46Z — andrea/revisore@cloud — review approve f473ee79f7d34d0568ce8f92bc183e2cfc6d53fa — giro 1 — revisore andrea/revisore@cloud — reviews/T-006-04/round-1.json
- 2026-12-08T08:59Z — andrea/codex@mac — done
