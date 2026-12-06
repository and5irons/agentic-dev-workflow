---
id: {{ID}}
spec: {{SPEC}}
title: {{TITLE}}
status: todo
owner:
claimed_at:
branch:
delivered_commit:
approved_commit:
review_round:
criteria_format: ids
depends_on: {{DEPS}}
requires:
created_at: {{DATE}}
---

# {{ID}} — {{TITLE}}

## Obiettivo
Una frase: cosa esiste/funziona alla fine di questo task.

## File toccati
- `path/del/file`

## Ambiente richiesto
Senza `requires:` il task chiede solo git e shell. Altrimenti una riga per capacità, con il motivo:
- `android-emulator`: es. i test strumentali girano su un AVD.

## Criteri di accettazione
- [ ] AC-1: Comportamento osservabile da verificare.
- [ ] AC-2: Build e test passano, nessuna regressione.

## Note

## Log
