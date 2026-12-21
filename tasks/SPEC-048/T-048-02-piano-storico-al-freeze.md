---
id: T-048-02
spec: SPEC-048
title: Piano storico al freeze
status: in-progress
owner: and5irons/worker04802@andferriw2
claimed_at: 2026-12-21T16:16Z
branch: task/T-048-02-piano-storico-al-freeze
delivered_commit:
approved_commit: 
review_round:
criteria_format: ids
depends_on: T-048-01
covers: R2.AC2
level: forte
estimate: 55m
requires: git, python3
external_spec:
external_id:
walden_feature:
walden_task:
created_at: 2026-12-21T14:58Z
---

# T-048-02 — Piano storico al freeze

## Obiettivo
Ricostruire da Git le revisioni di freeze e chiusura sul ramo di stato con letture limitate di oggetti storici.

## File toccati
- `tools/impact_history.py`
- `scaffold/common/tools/impact_history.py`
- `tests/test-impact-history.sh`

## Ambiente richiesto
- `git`: checkout e revisioni di riferimento.
- `python3`: postazione e verifiche Taskflow.

## Verifica preliminare fattibilità
Prima di modificare file verificare spec congelata, dipendenze, checkout, policy rami, gate umani e disponibilità dell'ambiente di prova. Se manca un prerequisito obbligatorio fermarsi e segnalare il blocco.

## Livello del modello
`forte` — valutare casi limite e attendibilità delle prove per R2.AC2.

## Criteri di accettazione
- [ ] AC-1: Una fixture con rinomina, modifica e aggiunta di task dopo il freeze conserva piano, documenti, data e SHA originali; done ha una revisione distinta.
- [ ] AC-2: Con draft, cronologia shallow o ambigua nessun ripiego sui task attuali; non trasferire SHA dall'hub al codice.

## Verifica
```bash
bash tests/test-impact-history.sh && cmp tools/impact_history.py scaffold/common/tools/impact_history.py
```
Esito atteso: codice 0 e riscontro documentato di entrambi i criteri.

## Note
Scrivere la prova dedicata su fixture sintetiche e mantenere identiche le due copie. Verifica di blocco comune: T-048-21. Prima di deliver riallineare develop e ripetere le prove mirate. Registrare SHA, comandi, esiti ed eventuali limiti.

## Log
- 2026-12-21T16:16Z — and5irons/worker04802@andferriw2 — claim (era todo)
- 2026-12-21T16:16Z — and5irons/worker04802@andferriw2 — preflight ok: git python3
