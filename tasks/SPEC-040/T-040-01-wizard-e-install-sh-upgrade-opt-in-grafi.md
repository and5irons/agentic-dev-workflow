---
id: T-040-01
spec: SPEC-040
title: Wizard e install.sh --upgrade: opt-in grafi AST sottorepo, --with-subrepo-graphs e .graphifyignore
status: todo
owner:
claimed_at:
branch:
delivered_commit:
approved_commit:
review_round:
criteria_format: ids
depends_on: T-038-04
level: forte
requires:
external_spec:
external_id:
created_at: 2026-12-11T14:26Z
---

# T-040-01 — Wizard e install.sh --upgrade: opt-in grafi AST sottorepo, --with-subrepo-graphs e .graphifyignore

## Obiettivo
Una frase: cosa esiste/funziona alla fine di questo task.

## File toccati
Atomico: 1–2 file applicativi logici (≤ 10–15 min), disgiunti dagli altri task paralleli; test nuovi in file dedicati.
- `path/del/file`

## Ambiente richiesto
Senza `requires:` il task chiede solo git e shell. Altrimenti una riga per capacità, con il motivo:
- `android-emulator`: es. i test strumentali girano su un AVD.

## Livello del modello
- `forte`: perché serve un modello forte (es. area nuova, scelte di progetto). Scrivi `level: base` se il lavoro è
  meccanico e i criteri bastano a guidarlo: costa meno token.

## Criteri di accettazione
- [ ] AC-1: Comportamento osservabile da verificare.
- [ ] AC-2: Build e test passano, nessuna regressione.

## Note

## Log
