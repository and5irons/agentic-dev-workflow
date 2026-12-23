---
id: T-048-14
spec: SPEC-048
title: Pulsante e pagina su richiesta
status: done
owner: and5irons/worker04814@andferriw2
claimed_at: 2026-12-22T10:25Z
branch: task/T-048-14-pulsante-e-pagina-su-richiesta
delivered_commit: c01e27be6f0bd821b6add533055c6286b8afff36
approved_commit: c01e27be6f0bd821b6add533055c6286b8afff36
review_round: 1
criteria_format: ids
depends_on: T-048-13
covers: R1.AC1, R6.AC1
level: forte
estimate: 60m
requires: git, python3
external_spec:
external_id:
walden_feature:
walden_task:
created_at: 2026-12-21T14:59Z
review_mode: report
delivery_base: 1f23ccd683fbe41ccf3ff28a821ff33ca5333f42
model: claude-sonnet-5.5
tokens: 734998
cache_tokens: 11508080
cost_usd: 3.7691
credits: 376.91
credit_source: estimated
usage_breakdown: review|claude-sonnet-5.5|659576|7396481|2.9283|3|0;worker|claude-sonnet-5.5|75422|4111599|0.8408|1|0
review_report: reviews/T-048-14/round-1.json
review_model: claude-sonnet-5.5
---

# T-048-14 — Pulsante e pagina su richiesta

## Obiettivo
Collegare il pulsante per ogni spec alla pagina separata e comporre i moduli solo su GET valido.

## File toccati
- `tools/board-view.py`
- `scaffold/common/tools/board-view.py`
- `tests/test-impact-route.sh`

## Ambiente richiesto
- `git`: checkout e revisioni di riferimento.
- `python3`: postazione e verifiche Taskflow. Per la prova interattiva usare un browser locale e una fixture sintetica; distinguere controlli statici da runtime. Collaudo completo: T-048-17.

## Verifica preliminare fattibilità
Prima di modificare file verificare spec congelata, dipendenze, checkout, policy rami, gate umani e disponibilità dell'ambiente di prova. Se manca un prerequisito obbligatorio fermarsi e segnalare il blocco.

## Livello del modello
`forte` — valutare casi limite e attendibilità delle prove per R1.AC1, R6.AC1.

## Criteri di accettazione
- [ ] AC-1: Due progetti con ID identici, draft e done, selezionano i dati corretti; host, indice e ID errati rifiutati. Ritorno alla dashboard senza perdita del tab.
- [ ] AC-2: Handler readonly senza token o mutazioni e con limiti di tempo e concorrenza; assenza del modulo o errore di lettura non blocca avvio, home o state-hash.

## Verifica
```bash
bash tests/test-impact-route.sh && cmp tools/board-view.py scaffold/common/tools/board-view.py
```
Esito atteso: codice 0 e riscontro documentato di entrambi i criteri.

## Note
Scrivere la prova dedicata su fixture sintetiche e mantenere identiche le due copie. Verifica di blocco comune: T-048-21. Prima di deliver riallineare develop e ripetere le prove mirate. Registrare SHA, comandi, esiti ed eventuali limiti.

## Log
- 2026-12-22T10:25Z — and5irons/worker04814@andferriw2 — claim (era todo)
- 2026-12-22T10:25Z — and5irons/worker04814@andferriw2 — preflight ok: git python3
- 2026-12-22T10:48Z — and5irons/worker04814@andferriw2 — deliver c01e27be6f0bd821b6add533055c6286b8afff36 — owner and5irons/worker04814@andferriw2 — Pulsante Impact Explorer 3D per spec (3 elenchi) e GET /impact su richiesta; test-impact-route.sh + cmp scaffold ok; test board-*/impact-* ok; static UI, runtime a T-048-17 — persona=and5irons — membro=n/d — modello=claude-sonnet-5.5 — token=75422
- 2026-12-22T11:00Z — and5irons/reviewer04814@andferriw2 — review approve c01e27be6f0bd821b6add533055c6286b8afff36 — giro 1 — revisore and5irons/reviewer04814@andferriw2 — reviews/T-048-14/round-1.json — persona=and5irons — membro=n/d — modello=claude-sonnet-5.5 — token=659576
- 2026-12-22T11:00Z — and5irons/worker04814@andferriw2 — done
