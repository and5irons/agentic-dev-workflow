---
id: T-048-24
spec: SPEC-048
title: Suite tests/test.sh riallineata al motore corrente
status: done
owner: andrea/worker-sonnet@mac
claimed_at: 2026-12-23T08:52Z
branch: task/T-048-24-suite-tests-test-sh-riallineata-al-motor
delivered_commit: 7b1bbfe6f3018cd8e01e797ad2a501e062dec381
approved_commit: 7b1bbfe6f3018cd8e01e797ad2a501e062dec381
review_round: 2
criteria_format: ids
depends_on: T-048-22
covers: R7.AC2
level: forte
estimate: 60m
requires: git, python3
external_spec:
external_id:
walden_feature:
walden_task:
created_at: 2026-12-22T20:12Z
review_mode: report
delivery_base: 31007c976e06e1a01871336fef5c5600e36ccdde
model: claude-sonnet-5.5
review_report: reviews/T-048-24/round-2.json
review_model: claude-sonnet-5.5
tokens: 205220
cache_tokens: 3133899
cost_usd: 0.9592
credits: 95.92
credit_source: estimated
usage_breakdown: worker|claude-sonnet-5.5|205220|3133899|0.9592|1|0
---

# T-048-24 — Suite tests/test.sh riallineata al motore corrente

## Obiettivo
Riportare verde `tests/test.sh`, che su `develop` fallisce in circa cento controlli per aspettative rimaste indietro rispetto al motore, così che T-048-21 possa essere superata sul serio.

## File toccati
- `tests/test.sh`

## Ambiente richiesto
- `git`: remoto locale e cloni di prova.
- `python3`: fixture e postazione.

## Verifica preliminare fattibilità
Prima di modificare file verificare spec congelata, dipendenze, checkout e policy rami. Se manca un prerequisito obbligatorio fermarsi e segnalare il blocco.

## Livello del modello
`forte` — va distinta un'aspettativa superata da un difetto vero del motore.

## Criteri di accettazione
- [ ] AC-1: `bash tests/test.sh` termina con codice 0; nessun controllo rimosso, saltato o reso sempre vero, e ogni aspettativa cambiata cita il comportamento corrente del motore che la giustifica.
- [ ] AC-2: Un difetto reale del motore non viene mascherato nel test: si ferma il task e lo si segnala con evidenza.

## Verifica
```bash
bash tests/test.sh
```
Esito atteso: codice 0 e zero controlli falliti.

## Note
Fallimenti preesistenti, già annotati nella consegna di T-048-18 (609 ok, 104 falliti su macOS) e riprodotti su Linux. Le modifiche al motore sono fuori perimetro.

Stato al 22/12 21:57, SHA 4dc635b: 94 dei 104 fallimenti risolti (misura per sezioni), 10 attesi. Suite intera interrotta per orario senza arrivare alla fine.
- 7 nella sezione hub: con `REPOS` e `PUSH=1` `new-task` crea il task senza `repo:` e l'hook lo rifiuta, senza un'opzione per indicarlo. Difetto del motore, fuori perimetro di SPEC-048: serve una decisione.
- 1 nella guida: `scaffold/common/AGENTIC.md` riga 119 usa `bash install.sh` invece del percorso del repository del flusso.
- 2 sulle PR (`rm: command not found`): probabile effetto dell'ambiente cloud, da rilanciare sul Mac.

## Log
- 2026-12-22T20:34Z — andrea/worker04824@cloud — claim (era todo)
- 2026-12-22T20:34Z — andrea/worker04824@cloud — preflight ok: git python3
- 2026-12-22T20:50Z — andrea/orchestratore@cloud — deliver 4dc635b3795e6b09bf08e3ae619c9b7fdc523043 — owner andrea/worker04824@cloud — Solo tests/test.sh: aspettative riallineate a SPEC-030 (new-spec/new-task committano), ramo di stato, hub, postazione. Suite completa sullo SHA in corso alla consegna, esito da allegare alla revisione. — persona=andrea — membro=n/d — modello=claude-opus-5-6
- 2026-12-22T20:56Z — andrea/orchestratore@cloud — review changes 4dc635b3795e6b09bf08e3ae619c9b7fdc523043 — giro 1 — revisore revisore-indipendente/claude-opus-5-6 — reviews/T-048-24/round-1.json — persona=revisore-indipendente/claude-opus-5-6 — membro=n/d — modello=claude-opus-5-6
- 2026-12-23T08:52Z — andrea/worker-sonnet@mac — claim (era changes-requested)
- 2026-12-23T08:53Z — andrea/worker-sonnet@mac — preflight ok: git python3
- 2026-12-23T10:19Z — andrea/worker-sonnet@mac — deliver 7b1bbfe6f3018cd8e01e797ad2a501e062dec381 — owner andrea/worker-sonnet@mac — Giro 2: suite intera 713 ok, 0 falliti, exit 0 (log /tmp/suite24d.log). Guida con percorso installer corretto, suite indipendente da PI_MODEL, hub con new-task --repo (T-048-26), titoli test rinominati. — persona=andrea — membro=n/d — modello=claude-sonnet-5.5 — token=205220
- 2026-12-23T10:53Z — Andrea@andferriw2 — review approve 7b1bbfe6f3018cd8e01e797ad2a501e062dec381 — giro 2 — revisore revisore-indipendente/claude-sonnet-5.5 — reviews/T-048-24/round-2.json — persona=revisore-indipendente/claude-sonnet-5.5 — membro=n/d — modello=claude-sonnet-5.5
- 2026-12-23T10:55Z — andrea/worker-sonnet@mac — done
