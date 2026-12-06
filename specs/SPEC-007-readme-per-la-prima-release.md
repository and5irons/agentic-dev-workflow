---
id: SPEC-007
title: README per la prima release
status: frozen
author: andrea/claude@mac
created_at: 2026-12-06T08:09Z
frozen_at: 2026-12-06T08:11Z
amends: SPEC-005
target: corrente
lane_branch:
---

# SPEC-007 — README per la prima release

## 1. Requisito funzionale

Chi arriva dal README sul ramo `main` deve trovare quello che c'è davvero, vedere com'è la postazione e
sapere come raggiungerla. È il presupposto della prima release (`v0.1.0`), che resta un gate umano.

- **RF-1 · Stato fedele (riprende RF-2 di SPEC-005).** Ogni funzione integrata in `develop` è descritta come
  disponibile, ogni funzione mancante resta *in arrivo* con la spec o il task che la porta. Oggi sono superate le
  marcature su identità e `[skip ci]` (T-001-06), corsie con `freeze --target` e `available --lane` (T-002-01, T-002-03),
  `requires:`, sonde e `preflight` (T-003-01..03), attenzione e lavoro non collegato con `adopt` (T-001-02, T-001-03),
  `MAX_WORKERS` e worktree locali (T-000-02). Restano *in arrivo*, tra gli altri, `deliver` e giri di revisione
  (SPEC-000), `lane-sync` e `promote` (SPEC-002), squadra e `who-can` (T-003-04), livelli di modello (SPEC-006).
- **RF-2 · Immagine della postazione.** Nella sezione "La postazione" c'è uno screenshot reale della pagina di
  `board-view.py` sul repository stesso, salvato nel repository (`docs/img/postazione.png`, larghezza ≤ 1600 px,
  peso ≤ 400 KB) con un testo alternativo che descrive le colonne. Niente loghi o marchi.
- **RF-3 · Come raggiungerla.** Passi espliciti, dal progetto installato alla pagina aperta: il comando di avvio
  (`python3 tools/board-view.py --open`), l'indirizzo (`http://127.0.0.1:4790/`), come cambiare porta, come vedere
  più progetti, come fermarla, e cosa fare se la pagina va vista da un'altra macchina: la pagina risponde solo in
  locale, quindi si usa un tunnel SSH (`ssh -L 4790:127.0.0.1:4790 utente@macchina`), non un'apertura in rete.
- **RF-4 · Note di release.** `docs/release/v0.1.0.md` riassume cosa contiene la prima versione, cosa è
  *in arrivo*, come installare e come aggiornare (`install.sh --update`). Il testo serve per la GitHub Release.

## 2. Struttura

- `README.md`: sezioni esistenti aggiornate; immagine e "Come raggiungerla" dentro "La postazione".
- `docs/img/postazione.png`: screenshot generato dalla pagina vera (browser headless), non un mockup.
- `docs/release/v0.1.0.md`: note di release.

## 3. Impatto sul codice
| Area / file | Nuovo / Modifica | Note |
|---|---|---|
| `README.md` | Modifica | stato, immagine, come raggiungerla |
| `docs/img/postazione.png` | Nuovo | screenshot reale |
| `docs/release/v0.1.0.md` | Nuovo | note di release |

Nessun codice: rischio solo di testo superato. Conflitti possibili con chi aggiorna il README insieme
(SPEC-000 e SPEC-002 in corso): i task restano piccoli e vanno integrati prima del merge su `main`.

## 4. Fuori scopo
- Il merge su `main`, il tag e la pubblicazione della GitHub Release: restano azioni della persona.
- Nuove funzioni della postazione o della pagina web.
- Traduzioni del README.

## 5. Task
| Task | Titolo | Dipende da |
|---|---|---|
| T-007-01 | README fedele allo stato, immagine e accesso alla postazione | — |
| T-007-02 | Note di release v0.1.0 | T-007-01 |
