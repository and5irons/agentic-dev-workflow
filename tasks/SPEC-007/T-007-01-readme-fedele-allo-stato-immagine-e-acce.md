---
id: T-007-01
spec: SPEC-007
title: README fedele allo stato, immagine e accesso alla postazione
status: todo
owner:
claimed_at:
branch:
depends_on: 
created_at: 2026-12-06T08:09Z
---

# T-007-01 — README fedele allo stato, immagine e accesso alla postazione

## Obiettivo
Il README descrive solo ciò che esiste in develop, mostra la postazione e spiega come raggiungerla.

## File toccati
- `README.md`
- `docs/img/postazione.png`

## Criteri di accettazione
- [ ] AC-1: Nessuna marcatura *in arrivo* per funzioni già integrate (elenco di RF-1); ogni funzione mancante è *in arrivo* con spec o task.
- [ ] AC-2: Ogni comando citato come disponibile esiste in `scaffold/common/tools/task.sh` o negli strumenti installati.
- [ ] AC-3: La sezione "La postazione" contiene `docs/img/postazione.png`, screenshot reale di `board-view.py` sul repository, ≤ 1600 px di larghezza e ≤ 400 KB, con testo alternativo.
- [ ] AC-4: "Come raggiungerla" dà comando di avvio, indirizzo, porta, più progetti, come fermarla e il tunnel SSH per vederla da un'altra macchina.
- [ ] AC-5: I link del README a file del repository puntano a file esistenti.

## Note
RF-1, RF-2, RF-3.

## Log
