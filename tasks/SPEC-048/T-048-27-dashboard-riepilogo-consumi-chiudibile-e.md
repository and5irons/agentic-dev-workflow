---
id: T-048-27
spec: SPEC-048
title: Dashboard: riepilogo consumi chiudibile e persistente
status: in-progress
owner: andrea/worker04827@cloud
claimed_at: 2026-12-23T10:24Z
branch: task/T-048-27-dashboard-riepilogo-consumi-chiudibile-e
delivered_commit:
approved_commit: 
review_round:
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
