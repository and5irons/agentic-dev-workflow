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
- 2026-12-06T02:05Z — andrea/codex@mac — review changes b332508e29168d6748248cb87ad50500fb1eb561 — macOS Bash 3.2.57: bash tests/test.sh e /bin/bash tests/test.sh entrambi 148/148 con identità della suite isolate e loopback consentito; Python 3.9.6 in modalità isolata, solo stdlib. Prova con --open sul repo reale: lsof solo 127.0.0.1:4790; GET HTML/JSON da origin/develop, POST e DELETE 405 e Host evil.example 403 su entrambe le route. Default meta refresh 20; --every 2 rilegge una modifica a Git. Due repository nella stessa pagina, titolo <script> testo senza nodo script, installer copia il file eseguibile; diff nei soli File toccati, tasks/ intatto e merge di prova riuscito. Rilievo RF-6: tools/board-view.py:265-271 e :210-220 accettano float ma troncano il refresh: --every 2.5 imposta cache a 2.5 e meta/etichetta a 2. Inoltre --every nan e --every inf superano la validazione CLI e interrompono GET / senza risposta HTTP, rispettivamente ValueError e OverflowError. Rendere coerente e validare il valore di --every.
