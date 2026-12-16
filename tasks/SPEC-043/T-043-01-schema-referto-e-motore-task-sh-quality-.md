---
id: T-043-01
spec: SPEC-043
title: Schema referto e motore task.sh: quality_findings, validazione verdetto, retrocompatibilita e retro
status: done
owner: andrea/worker-1@mac
claimed_at: 2026-12-16T07:54Z
branch: task/T-043-01-schema-referto-e-motore-task-sh-quality
delivered_commit: c867bf55ec7e260dbc8fe88eb643bd68d243dbb0
approved_commit: c867bf55ec7e260dbc8fe88eb643bd68d243dbb0
review_round: 1
criteria_format: ids
depends_on: 
covers:
level: forte
requires:
external_spec:
external_id:
walden_feature:
walden_task:
created_at: 2026-12-16T07:53Z
review_mode: report
delivery_base: 9859eb8cb32260c2518981da51d86d0bf272efa0
review_report: reviews/T-043-01/round-1.json
---

# T-043-01 — Schema referto e motore task.sh: quality_findings, validazione verdetto, retrocompatibilita e retro

## Obiettivo
Estendere `review-report.schema.json`, `validate_review_report` e `cmd_retro` in `tools/task.sh` (e copie `scaffold/common/`) per supportare il campo opzionale `quality_findings` con severità `blocking`/`advisory`, mantenendo piena retrocompatibilità con i referti storici.

## File toccati
- `scaffold/common/review-report.schema.json`
- `tools/task.sh`
- `scaffold/common/tools/task.sh`
- `tests/test-quality-review-gate.sh`

## Ambiente richiesto
Senza `requires:` il task chiede solo git e shell. Altrimenti una riga per capacità, con il motivo:
- `android-emulator`: es. i test strumentali girano su un AVD.

## Verifica preliminare fattibilità
Gate obbligatorio pre-implementazione: prima di scrivere codice o consumare token, il worker verifica che build e suite di test richieste dal task siano effettivamente eseguibili nell'ambiente corrente. Se manca la toolchain o un prerequisito bloccante (es. Xcode non aggiornato o SDK assente), si ferma subito e segnala il blocco senza modificare file.

## Livello del modello
- `forte`: perché serve un modello forte (es. area nuova, scelte di progetto). Scrivi `level: base` se il lavoro è
  meccanico e i criteri bastano a guidarlo: costa meno token.

## Criteri di accettazione
- [ ] AC-1: `review-report.schema.json` e `validate_review_report` accettano il campo opzionale `quality_findings` (oggetti con `severity` in `blocking|advisory`, `category` in `qualita|complessita|duplicazione|dead-code|architettura`, `location` non vuota, `evidence` non vuota) e rifiutano strutture malformate.
- [ ] AC-2: Un referto con tutti gli `AC-*` `passato` e almeno un `quality_findings` `blocking` è accettato con `verdict: "changes"` e rifiutato con `verdict: "approve"`; un referto con tutti gli `AC-*` `passato` e soli `advisory` (o senza `quality_findings`) è accettato con `verdict: "approve"`.
- [ ] AC-3: Tutti i referti storici in `reviews/T-*/round-*.json` privi di `quality_findings` continuano a superare `task.sh check` e `verify_approved_report`.
- [ ] AC-4: `task.sh retro` raccoglie e aggrega le `category` dei `quality_findings` bloccanti nei giri `changes`, e la suite `tests/test-quality-review-gate.sh` passa integralmente.

## Note

## Log
- 2026-12-16T07:54Z — andrea/worker-1@mac — claim (era todo)
- 2026-12-16T07:54Z — andrea/worker-1@mac — preflight ok
- 2026-12-16T08:00Z — andrea/worker-1@mac — deliver c867bf55ec7e260dbc8fe88eb643bd68d243dbb0 — owner andrea/worker-1@mac — Schema quality_findings, validazione verdetto, retrocompatibilita e retro — persona=andrea — membro=n/d — modello=n/d
- 2026-12-16T08:00Z — and5irons@andferriw2 — review approve c867bf55ec7e260dbc8fe88eb643bd68d243dbb0 — giro 1 — revisore andrea/reviewer@mac — reviews/T-043-01/round-1.json — persona=andrea — membro=n/d — modello=n/d
- 2026-12-16T08:00Z — andrea/worker-1@mac — done
