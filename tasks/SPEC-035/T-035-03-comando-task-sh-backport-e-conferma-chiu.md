---
id: T-035-03
spec: SPEC-035
title: Comando task.sh backport e conferma chiusura spec su hub
status: done
owner: valerio-svg/pi@mac
claimed_at: 2026-12-10T18:04Z
branch: task/T-035-03-comando-task-sh-backport-e-conferma-chiu
delivered_commit: b9cc60b276430cceff241bdf0b96ce2951648b92
approved_commit: b9cc60b276430cceff241bdf0b96ce2951648b92
review_round: 1
criteria_format: ids
depends_on: T-035-02
level: forte
requires: git
external_spec:
external_id:
created_at: 2026-12-10T16:52Z
review_mode: report
delivery_base: c0989afae1ba8b1c6c61238eb01c92fdc8b20dd7
review_report: reviews/T-035-03/round-1.json
---

# T-035-03 — Comando task.sh backport e conferma chiusura spec su hub

## Obiettivo
Implementare `task.sh backport` per eseguire e tracciare i merge secondari sui repo fratelli e garantire che la macro-spec sull'hub passi a `done` solo dopo la chiusura e conferma di tutti i `backport_pending`.

## File toccati
- `tools/task.sh` e `scaffold/common/tools/task.sh`
- `tests/test-hub-multirepo-branches.sh` *(estensione ciclo completo `finish` → `backport` → chiusura spec)*

## Ambiente richiesto
- `git`: test end-to-end multi-repo con cherry-pick/merge e gestione conflitti.

## Livello del modello
- `forte`: gestisce transazioni multi-repo, backport idempotente/sicuro, conflitti puliti e chiusura atomica della spec sull'hub.

## Criteri di accettazione
- [ ] AC-1: `finish` su un task con `backport_pending` non vuoto NON chiude la spec a `done`, ma registra `backport_pending` sul task nell'hub e lo espone in `board` / `board --json`.
- [ ] AC-2: `bash tools/task.sh backport T-NNN-NN [--into <ramo> | --all]` applica lo SHA approvato sul ramo secondario del repo fratello (o apre PR se `FINISH_MODE_<repo>=pr`), registra l'esito nel log del task e rimuove il ramo completato da `backport_pending` sull'hub.
- [ ] AC-3: In caso di conflitto durante il backport, il comando interrompe l'operazione senza lasciare il repo fratello in stato sporco e senza rimuovere il ramo da `backport_pending`.
- [ ] AC-4: Quando tutti i task e tutti i `backport_pending` della spec sono completati e confermati sull'hub, la spec passa automaticamente a `done` (e aggiorna la retrospettiva); `tests/test.sh` e `tests/test-hub-multirepo-branches.sh` passano.

## Note

## Log
- 2026-12-10T18:04Z — valerio-svg/pi@mac — claim (era todo)
- 2026-12-10T18:05Z — valerio-svg/pi@mac — preflight ok: git
- 2026-12-10T18:18Z — valerio-svg/pi@mac — deliver b9cc60b276430cceff241bdf0b96ce2951648b92 — owner valerio-svg/pi@mac — test-hub-multirepo-branches.sh ok, test-init-wizard.sh ok, test-spec-branches.sh ok, task.sh check ok, cmp ok — persona=valerio-svg — membro=n/d — modello=n/d
- 2026-12-10T18:20Z — valerio-svg/opus-reviewer@mac — review approve b9cc60b276430cceff241bdf0b96ce2951648b92 — giro 1 — revisore valerio-svg/opus-reviewer@mac — reviews/T-035-03/round-1.json — persona=valerio-svg — membro=n/d — modello=n/d
- 2026-12-10T18:20Z — valerio-svg/pi@mac — done
