---
id: T-021-01
spec: SPEC-021
title: Wizard interattivo tools/init-wizard.sh e install.sh --wizard
status: done
level: forte
estimate: 45m
owner: gentili76/pi@mac
claimed_at: 2026-12-10T10:43Z
branch: task/T-021-01-wizard-interattivo-tools-init-wizard-sh
delivered_commit: dfb7b3f5bb5fd149fddd0a58b87185910ca51968
approved_commit: dfb7b3f5bb5fd149fddd0a58b87185910ca51968
review_round: 1
criteria_format: ids
depends_on:
requires:
external_spec:
external_id:
created_at: 2026-12-10T10:29Z
review_mode: report
delivery_base: 9ab963dc59c698c92f539ac3622b6ff064f5767b
review_report: reviews/T-021-01/round-1.json
---

# T-021-01 — Wizard interattivo tools/init-wizard.sh e install.sh --wizard

## Obiettivo
Implementare il questionario guidato `tools/init-wizard.sh` (richiamabile anche via `install.sh --wizard <target>`) per configurare struttura (mono-repo / ramo protetto / hub multi-repo), rami, team, client e scelta dei modelli per complessità.

## File toccati
Atomico: 1–2 file applicativi logici (≤ 10–15 min), disgiunti dagli altri task paralleli; test nuovi in file dedicati.
- `tools/init-wizard.sh`
- `scaffold/common/tools/init-wizard.sh`
- `install.sh`
- `tests/test-init-wizard.sh`

## Criteri di accettazione
- [ ] AC-1: `tools/init-wizard.sh <target> [--answers <file>] [--dry-run]` raccoglie in modo guidato (con default sensati) struttura (`mono-repo` / `protected-pr` / `hub-multi-repo`), rami (`BASE_BRANCH`, `STATE_BRANCH`, `BRANCH_TEMPLATE`, `IGNORE_BRANCHES`), eventuale mappa `REPOS` con `BASE_BRANCH_<nome>`/`FINISH_MODE_<nome>`, CI, team/stack, client (`claude`, `codex`, `pi`, ...) e modelli per livello (`base`, `forte`, revisore), stampa il riepilogo prima di scrivere e con `--dry-run` non modifica file.
- [ ] AC-2: `install.sh --wizard <target> [--answers <file>] [--dry-run]` invoca il wizard, installa lo scaffold con le opzioni scelte, scrive `.taskflow` e `team.tsv` coerenti e validi secondo `bash tools/task.sh check`.
- [ ] AC-3: `tools/init-wizard.sh` e `scaffold/common/tools/init-wizard.sh` sono identici; `bash -n tools/init-wizard.sh install.sh`, `bash tests/test-init-wizard.sh` (copre i 3 scenari + `--dry-run`) e `bash tools/task.sh check` passano senza errori.

## Note

## Log
- 2026-12-10T10:43Z — gentili76/pi@mac — claim (era todo)
- 2026-12-10T10:43Z — gentili76/pi@mac — preflight ok
- 2026-12-10T10:47Z — gentili76/pi@mac — deliver dfb7b3f5bb5fd149fddd0a58b87185910ca51968 — owner gentili76/pi@mac — Passati test-init-wizard.sh su Bash 3.2 (3 scenari, dry-run, interazione, protezione risposte e assenza di commit/push), bash -n dei due script, test-clients-pi.sh e task.sh check. PUSH_META/PUSH_CODE vengono registrati e riportati in anteprima; enforcement nel task dedicato T-017-06. Suite generale non rieseguita. — persona=gentili76 — membro=n/d — modello=n/d
- 2026-12-10T10:49Z — gentili76/pi-review@mac — review approve dfb7b3f5bb5fd149fddd0a58b87185910ca51968 — giro 1 — revisore gentili76/pi-review@mac — reviews/T-021-01/round-1.json — persona=gentili76 — membro=n/d — modello=n/d
- 2026-12-10T10:50Z — gentili76/pi@mac — done
