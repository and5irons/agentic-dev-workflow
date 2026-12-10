---
id: T-013-01
spec: SPEC-013
title: Retrospettiva generata alla chiusura della spec e decisione in postazione
status: done
owner: luca/claude@mac
claimed_at: 2026-12-10T09:50Z
branch: task/T-013-01-retrospettiva-generata-alla-chiusura-del
depends_on: 
created_at: 2026-12-08T22:53Z
approved_commit: 1179ecab2f65f40e5498ebcbb8c2782d78199c4d
review_mode: report
delivered_commit: 1179ecab2f65f40e5498ebcbb8c2782d78199c4d
delivery_base: 6c9232b715c2f14c3fca97293ac6bc25336160ee
review_round: 4
review_report: reviews/T-013-01/round-4.json
authorized_review_round: 
---

# T-013-01 — Retrospettiva generata alla chiusura della spec e decisione in postazione

## Obiettivo
Chiudere una spec produce da solo la bozza di retrospettiva e la postazione chiede di rivederla.

## File toccati
- `scaffold/common/tools/task.sh`
- `tools/task.sh`
- `tests/test.sh`

## Criteri di accettazione
- [x] AC-1: Il finish (o block-check) che chiude l'ultimo task di una spec scrive la bozza `docs/retrospettive/SPEC-NNN.md` e la voce nell'indice con i dati di `retro`, senza comandi in più (test, anche per una corsia futura che va a `ready`).
- [x] AC-2: Rigenerare non duplica la voce e non sovrascrive una scheda già rivista a mano (test).
- [x] AC-3: Finché le proposte non sono confermate o scartate in `docs/decisioni.md`, `board` e `board --json` mostrano la decisione "retrospettiva da rivedere: SPEC-NNN" (test).

## Note
- La bozza si genera dopo la chiusura (`finish`, `release --done`, `block-check` riuscito) con un commit di metadati
  `retro(SPEC-NNN)`, solo se la scheda non esiste già. `docs/retrospettive` è escluso dall'hash degli input delle
  prove di blocco: la bozza non invalida le prove già passate. Una prima volta le prove registrate prima di questa
  modifica risultano da rifare, perché l'hash è definito su un insieme di file diverso.
- La decisione "retrospettiva da rivedere" compare finché la scheda è ancora in bozza e una sua proposta
  (`retro:SPEC-NNN:...`) non è registrata in `docs/decisioni.md`.

## Log
- 2026-12-09T14:38Z — luca/claude@mac — claim (era todo)
- 2026-12-09T14:38Z — luca/claude@mac — preflight ok
- 2026-12-10T09:21Z — luca/orchestratore@mac — deliver 7171807916d84228f2ea584b82bb878c23388603 — owner luca/claude@mac — retrospettiva alla chiusura e decisione in postazione; suite 666 ok — persona=luca — membro=n/d — modello=n/d
- 2026-12-10T09:25Z — luca/orchestratore@mac — review changes 7171807916d84228f2ea584b82bb878c23388603 — giro 1 — revisore revisore/claude@mac — reviews/T-013-01/round-1.json — persona=revisore — membro=n/d — modello=n/d
- 2026-12-10T09:29Z — luca/claude@mac — claim (era changes-requested)
- 2026-12-10T09:29Z — luca/orchestratore@mac — deliver f16e08274af26e31028c179cf8ed1349fb51445a — owner luca/claude@mac — giro 2: finish senza id, avviso su retro fallita, block-check --status senza scritture; suite 666 ok — persona=luca — membro=n/d — modello=n/d
- 2026-12-10T09:34Z — luca/orchestratore@mac — review approve f16e08274af26e31028c179cf8ed1349fb51445a — giro 2 — revisore revisore2/claude@mac — reviews/T-013-01/round-2.json — persona=revisore2 — membro=n/d — modello=n/d
- 2026-12-10T09:35Z — luca/claude@mac — escalation: consegna superata e budget di revisione esaurito
- 2026-12-10T09:36Z — luca/claude@mac — decisione umana: autorizzato giro 3 — Luca autorizza il giro 3: il ramo toglie solo il file del task, codice invariato
- 2026-12-10T09:36Z — luca/claude@mac — claim (era changes-requested)
- 2026-12-10T09:36Z — luca/orchestratore@mac — deliver 6d81232efa286724e37386a1c91c6113ec6076f6 — owner luca/claude@mac — giro 3: tolto il file del task dal ramo; codice identico al giro 2 approvato — persona=luca — membro=n/d — modello=n/d
- 2026-12-10T09:40Z — luca/orchestratore@mac — review approve 6d81232efa286724e37386a1c91c6113ec6076f6 — giro 3 — revisore revisore3/claude@mac — reviews/T-013-01/round-3.json — persona=revisore3 — membro=n/d — modello=n/d
- 2026-12-10T09:50Z — luca/claude@mac — escalation: consegna superata e budget di revisione esaurito
- 2026-12-10T09:50Z — luca/claude@mac — decisione umana: autorizzato giro 4 — Luca autorizza il giro 4: allineamento a develop e test develop^2 robusti
- 2026-12-10T09:50Z — luca/claude@mac — claim (era changes-requested)
- 2026-12-10T09:50Z — luca/orchestratore@mac — deliver 1179ecab2f65f40e5498ebcbb8c2782d78199c4d — owner luca/claude@mac — giro 4: merge di develop e controlli develop^2 robusti; suite 683 ok — persona=luca — membro=n/d — modello=n/d
- 2026-12-10T09:55Z — luca/orchestratore@mac — review approve 1179ecab2f65f40e5498ebcbb8c2782d78199c4d — giro 4 — revisore revisore4/claude@mac — reviews/T-013-01/round-4.json — persona=revisore4 — membro=n/d — modello=n/d
- 2026-12-10T10:08Z — luca/claude@mac — done
