---
id: SPEC-009
title: Release v0.2.0 allineata allo stato
status: draft
author: andrea/claude@mac
created_at: 2026-12-08T11:21Z
frozen_at:
amends: SPEC-008
target: corrente
lane_branch:
---

# SPEC-009 — Release v0.2.0 allineata allo stato

## 1. Requisito funzionale

Dopo SPEC-008 sono entrati in develop corsie con integrazione sul ramo di corsia (T-002-02), verifiche di blocco e
riuso delle evidenze (T-000-11), tempi del giro e `retro` (T-003-05), strati PR/CI e Herdr nella postazione
(T-001-05), risalita del livello e brief con il membro (T-006-03, T-006-04), integrazione con identità operative e
gate (T-000-05), brief dei ruoli e avvio diretto (T-000-06, T-000-07), metriche (T-000-08). README e
`docs/release/v0.2.0.md` li descrivono ancora come *in arrivo*.

- **RF-1 · README fedele.** Ogni funzione integrata è descritta con i comandi esatti; l'avvertenza "non chiudere con
  `finish` i task di una spec futura" sparisce; resta *in arrivo* solo ciò che manca, con il suo task.
- **RF-2 · Note v0.2.0 aggiornate.** Le novità rispetto a v0.1.0 comprendono tutto ciò che è integrato al momento
  del task; aggiornamento da v0.1.0 con le chiavi nuove di `.taskflow` (identità operative) e cosa succede senza.
- **RF-3 · Versione.** `VERSION` vale `0.2.0`.

## 2. Struttura
README, note di release, VERSION. Nessun codice.

## 3. Impatto sul codice
| Area / file | Nuovo / Modifica | Note |
|---|---|---|
| `README.md` | Modifica | stato |
| `docs/release/v0.2.0.md` | Modifica | novità e aggiornamento |
| `VERSION` | Modifica | 0.2.0 |

## 4. Fuori scopo
Merge su `main`, tag e GitHub Release: restano della persona.

## 5. Task
| Task | Titolo | Dipende da |
|---|---|---|
| T-009-01 | README e note v0.2.0 allineati, VERSION 0.2.0 | — |
