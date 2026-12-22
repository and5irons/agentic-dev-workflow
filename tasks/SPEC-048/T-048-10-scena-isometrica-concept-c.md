---
id: T-048-10
spec: SPEC-048
title: Scena isometrica Concept C
status: done
owner: and5irons/worker04810@andferriw2
claimed_at: 2026-12-22T08:39Z
branch: task/T-048-10-scena-isometrica-concept-c
delivered_commit: 4af1a20797360cedfd0dda3e7b1c5d7d8e138b20
approved_commit: 4af1a20797360cedfd0dda3e7b1c5d7d8e138b20
review_round: 2
criteria_format: ids
depends_on: T-048-09
covers: R1.AC4
level: forte
estimate: 65m
requires: git, python3
external_spec:
external_id:
walden_feature:
walden_task:
created_at: 2026-12-21T14:58Z
review_mode: report
delivery_base: 8d72cb505b048d50019e605c82187a4e69fe04e6
model: claude-sonnet-5.5
tokens: 631388
cache_tokens: 12217957
cost_usd: 4.1720
credits: 417.20
credit_source: estimated
usage_breakdown: review|claude-sonnet-5.5|475464|7462534|2.8577|6|0;worker|claude-sonnet-5.5|155924|4755423|1.3143|3|0
review_report: reviews/T-048-10/round-2.json
review_model: claude-sonnet-5.5
---

# T-048-10 — Scena isometrica Concept C

## Obiettivo
Generare la scena SVG isometrica Concept C dal modello, con identificativi utili alla selezione.

## File toccati
- `tools/impact_scene.py`
- `scaffold/common/tools/impact_scene.py`
- `tests/test-impact-scene.sh`
- `tools/impact_page.py` (solo estrazione di `_compared_period` e `_comparison_rows`, comportamento invariato)
- `scaffold/common/tools/impact_page.py`

## Ambiente richiesto
- `git`: checkout e revisioni di riferimento.
- `python3`: postazione e verifiche Taskflow. Per la prova interattiva usare un browser locale e una fixture sintetica; distinguere controlli statici da runtime. Collaudo completo: T-048-17.

## Verifica preliminare fattibilità
Prima di modificare file verificare spec congelata, dipendenze, checkout, policy rami, gate umani e disponibilità dell'ambiente di prova. Se manca un prerequisito obbligatorio fermarsi e segnalare il blocco.

## Livello del modello
`forte` — valutare casi limite e attendibilità delle prove per R1.AC4.

## Criteri di accettazione
- [ ] AC-1: Piani distanziati, componenti e tessere, connettori diretti e legenda testuale distinguono piano, avanzamento, modifica e criticità.
- [ ] AC-2: Fixture densa raggruppata senza perdere conteggi o inventare classi; etichette leggibili, nessun WebGL, font o script esterno.

## Verifica
```bash
bash tests/test-impact-scene.sh && cmp tools/impact_scene.py scaffold/common/tools/impact_scene.py && bash tests/test-impact-page.sh && cmp tools/impact_page.py scaffold/common/tools/impact_page.py
```
Esito atteso: codice 0 e riscontro documentato di entrambi i criteri.

## Note
Scrivere la prova dedicata su fixture sintetiche e mantenere identiche le due copie. Verifica di blocco comune: T-048-21. Prima di deliver riallineare develop e ripetere le prove mirate. Registrare SHA, comandi, esiti ed eventuali limiti.

## Log
- 2026-12-22T08:23Z — and5irons/worker04810@andferriw2 — claim (era todo)
- 2026-12-22T08:24Z — and5irons/worker04810@andferriw2 — preflight ok: git python3
- 2026-12-22T08:33Z — and5irons/worker04810@andferriw2 — deliver d202540856b67b447306d0811b1bab0e30e0ea29 — owner and5irons/worker04810@andferriw2 — Giro 1: scena SVG isometrica Concept C (tools/impact_scene.py + copia scaffold), refactor minimo in impact_page (_compared_period/_comparison_rows condivisi per id riga). Comandi: bash tests/test-impact-scene.sh (passed, ~3s); cmp tools/impact_scene.py scaffold/common/tools/impact_scene.py e impact_page.py (identici); test-impact-page/snapshot/summary (passed). Controlli statici su SVG (XML, piani, segni, legenda, ancore tabella); confronto visivo a runtime demandato a T-048-17. Limite: lo stadio fill dei gruppi è solo nel testo. — persona=and5irons — membro=n/d — modello=claude-sonnet-5.5 — token=153093
- 2026-12-22T08:37Z — and5irons/reviewer04810@andferriw2 — review changes d202540856b67b447306d0811b1bab0e30e0ea29 — giro 1 — revisore and5irons/reviewer04810@andferriw2 — reviews/T-048-10/round-1.json — persona=and5irons — membro=n/d — modello=claude-sonnet-5.5 — token=346417
- 2026-12-22T08:39Z — and5irons/worker04810@andferriw2 — claim (era changes-requested)
- 2026-12-22T08:40Z — and5irons/worker04810@andferriw2 — deliver 4af1a20797360cedfd0dda3e7b1c5d7d8e138b20 — owner and5irons/worker04810@andferriw2 — Giro 2: righe di solo piano not_comparable con segno ? e contorno a tratto-punto (non ○), testo 'non confrontabile'; 'fuori piano' al posto di 'aggiunto' per lo stato riga; riga Piano nei gruppi; xmlns; fixture done e caso senza avviso. Prove: bash tests/test-impact-scene.sh, bash tests/test-impact-page.sh, cmp impact_scene e impact_page con scaffold: exit 0 — persona=and5irons — membro=n/d — modello=claude-sonnet-5.5 — token=1540
- 2026-12-22T08:42Z — and5irons/reviewer04810@andferriw2 — review approve 4af1a20797360cedfd0dda3e7b1c5d7d8e138b20 — giro 2 — revisore and5irons/reviewer04810@andferriw2 — reviews/T-048-10/round-2.json — persona=and5irons — membro=n/d — modello=claude-sonnet-5.5 — token=129047
- 2026-12-22T08:43Z — and5irons/worker04810@andferriw2 — done — token=1291
