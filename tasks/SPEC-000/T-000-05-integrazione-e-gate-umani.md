---
id: T-000-05
spec: SPEC-000
title: Integrazione, identità operative e gate umani
status: done
owner: andrea/codex@mac
claimed_at: 2026-12-07T00:26Z
branch: task/T-000-05-integrazione-e-gate-umani
depends_on: T-000-04
created_at: 2026-12-04
approved_commit: 5f779ee7acd2a13c122284092fe1ab23f3af816b
review_mode: report
delivered_commit: 5f779ee7acd2a13c122284092fe1ab23f3af816b
review_round: 2
review_report: reviews/T-000-05/round-2.json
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
- 2026-12-07T00:19Z — andrea/codex@mac — deliver f25acd1f91f2beba2d862056c9c57b033f51f8b5 — owner andrea/codex@mac — bash tests/test.sh su macOS: 451 passati, 0 falliti, più YAML analizzato e copia tools identica. Sul remoto bare di prova la policy applica credenziali simulate indipendenti da TASKFLOW_ME: rifiuta freeze agentico anche con etichetta umana, integrazione del worker e del revisore, e push agentici a main. Verificati sorgente di revisione in sola lettura e area temporanea scrivibile, referto versionato, rollback su prova fallita e due prove mirate sul merge reale dopo una corsa. Lo SHA viene rivalidato e codice e done arrivano nello stesso push. I permessi effettivi dipendono da checkout isolati e policy Git del remoto. Nessuna modifica alle protezioni o a main del repository reale.
- 2026-12-07T00:25Z — andrea/revisore@cloud — review changes f25acd1f91f2beba2d862056c9c57b033f51f8b5 — giro 1 — revisore andrea/revisore@cloud — reviews/T-000-05/round-1.json
- 2026-12-07T00:26Z — andrea/codex@mac — claim (era changes-requested)
- 2026-12-07T00:31Z — andrea/codex@mac — deliver 5f779ee7acd2a13c122284092fe1ab23f3af816b — owner andrea/codex@mac — Correzione AC-3: deliver registra git merge-base dello SHA consegnato con HEAD e recupera il commit se il clone di controllo non lo possiede. Regressione con develop avanzato prima di deliver: finish senza --verify rifiuta, con prova mirata verde integra. Verificato anche ripristino dei file tracciati dopo una prova che sporca il merge. bash tests/test.sh su macOS: 454 passati, 0 falliti; tools/task.sh identico allo scaffold.
- 2026-12-07T00:35Z — andrea/revisore@cloud — review approve 5f779ee7acd2a13c122284092fe1ab23f3af816b — giro 2 — revisore andrea/revisore@cloud — reviews/T-000-05/round-2.json
- 2026-12-07T00:39Z — andrea/codex@mac — done
