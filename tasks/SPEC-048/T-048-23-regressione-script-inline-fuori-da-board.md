---
id: T-048-23
spec: SPEC-048
title: Regressione: script inline fuori da board-view.py e bytecode fuori dal repository
status: done
owner: andrea/worker04823@cloud
claimed_at: 2026-12-22T20:12Z
branch: task/T-048-23-regressione-script-inline-fuori-da-board
delivered_commit: dc749ee6450b90d6379a34f0bd472ba0821c9701
approved_commit: dc749ee6450b90d6379a34f0bd472ba0821c9701
review_round: 1
criteria_format: ids
depends_on: T-048-22
covers: R6.AC2, R7.AC2
level: forte
estimate: 30m
requires: git, python3
external_spec:
external_id:
walden_feature:
walden_task:
created_at: 2026-12-22T20:11Z
review_mode: report
delivery_base: e707e0e67e3192360edd192877dae082b4041311
model: claude-opus-5-6
review_report: reviews/T-048-23/round-1.json
review_model: claude-opus-5-6
---

# T-048-23 — Regressione: script inline fuori da board-view.py e bytecode fuori dal repository

## Obiettivo
Riportare verde `tests/test-board-sdd.sh`: lo script del ritorno alla dashboard, introdotto da T-048-22, vive nei moduli dell'Explorer e non in `board-view.py`; il bytecode Python entrato per errore esce dal repository.

## File toccati
- `tools/board-view.py` e `scaffold/common/tools/board-view.py` (copia identica)
- `tools/impact_export.py` e `scaffold/common/tools/impact_export.py` (copia identica)
- `tools/__pycache__/board-view.cpython-315.pyc` (rimozione)
- `.gitignore`

## Ambiente richiesto
- `git`: checkout e revisioni di riferimento.
- `python3`: pagina e verifiche.

## Verifica preliminare fattibilità
Prima di modificare file verificare spec congelata, dipendenze, checkout e policy rami. Se manca un prerequisito obbligatorio fermarsi e segnalare il blocco.

## Livello del modello
`forte` — tocca la politica CSP e la pagina servita dalla dashboard.

## Criteri di accettazione
- [ ] AC-1: `board-view.py` non contiene script inline e `tests/test-board-sdd.sh` passa senza modificare il test; la pagina `/impact` conserva il ritorno alla dashboard, la CSP per hash e il documento salvato autonomo.
- [ ] AC-2: Nessun file `.pyc` o `__pycache__` tracciato e `.gitignore` li esclude; copie `tools/` e `scaffold/common/tools/` identiche; test Impact Explorer senza regressioni.

## Verifica
```bash
bash tests/test-board-sdd.sh && bash tests/test-impact-route.sh && bash tests/test-impact-export.sh && bash tests/test-impact-responsive.sh && bash tests/test-impact-install.sh && bash tests/test-impact-isolation.sh && test -z "$(git ls-files | grep -E '__pycache__|[.]pyc$')"
```
Esito atteso: codice 0.

## Note
Regressione emersa eseguendo in anticipo le suite di T-048-21 su `develop` 5019f64. Nessun cambio ai requisiti.

## Log
- 2026-12-22T20:12Z — andrea/worker04823@cloud — claim (era todo)
- 2026-12-22T20:12Z — andrea/worker04823@cloud — preflight ok: git python3
- 2026-12-22T20:15Z — andrea/orchestratore@cloud — deliver dc749ee6450b90d6379a34f0bd472ba0821c9701 — owner andrea/worker04823@cloud — Script spostato in impact_export.with_dashboard_return, test-board-sdd 13 ok senza modifiche al test; impact-route/export/responsive/install/isolation/print ok; .pyc rimosso e ignorato; copie scaffold identiche. — persona=andrea — membro=n/d — modello=claude-opus-5-6
- 2026-12-22T20:33Z — andrea/orchestratore@cloud — review approve dc749ee6450b90d6379a34f0bd472ba0821c9701 — giro 1 — revisore revisore-indipendente/claude-opus-5-6 — reviews/T-048-23/round-1.json — persona=revisore-indipendente/claude-opus-5-6 — membro=n/d — modello=claude-opus-5-6
- 2026-12-22T20:33Z — andrea/worker04823@cloud — done
