---
id: SPEC-008
title: README allineato a squadra, livelli e consegna
status: frozen
author: andrea/claude@mac
created_at: 2026-12-06T09:28Z
frozen_at: 2026-12-06T23:09Z
amends: SPEC-007
target: corrente
lane_branch:
---

# SPEC-008 — README allineato a squadra, livelli e consegna

## 1. Requisito funzionale

Dopo la release v0.1.0 sono entrati in develop la squadra per tecnologia e i livelli di modello. README e note di
release li descrivono ancora come *in arrivo*: prima del prossimo merge su `main` vanno allineati (stesso principio
di RF-1 di SPEC-007).

- **RF-1 · Stato fedele.** Diventano disponibili nel README: `install.sh --team kmp|godot|web|generic` con `team.tsv`
  da confermare (colonne, conferma, `check` e assegnazione bloccati finché non è confermato), `who-can T-… [--mine]`
  con il filtro per livello, il profilo `mobile-dev` per Claude Code e Codex nello stack kmp, `level: base|forte` nei
  task (colonna in `list`, campo nella postazione). Restano *in arrivo* con il loro task: risalita del livello dopo un
  giro respinto (T-006-03), brief e avvio con il modello del membro (SPEC-000 T-000-06/07), retrospettiva (T-003-05/06),
  giri di revisione con referto per criterio se T-000-04 non è ancora integrato.
- **RF-2 · Note della versione successiva.** `docs/release/` riceve le note della versione successiva (`v0.2.0`)
  con le novità rispetto a v0.1.0 e le istruzioni di aggiornamento, compreso come aggiungere la squadra a un progetto
  già installato (`install.sh --update --team …`).

## 2. Struttura
- `README.md`: casi 3 e 6, sezione installazione.
- `docs/release/v0.2.0.md`: note.

## 3. Impatto sul codice
| Area / file | Nuovo / Modifica | Note |
|---|---|---|
| `README.md` | Modifica | squadra, livelli, who-can |
| `docs/release/v0.2.0.md` | Nuovo | note di release |

Nessun codice. Se T-000-04 entra prima, il README va aggiornato anche per il referto JSON (`review --report`).

## 4. Fuori scopo
- Merge su `main`, tag e GitHub Release: restano della persona.

## 5. Task
| Task | Titolo | Dipende da |
|---|---|---|
| T-008-01 | README: squadra, livelli e who-can | — |
| T-008-02 | Note di release v0.2.0 | T-008-01 |
