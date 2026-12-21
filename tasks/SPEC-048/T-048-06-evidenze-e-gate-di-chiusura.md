---
id: T-048-06
spec: SPEC-048
title: Evidenze e gate di chiusura
status: in-progress
owner: and5irons/worker04806@andferriw2
claimed_at: 2026-12-21T16:17Z
branch: task/T-048-06-evidenze-e-gate-di-chiusura
delivered_commit:
approved_commit: 
review_round:
criteria_format: ids
depends_on: T-048-01
covers: R4.AC1
level: forte
estimate: 60m
requires: git, python3
external_spec:
external_id:
walden_feature:
walden_task:
created_at: 2026-12-21T14:58Z
---

# T-048-06 — Evidenze e gate di chiusura

## Obiettivo
Unire AC, task, review, verifiche e gate applicabili in un elenco di ostacoli alla chiusura.

## File toccati
- `tools/impact_evidence.py`
- `scaffold/common/tools/impact_evidence.py`
- `tests/test-impact-evidence.sh`

## Ambiente richiesto
- `git`: checkout e revisioni di riferimento.
- `python3`: postazione e verifiche Taskflow.

## Verifica preliminare fattibilità
Prima di modificare file verificare spec congelata, dipendenze, checkout, policy rami, gate umani e disponibilità dell'ambiente di prova. Se manca un prerequisito obbligatorio fermarsi e segnalare il blocco.

## Livello del modello
`forte` — valutare casi limite e attendibilità delle prove per R4.AC1.

## Criteri di accettazione
- [ ] AC-1: Esporre AC scoperti, referto obsoleto, PR pendente, block-check fallito e conferma assente se richiesta; indicare ID, giro e fonte.
- [ ] AC-2: Con gate spento nessuna conferma mancante; distinguere prova statica da runtime, stato ignoto da superato, senza invocare comandi di workflow.

## Verifica
```bash
bash tests/test-impact-evidence.sh && cmp tools/impact_evidence.py scaffold/common/tools/impact_evidence.py
```
Esito atteso: codice 0 e riscontro documentato di entrambi i criteri.

## Note
Scrivere la prova dedicata su fixture sintetiche e mantenere identiche le due copie. Verifica di blocco comune: T-048-21. Prima di deliver riallineare develop e ripetere le prove mirate. Registrare SHA, comandi, esiti ed eventuali limiti.

## Log
- 2026-12-21T16:17Z — and5irons/worker04806@andferriw2 — claim (era todo)
- 2026-12-21T16:17Z — and5irons/worker04806@andferriw2 — preflight ok: git python3
- 2026-12-21T16:18Z — and5irons/worker04806@andferriw2 — preflight ok: git python3
