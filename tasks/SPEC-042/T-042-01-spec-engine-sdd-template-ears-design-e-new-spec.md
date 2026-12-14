---
id: T-042-01
spec: SPEC-042
title: SPEC_ENGINE=sdd in .taskflow, template SDD (requirements.md EARS + design.md) e new-spec
status: done
owner: andrea/worker-1@mac
claimed_at: 2026-12-14T16:51Z
branch: task/T-042-01-spec-engine-sdd-template-ears-design-e-new-spec
delivered_commit: 67799e6305c84c83dacf5b7f3ac85d855a2dcbc1
approved_commit: 67799e6305c84c83dacf5b7f3ac85d855a2dcbc1
review_round: 2
criteria_format: ids
depends_on:
level: base
requires:
estimate: 35m
external_spec:
external_id:
created_at: 2026-12-14T16:19Z
review_mode: report
delivery_base: 78d203c35d3dfc270e3c67ff4c36c1cc1de17a2c
review_report: reviews/T-042-01/round-2.json
---

# T-042-01 — SPEC_ENGINE=sdd in .taskflow, template SDD (requirements.md EARS + design.md) e new-spec

## Obiettivo
Introdurre `SPEC_ENGINE=sdd|walden|legacy` (default `sdd` nei nuovi progetti, fallback `legacy` se assente nei progetti esistenti), i template SDD nativi (`requirements.md` in notazione EARS + `design.md` canonico) e il supporto in `task.sh new-spec`.

## File toccati
- `scaffold/common/.taskflow`
- `specs/_TEMPLATE.md`
- `scaffold/common/specs/_TEMPLATE.md`
- `specs/_TEMPLATE_REQUIREMENTS.md` (nuovo)
- `scaffold/common/specs/_TEMPLATE_REQUIREMENTS.md` (nuovo)
- `specs/_TEMPLATE_DESIGN.md` (nuovo)
- `scaffold/common/specs/_TEMPLATE_DESIGN.md` (nuovo)
- `tools/task.sh`
- `scaffold/common/tools/task.sh`
- `tests/test-sdd-spec-phases.sh` (nuovo, parte 1)

## Ambiente richiesto
Solo git, bash e python3 (zero dipendenze esterne).

## Verifica preliminare fattibilità
Verificare che `bash` (compatibile bash 3.2 macOS), `git` e `python3` siano eseguibili nell'ambiente corrente prima di modificare file.

## Livello del modello
- `base`: configurazione, template Markdown SDD e aggiornamento mirato di `cmd_new_spec`.

## Criteri di accettazione
- [ ] AC-1: `scaffold/common/.taskflow` imposta `SPEC_ENGINE=sdd` come default per i nuovi progetti; in `task.sh`, se `SPEC_ENGINE` manca in un `.taskflow` esistente, il runtime assume `legacy` senza rompere i progetti esistenti; valori diversi da `sdd|walden|legacy` sono rifiutati da `task.sh check`.
- [ ] AC-2: Esistono i template `specs/_TEMPLATE_REQUIREMENTS.md` (con esempio di ID `R1`, `R1.AC1`, notazione EARS, `Acceptance check:`, `NFR1`, `C1`, *Fuori scopo*) e `specs/_TEMPLATE_DESIGN.md` (con le 5 sezioni canoniche: *Architettura*, *Alternative considerate*, *Rischi e tradeoff*, *Piano di verifica*, *Copertura requisiti*), replicati in `scaffold/common/specs/`.
- [ ] AC-3: Con `SPEC_ENGINE=sdd`, `task.sh new-spec "Titolo"` crea sia il manifest `specs/SPEC-NNN-<slug>.md` (con campi `spec_engine: sdd`, `phase_requirements: draft`, `phase_design: draft`, `phase_tasks: draft`) sia `specs/SPEC-NNN/requirements.md` e `specs/SPEC-NNN/design.md`; con `--legacy` o `SPEC_ENGINE=legacy` mantiene il comportamento classico a file singolo.
- [ ] AC-4: `tools/task.sh` e `scaffold/common/tools/task.sh` (e i template) sono identici; i test dedicati e `bash tools/task.sh check` passano.

## Note

## Log
- 2026-12-14T16:28Z — andrea/worker-1@mac — claim (era todo)
- 2026-12-14T16:28Z — andrea/worker-1@mac — preflight ok
- 2026-12-14T16:28Z — andrea/worker-1@mac — preflight ok
- 2026-12-14T16:40Z — andrea/orchestratore@mac — deliver 503269dfe107942123202980b23cc0d0e4710c48 — owner andrea/worker-1@mac — test-sdd-spec-phases.sh (74/74), regressioni e task.sh check ok — persona=andrea — membro=n/d — modello=n/d
- 2026-12-14T16:46Z — andrea/orchestratore@mac — review approve 503269dfe107942123202980b23cc0d0e4710c48 — giro 1 — revisore andrea/revisore@mac — reviews/T-042-01/round-1.json — persona=andrea — membro=n/d — modello=n/d
- 2026-12-14T16:51Z — andrea/worker-1@mac — claim (era in-review)
- 2026-12-14T16:51Z — andrea/orchestratore@mac — deliver 67799e6305c84c83dacf5b7f3ac85d855a2dcbc1 — owner andrea/worker-1@mac — rebase su develop dopo template specs/ sul ramo base; 74/74 test ok — persona=andrea — membro=n/d — modello=n/d
- 2026-12-14T16:52Z — andrea/orchestratore@mac — review approve 67799e6305c84c83dacf5b7f3ac85d855a2dcbc1 — giro 2 — revisore andrea/revisore@mac — reviews/T-042-01/round-2.json — persona=andrea — membro=n/d — modello=n/d
- 2026-12-14T16:52Z — andrea/worker-1@mac — done
