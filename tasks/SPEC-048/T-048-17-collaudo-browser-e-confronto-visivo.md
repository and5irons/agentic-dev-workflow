---
id: T-048-17
spec: SPEC-048
title: Collaudo browser e confronto visivo
status: in-progress
owner: and5irons/worker04817@andferriw2
claimed_at: 2026-12-22T14:49Z
branch: task/T-048-17-collaudo-browser-e-confronto-visivo
delivered_commit:
approved_commit: 
review_round:
criteria_format: ids
depends_on: T-048-16
covers: R1.AC3, R1.AC4, R1.AC5, R5.AC1, R5.AC2
level: forte
estimate: 45m
requires: git, python3
external_spec:
external_id:
walden_feature:
walden_task:
created_at: 2026-12-21T14:59Z
---

# T-048-17 — Collaudo browser e confronto visivo

## Obiettivo
Eseguire su fixture sintetiche il confronto visivo Concept C e la prova delle uscite in ambiente browser reale.

## File toccati
- `docs/collaudi/SPEC-048-browser.md`

## Ambiente richiesto
- `git`: checkout e revisioni di riferimento.
- `python3`: postazione e verifiche Taskflow. Browser locale con strumenti di sviluppo, salvataggio PNG e stampa PDF; usare solo fixture temporanee.

## Verifica preliminare fattibilità
Prima di modificare file verificare spec congelata, dipendenze, checkout, policy rami, gate umani e disponibilità dell'ambiente di prova. Se manca un prerequisito obbligatorio fermarsi e segnalare il blocco.

## Livello del modello
`forte` — valutare casi limite e attendibilità delle prove per R1.AC3, R1.AC4, R1.AC5, R5.AC1, R5.AC2.

## Criteri di accettazione
- [ ] AC-1: Documentare browser, versione, SHA, comandi e risultati dei cinque percorsi: desktop, viewport stretto, tastiera, filtri, reset e tabella senza JS.
- [ ] AC-2: Riaprire HTML offline a server spento, controllare assenza di traffico, aprire PNG e PDF e confrontare periodo, filtri, fonti e leggibilità. Nessun successo da sola ispezione statica.

## Verifica
```bash
bash tests/test-impact-install.sh
```
Esito atteso: codice 0 e riscontro documentato di entrambi i criteri.

## Note
Dopo la prova automatica eseguire e documentare il confronto manuale richiesto in design.md. Le descrizioni dei cinque PNG sono il riferimento portabile. Verifica di blocco comune: T-048-21. Prima di deliver riallineare develop e ripetere le prove mirate. Registrare SHA, comandi, esiti ed eventuali limiti.

## Log
- 2026-12-22T14:49Z — and5irons/worker04817@andferriw2 — claim (era todo)
- 2026-12-22T14:50Z — and5irons/worker04817@andferriw2 — preflight ok: git python3
