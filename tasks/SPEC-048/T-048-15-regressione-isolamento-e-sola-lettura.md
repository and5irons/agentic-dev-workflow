---
id: T-048-15
spec: SPEC-048
title: Regressione isolamento e sola lettura
status: in-progress
owner: and5irons/worker04815@andferriw2
claimed_at: 2026-12-22T11:01Z
branch: task/T-048-15-regressione-isolamento-e-sola-lettura
delivered_commit:
approved_commit: 
review_round:
criteria_format: ids
depends_on: T-048-14
covers: R6.AC1, R6.AC2
level: forte
estimate: 45m
requires: git, python3
external_spec:
external_id:
walden_feature:
walden_task:
created_at: 2026-12-21T14:59Z
---

# T-048-15 — Regressione isolamento e sola lettura

## Obiettivo
Dimostrare con test concorrenti che l'analisi non interferisce con dashboard e workflow.

## File toccati
- `tests/test-impact-isolation.sh`

## Ambiente richiesto
- `git`: checkout e revisioni di riferimento.
- `python3`: postazione e verifiche Taskflow.

## Verifica preliminare fattibilità
Prima di modificare file verificare spec congelata, dipendenze, checkout, policy rami, gate umani e disponibilità dell'ambiente di prova. Se manca un prerequisito obbligatorio fermarsi e segnalare il blocco.

## Livello del modello
`forte` — valutare casi limite e attendibilità delle prove per R6.AC1, R6.AC2.

## Criteri di accettazione
- [ ] AC-1: Lettura volutamente sospesa: home e state-hash rispondono prima dello sblocco. Nessun calcolo su refresh o comandi ordinari; timeout ed eccesso di richieste isolati.
- [ ] AC-2: Con input non validi, symlink esterno, grafo enorme e clone incompleto verificare errori controllati, nessuna rete, immutabilità di file, indice e ref in fixture mono e hub.

## Verifica
```bash
bash tests/test-impact-isolation.sh && bash tests/test-board-performance.sh
```
Esito atteso: codice 0 e riscontro documentato di entrambi i criteri.

## Note
Verifica di blocco comune: T-048-21. Prima di deliver riallineare develop e ripetere le prove mirate. Registrare SHA, comandi, esiti ed eventuali limiti.

## Log
- 2026-12-22T11:01Z — and5irons/worker04815@andferriw2 — claim (era todo)
- 2026-12-22T11:01Z — and5irons/worker04815@andferriw2 — preflight ok: git python3
