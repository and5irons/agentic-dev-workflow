---
id: T-048-03
spec: SPEC-048
title: Diff Git attribuibili per repository
status: in-progress
owner: and5irons/worker04803@andferriw2
claimed_at: 2026-12-21T16:17Z
branch: task/T-048-03-diff-git-attribuibili-per-repository
delivered_commit:
approved_commit: 
review_round:
criteria_format: ids
depends_on: T-048-01
covers: R2.AC3
level: forte
estimate: 65m
requires: git, python3
external_spec:
external_id:
walden_feature:
walden_task:
created_at: 2026-12-21T14:58Z
---

# T-048-03 — Diff Git attribuibili per repository

## Obiettivo
Isolare per task e repo i delta locali verificabili, distinguendo consegna, approvazione e integrazione.

## File toccati
- `tools/impact_diff.py`
- `scaffold/common/tools/impact_diff.py`
- `tests/test-impact-diff.sh`

## Ambiente richiesto
- `git`: checkout e revisioni di riferimento.
- `python3`: postazione e verifiche Taskflow.

## Verifica preliminare fattibilità
Prima di modificare file verificare spec congelata, dipendenze, checkout, policy rami, gate umani e disponibilità dell'ambiente di prova. Se manca un prerequisito obbligatorio fermarsi e segnalare il blocco.

## Livello del modello
`forte` — valutare casi limite e attendibilità delle prove per R2.AC3.

## Criteri di accettazione
- [ ] AC-1: Merge con commit concorrente e ramo task eliminato: ricostruire solo il delta pertinente e conservare estremi, percorsi prima/dopo e fonte.
- [ ] AC-2: Con SHA mancante o fratello remoto non clonato segnalare copertura parziale; nessun fetch, nessuna attribuzione dal solo stato approvato.

## Verifica
```bash
bash tests/test-impact-diff.sh && cmp tools/impact_diff.py scaffold/common/tools/impact_diff.py
```
Esito atteso: codice 0 e riscontro documentato di entrambi i criteri.

## Note
Scrivere la prova dedicata su fixture sintetiche e mantenere identiche le due copie. Verifica di blocco comune: T-048-21. Prima di deliver riallineare develop e ripetere le prove mirate. Registrare SHA, comandi, esiti ed eventuali limiti.

## Log
- 2026-12-21T16:17Z — and5irons/worker04803@andferriw2 — claim (era todo)
- 2026-12-21T16:17Z — and5irons/worker04803@andferriw2 — preflight ok: git python3
