---
id: T-000-09
spec: SPEC-000
title: Autocollaudo con sostituzione del client
status: done
owner: valerio/claude@mac
claimed_at: 2026-12-10T14:53Z
branch: task/T-000-09-autocollaudo
depends_on: T-000-08,T-000-11
created_at: 2026-12-04
approved_commit: 0ec03c02f6363b5f8d1b78e571ff1b49b1b716ec
review_mode: report
delivered_commit: 0ec03c02f6363b5f8d1b78e571ff1b49b1b716ec
delivery_base: bb8446088a5405b41ef483b9dab6466080f6f470
review_round: 1
review_report: reviews/T-000-09/round-1.json
---

# T-000-09 — Autocollaudo con sostituzione del client

## Obiettivo
Costruire e verificare il flusso sul proprio repo, poi eseguire il pilota con due worker e un handoff.

## File toccati
- `tests/pilot.sh`
- `docs/pilota-mac-dell.md`
- `docs/pilota-esiti.md`
- `dist/SKILL.single.md`

## Criteri di accettazione
- [ ] Sul Mac un task passa in sequenza da sviluppo a consegna, revisione e integrazione. La vista Herdr mostra il ruolo attivo. Un avvio da shell verifica lo stesso flusso senza Herdr.
- [ ] Su due cloni distinti dello stesso remoto (anche sulla stessa macchina, senza secondo PC), due operatori con identità distinte lavorano su due task indipendenti. Dopo un rilievo, l'altro clone riprende il task da Git e consegna un nuovo SHA per una nuova revisione.
- [ ] Un clone fresco da GitHub installa la skill e ne verifica la distribuzione. Gli esiti delle due prove si ricostruiscono da Git e includono misure e baseline.
- [ ] Una fixture separata verifica worktree locali senza push, il limite dei worker e il blocco del terzo giro automatico.
- [ ] Due task completano le prove mirate. Un task di verifica dipendente esegue una build ampia sul blocco integrato e il report ne registra l'esito e il numero di esecuzioni.

## Note
RF-1–RF-8, RF-10. Durante il bootstrap, i primi task usano le operazioni disponibili con revisione documentata.

## Log
- 2026-12-08T11:52Z — andrea/codex@mac — claim (era todo)
- 2026-12-08T11:52Z — andrea/codex@mac — preflight ok
- 2026-12-08T22:38Z — andrea/codex@mac — suspended: Pilota automatico verde e file singolo 0.2.0 pubblicato sul ramo. Restano il ciclo con sessioni reali sul Mac e il passaggio Mac-Dell con misure e baseline.
- 2026-12-10T13:52Z — valerio/claude@mac — claim (era suspended)
- 2026-12-10T13:52Z — valerio/claude@mac — preflight ok
- 2026-12-10T14:05Z — valerio/claude@mac — suspended: Riallineato a develop v0.3.0, rigenerato dist/SKILL.single.md (86 blocchi), esteso e verificato tests/pilot.sh --fast (clone fresco, fixture locale MAX_WORKERS=1 e blocco 3° giro, fixture due cloni con handoff, tutte le suite dedicate verdi) e aggiornato docs/pilota-esiti.md. Restano solo le prove fisiche con Herdr e macchina Dell + baseline.
- 2026-12-10T14:53Z — valerio/claude@mac — claim (era suspended)
- 2026-12-10T14:57Z — valerio/claude@mac — deliver 0ec03c02f6363b5f8d1b78e571ff1b49b1b716ec — owner valerio/claude@mac — Autocollaudo completato su v0.3.0: prova reale Herdr 0.9.5 + pi via task-herdr.sh (workspace w1, agent_prompted, agent list/get ok), clone fresco da GitHub, dist/SKILL.single.md (86 blocchi), due cloni distinti con rilievo e handoff, fixture locale MAX_WORKERS=1 e blocco 3° giro, tests/pilot.sh --fast e task.sh check verdi. — persona=valerio — membro=n/d — modello=n/d
- 2026-12-10T14:58Z — valerio/revisore@mac — review approve 0ec03c02f6363b5f8d1b78e571ff1b49b1b716ec — giro 1 — revisore valerio/revisore@mac — reviews/T-000-09/round-1.json — persona=valerio — membro=n/d — modello=n/d
- 2026-12-10T14:58Z — valerio/claude@mac — done
