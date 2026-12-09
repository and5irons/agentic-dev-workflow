---
id: SPEC-013
title: Retrospettiva automatica e opzione a un solo client
status: frozen
author: andrea/claude@mac
created_at: 2026-12-08T22:53Z
frozen_at: 2026-12-09T06:29Z
amends: SPEC-003
target: corrente
lane_branch:
---

# SPEC-013 — Retrospettiva automatica e un solo abbonamento

## 1. Requisito funzionale

La fattoria deve imparare da sola dai propri giri e, per chi lo sceglie, poter funzionare anche con un solo
abbonamento. Lo standard resta la squadra multi-client dei preset; un solo client è un'opzione esplicita.
La retrospettiva la retrospettiva
non è un comando da ricordare ma un passaggio del flusso, documentato per chi la usa.

- **RF-1 · Retrospettiva alla chiusura.** Quando una spec si chiude (ultimo task integrato: `done`, o `ready` per una
  corsia futura), il flusso genera la bozza di retrospettiva con i dati di `retro` (metriche, tempo sprecato,
  candidati riusa/crea di T-003-06) in `docs/retrospettive/SPEC-NNN.md` e la aggiorna nell'indice, nello stesso
  passaggio della chiusura o subito dopo, senza comandi in più. È idempotente: rigenerarla non duplica nulla e non
  sovrascrive una scheda già rivista a mano.
- **RF-2 · Decisione visibile.** Finché la persona non conferma o scarta le proposte della bozza (registrandolo in
  `docs/decisioni.md` come già previsto da T-003-06), la postazione mostra tra le decisioni "retrospettiva da rivedere:
  SPEC-NNN". La nuova spec di quell'area (amends) parte leggendo la retrospettiva, come già dice la guida.
- **RF-3 · Opzione a un solo client (non predefinita).** I preset e il comportamento di default non cambiano.
  Chi lo chiede esplicitamente ottiene una squadra con un solo client: `install.sh --team <stack>
  --client claude` scrive tutti i membri con il client `claude` e il modello per ruolo: specialista e revisore su un
  modello forte (es. `opus`), worker su un modello medio (`sonnet`, livelli base e forte), un worker solo `base` su un
  modello leggero (`haiku`) per i task meccanici. L'indipendenza del revisore resta: identità diversa e sessione nuova
  per ogni giro, anche con lo stesso abbonamento.
- **RF-4 · Documentazione.** Il README spiega il ciclo completo per l'utilizzatore: avvio, giro dei task, chiusura
  della spec con la retrospettiva automatica, revisione delle proposte, e come scegliere i modelli per spendere poco
  (forte solo per analisi, scomposizione e revisione). L'opzione a un solo client è presentata come variante, non
  come configurazione consigliata per tutti.

## 2. Struttura
Motore (chiusura della spec e postazione), installer e preset, guida e README.

## 3. Impatto sul codice
| Area / file | Nuovo / Modifica | Note |
|---|---|---|
| `scaffold/common/tools/task.sh`, `tools/task.sh` | Modifica | retro alla chiusura, decisione in postazione |
| `install.sh`, preset `team.tsv` | Modifica | `--client claude` |
| `scaffold/common/AGENTIC.md`, `AGENTIC.md`, `README.md` | Modifica | ciclo documentato |
| `tests/test.sh` | Modifica | chiusura → bozza, idempotenza, decisione, preset |

## 4. Fuori scopo
Provider esterni e modelli gratuiti; applicare da sola le proposte della retrospettiva.

## 5. Task
| Task | Titolo | Dipende da |
|---|---|---|
| T-013-01 | Retrospettiva generata alla chiusura della spec e decisione in postazione | — |
| T-013-02 | Squadra con un solo client: install --client claude | — |
| T-013-03 | README e guida: ciclo completo con retrospettiva e scelta dei modelli | T-013-01, T-013-02 |
