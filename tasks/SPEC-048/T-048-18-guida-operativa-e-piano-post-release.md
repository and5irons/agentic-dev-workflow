---
id: T-048-18
spec: SPEC-048
title: Guida operativa e piano post release
status: todo
owner:
claimed_at:
branch:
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
Documentare utilizzo, fonti e limiti e preparare il protocollo per la prova successiva alla release, senza eseguirla.

## File toccati
- `README.md`
- `docs/collaudi/SPEC-048-procedura.md`

## Ambiente richiesto
- `git`: checkout e revisioni di riferimento.
- `python3`: postazione e verifiche Taskflow.

## Verifica preliminare fattibilità
Prima di modificare file verificare spec congelata, dipendenze, checkout, policy rami, gate umani e disponibilità dell'ambiente di prova. Se manca un prerequisito obbligatorio fermarsi e segnalare il blocco.

## Livello del modello
`base` — verifica meccanica su fonti e formato già definiti.

## Criteri di accettazione
- [ ] AC-1: La guida illustra ingresso, periodi, distinzione config/classi, criticità, dati mancanti ed export a uso interno, con esempio sintetico.
- [ ] AC-2: Il protocollo distingue SPEC-NNN esterna e factory, richiede tag pubblicato, isolamento verificato, confronto prima/dopo e rendiconto minimizzato; nessuna operazione su progetto osservato.

## Verifica
```bash
git diff --check && test -s docs/collaudi/SPEC-048-procedura.md
```
Esito atteso: codice 0 e riscontro documentato di entrambi i criteri.

## Note
Ripercorrere la guida su una fixture e revisionare a tavolino la procedura esterna. Verifica di blocco comune: T-048-21. Prima di deliver riallineare develop e ripetere le prove mirate. Registrare SHA, comandi, esiti ed eventuali limiti.

## Log
