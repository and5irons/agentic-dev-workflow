---
id: T-040-03
spec: SPEC-040
title: Documentazione flusso as-is compatto cross-repo (develop->develop, codice fonte di verità)
status: in-progress
owner: andrea/worker-4@mac
claimed_at: 2026-12-11T14:30Z
branch: task/T-040-03-documentazione-flusso-as-is-compatto-cro
delivered_commit:
approved_commit: 
review_round:
criteria_format: ids
depends_on: 
level: base
requires:
external_spec:
external_id:
created_at: 2026-12-11T14:26Z
---

# T-040-03 — Documentazione flusso as-is compatto cross-repo (develop->develop, codice fonte di verità)

## Obiettivo
Documentare nel workflow la convenzione multi-repo per documentazione as-is compatta verificata dal codice, grafi AST dei sottorepo e flusso `develop -> develop`.

## File toccati
- `WORKFLOW.md`
- `scaffold/common/WORKFLOW.md`
- `README.md`
- `tests/test-doc-graphify-multirepo.sh` (nuovo)

## Ambiente richiesto
Solo git, bash e python3.

## Livello del modello
- `base`.

## Criteri di accettazione
- [ ] AC-1: `WORKFLOW.md` (e `scaffold/common/WORKFLOW.md`) e `README.md` documentano chiaramente: scelta opt-in dei grafi AST nei sottorepo, uso di `.graphifyignore`, documentazione as-is compatta verificata dal codice per ridurre i token.
- [ ] AC-2: È esplicitato che il codice è fonte di verità per l'as-is senza riscrivere automaticamente spec congelate (eventuali divergenze solo segnalate) e che l'aggiornamento documentale usa il flusso `develop → develop` senza propagazione automatica su `release`/`master`.
- [ ] AC-3: `WORKFLOW.md` e `scaffold/common/WORKFLOW.md` sono allineati e `bash tests/test-doc-graphify-multirepo.sh` + `bash tools/task.sh check` passano.

## Note

## Log
- 2026-12-11T14:30Z — andrea/worker-4@mac — claim (era todo)
- 2026-12-11T14:30Z — andrea/worker-4@mac — preflight ok
