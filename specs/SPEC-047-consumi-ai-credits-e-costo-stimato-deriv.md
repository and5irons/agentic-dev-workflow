---
id: SPEC-047
title: Consumi: AI credits e costo stimato derivati dai token in task.sh, retro e tab Consumi
status: draft
author: and5irons@andferriw2
created_at: 2026-12-16T15:53Z
frozen_at:
amends:
target: corrente
lane_branch:
external_spec:
external_id:
walden_feature:
---

# SPEC-047 — Consumi: AI credits e costo stimato derivati dai token in task.sh, retro e tab Consumi

> In modalità Spec-Driven (`SPEC_ENGINE=sdd`), questo file è il manifest operativo della spec:
> requisiti in notazione EARS e design tecnico vivono in `specs/SPEC-047/requirements.md` e `specs/SPEC-047/design.md`.

## 1. Requisito funzionale
Cosa deve poter fare l'utente / il sistema. Comportamenti osservabili, casi limite.

- RF-1:
- RF-2:

## 2. Struttura
Moduli, file, API, dati e dipendenze coinvolti. Schema o elenco.

## 3. Impatto sul codice
| Area / file | Nuovo / Modifica | Note |
|---|---|---|
| `path/del/file` | | |

Rischi, conflitti probabili con altri lavori, impatto su piattaforme, performance, compatibilità.

Con `external_spec:` (percorso o URL della specifica di origine: un ADR, un ticket, `.walden/specs/…`) ed
`external_id:` la spec può limitarsi ai criteri di accettazione e alla tabella dei task e rimandare all'esterno per il
resto. Il flusso mostra il collegamento a worker, revisore e postazione, ma non copia né modifica la fonte esterna.

## 4. Fuori scopo
Cosa NON fa questa spec.

## 5. Task
Generati con `tools/task.sh new-task SPEC-047 "Titolo"` → `tasks/SPEC-047/`.
Atomici: un task = un ramo = una PR, chiudibile in ≤ 1 giorno, con criteri di accettazione verificabili.
