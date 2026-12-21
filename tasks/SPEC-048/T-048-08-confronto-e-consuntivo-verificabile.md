---
id: T-048-08
spec: SPEC-048
title: Confronto e consuntivo verificabile
status: in-progress
owner: and5irons/worker04808@andferriw2
claimed_at: 2026-12-21T17:21Z
branch: task/T-048-08-confronto-e-consuntivo-verificabile
delivered_commit:
approved_commit: 
review_round:
criteria_format: ids
depends_on: T-048-02,T-048-04,T-048-05,T-048-07
covers: R2.AC4
level: forte
estimate: 50m
requires: git, python3
external_spec:
external_id:
walden_feature:
walden_task:
created_at: 2026-12-21T14:58Z
---

# T-048-08 — Confronto e consuntivo verificabile

## Obiettivo
Orchestrare le letture per periodo e costruire la matrice previsto/riscontrato e il consuntivo.

## File toccati
- `tools/impact_snapshot.py`
- `scaffold/common/tools/impact_snapshot.py`
- `tests/test-impact-snapshot.sh`

## Ambiente richiesto
- `git`: checkout e revisioni di riferimento.
- `python3`: postazione e verifiche Taskflow.

## Verifica preliminare fattibilità
Prima di modificare file verificare spec congelata, dipendenze, checkout, policy rami, gate umani e disponibilità dell'ambiente di prova. Se manca un prerequisito obbligatorio fermarsi e segnalare il blocco.

## Livello del modello
`forte` — valutare casi limite e attendibilità delle prove per R2.AC4.

## Criteri di accettazione
- [ ] AC-1: Prima di done, anche su corsia ready, mostrare confronto parziale e residui; dopo done congelare il risultato alla chiusura anche se avanza la base.
- [ ] AC-2: Deduplicare task sovrapposti; distinguere aggiunto, non riscontrato, non confrontabile e scarto numerico con unità e copertura identiche.

## Verifica
```bash
bash tests/test-impact-snapshot.sh && cmp tools/impact_snapshot.py scaffold/common/tools/impact_snapshot.py
```
Esito atteso: codice 0 e riscontro documentato di entrambi i criteri.

## Note
Scrivere la prova dedicata su fixture sintetiche e mantenere identiche le due copie. Verifica di blocco comune: T-048-21. Prima di deliver riallineare develop e ripetere le prove mirate. Registrare SHA, comandi, esiti ed eventuali limiti.

## Log
- 2026-12-21T17:21Z — and5irons/worker04808@andferriw2 — claim (era todo)
- 2026-12-21T17:21Z — and5irons/worker04808@andferriw2 — preflight ok: git python3
