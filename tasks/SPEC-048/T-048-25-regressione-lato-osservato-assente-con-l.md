---
id: T-048-25
spec: SPEC-048
title: Regressione: lato osservato assente con la dashboard reale
status: done
owner: andrea/worker04825@cloud
claimed_at: 2026-12-22T20:35Z
branch: task/T-048-25-regressione-lato-osservato-assente-con-l
delivered_commit: 9bc6d4758f52837aa44da4d87258a2cd0924339d
approved_commit: 9bc6d4758f52837aa44da4d87258a2cd0924339d
review_round: 1
criteria_format: ids
depends_on: T-048-23
covers: R2.AC3, R1.AC1
level: forte
estimate: 30m
requires: git, python3
external_spec:
external_id:
walden_feature:
walden_task:
created_at: 2026-12-22T20:34Z
review_mode: report
delivery_base: 118425f0f6d6834f779df4149514c816b577b7e8
model: claude-opus-5-6
review_report: reviews/T-048-25/round-1.json
review_model: claude-opus-5-6
---

# T-048-25 — Regressione: lato osservato assente con la dashboard reale

## Obiettivo
Mostrare il lato osservato anche quando i dati arrivano dalla dashboard reale, che aggiunge ai task `merge_into` come lista già risolta: oggi ogni task consegnato risulta `n/d` con motivo «destinazione non valida».

## File toccati
- `tools/impact_sources.py` e `scaffold/common/tools/impact_sources.py` (copia identica)
- `tests/test-impact-board.sh` (nuovo)

## Ambiente richiesto
- `git`: checkout e revisioni di riferimento.
- `python3`: dashboard e verifiche.

## Verifica preliminare fattibilità
Prima di modificare file verificare spec congelata, dipendenze, checkout e policy rami. Se manca un prerequisito obbligatorio fermarsi e segnalare il blocco.

## Livello del modello
`forte` — la destinazione decide quali commit sono attribuiti ai task.

## Criteri di accettazione
- [ ] AC-1: Con i dati passati dal percorso reale della dashboard (`read_board` e `add_branches`, senza sostituzioni) un task consegnato senza `merge_into` nel front matter ha il delta osservato; il test nuovo fallisce sul codice precedente.
- [ ] AC-2: La destinazione deriva solo dal front matter versionato e dalla configurazione: un `merge_into` esplicito resta rispettato e un valore non valido resta rifiutato. Copie identiche e test Impact Explorer senza regressioni.

## Verifica
```bash
bash tests/test-impact-board.sh && bash tests/test-impact-diff.sh && bash tests/test-impact-sources.sh && bash tests/test-impact-route.sh && bash tests/test-impact-snapshot.sh && cmp tools/impact_sources.py scaffold/common/tools/impact_sources.py
```
Esito atteso: codice 0.

## Note
Riprodotto su SPEC-048 di questo repository: 98 occorrenze di «destinazione non valida». I test esistenti sostituiscono `read_board`, quindi non passano da `add_branches`.

## Log
- 2026-12-22T20:35Z — andrea/worker04825@cloud — claim (era todo)
- 2026-12-22T20:35Z — andrea/worker04825@cloud — preflight ok: git python3
- 2026-12-22T20:39Z — andrea/orchestratore@cloud — deliver 9bc6d4758f52837aa44da4d87258a2cd0924339d — owner andrea/worker04825@cloud — impact_sources ignora base_branch/merge_into risolti dalla dashboard. test-impact-board nuovo: rosso senza la correzione, verde con. impact-diff/sources/snapshot/route/install ok. Su SPEC-048 reale sparisce 'destinazione non valida'; in ambiente cloud carico (2 core) la pagina supera gli 8 s e risponde 504: da misurare sul Mac. — persona=andrea — membro=n/d — modello=claude-opus-5-6
- 2026-12-22T20:42Z — andrea/orchestratore@cloud — review approve 9bc6d4758f52837aa44da4d87258a2cd0924339d — giro 1 — revisore revisore-indipendente/claude-opus-5-6 — reviews/T-048-25/round-1.json — persona=revisore-indipendente/claude-opus-5-6 — membro=n/d — modello=claude-opus-5-6
- 2026-12-22T20:42Z — andrea/worker04825@cloud — done
