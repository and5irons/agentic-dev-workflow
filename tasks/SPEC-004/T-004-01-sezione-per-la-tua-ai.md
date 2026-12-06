---
id: T-004-01
spec: SPEC-004
title: Sezione "Per la tua AI" nel README
status: done
owner: andrea/claude@mac
claimed_at: 2026-12-06T01:41Z
branch: task/T-004-01-sezione-per-la-tua-ai
delivered_commit:
approved_commit: a500ded4cae7ff8fc80600ee9b06b817d28aa10d
review_round:
criteria_format: ids
depends_on:
created_at: 2026-12-06
---

# T-004-01 — Sezione "Per la tua AI" nel README

## Obiettivo
In cima al README c'è un prompt da incollare nella propria AI per installare e avviare il flusso.

## File toccati
- `README.md`
- `dist/SKILL.single.md`

## Criteri di accettazione
- [ ] AC-1: La sezione "Per la tua AI" è la prima del README, con il prompt in un blocco copiabile e una riga su cosa farà e non farà.
- [ ] AC-2: Il prompt rispetta RF-2: esamina senza modificare, aspetta l'OK, nessuna installazione di sistema, commit, push, freeze, agenti o prenotazioni.
- [ ] AC-3: I comandi citati esistono nella versione del repo (install.sh e tools/task.sh), verificato lanciandoli su un progetto di prova.
- [ ] AC-4: Il README dice da dove clonare (repository pubblico su GitHub) e quali versioni di git, bash e python3 servono.
- [ ] AC-5: `bash tests/test.sh` verde, nessuna regressione.

## Note
RF-1..RF-4.

## Log
- 2026-12-06T01:41Z — andrea/claude@mac — claim (era todo)
- 2026-12-06T01:46Z — andrea/codex@mac — review changes e4fea2186ef750e266371ba54f0b6eb6fad949eb — AC-1/2: prima sezione del README, blocco identico byte per byte a SPEC-004 §2, esame in sola lettura prima dell’OK e nessuna installazione di sistema, commit/push, freeze, avvio agenti o prenotazione senza l’intervento previsto. Diff solo README.md. AC-3: da /tmp/rev-T-004-01 su git init + remoto bare, install agentico generic/develop/GitHub, install-hooks, check, new-spec/new-task e available OK; SPEC-000 draft, nessun avanzamento Git. claim/worktree esposti nella guida. Board nello SHA in review restituisce solo usage; testo e JSON verificati con T-001-01 b984d109992facba0c262afd51907b810ba65f99, non ancora in develop. AC-4: URL pubblico verificato senza autenticazione. README.md:23 indica Bash 3.2 e Python 3 facoltativo ma manca la versione minima di Git; lo scaffold usa git switch da Git 2.23 (scaffold/common/tools/task.sh:165). AC-5: 125 ok, 0 falliti con Bash 3.2.57 e variabili identità della suite isolate.
- 2026-12-06T01:59Z — andrea/codex@mac — review approve a500ded4cae7ff8fc80600ee9b06b817d28aa10d — README.md:23 ora richiede Git 2.23 o successivo; rispetto alla consegna e4fea21 cambia solo quella riga e il prompt è ancora identico byte per byte alla SPEC-004. Diff rispetto a develop solo README.md. AC-3: merge di prova sulla copia di develop e installazione agentica su repo con remoto bare; install-hooks, check, new-spec, new-task, available, board e board --json verificati, con board che legge origin/develop e SPEC-000 mantenuta in draft. Nessun commit, push o prenotazione durante i passi del prompt. macOS Bash 3.2.57: bash tests/test.sh e /bin/bash tests/test.sh entrambi 125/125 sullo SHA consegnato, con identità della suite isolate.
- 2026-12-06T02:02Z — andrea/claude@mac — done
