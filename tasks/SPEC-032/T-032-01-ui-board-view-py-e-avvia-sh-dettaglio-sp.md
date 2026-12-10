---
id: T-032-01
spec: SPEC-032
title: UI board-view.py e avvia.sh: dettaglio spec in Decisioni tue e freeze CSRF-safe (--allow-freeze)
status: todo
level: forte
estimate: 25m
owner:
claimed_at:
branch:
delivered_commit:
approved_commit:
review_round:
criteria_format: ids
depends_on: T-029-02
requires:
external_spec:
external_id:
created_at: 2026-12-10T15:39Z
---

# T-032-01 — UI board-view.py e avvia.sh: dettaglio spec in Decisioni tue e freeze CSRF-safe (--allow-freeze)

## Obiettivo
Mostrare in `Decisioni tue` il dettaglio completo di ogni spec da congelare e, con `--allow-freeze`, abilitare un pulsante HTML puro CSRF-safe che esegue `task.sh freeze SPEC-NNN` e aggiorna la dashboard.

## File toccati
- `tools/board-view.py`
- `scaffold/common/tools/board-view.py`
- `tools/avvia.sh`
- `scaffold/common/tools/avvia.sh`
- `tests/test-board-freeze-action.sh`

## Criteri di accettazione
- [ ] AC-1: In `Decisioni tue`, ogni decisione `kind == "freeze"` mostra un `<details>` con il dettaglio della spec (contenuto di `specs/SPEC-NNN-*.md` e lista dei suoi task con livello, stima e dipendenze), sempre attivo in sola lettura, tutto escapato con `html.escape` e senza `<script>`.
- [ ] AC-2: Senza `--allow-freeze`, `board-view.py` rifiuta `POST` (comportamento read-only invariato). Con `--allow-freeze`, mostra il pulsante `<form method="POST" action="/action/freeze">` con token CSRF per sessione; rifiuta CSRF mancante/errato, `Origin` non locale o `spec_id` invalido; con richiesta valida esegue `bash tools/task.sh freeze <SPEC-NNN>`, aggiorna la cache e reindirizza (`303`) a `/` rendendo i task lavorabili. `tools/avvia.sh` supporta `--allow-freeze` (e `--readonly`).
- [ ] AC-3: Copie radice↔scaffold identiche byte per byte (`tools/board-view.py`, `tools/avvia.sh`); `python3 -m py_compile tools/board-view.py`, `bash -n tools/avvia.sh`, `bash tests/test-board-freeze-action.sh` e `bash tools/task.sh check` passano.

## Note

## Log
