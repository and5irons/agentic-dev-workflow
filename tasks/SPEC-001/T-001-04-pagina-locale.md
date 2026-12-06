---
id: T-001-04
spec: SPEC-001
title: Pagina locale board-view.py
status: in-progress
owner: andrea/claude@mac
claimed_at: 2026-12-06T01:58Z
branch: task/T-001-04-pagina-locale
depends_on: T-001-01
created_at: 2026-12-06
approved_commit: 
---

# T-001-04 — Pagina locale board-view.py

## Obiettivo
`tools/board-view.py` serve la postazione su 127.0.0.1, in sola lettura.

## File toccati
- `scaffold/common/tools/board-view.py`
- `tools/board-view.py`
- `install.sh`
- `tests/test.sh`

## Criteri di accettazione
- [ ] Ascolta solo su 127.0.0.1, risponde solo a GET, si aggiorna ogni 20 s (configurabile)
- [ ] Più cartelle di progetto nella stessa pagina
- [ ] Testo dei task sempre escapato: un titolo con `<script>` resta testo (test)
- [ ] Solo libreria standard di Python 3.9+
- [ ] `bash tests/test.sh` verde su Linux e macOS, nessuna regressione

## Note
RF-6. Spunto: view.py di Walden Agentic Factory.

## Log
- 2026-12-06T01:58Z — andrea/claude@mac — claim (era todo)
