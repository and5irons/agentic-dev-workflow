---
id: T-005-01
spec: SPEC-005
title: Casi d'uso e postazione nel README
status: in-progress
owner: andrea/claude@mac
claimed_at: 2026-12-06T02:09Z
branch: task/T-005-01-casi-e-postazione
delivered_commit:
approved_commit: 
review_round:
criteria_format: ids
depends_on: T-004-01
created_at: 2026-12-06
---

# T-005-01 — Casi d'uso e postazione nel README

## Obiettivo
Il README dice quale modalità usare in ciascun caso e dove vedere lo stato.

## File toccati
- `README.md`

## Criteri di accettazione
- [ ] AC-1: La sezione "Quale caso è il tuo" copre i sei casi di RF-1, ognuno con quando, opzione di install.sh, comandi essenziali e cosa si vede nella postazione.
- [ ] AC-2: Ogni comando citato come disponibile esiste in develop, verificato lanciandolo su un repository di prova; il resto è marcato *in arrivo* con spec o task.
- [ ] AC-3: La sezione "La postazione" spiega board e board --json, le sezioni e la provenienza dallo stato remoto, con un output reale di board.
- [ ] AC-4: Ordine: "Per la tua AI", casi d'uso, postazione, poi il resto.
- [ ] AC-5: `bash tests/test.sh` verde.

## Note
RF-1..RF-4.

## Log
- 2026-12-06T02:09Z — andrea/claude@mac — claim (era todo)
