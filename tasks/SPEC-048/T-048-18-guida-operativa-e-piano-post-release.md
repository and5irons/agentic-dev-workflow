---
id: T-048-18
spec: SPEC-048
title: Guida operativa e piano post release
status: in-progress
owner: and5irons/worker04818@andferriw2
claimed_at: 2026-12-22T15:40Z
branch: task/T-048-18-guida-operativa-e-piano-post-release
delivered_commit:
approved_commit: 
review_round:
criteria_format: ids
depends_on: T-048-17
covers: R7.AC1, R7.AC3
level: base
estimate: 25m
requires: git, python3
external_spec:
external_id:
walden_feature:
walden_task:
created_at: 2026-12-21T14:59Z
---

# T-048-18 — Guida operativa e piano post release

## Obiettivo
Documentare utilizzo, fonti e limiti di Impact Explorer, in forma generica e indipendente da qualunque progetto osservato.

## File toccati
- `README.md`
- `docs/impact-explorer.md`

## Ambiente richiesto
- `git`: checkout e revisioni di riferimento.
- `python3`: postazione e verifiche Taskflow.

## Verifica preliminare fattibilità
Prima di modificare file verificare spec congelata, dipendenze, checkout, policy rami, gate umani e disponibilità dell'ambiente di prova. Se manca un prerequisito obbligatorio fermarsi e segnalare il blocco.

## Livello del modello
`base` — verifica meccanica su fonti e formato già definiti.

## Criteri di accettazione
- [ ] AC-1: La guida illustra ingresso, periodi, distinzione config/classi, criticità, dati mancanti ed export a uso interno, con esempio sintetico.
- [ ] AC-2: La guida descrive la consultazione in sola lettura di un progetto osservato in modo generico, con isolamento, confronto prima/dopo e limiti; nessun riferimento a progetti specifici.

## Verifica
```bash
git diff --check && test -s docs/collaudi/SPEC-048-procedura.md
```
Esito atteso: codice 0 e riscontro documentato di entrambi i criteri.

## Note
Ripercorrere la guida su una fixture e revisionare a tavolino la procedura esterna. Verifica di blocco comune: T-048-21. Prima di deliver riallineare develop e ripetere le prove mirate. Registrare SHA, comandi, esiti ed eventuali limiti.

## Log
- 2026-12-22T15:40Z — and5irons/worker04818@andferriw2 — claim (era todo)
- 2026-12-22T15:40Z — and5irons/worker04818@andferriw2 — preflight ok: git python3
