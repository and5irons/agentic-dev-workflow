---
id: T-001-05
spec: SPEC-001
title: Strati facoltativi: PR/CI e Herdr
status: todo
owner:
claimed_at:
branch:
depends_on: T-001-04
created_at: 2026-12-06
---

# T-001-05 — Strati facoltativi: PR/CI e Herdr

## Obiettivo
Con gh/glab o Herdr disponibili il board aggiunge PR, CI e stato vivo degli agenti.

## File toccati
- `scaffold/common/tools/task.sh`
- `tools/task.sh`
- `tests/test.sh`
- `scaffold/common/tools/board-view.py`
- `tools/board-view.py`

## Criteri di accettazione
- [ ] Senza gh, glab e Herdr il board è identico e lo dichiara (`layers`)
- [ ] Con gh: PR e stato CI accanto al task collegato al ramo; con glab lo stesso su GitLab
- [ ] Con Herdr: stato degli agenti di questa macchina accanto al task; mai usato per decidere lo stato del task
- [ ] `bash tests/test.sh` verde su Linux e macOS, nessuna regressione

## Note
RF-7. Test con comandi finti nel PATH.

## Log
