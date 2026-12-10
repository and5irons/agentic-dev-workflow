---
id: SPEC-025
title: Postazione: ritardo e allineamento di develop
status: frozen
author: gentili76/pi@mac
created_at: 2026-12-10T14:11Z
frozen_at: 2026-12-10T14:15Z
amends:
target: corrente
lane_branch:
---

# SPEC-025 — Postazione: ritardo e allineamento di develop

## 1. Requisito funzionale

- **RF-1 — Ritardo in commit.** Per ciascun repository mostrato, la postazione confronta il riferimento locale `develop` con `origin/develop`, indipendentemente dal ramo attualmente aperto. Dopo il normale fetch mostra `develop allineato`, `develop: N commit indietro`, `develop: N commit avanti` o `develop divergente` con entrambi i conteggi. Se manca un riferimento o il fetch è offline, esplicita che lo stato remoto non è verificabile; un eventuale conteggio noto non va presentato come aggiornato. Un refresh della pagina non esegue mai un pull.
- **RF-2 — Allineamento esplicito.** Il pulsante **Allinea develop** aggiorna solo il repository selezionato con `git pull --ff-only --no-rebase origin develop`. È abilitato solo quando il checkout mostrato è già su `develop`, è pulito e il ramo locale è solo indietro. Il server ricontrolla le condizioni al clic; se non sono più vere, non applica modifiche alla worktree. Se il remoto non risponde o il fast-forward non è possibile, mostra il motivo. Al termine rilegge lo stato e aggiorna il conteggio. In modalità solo locale non offre un pull.

## 2. Struttura

- `tools/board-view.py` e copia nello scaffold: lettura dei riferimenti Git, indicatore per repository e azione locale eseguita esclusivamente via `POST` protetto da token anti-CSRF sulla dashboard loopback. Il repository viene selezionato tra quelli configurati dal server; la richiesta non accetta percorsi, rami o comandi arbitrari.
- Una suite dedicata usa repository temporanei e un remoto bare locale, senza scrivere su remoti reali.

## 3. Impatto sul codice

La dashboard passa da sola lettura a lettura con una sola azione esplicita e circoscritta. Le richieste di allineamento per lo stesso repository sono serializzate. La sicurezza si basa su verifiche lato server e sulla semantica fast-forward, non solo sullo stato del pulsante.

## 4. Fuori scopo

Allineare `main` o altri rami, cambiare branch, fare stash, reset, rebase, merge non fast-forward o push. Nessun allineamento automatico al refresh e nessuna esposizione del servizio fuori da loopback.

## 5. Task

- `T-025-01` — Mostra il ritardo di `develop` e allinea con pull fast-forward.
