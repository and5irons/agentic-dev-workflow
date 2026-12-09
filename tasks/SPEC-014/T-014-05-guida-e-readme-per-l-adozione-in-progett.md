---
id: T-014-05
spec: SPEC-014
title: Guida e README per l'adozione in progetti esistenti
status: todo
owner:
claimed_at:
branch:
depends_on: T-014-01,T-014-02,T-014-03,T-014-04
level: base
requires:
created_at: 2026-12-09T07:57Z
---

# T-014-05 — Guida e README per l'adozione in progetti esistenti

## Obiettivo
La guida spiega come adottare il flusso in un progetto esistente con le opzioni di SPEC-014.

## File toccati
- `README.md`
- `scaffold/common/AGENTIC.md`
- `AGENTIC.md`
- `scaffold/common/WORKFLOW.md`
- `WORKFLOW.md`

## Criteri di accettazione
- [ ] AC-1: una sezione "Adottare il flusso in un progetto esistente" copre hook esistenti, convenzioni dei rami, client aggiuntivi e spec esterne, con un esempio di `.taskflow` per ciascuno.
- [ ] AC-2: ogni comando ed esempio della sezione corrisponde al comportamento reale (verificato dal revisore eseguendoli).
- [ ] AC-3: le copie in radice coincidono con lo scaffold (test di allineamento verde).
- [ ] Build e test passano, nessuna regressione

## Note

## Log
