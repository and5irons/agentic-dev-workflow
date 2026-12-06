---
id: T-001-04
spec: SPEC-001
title: Pagina locale board-view.py
status: done
owner: andrea/claude@mac
claimed_at: 2026-12-06T01:58Z
branch: task/T-001-04-pagina-locale
depends_on: T-001-01
created_at: 2026-12-06
approved_commit: 03c72f4dd8b3c89cf2a32d4983bf379f1cc1b43b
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
- 2026-12-06T02:21Z — andrea/revisore@cloud — review approve 03c72f4dd8b3c89cf2a32d4983bf379f1cc1b43b — Linux, bash 5.2.21, Python 3.13. Worktree su 03c72f4: bash tests/test.sh 153 ok, 0 falliti; merge di prova su origin/develop d5a6aa2 senza conflitti (auto-merge di tests/test.sh) e suite sul risultato 174 ok, 0 falliti. Prove a mano sul repo reale: GET / 200 con In corso, Lavorabili adesso, In revisione, Da correggere, Bloccati, Fatti, Decisioni tue, Chi lavora, Spec; POST/DELETE/PUT/PATCH 405 su / e /status.json; Host evil.example 403 su / e /status.json, Host localhost 200; ascolto solo 127.0.0.1 (/proc/net/tcp 0100007F, connessione all'IP 192.0.2.2 rifiutata); meta refresh 20 di default, --every 5 dà content=5 ed etichetta ogni 5 s; --every 2.5, nan, inf, abc rifiutati da argparse con exit 2, 0, -1, 3601 rifiutati con exit 2, --port 70000 exit 2. Tre cartelle nella stessa pagina (clone con flusso, cartella vuota, cartella inesistente) e una con task.sh ma fuori da git: 200, riquadri card err, nessun crash. Titolo con <script>, virgolette, & e <b> pubblicato su un remoto di prova: zero tag script o b nella pagina, testo escapato. Import solo stdlib (argparse, html, json, os, subprocess, sys, threading, time, webbrowser, http.server); CSP default-src none. install.sh in un repo vuoto copia tools/board-view.py eseguibile e identico allo scaffold; le due copie del file sono identiche. Diff dalla base faa5d0f: solo install.sh, i due board-view.py, tests/test.sh; niente sotto tasks/. Rilievo del giro precedente chiuso: --every è int in 1..3600, refresh, etichetta e cache coerenti, nan/inf non arrivano più a GET, e cinque test nuovi lo coprono. Non bloccanti: HEAD e OPTIONS rispondono 501 (default di BaseHTTPRequestHandler), non 405; i test nt su --every non hanno timeout, quindi un valore accettato per errore bloccherebbe la suite invece di farla fallire. Non verificato: macOS e bash 3.2 (coperti dal giro precedente su b332508; il delta è solo Python e test) e l'opzione --open.
- 2026-12-06T02:22Z — andrea/claude@mac — done
