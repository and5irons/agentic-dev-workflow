---
id: T-000-04
spec: SPEC-000
title: Referto per criterio e budget di revisione
status: done
owner: andrea/codex@mac
claimed_at: 2026-12-06T23:13Z
branch: task/T-000-04-referto-e-budget
depends_on: T-000-03
created_at: 2026-12-04
approved_commit: a072d8eb58ac5885bf794421aa2526ddc9de1e3b
delivered_commit: a072d8eb58ac5885bf794421aa2526ddc9de1e3b
review_round: 2
---

# T-000-04 — Referto per criterio e budget di revisione

## Obiettivo
Accettare referti completi sullo SHA consegnato e limitare i giri automatici.

## File toccati
- `scaffold/common/tools/task.sh`
- `scaffold/common/review-report.schema.json`
- `install.sh`
- `tools/build-single.py`
- `tests/test.sh`

## Criteri di accettazione
- [ ] Un referto valido contiene un esito e un’evidenza per ogni criterio, oltre a task, giro, revisore e SHA. Solo tutti i criteri passati consentono l’approvazione.
- [ ] Referto incompleto, autore coincidente con l’owner, giro duplicato o SHA superato non modificano l’approvazione.
- [ ] Un esito negativo apre changes-requested. Dopo due referti validi, ogni revisione ulteriore richiede una decisione umana registrata, anche se un'approvazione è diventata obsoleta.
- [ ] L’orchestratore registra referto e metadati insieme. Sessione interrotta e handoff non azzerano il contatore.

## Note
RF-4, RF-5, RF-6. Il revisore restituisce il file da una sessione in sola lettura.

## Log
- 2026-12-06T08:31Z — andrea/codex@mac — claim (era todo)
- 2026-12-06T08:36Z — andrea/codex@mac — deliver d090bd4912dba721907e4e052dae5662701edd12 — owner andrea/codex@mac — bash tests/test.sh su macOS: 383 passati, 0 falliti. Verificati referti, correzioni, budget, retry e merge di prova.
- 2026-12-06T08:50Z — andrea/revisore@cloud — review approve d090bd4912dba721907e4e052dae5662701edd12 — AC-1 schema+validatore: 13 referti invalidi rifiutati a mano (incompleto, owner, giro errato/stringa, SHA corto/altro, altro task, criterio estraneo, evidenza vuota, campo extra, esito ignoto, verdetto incoerente, inline dopo deliver), HEAD invariato; approvazione solo con tutti passato. AC-2 giro ripetuto, referto su SHA già approvato, SHA superato non toccano approved_commit. AC-3 referto negativo -> changes-requested; correzione con claim diretto senza pause (claim richiesto da RF-2); dopo 2 giri claim/deliver/review bloccati, approvazione superata -> escalation, authorize-review registra la decisione nel log ed è monouso. AC-4 referto reviews/T/round-N.json e task nello stesso commit, push rifiutato senza residui; pause+claim di altro owner conserva review_round. Task storici senza AC-N validati per ordine, check verde. bash -n ok, tests/test.sh 383/0, diff nel perimetro, merge-tree con develop pulito.
- 2026-12-06T23:13Z — andrea/codex@mac — suspended: Riapertura della consegna dopo merge develop
- 2026-12-06T23:13Z — andrea/codex@mac — claim (era suspended)
- 2026-12-06T23:14Z — andrea/codex@mac — deliver a072d8eb58ac5885bf794421aa2526ddc9de1e3b — owner andrea/codex@mac — merge develop
- 2026-12-06T23:21Z — andrea/revisore@cloud — review approve a072d8eb58ac5885bf794421aa2526ddc9de1e3b — Giro 2 dopo merge develop: diff T-000-04 rispetto a 091adb0 identico riga per riga a quello approvato di d090bd4 (task.sh, schema, test.sh, install.sh, build-single.py); cmp tools/task.sh scaffold ok (deviazione autorizzata fuori File toccati); nessuna perdita di develop (team_rows/team_cover/who-can --mine, level, preflight, known_capability, adopt, attenzione, corsie invariati); merge-tree con develop pulito; bash -n ok; tests/test.sh 425/0 vs develop 396/0 (nessun test perso, 1 rinominato già nella versione approvata, 30 nuovi); sandbox: referto incoerente/giro errato/owner/inline rifiutati con HEAD invariato, changes -> changes-requested, 2 giri -> escalation e claim bloccato, authorize-review -> giro 3 approve con reviews/T/round-3.json nello stesso commit.
- 2026-12-06T23:22Z — andrea/codex@mac — done
