---
id: T-048-05
spec: SPEC-048
title: Relazioni e grafi locali opzionali
status: in-progress
owner: and5irons/worker04805@andferriw2
claimed_at: 2026-12-21T16:17Z
branch: task/T-048-05-relazioni-e-grafi-locali-opzionali
delivered_commit:
approved_commit: 
review_round:
criteria_format: ids
depends_on: T-048-01
covers: R3.AC3
level: forte
estimate: 45m
requires: git, python3
external_spec:
external_id:
walden_feature:
walden_task:
created_at: 2026-12-21T14:58Z
---

# T-048-05 — Relazioni e grafi locali opzionali

## Obiettivo
Raccogliere archi diretti con tipo e provenienza senza richiedere grafi.

## File toccati
- `tools/impact_links.py`
- `scaffold/common/tools/impact_links.py`
- `tests/test-impact-links.sh`

## Ambiente richiesto
- `git`: checkout e revisioni di riferimento.
- `python3`: postazione e verifiche Taskflow.

## Verifica preliminare fattibilità
Prima di modificare file verificare spec congelata, dipendenze, checkout, policy rami, gate umani e disponibilità dell'ambiente di prova. Se manca un prerequisito obbligatorio fermarsi e segnalare il blocco.

## Livello del modello
`forte` — valutare casi limite e attendibilità delle prove per R3.AC3.

## Criteri di accettazione
- [ ] AC-1: Un ciclo tra moduli non duplica nodi; depends_on non diventa un import, modulo condiviso non diventa repository.
- [ ] AC-2: Con grafo locale assente, guasto o non riferibile allo SHA non generare nulla; nessuna relazione incerta come prova storica.

## Verifica
```bash
bash tests/test-impact-links.sh && cmp tools/impact_links.py scaffold/common/tools/impact_links.py
```
Esito atteso: codice 0 e riscontro documentato di entrambi i criteri.

## Note
Scrivere la prova dedicata su fixture sintetiche e mantenere identiche le due copie. Verifica di blocco comune: T-048-21. Prima di deliver riallineare develop e ripetere le prove mirate. Registrare SHA, comandi, esiti ed eventuali limiti.

## Log
- 2026-12-21T16:17Z — and5irons/worker04805@andferriw2 — claim (era todo)
- 2026-12-21T16:17Z — and5irons/worker04805@andferriw2 — preflight ok: git python3
