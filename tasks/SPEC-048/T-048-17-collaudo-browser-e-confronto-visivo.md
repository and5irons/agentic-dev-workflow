---
id: T-048-17
spec: SPEC-048
title: Collaudo browser e confronto visivo
status: done
owner: and5irons/worker04817@andferriw2
claimed_at: 2026-12-22T14:49Z
branch: task/T-048-17-collaudo-browser-e-confronto-visivo
delivered_commit: fdd1b4fc6d7229b29263681a1f88b14b12a7e3f3
approved_commit: fdd1b4fc6d7229b29263681a1f88b14b12a7e3f3
review_round: 1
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
review_mode: report
delivery_base: 74c4dffa2822f7176d32f742f42e13bcafc256f2
model: claude-sonnet-5.5
tokens: 931888
cache_tokens: 31444610
cost_usd: 7.3252
credits: 732.52
credit_source: estimated
usage_breakdown: worker|claude-sonnet-5.5|931888|31444610|7.3252|4|0
review_report: reviews/T-048-17/round-1.json
review_model: claude-sonnet-5.5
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
- 2026-12-22T15:29Z — and5irons/worker04817@andferriw2 — deliver fdd1b4fc6d7229b29263681a1f88b14b12a7e3f3 — owner and5irons/worker04817@andferriw2 — Collaudo in Chrome 159.0.8154.108 (headless, DevTools) su fixture sintetiche, SHA provato 74c4dff (tools identici a ab8b667): desktop 24/24, filtri e reset 17/17, tastiera 17/17 (16/17 a 375px), senza JS 11/11 (10/11 a 375px), viewport stretto 8/13 con D-1 (scorrimento orizzontale) e D-2 (scena illeggibile a zoom 100%); HTML riaperto offline a server spento 91/92 (una sola richiesta, nessun dato riservato), PNG e PDF reali da vista filtrata aperti e confrontati; rilievi minori D-3..D-6 nel documento. bash tests/test-impact-install.sh: codice 0. Modello: claude-sonnet-5.5 — persona=and5irons — membro=n/d — modello=claude-sonnet-5.5 — token=333859
- 2026-12-22T15:37Z — Andrea@andferriw2 — review approve fdd1b4fc6d7229b29263681a1f88b14b12a7e3f3 — giro 1 — revisore revisore-indipendente/claude-sonnet-5.5 — reviews/T-048-17/round-1.json — persona=revisore-indipendente/claude-sonnet-5.5 — membro=n/d — modello=claude-sonnet-5.5
- 2026-12-22T15:38Z — and5irons/worker04817@andferriw2 — done — token=598029
