---
id: T-027-01
spec: SPEC-027
title: Campi spec_type/base_branch/merge_into, new-spec --wizard e worktree su base_branch
status: done
level: forte
estimate: 35m
owner: gentili76/pi@mac
claimed_at: 2026-12-10T14:30Z
branch: task/T-027-01-campi-spec-type-base-branch-merge-into-n
delivered_commit: 757ba5b55a810a177f21bb1c4f472d8f769abc66
approved_commit: 757ba5b55a810a177f21bb1c4f472d8f769abc66
review_round: 1
criteria_format: ids
depends_on:
requires:
external_spec:
external_id:
created_at: 2026-12-10T14:15Z
review_mode: report
delivery_base: bdf0638dc9b562a9079e5e37b0a35b0df60570db
review_report: reviews/T-027-01/round-1.json
---

# T-027-01 — Campi spec_type/base_branch/merge_into, new-spec --wizard e worktree su base_branch

## Obiettivo
Introdurre nelle spec i campi opzionali `spec_type:`, `base_branch:` e `merge_into:`, aggiungerli a `new-spec` (flag + `--wizard`), validarli in `check` e far partire `worktree` dal `base_branch` della spec.

## File toccati
- `tools/task.sh`
- `scaffold/common/tools/task.sh`
- `tests/test-spec-branches.sh`

## Criteri di accettazione
- [ ] AC-1: `new-spec "Titolo" [--type standard|hotfix|standalone|custom] [--base <ramo>] [--merge-into <rami|none>] [--wizard]` scrive i campi nel front matter (senza opzioni mantiene il default retrocompatibile); `check` valida `spec_type` e i nomi dei rami.
- [ ] AC-2: `task.sh worktree` di un task appartenente a una spec con `base_branch` esplicito crea il ramo del task a partire da quel ramo (invece di `BASE_BRANCH`), sia in mono-repo sia su repo fratello.
- [ ] AC-3: `tools/task.sh` e `scaffold/common/tools/task.sh` identici byte per byte; `bash tests/test-spec-branches.sh`, `bash -n tools/task.sh` e `bash tools/task.sh check` passano.

## Note

## Log
- 2026-12-10T14:30Z — gentili76/pi@mac — claim (era todo)
- 2026-12-10T14:30Z — gentili76/pi@mac — preflight ok
- 2026-12-10T14:34Z — gentili76/pi@mac — deliver 757ba5b55a810a177f21bb1c4f472d8f769abc66 — owner gentili76/pi@mac — Passati test-spec-branches.sh (wizard, validazione, mono-repo, fratello locale e clone remoto con stato locale), bash -n, task.sh check; passati anche test-push-policy.sh (20), test-post-worktree.sh e test-init-wizard.sh sul checkout di lavoro. Finish/backport fuori perimetro. — persona=gentili76 — membro=n/d — modello=n/d
- 2026-12-10T14:37Z — gentili76/pi-review@mac — review approve 757ba5b55a810a177f21bb1c4f472d8f769abc66 — giro 1 — revisore gentili76/pi-review@mac — reviews/T-027-01/round-1.json — persona=gentili76 — membro=n/d — modello=n/d
- 2026-12-10T14:37Z — gentili76/pi@mac — done
