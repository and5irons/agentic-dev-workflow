---
id: SPEC-043
title: Dashboard versione factory e gate di qualita del codice in revisione
status: frozen
author: and5irons@andferriw2
created_at: 2026-12-16T07:52Z
frozen_at: 2026-12-16T07:54Z
amends:
target: corrente
lane_branch:
external_spec:
external_id:
walden_feature:
---

# SPEC-043 — Dashboard versione factory e gate di qualita del codice in revisione

Origine: evoluzione per la release **0.7.1** nata dall'uso reale su un progetto multi-repo (`SPEC-000` / `T-000-01` → `SPEC-012`), dove un task con tutti gli `AC-*` funzionali verdi ha superato la review indipendente nonostante stato mutabile sparso, logica duplicata, dead code e mix reattivo/imperativo. Inoltre, dalla Postazione deve essere sempre visibile la versione della factory in uso.

## 1. Requisito funzionale

- **RF-1 · Versione factory sempre visibile nella Postazione (`tools/VERSION`, `install.sh`, `board --json`, `board-view.py`).**
  - Introdurre `tools/VERSION` (e `scaffold/common/tools/VERSION`) allineato a `VERSION` alla radice e distribuito con policy `always` da `install.sh` (sia installazione nuova sia `--upgrade`).
  - `task.sh board --json` espone il campo `factory_version` (letto da `tools/VERSION` con fallback su `VERSION`).
  - `board-view.py` mostra sempre la versione della factory nell'header principale della Postazione (pillola `vX.Y.Z`) e nella testata di ogni progetto monitorato quando `factory_version` è disponibile.
- **RF-2 · Estensione retrocompatibile del referto di revisione (`review-report.schema.json` + `tools/task.sh`).**
  - Aggiungere il campo opzionale `quality_findings` al referto JSON (`reviews/T-*/round-*.json`): array di oggetti con `severity` (`"blocking"` | `"advisory"`), `category` (`"qualita"` | `"complessita"` | `"duplicazione"` | `"dead-code"` | `"architettura"`), `location` (stringa non vuota, es. `path/File.kt:42-68`), `evidence` (stringa non vuota).
  - Regole di coerenza del verdetto in `validate_review_report` e `review-report.schema.json`:
    - `verdict: "approve"` è valido solo se tutti i criteri `AC-*` hanno `outcome: "passato"` **e** non esiste alcun elemento in `quality_findings` con `severity: "blocking"` (gli `advisory` soli sono ammessi con `approve`).
    - `verdict: "changes"` è valido se almeno un `AC-*` ha `outcome` in `("fallito", "non verificabile")` **oppure** esiste almeno un elemento in `quality_findings` con `severity: "blocking"`.
  - Piena retrocompatibilità: i referti storici privi di `quality_findings` continuano a superare `task.sh check`, `verify_approved_report` e `task.sh retro`.
- **RF-3 · Checklist di qualità nel brief del revisore, profili agente, guide e template.**
  - `task.sh brief <task> revisore` stampa automaticamente una sezione dedicata *Checklist qualità (gate di revisione)* con: proporzionalità e semplicità, nessuna duplicazione introdotta, nessun dead code, coerenza del modello di stato/architettura locale, e regola di distinzione `blocking` (solo sul diff del task) vs `advisory` (mai blocco su codice preesistente fuori scope).
  - Aggiornare `AGENTIC.md` (+ `scaffold/common/AGENTIC.md`), `agents/reviewer.md` e aggiungere un richiamo leggero nei template (`scaffold/common/specs/_TEMPLATE_DESIGN.md` e `scaffold/common/tasks/_TEMPLATE.md`).
- **RF-4 · Integrazione con `task.sh retro`, `board --json` e `board-view.py`.**
  - `task.sh retro` raccoglie le `category` dei `quality_findings` bloccanti nei giri `changes` (oltre al meccanismo `categoria=...` nei criteri) per evidenziare pattern ricorrenti di debito tecnico.
  - `task.sh board --json` espone per i task con referto `review_changes_reason` (`"qualita"`, `"funzionale"`, `"funzionale+qualita"` o `null`), `quality_blocking` e `quality_advisory`.
  - `board-view.py` mostra chiaramente sui task `da_correggere` (e dove è presente il riepilogo revisione) se il `changes` è dovuto a qualità/design, a fallimento funzionale o a entrambi.

## 2. Struttura
- `review-report.schema.json`, `scaffold/common/review-report.schema.json`
- `tools/VERSION`, `scaffold/common/tools/VERSION`, `install.sh`
- `tools/task.sh`, `scaffold/common/tools/task.sh`
- `tools/board-view.py`, `scaffold/common/tools/board-view.py`
- `AGENTIC.md`, `scaffold/common/AGENTIC.md`, `agents/reviewer.md`, `scaffold/common/specs/_TEMPLATE_DESIGN.md`, `scaffold/common/tasks/_TEMPLATE.md`
- `tests/test-quality-review-gate.sh`, `tests/test-board-version-and-quality.sh`

## 3. Impatto sul codice
| Area / file | Nuovo / Modifica | Note |
|---|---|---|
| `scaffold/common/review-report.schema.json` | Modifica | Campo opzionale `quality_findings` e regola `approve`/`changes` |
| `tools/task.sh`, `scaffold/common/tools/task.sh` | Modifica | `validate_review_report`, `cmd_retro`, `cmd_brief`, `board --json` (`factory_version`, `review_changes_reason`) |
| `tools/board-view.py`, `scaffold/common/tools/board-view.py` | Modifica | Versione factory sempre visibile in header/progetto + badge motivo `changes` qualità vs funzionale |
| `tools/VERSION`, `scaffold/common/tools/VERSION`, `install.sh` | Nuovo / Modifica | Distribuzione `tools/VERSION` con `always` anche in `--upgrade` |
| `AGENTIC.md`, `scaffold/common/AGENTIC.md`, `agents/reviewer.md`, template | Modifica | Checklist qualità, formato `quality_findings`, `blocking` vs `advisory` |
| `tests/test-quality-review-gate.sh`, `tests/test-board-version-and-quality.sh` | Nuovo | Copertura completa schema, `task.sh`, `retro`, `brief`, `board`, `board-view.py` e `--upgrade` |

## 4. Fuori scopo
- Linter pesanti o analisi statiche legate a un singolo linguaggio dentro `task.sh`.
- Riscrittura o rivalutazione automatica dei referti storici già salvati in `reviews/`.

## 5. Task
Generati con `tools/task.sh new-task SPEC-043 "..."` in tagli atomici:
1. `T-043-01` — Schema referto e motore `task.sh`: `quality_findings` (`blocking`/`advisory`), validazione verdetto, retrocompatibilità e `retro` + test
2. `T-043-02` — Brief revisore (`task.sh brief`), `AGENTIC.md`, `agents/reviewer.md` e template: checklist qualità e regole `blocking` vs `advisory` + test
3. `T-043-03` — Versione factory sempre visibile (`tools/VERSION`, `install.sh`, `board --json`) e UI `board-view.py` (versione + motivo `changes` qualità vs funzionale) + test
4. `T-043-04` — Allineamento `scaffold/common/`, rigenerazione `dist/SKILL.single.md`, suite completa e preparazione release `0.7.1`
