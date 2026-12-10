---
id: T-027-02
spec: SPEC-027
title: finish su merge_into (standalone e multi-ramo) e comando task.sh backport
status: done
level: forte
estimate: 35m
owner: gentili76/pi@mac
claimed_at: 2026-12-10T14:40Z
branch: task/T-027-02-finish-su-merge-into-standalone-e-multi
delivered_commit: 7115473b35c826dc2644742e01062b0172bdd22a
approved_commit: 7115473b35c826dc2644742e01062b0172bdd22a
review_round: 1
criteria_format: ids
depends_on: T-027-01
requires:
external_spec:
external_id:
created_at: 2026-12-10T14:15Z
review_mode: report
delivery_base: c65cd013006d1e195a44d5d75b03ca30d719124b
review_report: reviews/T-027-02/round-1.json
---

# T-027-02 — finish su merge_into (standalone e multi-ramo) e comando task.sh backport

## Obiettivo
Adattare `finish` alla politica `merge_into` della spec (singolo ramo, `none`/standalone, multi-ramo come `release, develop`) e aggiungere `task.sh backport` + rilevazione in `board --json`.

## File toccati
- `tools/task.sh`
- `scaffold/common/tools/task.sh`
- `tests/test-spec-backport.sh`

## Criteri di accettazione
- [ ] AC-1: Con `merge_into: none` (`standalone`), `finish` chiude il task senza mergiare su `develop`; con singolo ramo integra su quel ramo; con più rami (es. `release, develop`) integra sul primo e marca il riallineamento pendente sui successivi.
- [ ] AC-2: `board --json` espone `base_branch`, `merge_into` e le decisioni `{"kind":"backport","spec":...,"target":...}` quando manca il riallineamento; `task.sh backport <SPEC|TASK>` riallinea il commit sul ramo secondario e chiude la decisione (fermandosi con errore chiaro in caso di conflitto).
- [ ] AC-3: `tools/task.sh` e `scaffold/common/tools/task.sh` identici byte per byte; `bash tests/test-spec-backport.sh`, `bash -n tools/task.sh` e `bash tools/task.sh check` passano.

## Note

## Log
- 2026-12-10T14:40Z — gentili76/pi@mac — claim (era todo)
- 2026-12-10T14:40Z — gentili76/pi@mac — preflight ok
- 2026-12-10T14:50Z — gentili76/pi@mac — deliver 7115473b35c826dc2644742e01062b0172bdd22a — owner gentili76/pi@mac — Passati test-spec-backport.sh su fixture locali e remote bare (standalone, singolo e multiplo, conflitto e ripresa) e task.sh check. Verificati anche test-spec-branches.sh e test-push-policy.sh (20 casi)., — persona=gentili76 — membro=n/d — modello=n/d
- 2026-12-10T14:57Z — gentili76/pi-review@mac — review approve 7115473b35c826dc2644742e01062b0172bdd22a — giro 1 — revisore gentili76/pi-review@mac — reviews/T-027-02/round-1.json — persona=gentili76 — membro=n/d — modello=n/d
- 2026-12-10T15:01Z — gentili76/pi@mac — done
