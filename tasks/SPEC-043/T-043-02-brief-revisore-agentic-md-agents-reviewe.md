---
id: T-043-02
spec: SPEC-043
title: Brief revisore, AGENTIC.md, agents/reviewer.md e template: checklist qualita blocking vs advisory
status: done
owner: andrea/worker-1@mac
claimed_at: 2026-12-16T08:00Z
branch: task/T-043-02-brief-revisore-agentic-md-agents-reviewe
delivered_commit: fd9c0d3eb1756f1b6053f5d0b71a4623f501ece7
approved_commit: fd9c0d3eb1756f1b6053f5d0b71a4623f501ece7
review_round: 1
criteria_format: ids
depends_on: T-043-01
covers:
level: forte
requires:
external_spec:
external_id:
walden_feature:
walden_task:
created_at: 2026-12-16T07:53Z
review_mode: report
delivery_base: d09309c59208f0088cf46d6a2784ec9e038a09f7
review_report: reviews/T-043-02/round-1.json
---

# T-043-02 — Brief revisore, AGENTIC.md, agents/reviewer.md e template: checklist qualita blocking vs advisory

## Obiettivo
Integrare la checklist strutturata di qualità del codice (proporzionalità, duplicazione, dead code, coerenza modello stato/architettura, distinzione `blocking` vs `advisory`) in `task.sh brief <task> revisore`, `AGENTIC.md`, `agents/reviewer.md` e template SDD/task.

## File toccati
- `tools/task.sh`
- `scaffold/common/tools/task.sh`
- `AGENTIC.md`
- `scaffold/common/AGENTIC.md`
- `agents/reviewer.md`
- `scaffold/common/specs/_TEMPLATE_DESIGN.md`
- `scaffold/common/tasks/_TEMPLATE.md`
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
- [ ] AC-1: `task.sh brief <task> revisore` stampa la checklist di qualità (proporzionalità/semplicità, nessuna duplicazione, nessun dead code, coerenza stato/architettura locale, distinzione `blocking` sul diff vs `advisory` senza bloccare codice preesistente fuori scope), mentre `task.sh brief <task> worker` resta conciso.
- [ ] AC-2: `AGENTIC.md`, `scaffold/common/AGENTIC.md` e `agents/reviewer.md` documentano il formato `quality_findings`, le categorie e la regola `blocking` vs `advisory`.
- [ ] AC-3: `scaffold/common/specs/_TEMPLATE_DESIGN.md` e `scaffold/common/tasks/_TEMPLATE.md` includono un aggancio leggero ai vincoli di qualità senza appesantire le spec, e i test in `tests/test-quality-review-gate.sh` verificano il brief e i file guida.

## Note

## Log
- 2026-12-16T08:00Z — andrea/worker-1@mac — claim (era todo)
- 2026-12-16T08:00Z — andrea/worker-1@mac — preflight ok
- 2026-12-16T08:03Z — andrea/worker-1@mac — deliver fd9c0d3eb1756f1b6053f5d0b71a4623f501ece7 — owner andrea/worker-1@mac — Checklist qualita in brief revisore, AGENTIC.md, reviewer.md e template — persona=andrea — membro=n/d — modello=n/d
- 2026-12-16T08:03Z — and5irons@andferriw2 — review approve fd9c0d3eb1756f1b6053f5d0b71a4623f501ece7 — giro 1 — revisore andrea/reviewer@mac — reviews/T-043-02/round-1.json — persona=andrea — membro=n/d — modello=n/d
- 2026-12-16T08:03Z — andrea/worker-1@mac — done
