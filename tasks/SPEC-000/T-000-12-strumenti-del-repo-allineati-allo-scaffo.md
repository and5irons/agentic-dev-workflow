---
id: T-000-12
spec: SPEC-000
title: Strumenti del repo allineati allo scaffold
status: in-review
owner: andrea/claude@mac
claimed_at: 2026-12-06T09:20Z
branch: task/T-000-12-strumenti-del-repo-allineati-allo-scaffo
depends_on: 
created_at: 2026-12-06T09:20Z
approved_commit: 
delivered_commit: 3a92874707b1ecdcb64d677412c17e5cf84d73d3
---

# T-000-12 — Strumenti del repo allineati allo scaffold

## Obiettivo
La fattoria usa su se stessa gli stessi strumenti che installa: `tools/` del repository coincide con lo scaffold.

## File toccati
- `tools/task.sh`
- `tools/probes/`

## Criteri di accettazione
- [ ] AC-1: `tools/task.sh` è identico a `scaffold/common/tools/task.sh` e `tools/probes/` (con `param/`) allo scaffold, eseguibili.
- [ ] AC-2: Dal checkout del repository funzionano `deliver`, `review` su un task in revisione, `preflight`, `who-can` e `check` (verde sui task esistenti).
- [ ] AC-3: `bash tests/test.sh` verde, nessuna regressione; la postazione del repository dà le stesse sezioni di prima.

## Note
Nato perché i task di SPEC-001/003/006 hanno toccato solo lo scaffold e la copia del repo era rimasta indietro (il revisore di T-000-04 ha dovuto usare lo script dello scaffold). Ogni task che cambia lo scaffold senza la copia la fa divergere di nuovo: va rifatto dopo T-000-04 o reso parte dei task futuri (decisione umana).

## Log
- 2026-12-06T09:20Z — andrea/claude@mac — claim (era todo)
- 2026-12-06T09:22Z — andrea/claude@mac — deliver 3a92874707b1ecdcb64d677412c17e5cf84d73d3 — owner andrea/claude@mac — tools/ del repo allineati allo scaffold
