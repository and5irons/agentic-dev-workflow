---
id: SPEC-032
title: Postazione: aggiorna develop e riavvia la dashboard
status: frozen
author: gentili76/pi@mac
created_at: 2026-12-10T15:42Z
frozen_at: 2026-12-10T15:43Z
amends:
target: corrente
lane_branch:
---

# SPEC-032 — Postazione: aggiorna develop e riavvia la dashboard

## 1. Requisito funzionale

- **RF-1 — Aggiorna e riavvia.** Nella postazione, un pulsante globale **Aggiorna e riavvia dashboard** aggiorna il clone Git che contiene il codice della dashboard, non i repository che la dashboard elenca. Al clic esplicito, verifica che il checkout sia su `develop`, pulito, con `origin/develop` raggiungibile e senza commit locali non integrati. Esegue `git pull --ff-only --no-rebase origin develop` e avvia il codice aggiornato. Se il clone è già allineato, riavvia comunque: il processo potrebbe avere ancora in memoria una versione precedente.
- **RF-2 — Continuità e messaggi d’errore.** Dopo un riavvio riuscito, la dashboard torna sullo stesso indirizzo e porta con lo stesso elenco di progetti e intervallo di refresh. Mostra esito e commit caricato e resta gestibile dai normali comandi di stato e stop. Se il pull viene rifiutato o fallisce, spiega il motivo e lascia la dashboard attuale in esecuzione; se la nuova versione non parte, non dichiarare il successo e mantenere o ripristinare il servizio precedente, senza riscrivere il branch.
- **RF-3 — Azione locale protetta.** Come l’allineamento manuale dei singoli repository, aggiornamento e riavvio richiedono una `POST` con origine locale ammessa e token anti-CSRF. Si opera solo sul clone e sul processo configurati dal server. Richieste simultanee non devono avviare più riavvii o sovrapporsi al pull della dashboard sullo stesso clone.

## 2. Struttura

Il renderer espone un’azione globale; il launcher coordina il riavvio e conserva la configurazione del processo. Le prove usano una porta locale e repository temporanei con remoto bare. Il browser riceve una pagina di esito o di attesa che può tornare alla dashboard senza ripetere la `POST`.

## 3. Impatto sul codice

Il pulsante è distinto da **Allinea develop**: quello aggiorna un checkout monitorato senza riavviare il processo. Il refresh normale resta solo lettura dello stato, con il consueto fetch: non esegue pull né riavvii.

## 4. Fuori scopo

Aggiornamenti automatici, aggiornamento dei repository monitorati, avvio o arresto di agenti, push, cambio di ramo, rebase, stash, reset e accesso al comando fuori da loopback.

## 5. Task

- `T-032-01` — Aggiorna la dashboard da `develop` e riavviala con un pulsante.
