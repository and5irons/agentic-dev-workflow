---
id: T-000-01
spec: SPEC-000
title: Stati di revisione e criteri con ID
status: in-progress
owner: andrea/codex@mac
claimed_at: 2026-12-06T01:01Z
branch: task/T-000-01-stati-e-criteri
depends_on:
created_at: 2026-12-04
approved_commit: 
---

# T-000-01 — Stati di revisione e criteri con ID

## Obiettivo
Rendere leggibili e verificabili gli stati di sviluppo e revisione nei metadati dei task.

## File toccati
- `scaffold/common/tools/task.sh`
- `scaffold/common/tasks/_TEMPLATE.md`
- `scaffold/stacks/godot/tasks/_TEMPLATE.md`
- `tests/test.sh`

## Criteri di accettazione

- [ ] `available` termina con codice 0 quando la lettura riesce, anche con una lista vuota o con l'ultimo task bloccato da dipendenze.
- [ ] I task validi usano in-review e changes-requested e list mostra consegna, approvazione e contatore quando presenti.
- [ ] check respinge combinazioni incoerenti di stato, owner e consegna, oltre ai criteri duplicati nei task agentici nuovi.
- [ ] I task delle installazioni esistenti restano leggibili. La suite del flusso classico passa.

## Note
RF-1, RF-4. Definire la compatibilità dei campi prima di aggiungere i comandi che li scrivono.

## Log
- 2026-12-06T01:01Z — andrea/codex@mac — claim (era todo)
