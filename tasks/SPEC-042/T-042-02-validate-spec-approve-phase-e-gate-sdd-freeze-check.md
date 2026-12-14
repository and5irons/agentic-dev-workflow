---
id: T-042-02
spec: SPEC-042
title: validate-spec, approve-phase e gate SDD in freeze e check
status: done
owner: andrea/worker-1@mac
claimed_at: 2026-12-14T16:52Z
branch: task/T-042-02-validate-spec-approve-phase-e-gate-sdd-freeze-check
delivered_commit: b12064b3c07d612b9ec4a26743e99a04044a085b
approved_commit: b12064b3c07d612b9ec4a26743e99a04044a085b
review_round: 1
criteria_format: ids
depends_on: T-042-01
level: forte
requires:
estimate: 45m
external_spec:
external_id:
created_at: 2026-12-14T16:19Z
review_mode: report
delivery_base: d8aa1b530afd1b31f9c8ca56c3bbafd0365b3103
review_report: reviews/T-042-02/round-1.json
---

# T-042-02 — validate-spec, approve-phase e gate SDD in freeze e check

## Obiettivo
Implementare la validazione strutturale/EARS delle spec SDD (`validate-spec`), la sigillatura esplicita per fase (`approve-phase`) e il gate SDD su `task.sh freeze` e `task.sh check` senza mai invalidare le spec legacy.

## File toccati
- `tools/task.sh`
- `scaffold/common/tools/task.sh`
- `tests/test-sdd-spec-phases.sh`

## Ambiente richiesto
Solo git, bash e python3 (zero dipendenze esterne).

## Verifica preliminare fattibilità
Verificare che `bash`, `git` e `python3` siano eseguibili nell'ambiente corrente prima di modificare file.

## Livello del modello
- `forte`: validatore EARS/design/copertura in Python/bash dentro `task.sh`, transazioni Git e gestione errori chiara.

## Criteri di accettazione
- [ ] AC-1: `task.sh validate-spec SPEC-NNN [--json]` valida `specs/SPEC-NNN/requirements.md` (almeno un `R*.AC*`, sintassi EARS riconosciuta, presenza di `Acceptance check:`, nessun ID AC duplicato) e `specs/SPEC-NNN/design.md` (presenza delle 5 sezioni canoniche e tabella di copertura dei requisiti), restituendo esito strutturato e codice d'uscita non-zero in caso di difetti.
- [ ] AC-2: `task.sh approve-phase SPEC-NNN requirements|design|tasks` (richiede identità persona, rispetta l'ordine `requirements → design → tasks`) esegue `validate-spec` per la fase richiesta e aggiorna `phase_<fase>: approved` nel manifest `specs/SPEC-NNN-*.md` (via `transact` quando `PUSH_META=1`).
- [ ] AC-3: In `task.sh freeze SPEC-NNN`, per una spec SDD (`spec_engine: sdd` o `specs/SPEC-NNN/` presente), il freeze richiede `validate-spec` verde, tutte e 3 le fasi `approved` e copertura di tutti gli `R*.AC*` tramite i task; fallisce con diagnostica chiara altrimenti, salvo bypass esplicito `--skip-sdd-check "<motivo>"` registrato nel manifest/log.
- [ ] AC-4: `task.sh check` verifica la coerenza delle spec SDD attive senza generare errori sulle spec storiche legacy; `tools/task.sh` e `scaffold/common/tools/task.sh` sono identici e `bash tests/test-sdd-spec-phases.sh` + `bash tools/task.sh check` passano.

## Note

## Log
- 2026-12-14T16:52Z — andrea/worker-1@mac — claim (era todo)
- 2026-12-14T16:52Z — andrea/worker-1@mac — preflight ok
- 2026-12-14T16:52Z — andrea/worker-1@mac — preflight ok
- 2026-12-14T17:27Z — andrea/orchestratore@mac — deliver b12064b3c07d612b9ec4a26743e99a04044a085b — owner andrea/worker-1@mac — test-sdd-spec-phases.sh 143/143 e task.sh check ok — persona=andrea — membro=n/d — modello=n/d
- 2026-12-14T17:33Z — andrea/orchestratore@mac — review approve b12064b3c07d612b9ec4a26743e99a04044a085b — giro 1 — revisore andrea/revisore@mac — reviews/T-042-02/round-1.json — persona=andrea — membro=n/d — modello=n/d
- 2026-12-14T17:33Z — andrea/worker-1@mac — done
