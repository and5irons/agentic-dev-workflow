---
id: T-000-11
spec: SPEC-000
title: Verifiche di blocco e riuso delle evidenze
status: in-progress
owner: andrea/codex@mac
claimed_at: 2026-12-07T14:47Z
branch: task/T-000-11-verifiche-di-blocco-e-riuso-delle-eviden
depends_on: T-000-05,T-000-07
created_at: 2026-12-04T15:46Z
approved_commit: 
---

# T-000-11 — Verifiche di blocco e riuso delle evidenze

## Obiettivo
Consentire all'orchestratore di eseguire una build o suite ampia sul blocco integrato e usare l'esito come prova di rilascio.

## File toccati
- `scaffold/common/AGENTIC.md`
- `scaffold/common/tools/task.sh`
- `docs/verifiche-di-blocco.md`
- `tests/test-block-checks.sh`

## Criteri di accettazione

- [ ] Un task di verifica di blocco è visibile nella coda e parte quando tutte le sue dipendenze sono integrate. I microtask continuano a richiedere le proprie prove mirate.
- [ ] La prova condivisa identifica SHA, comando o profilo, ambiente, input e risultato. Due richieste per la stessa prova valida non accodano due build.
- [ ] Un esito fallito, un input cambiato o una prova mancante impedisce di considerare pronto il blocco. Un commit di soli metadati mantiene riusabile una prova se l'identità degli input è verificabile.
- [ ] Il collaudo usa due task e un controllo ampio, con casi di verifica anticipata per modifiche Gradle condivise e invalidazione a seguito di cambi pertinenti.

## Note

RF-10. Lo specialista sceglie criteri, ambito e soglie del blocco. L'orchestratore
accoda l'esecuzione, rende consultabile l'esito dalla coda e segnala il gate umano.

## Log
- 2026-12-07T14:47Z — andrea/codex@mac — claim (era todo)
- 2026-12-07T14:47Z — andrea/codex@mac — preflight ok
