---
id: T-048-21
spec: SPEC-048
title: Verifica di blocco prima del rilascio
status: todo
owner:
claimed_at:
branch:
delivered_commit:
approved_commit:
review_round:
criteria_format: ids
depends_on: T-048-01,T-048-02,T-048-03,T-048-04,T-048-05,T-048-06,T-048-07,T-048-08,T-048-09,T-048-10,T-048-11,T-048-12,T-048-13,T-048-14,T-048-15,T-048-16,T-048-17,T-048-18,T-048-19,T-048-20
covers: R7.AC2
level: forte
requires:
external_spec:
external_id:
walden_feature:
walden_task:
created_at: 2026-12-21T14:59Z
---

# T-048-21 — Verifica di blocco prima del rilascio

## Obiettivo
Una frase: cosa esiste/funziona alla fine di questo task.

## File toccati
Atomico: 1–2 file applicativi logici (≤ 10–15 min), disgiunti dagli altri task paralleli; test nuovi in file dedicati.
- `path/del/file`

## Ambiente richiesto
Senza `requires:` il task chiede solo git e shell. Altrimenti una riga per capacità, con il motivo:
- `android-emulator`: es. i test strumentali girano su un AVD.

## Verifica preliminare fattibilità
Gate obbligatorio pre-implementazione: prima di scrivere codice o consumare token, il worker verifica che build e suite di test richieste dal task siano effettivamente eseguibili nell'ambiente corrente. Se manca la toolchain o un prerequisito bloccante (es. Xcode non aggiornato o SDK assente), si ferma subito e segnala il blocco senza modificare file.

## Livello del modello
- `forte`: perché serve un modello forte (es. area nuova, scelte di progetto). Scrivi `level: base` se il lavoro è
  meccanico e i criteri bastano a guidarlo: costa meno token.

## Criteri di accettazione
- [ ] AC-1: Comportamento osservabile da verificare.
- [ ] AC-2: Build e test passano, nessuna regressione.

## Note

## Log
