---
id: T-048-27
spec: SPEC-048
title: Dashboard: riepilogo consumi chiudibile e persistente
status: done
owner: andrea/worker04827@cloud
claimed_at: 2026-12-23T10:24Z
branch: task/T-048-27-dashboard-riepilogo-consumi-chiudibile-e
delivered_commit: 0fb8f4f1437053ebc83e0f37ef17b398dcaf822a
approved_commit: 0fb8f4f1437053ebc83e0f37ef17b398dcaf822a
review_round: 1
criteria_format: ids
depends_on: T-048-26
covers: R7.AC2
level: base
requires: git, python3
external_spec:
external_id:
walden_feature:
walden_task:
created_at: 2026-12-23T10:23Z
review_mode: report
delivery_base: cdf5e2200b23690422536cc7e004847f319cbf75
model: claude-sonnet-5.5
tokens: 18331
cache_tokens: 706117
cost_usd: 0.1717
credits: 17.17
credit_source: estimated
usage_breakdown: worker|claude-sonnet-5.5|18331|706117|0.1717|1|0
review_report: reviews/T-048-27/round-1.json
review_model: claude-sonnet-5.5
---

# T-048-27 — Dashboard: riepilogo consumi chiudibile e persistente

## Obiettivo
Il blocco «Riepilogo consumi» del tab Consumi della dashboard (`tools/board-view.py`) è un `<details>` chiudibile con riga di sintesi (token netti totali e numero di agenti/macchine), compatto per impostazione predefinita; la scelta dell'utente è salvata in `localStorage` e sopravvive al ricaricamento automatico della postazione.

## File toccati
- `tools/board-view.py` e `scaffold/common/tools/board-view.py` (copia identica)
- `tests/test-board-consumption-collapse.sh` (nuovo)

## Ambiente richiesto
- `git`: checkout e revisioni di riferimento.
- `python3`: dashboard e verifiche.

## Verifica preliminare fattibilità
Prima di modificare file verificare spec congelata, dipendenze, checkout e policy rami. Se manca un prerequisito obbligatorio fermarsi e segnalare il blocco.

## Livello del modello
`base` — modifica circoscritta a un pannello HTML e a poche righe di JavaScript statico.

## Criteri di accettazione
- [ ] AC-1: Con molti agenti il riepilogo consumi è un `<details class="consumption-summary">` nativo (apribile da mouse e tastiera, senza JavaScript) la cui `<summary>` mostra una riga con token netti totali e numero di agenti; per impostazione predefinita è chiuso e il contenuto (per modello, persona, agente) resta nel DOM, completo e con testi escapati.
- [ ] AC-2: Lo stato aperto/chiuso è salvato in `localStorage` (con `try/catch`, quindi senza errori se lo storage è negato) da `/board.js` e ripristinato a ogni caricamento: il ricaricamento automatico (`/state-hash`, `data-poll-ms`) non lo azzera. Nessuno script inline e nessuna dipendenza esterna; la CSP e gli altri tab restano invariati.
- [ ] AC-3: Il test dedicato `tests/test-board-consumption-collapse.sh` passa, fallisce sul codice precedente, e `tests/test-board-consumption-tab.sh`, `test-board-sdd.sh`, `test-board-ui-polish.sh`, `test-board-v064-ui.sh` non regrediscono; copie `tools/` e `scaffold/common/tools/` identiche.

## Verifica
```bash
bash tests/test-board-consumption-collapse.sh && bash tests/test-board-consumption-tab.sh && bash tests/test-board-sdd.sh && bash tests/test-board-ui-polish.sh && bash tests/test-board-v064-ui.sh && cmp tools/board-view.py scaffold/common/tools/board-view.py
```
Esito atteso: codice 0.

## Note
Richiesta dell'utente prima della 0.7.7: con molti agenti il riepilogo occupava tutta la pagina. Il `<details>` nativo espone già lo stato espanso/chiuso alle tecnologie assistive e si comanda con Invio/Spazio; il fallback senza JavaScript è la sola apertura nativa. `level: base`: il livello «medio» richiesto non esiste nel flusso (solo `base` o `forte`).

## Log
- 2026-12-23T10:24Z — andrea/worker04827@cloud — claim (era todo)
- 2026-12-23T10:24Z — andrea/worker04827@cloud — preflight ok: git python3
- 2026-12-23T10:33Z — andrea/worker04827@cloud — deliver 0fb8f4f1437053ebc83e0f37ef17b398dcaf822a — owner andrea/worker04827@cloud — Test: test-board-consumption-collapse (nuovo, rosso sul codice precedente, verde ora; include run JS con node), tutti i tests/test-board-*.sh e test-impact-board.sh verdi (26 file, ~6 min totali, nessuno >60s); build-single senza diff; copie tools/scaffold identiche. Suite completa non eseguita. — persona=andrea — membro=n/d — modello=claude-sonnet-5.5 — token=18331
- 2026-12-23T10:45Z — andrea/revisore@mac — review approve 0fb8f4f1437053ebc83e0f37ef17b398dcaf822a — giro 1 — revisore revisore-indipendente/claude-sonnet-5.5 — reviews/T-048-27/round-1.json — persona=revisore-indipendente/claude-sonnet-5.5 — membro=revisore — modello=claude-sonnet-5.5
- 2026-12-23T10:46Z — andrea/worker04827@cloud — done
