---
id: T-043-03
spec: SPEC-043
title: Versione factory sempre visibile e UI board-view.py per changes qualita vs funzionale
status: done
owner: andrea/worker-1@mac
claimed_at: 2026-12-16T08:03Z
branch: task/T-043-03-versione-factory-sempre-visibile-e-ui-bo
delivered_commit: bc71d0c3c0344ae91b832c7d5a279ad5bc333d36
approved_commit: bc71d0c3c0344ae91b832c7d5a279ad5bc333d36
review_round: 1
criteria_format: ids
depends_on: T-043-02
covers:
level: forte
requires:
external_spec:
external_id:
walden_feature:
walden_task:
created_at: 2026-12-16T07:53Z
review_mode: report
delivery_base: 8b1a7dc9e58737f7a72b8e11fdae8122d8bf9e0e
review_report: reviews/T-043-03/round-1.json
---

# T-043-03 — Versione factory sempre visibile e UI board-view.py per changes qualita vs funzionale

## Obiettivo
Distribuire `tools/VERSION` (anche via `install.sh --upgrade`), esporre `factory_version` e il riepilogo qualità/motivo `changes` in `task.sh board --json`, e renderli sempre visibili nella dashboard `board-view.py`.

## File toccati
- `tools/VERSION`
- `scaffold/common/tools/VERSION`
- `install.sh`
- `tools/task.sh`
- `scaffold/common/tools/task.sh`
- `tools/board-view.py`
- `scaffold/common/tools/board-view.py`
- `tests/test-board-version-and-quality.sh`

## Ambiente richiesto
Senza `requires:` il task chiede solo git e shell. Altrimenti una riga per capacità, con il motivo:
- `android-emulator`: es. i test strumentali girano su un AVD.

## Verifica preliminare fattibilità
Gate obbligatorio pre-implementazione: prima di scrivere codice o consumare token, il worker verifica che build e suite di test richieste dal task siano effettivamente eseguibili nell'ambiente corrente. Se manca la toolchain o un prerequisito bloccante (es. Xcode non aggiornato o SDK assente), si ferma subito e segnala il blocco senza modificare file.

## Livello del modello
- `forte`: perché serve un modello forte (es. area nuova, scelte di progetto). Scrivi `level: base` se il lavoro è
  meccanico e i criteri bastano a guidarlo: costa meno token.

## Criteri di accettazione
- [ ] AC-1: `tools/VERSION` e `scaffold/common/tools/VERSION` sono presenti e `install.sh` li installa/aggiorna con policy `always` (anche in `--upgrade`) senza invalidare i referti storici in `reviews/`.
- [ ] AC-2: `task.sh board --json` espone `factory_version` e, per i task con referto, `review_changes_reason` (`qualita`, `funzionale`, `funzionale+qualita`, o `null`), `quality_blocking` e `quality_advisory`.
- [ ] AC-3: `board-view.py` mostra sempre la versione della factory nell'header principale e nella testata del progetto, e distingue visivamente nei task `da_correggere` se il `changes` è dovuto a qualità/design vs fallimento funzionale (o entrambi).
- [ ] AC-4: `tests/test-board-version-and-quality.sh` verifica versione in dashboard, upgrade pulito e distinzione `changes` qualità vs funzionale.

## Note

## Log
- 2026-12-16T08:03Z — andrea/worker-1@mac — claim (era todo)
- 2026-12-16T08:04Z — andrea/worker-1@mac — preflight ok
- 2026-12-16T08:08Z — andrea/worker-1@mac — deliver bc71d0c3c0344ae91b832c7d5a279ad5bc333d36 — owner andrea/worker-1@mac — Versione factory sempre visibile in dashboard e badge changes qualita vs funzionale — persona=andrea — membro=n/d — modello=n/d
- 2026-12-16T08:08Z — and5irons@andferriw2 — review approve bc71d0c3c0344ae91b832c7d5a279ad5bc333d36 — giro 1 — revisore andrea/reviewer@mac — reviews/T-043-03/round-1.json — persona=andrea — membro=n/d — modello=n/d
- 2026-12-16T08:08Z — andrea/worker-1@mac — done
