---
id: SPEC-002
title: Corsie: evolutive analizzate per versioni future
status: frozen
author: Claude
created_at: 2026-12-06
frozen_at: 2026-12-06T01:00Z
amends:
target: corrente
lane_branch:
---

# SPEC-002 — Corsie: evolutive analizzate per versioni future

Oggi ogni task finisce in `develop`. Ma un'evolutiva può essere analizzata, e anche sviluppata, **in anticipo**,
per una versione futura non ancora decisa. Non deve entrare nel `develop` corrente, non deve perdersi,
e quando la versione è decisa deve poter entrare tutta insieme.

## 1. Requisito funzionale

- **RF-1 · Destinazione della spec.** Ogni spec ha `target:` nel front matter: `corrente` (default, va in
  `develop`), `futura` (versione non decisa) o un nome di versione (es. `2.0`). Il target si decide al freeze e
  si può cambiare solo con un comando esplicito, registrato nel log della spec.
- **RF-2 · Una coda sola.** Spec e task di tutte le corsie stanno sul ramo di integrazione come oggi: la prenotazione,
  il lock e la postazione funzionano uguale. Cambia solo **dove va il codice**.
- **RF-3 · Ramo di corsia.** Una spec non corrente ha un ramo di integrazione proprio, `lane/SPEC-NNN-slug`, creato
  dal freeze a partire da `develop`. I rami dei suoi task partono da lì, e `finish`/integrazione fanno il merge lì,
  mai in `develop`.
- **RF-4 · Analizzata ma non pianificata.** Una spec congelata con target `futura` può restare senza sviluppo:
  i suoi task **non compaiono** in `available` di default, ma con `available --lane futura` (o `--all`).
  L'analisi non si perde e non intralcia la coda corrente.
- **RF-5 · Restare allineati.** `task.sh lane-sync SPEC-NNN` porta `develop` dentro il ramo di corsia (merge, mai
  rebase di rami pubblicati). La postazione mostra di quanti commit la corsia è indietro e se il merge verso `develop`
  avrebbe conflitti. Se `develop` ha reso la spec sbagliata, si scrive una spec `amends:`, come sempre.
- **RF-6 · Promozione.** Quando la versione è decisa, `task.sh promote SPEC-NNN --into develop` (o un ramo `release/*`)
  fa il merge del ramo di corsia **in un colpo solo**, cambia il target in `corrente` e porta la spec a `done`.
  È un gate umano: rifiutato se ci sono task non `done`, se la corsia è indietro, o se l'owner non è una persona.
- **RF-7 · Corsie e dipendenze.** Un task di una corsia può dipendere da task della stessa corsia o della corrente;
  un task corrente non può dipendere da uno di una corsia futura (`check` lo rifiuta).

## 2. Struttura

- Front matter della spec: `target:` e `lane_branch:` (vuoto per la corrente). Stati della spec invariati, più
  `ready`: tutti i task `done` sul ramo di corsia, in attesa di promozione.
- `claim`, `worktree`, `finish` e l'integrazione di SPEC-000 leggono la base dalla spec del task invece di usare sempre
  `BASE_BRANCH`.
- `promote` e `lane-sync` sono comandi nuovi; `check` valida target, rami e dipendenze.

## 3. Impatto sul codice

| Area / file | Nuovo / Modifica | Note |
|---|---|---|
| `scaffold/common/tools/task.sh`, `tools/task.sh` | Modifica | base per spec, `lane-sync`, `promote`, `available --lane` |
| `scaffold/common/specs/_TEMPLATE.md`, `specs/_TEMPLATE.md` | Modifica | campo `target` |
| `tests/test.sh` | Modifica | corsia futura end-to-end |
| `scaffold/common/WORKFLOW.md`, `scaffold/common/AGENTIC.md` | Modifica | corsie e promozione |

**Conflitti:** tocca le stesse funzioni di SPEC-000 (claim, integrazione). Ordine consigliato: T-002-01 e T-002-03
possono partire subito; T-002-02 dopo T-000-05.

## 4. Fuori scopo

- Gestione delle versioni e dei tag di rilascio, numerazione semantica, changelog automatici.
- Più versioni future parallele con dipendenze tra loro: al primo giro una corsia per spec.
- Cherry-pick di singoli task da una corsia a `develop`: si promuove la spec intera, o si scrive una spec nuova.

## 5. Task

| ID | Obiettivo | Dipende da |
|---|---|---|
| T-002-01 | Campo `target`, ramo di corsia al freeze, validazioni in `check` | — |
| T-002-02 | Claim, worktree e integrazione sulla base della spec | 01, T-000-05 |
| T-002-03 | `available` e `list` per corsia | 01 |
| T-002-04 | `lane-sync` e dati di divergenza per la postazione | 02 |
| T-002-05 | `promote` con gate umano | 02, 04 |
| T-002-06 | Corsia futura end-to-end nei test e nella documentazione | 03, 05 |
