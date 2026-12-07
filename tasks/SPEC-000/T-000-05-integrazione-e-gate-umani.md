---
id: T-000-05
spec: SPEC-000
title: Integrazione, identità operative e gate umani
status: in-progress
owner: andrea/codex@mac
claimed_at: 2026-12-07T00:09Z
branch: task/T-000-05-integrazione-e-gate-umani
depends_on: T-000-04
created_at: 2026-12-04
approved_commit: 
---

# T-000-05 — Integrazione, identità operative e gate umani

## Obiettivo
Fare integrare il solo commit approvato mediante un orchestratore autorizzato.

## File toccati
- `scaffold/common/tools/task.sh`
- `scaffold/common/.taskflow`
- `scaffold/ci/github/.github/workflows/taskflow.yml`
- `scaffold/ci/gitlab/.gitlab-ci.yml`
- `tests/test.sh`

## Criteri di accettazione
- [ ] Worker e revisore non possono integrare tramite le credenziali e i checkout del pilota. Il revisore ha sorgenti in sola lettura e area temporanea scrivibile.
- [ ] Un’integrazione autorizzata rivalida SHA e referto. Stato done e codice entrano nello stesso aggiornamento, anche dopo un conflitto o una corsa simulata.
- [ ] Un cambio pertinente della base fa rieseguire le prove mirate interessate sulla combinazione effettiva. Un nuovo SHA del task richiede nuova revisione. Le suite ampie seguono il piano del blocco.
- [ ] Freeze e merge verso main richiedono un’azione umana. La prova copre anche il rifiuto delle credenziali dei ruoli agentici su main.

## Note
RF-4, RF-6. Dichiarare nelle prove quali vincoli dipendono da Git, dall’isolamento locale e dalle policy del remoto.

## Log
- 2026-12-07T00:09Z — andrea/codex@mac — claim (era todo)
- 2026-12-07T00:10Z — andrea/codex@mac — preflight ok
