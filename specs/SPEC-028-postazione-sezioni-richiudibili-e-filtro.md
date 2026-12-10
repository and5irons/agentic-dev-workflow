---
id: SPEC-028
title: Postazione: sezioni richiudibili e filtro multi-autore
status: frozen
author: gentili76/pi@mac
created_at: 2026-12-10T15:13Z
frozen_at: 2026-12-10T15:15Z
amends:
target: corrente
lane_branch:
---

# SPEC-028 — Postazione: sezioni richiudibili e filtro multi-autore

## 1. Requisito funzionale

- **RF-1 — Sezioni richiudibili.** Tutte le sezioni informative della postazione, in entrambe le colonne, si possono chiudere e riaprire indipendentemente tramite l’intestazione, come il **Grafo dipendenze**. Sono comprese *In corso*, *Lavorabili adesso*, *In revisione*, *In integrazione*, *Da correggere*, *Bloccati*, *Fatti*, *Decisioni tue*, *Repo fratelli*, *Chi lavora* e *Spec*, quando presenti. Il titolo e l’eventuale contatore restano visibili da chiuse. Restano invariati i criteri di visibilità e lo stato iniziale delle sezioni già richiudibili.
- **RF-2 — Più autori in Fatti.** Un clic sul nome di un autore lo seleziona o lo deseleziona senza cambiare gli altri. I risultati includono i task di **almeno uno** degli autori selezionati. **Tutti** è esclusivo: cancella le selezioni e mostra tutti i task compatibili con gli altri filtri; si riattiva anche quando si deseleziona l’ultimo autore. I controlli rendono riconoscibili gli autori selezionati. La selezione si combina con vista/ordinamento e filtro repository e resta nell’URL al refresh. I link esistenti con un solo `done_author` continuano a funzionare.

## 2. Struttura

Componenti della postazione: intestazioni native `<details>`/`<summary>` e controlli del filtro autore tramite link GET, con un parametro `done_author` per autore. Nessun JavaScript o nuovo endpoint. Test dedicati sul rendering e sui link generati.

## 3. Impatto sul codice

Solo presentazione e filtri locali di **Fatti**: nessuna modifica a stati, task registrati o operazioni Git. Le due copie del renderer devono restare identiche.

## 4. Fuori scopo

Cambiamenti al grafo, alle operazioni Git e ai conteggi globali; memorizzazione dello stato aperto/chiuso delle sezioni tra ricariche.

## 5. Task

- `T-028-01` — Rendi le sezioni richiudibili e i Fatti filtrabili per più autori.
