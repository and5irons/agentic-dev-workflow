---
id: T-048-16
spec: SPEC-048
title: Distribuzione install e upgrade
status: in-progress
owner: and5irons/worker04816@andferriw2
claimed_at: 2026-12-22T11:01Z
branch: task/T-048-16-distribuzione-install-e-upgrade
delivered_commit:
approved_commit: 
review_round:
criteria_format: ids
depends_on: T-048-14
covers: R6.AC3
level: forte
estimate: 40m
requires: git, python3
external_spec:
external_id:
walden_feature:
walden_task:
created_at: 2026-12-21T14:59Z
---

# T-048-16 — Distribuzione install e upgrade

## Obiettivo
Distribuire esplicitamente i moduli insieme a board-view in installazione e upgrade usando le regole esistenti.

## File toccati
- `install.sh`
- `tests/test-impact-install.sh`

## Ambiente richiesto
- `git`: checkout e revisioni di riferimento.
- `python3`: postazione e verifiche Taskflow.

## Verifica preliminare fattibilità
Prima di modificare file verificare spec congelata, dipendenze, checkout, policy rami, gate umani e disponibilità dell'ambiente di prova. Se manca un prerequisito obbligatorio fermarsi e segnalare il blocco.

## Livello del modello
`forte` — valutare casi limite e attendibilità delle prove per R6.AC3.

## Criteri di accettazione
- [ ] AC-1: In directory Git temporanee installare da zero e aggiornare una precedente installazione con configurazione personalizzata; confrontare moduli e scaffold, preservare dati e motore esistenti.
- [ ] AC-2: Aprire la pagina installata in mono e hub con dati legacy, SDD e Walden locale senza AI o grafi; non installare task-auto.

## Verifica
```bash
bash tests/test-impact-install.sh && bash tests/test-sdd-wizard-install.sh
```
Esito atteso: codice 0 e riscontro documentato di entrambi i criteri.

## Note
Verifica di blocco comune: T-048-21. Prima di deliver riallineare develop e ripetere le prove mirate. Registrare SHA, comandi, esiti ed eventuali limiti.

## Log
- 2026-12-22T11:01Z — and5irons/worker04816@andferriw2 — claim (era todo)
- 2026-12-22T11:01Z — and5irons/worker04816@andferriw2 — preflight ok: git python3
- 2026-12-22T11:01Z — and5irons/worker04816@andferriw2 — preflight ok: git python3
