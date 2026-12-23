---
id: T-048-13
spec: SPEC-048
title: Esportazione PNG e stampa PDF
status: done
owner: and5irons/worker04813@andferriw2
claimed_at: 2026-12-22T10:13Z
branch: task/T-048-13-esportazione-png-e-stampa-pdf
delivered_commit: 8fb7e06c519002c300b6b78be0ef6a357a562e65
approved_commit: 8fb7e06c519002c300b6b78be0ef6a357a562e65
review_round: 1
criteria_format: ids
depends_on: T-048-12
covers: R5.AC2
level: forte
estimate: 40m
requires: git, python3
external_spec:
external_id:
walden_feature:
walden_task:
created_at: 2026-12-21T14:59Z
review_mode: report
delivery_base: e3f91f256e30c7dab18e45ce072dcaa0843c9726
model: claude-sonnet-5.5
tokens: 437553
cache_tokens: 4191147
cost_usd: 2.3143
credits: 231.43
credit_source: estimated
usage_breakdown: review|claude-sonnet-5.5|363716|2839798|1.7390|3|0;worker|claude-sonnet-5.5|73837|1351349|0.5753|1|0
review_report: reviews/T-048-13/round-1.json
review_model: claude-sonnet-5.5
---

# T-048-13 — Esportazione PNG e stampa PDF

## Obiettivo
Aggiungere al percorso di export immagine PNG locale e foglio di stampa per PDF.

## File toccati
- `tools/impact_export.py`
- `scaffold/common/tools/impact_export.py`
- `tools/impact_controls.py` (parametro `head` di `render_explorer`)
- `scaffold/common/tools/impact_controls.py`
- `tests/test-impact-print.sh`
- `tests/test-impact-export.sh` (tre script nel documento, regola `url(` non attivata da `createObjectURL(`)

## Ambiente richiesto
- `git`: checkout e revisioni di riferimento.
- `python3`: postazione e verifiche Taskflow. Per la prova interattiva usare un browser locale e una fixture sintetica; distinguere controlli statici da runtime. Collaudo completo: T-048-17.

## Verifica preliminare fattibilità
Prima di modificare file verificare spec congelata, dipendenze, checkout, policy rami, gate umani e disponibilità dell'ambiente di prova. Se manca un prerequisito obbligatorio fermarsi e segnalare il blocco.

## Livello del modello
`forte` — valutare casi limite e attendibilità delle prove per R5.AC2.

## Criteri di accettazione
- [ ] AC-1: PNG da scena selezionata con titolo, filtri, legenda e fonti; gestire assenza del canvas con messaggio e tabella disponibile.
- [ ] AC-2: Stampa PDF leggibile senza controlli o tagli, con periodo, provenienza e avvisi anche con tabella lunga.

## Verifica
```bash
bash tests/test-impact-print.sh && bash tests/test-impact-export.sh && bash tests/test-impact-controls.sh && cmp tools/impact_export.py scaffold/common/tools/impact_export.py && cmp tools/impact_controls.py scaffold/common/tools/impact_controls.py
```
Esito atteso: codice 0 e riscontro documentato di entrambi i criteri.

## Note
Scrivere la prova dedicata su fixture sintetiche e mantenere identiche le due copie. Verifica di blocco comune: T-048-21. Prima di deliver riallineare develop e ripetere le prove mirate. Registrare SHA, comandi, esiti ed eventuali limiti.

## Log
- 2026-12-22T10:13Z — and5irons/worker04813@andferriw2 — claim (era todo)
- 2026-12-22T10:13Z — and5irons/worker04813@andferriw2 — preflight ok: git python3
- 2026-12-22T10:18Z — and5irons/worker04813@andferriw2 — deliver 8fb7e06c519002c300b6b78be0ef6a357a562e65 — owner and5irons/worker04813@andferriw2 — IMPACT_REQUIRE_NODE=1 bash tests/test-impact-print.sh, test-impact-export.sh, test-impact-controls.sh, test-impact-scene.sh, test-impact-page.sh: exit 0; cmp export e controls con scaffold/common/tools: identici — persona=and5irons — membro=n/d — modello=claude-sonnet-5.5 — token=73837
- 2026-12-22T10:22Z — and5irons/reviewer04813@andferriw2 — review approve 8fb7e06c519002c300b6b78be0ef6a357a562e65 — giro 1 — revisore and5irons/reviewer04813@andferriw2 — reviews/T-048-13/round-1.json — persona=and5irons — membro=n/d — modello=claude-sonnet-5.5 — token=363716
- 2026-12-22T10:22Z — and5irons/worker04813@andferriw2 — done
