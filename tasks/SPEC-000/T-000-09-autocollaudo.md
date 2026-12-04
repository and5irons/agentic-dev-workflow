---
id: T-000-09
spec: SPEC-000
title: Autocollaudo con sostituzione del client
status: todo
owner:
claimed_at:
branch:
depends_on: T-000-08,T-000-11
created_at: 2026-12-04
---

# T-000-09 — Autocollaudo con sostituzione del client

## Obiettivo
Costruire e verificare il flusso sul proprio repo, poi eseguire il pilota con due worker e un handoff.

## File toccati
- `tests/pilot.sh`
- `docs/pilota-esiti.md`
- `dist/SKILL.single.md`

## Criteri di accettazione
- [ ] Codex e Claude Code lavorano su due task indipendenti. Uno riceve un rilievo e un altro client lo riprende dalla cronologia Git, con un nuovo SHA e un nuovo revisore.
- [ ] Si verifica un avvio senza Herdr, un passaggio fra cloni e la modalità locale senza push. Una fixture separata prova il limite di worker e il blocco del terzo giro automatico.
- [ ] Un clone fresco ricostruisce stati, checklist, commit e referti. Il report include misure e baseline, e la distribuzione è rigenerata.
- [ ] Due task completano le prove mirate. Un task di verifica dipendente esegue una build ampia sul blocco integrato e il report ne registra l'esito e il numero di esecuzioni.

## Note
RF-1–RF-8, RF-10. Durante il bootstrap, i primi task usano le operazioni disponibili con revisione documentata.

## Log
