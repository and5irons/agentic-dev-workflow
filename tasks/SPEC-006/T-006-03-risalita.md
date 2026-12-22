---
id: T-006-03
spec: SPEC-006
title: Risalita del livello al giro respinto e log di membro e modello
status: done
owner: andrea/codex@mac
claimed_at: 2026-12-07T00:51Z
branch: task/T-006-03-risalita
delivered_commit: c53297b443736a277aad40e8d29bb789b32e5162
approved_commit: c53297b443736a277aad40e8d29bb789b32e5162
review_round: 1
criteria_format: ids
depends_on: T-006-01,T-000-04
created_at: 2026-12-06
review_mode: report
delivery_base: 23156f8242f70d9e5b24024bdf25a5a1fd8688ab
review_report: reviews/T-006-03/round-1.json
---

# T-006-03 — Risalita del livello al giro respinto e log di membro e modello

## Obiettivo
Un task base respinto passa a forte, e il log dice chi e con quale modello ha consegnato e rivisto.

## File toccati
- `scaffold/common/tools/task.sh`
- `tests/test.sh`

## Criteri di accettazione
- [ ] AC-1: Un verdetto `changes` su un task `level: base` porta il task a `level: forte`, con la riga nel log.
- [ ] AC-2: Il livello non scende mai da solo.
- [ ] AC-3: Consegne e verdetti registrano persona, membro e modello quando noti; altrimenti `n/d`.
- [ ] AC-4: `bash tests/test.sh` verde, nessuna regressione.

## Note

## Log
- 2026-12-07T00:51Z — andrea/codex@mac — claim (era todo)
- 2026-12-07T00:52Z — andrea/codex@mac — preflight ok
- 2026-12-07T00:58Z — andrea/codex@mac — deliver c53297b443736a277aad40e8d29bb789b32e5162 — owner andrea/codex@mac — Suite su Bash 3.2: 464 ok, 0 falliti. Il primo rifiuto promuove base a forte; consegna e verdetto registrano il membro e il modello effettivo se comunicati. Per T-003-05: test automatico del file di esempio, decisione sul coordinamento nel tempo attivo o come subtotale separato, controllo dei riferimenti causa_id e totale del costo di coordinamento per ciclo.
- 2026-12-08T08:46Z — andrea/revisore@cloud — review approve c53297b443736a277aad40e8d29bb789b32e5162 — giro 1 — revisore andrea/revisore@cloud — reviews/T-006-03/round-1.json
- 2026-12-08T08:56Z — andrea/codex@mac — done
