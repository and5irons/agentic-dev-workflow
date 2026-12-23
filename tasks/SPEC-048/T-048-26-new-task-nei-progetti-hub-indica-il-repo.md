---
id: T-048-26
spec: SPEC-048
title: new-task nei progetti hub indica il repository
status: done
owner: andrea/worker-sonnet@mac
claimed_at: 2026-12-23T08:59Z
branch: task/T-048-26-new-task-nei-progetti-hub-indica-il-repo
delivered_commit: 69ccb44f59ff87a37b7efa9bb4ec499aca6017f1
approved_commit: 69ccb44f59ff87a37b7efa9bb4ec499aca6017f1
review_round: 1
criteria_format: ids
depends_on: T-048-22
covers: R7.AC2
level: forte
estimate: 60m
requires: git, python3
external_spec:
external_id:
walden_feature:
walden_task:
created_at: 2026-12-23T08:56Z
review_mode: report
delivery_base: 203304be29c953642308fcbf2fc1da6bfd2d6b3a
model: claude-sonnet-5.5
tokens: 68290
cache_tokens: 2726960
cost_usd: 0.6172
credits: 61.72
credit_source: estimated
usage_breakdown: worker|claude-sonnet-5.5|68290|2726960|0.6172|1|0
review_report: reviews/T-048-26/round-1.json
review_model: claude-sonnet-5.5
---

# T-048-26 — new-task nei progetti hub indica il repository

## Obiettivo
In un hub con `REPOS`, `task.sh new-task` scrive `repo:` nel task (opzione `--repo <nome|hub>` o deduzione dal contesto) oppure si ferma con un errore chiaro prima di prenotare l'ID, invece di creare un task che `check` e l'hook di pre-commit rifiutano a posteriori.

## File toccati
- `tools/task.sh` (copia identica in `scaffold/common/tools/task.sh`): `cmd_new_task`, `_new_task_apply`, aiuto.
- `WORKFLOW.md`, `SKILL.md`, `README.md`, `CHANGELOG.md` (e i mirror `scaffold/common/WORKFLOW.md`, `dist/SKILL.single.md`): uso di `--repo`.
- `tests/test-new-task-hub-repo.sh` (nuovo) e, solo per i `new-task` ora ambigui, i test dedicati già esistenti che creano task in hub multirepo.
- Fuori perimetro: `tests/test.sh` (lo riallinea T-048-24).

## Ambiente richiesto
- `git`: remoto locale e cloni di prova.
- `python3`: motore e fixture.

## Verifica preliminare fattibilità
Prima di modificare file verificare spec congelata, dipendenze, checkout e policy rami. Se manca un prerequisito obbligatorio fermarsi e segnalare il blocco.

## Livello del modello
`forte` — correzione del motore con regole di deduzione e compatibilità con i test esistenti.

## Criteri di accettazione
- [ ] AC-1: In un hub con `REPOS`, `new-task SPEC-NNN "T" --repo <nome>` (anche `--repo=<nome>`) crea il task con `repo: <nome>` e, con `PUSH=1` e hook di pre-commit attivi, il commit di stato riesce e `check` passa; `--repo hub` scrive `repo: hub`.
- [ ] AC-2: Senza `--repo`, in un hub con `REPOS` di un solo repository (spec non `repo: hub`) il task riceve quel repository e il comando dice quale ha dedotto; con la spec `repo: hub` non si scrive nulla e il task resta dell'hub; con più repository e nessuna indicazione il comando termina con errore non zero che elenca i repository dichiarati e `hub`, senza creare file, commit né consumare un numero di task.
- [ ] AC-3: `--repo` con nome non dichiarato in `REPOS`, vuoto o senza valore, oppure in un progetto senza `REPOS`, fallisce con messaggio chiaro e nessun file o commit; senza `REPOS` il comportamento di `new-task` è invariato.
- [ ] AC-4: `new-task --walden-task` in un hub applica la stessa regola ai task creati, senza sovrascrivere un `repo:` già presente.
- [ ] AC-5: L'aiuto (`new-task --help`, uso in `task.sh help`) e la documentazione citano `--repo`; `tools/task.sh` e la copia in `scaffold/common/tools/` restano identici.
- [ ] AC-6: Un test di regressione dedicato (`tests/test-new-task-hub-repo.sh`, con `PUSH=1`, hook attivi e più repository) copre AC-1…AC-4 e passa; i test dedicati già esistenti toccati dalla nuova regola passano; nessun controllo rimosso o reso sempre vero.

## Verifica
```bash
bash tests/test-new-task-hub-repo.sh
bash tests/test-check-isolation-and-hub-repo.sh
bash tests/test-hub-multirepo-branches.sh
```
Esito atteso: codice 0.

## Note
Difetto del motore emerso dai 7 fallimenti della sezione hub di `tests/test.sh` (vedi T-048-24): con `REPOS` e `PUSH=1` `new-task` creava il task senza `repo:` e il pre-commit lo rifiutava (`✗ T-… senza repo: in un hub con REPOS`), senza alcuna opzione per indicarlo. Autorizzato dall'utente come task di correzione della SPEC-048 prima della 0.7.7. Dopo questo task le aspettative di `tests/test.sh` che usano `new-task` in un hub multirepo dovranno passare `--repo <nome>` (o `--repo hub`) invece di aggiungere `repo:` dopo: lavoro di T-048-24. `sync-walden-tasks` (import in blocco) resta fuori perimetro.

## Log
- 2026-12-23T08:59Z — andrea/worker-sonnet@mac — claim (era todo)
- 2026-12-23T08:59Z — andrea/worker-sonnet@mac — preflight ok: git python3
- 2026-12-23T09:10Z — andrea/worker-sonnet@mac — deliver 69ccb44f59ff87a37b7efa9bb4ec499aca6017f1 — owner andrea/worker-sonnet@mac — Nuovo tests/test-new-task-hub-repo.sh (47 ok; rosso sul motore precedente), test dedicati hub aggiornati con --repo (test-board-json-v062, -multirepo-backport, -v06-config, test-hub-multirepo-branches, test-spec-branches, test-sync-adopt-lock, test-worktree-symlinks-and-hooks) tutti verdi; test-check-isolation-and-hub-repo, test-walden-adapter ok. Preesistenti e non legati: test-sync-adopt-lock sez.4, test-avvia-port-and-template (1), pilot.sh. tests/test.sh non toccato. — persona=andrea — membro=n/d — modello=claude-sonnet-5.5 — token=68290
- 2026-12-23T09:21Z — andrea/revisore@mac — review approve 69ccb44f59ff87a37b7efa9bb4ec499aca6017f1 — giro 1 — revisore revisore-indipendente/claude-sonnet-5.5 — reviews/T-048-26/round-1.json — persona=revisore-indipendente/claude-sonnet-5.5 — membro=revisore — modello=claude-sonnet-5.5
- 2026-12-23T09:23Z — andrea/worker-sonnet@mac — done
