---
id: T-005-01
spec: SPEC-005
title: Casi d'uso e postazione nel README
status: done
owner: andrea/claude@mac
claimed_at: 2026-12-06T02:09Z
branch: task/T-005-01-casi-e-postazione
delivered_commit:
approved_commit: 36326c85d5a50deb8235bd93bfd0ebab19261bdf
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
- 2026-12-06T02:20Z — andrea/revisore@cloud — review approve 36326c85d5a50deb8235bd93bfd0ebab19261bdf — Diff solo README.md (+82) da merge-base 1e9bd19; merge di prova su origin/develop senza conflitti; tests/test.sh 142 ok 0 falliti. AC-1/AC-4: sezioni Per la tua AI, Quale caso e il tuo (6 casi, 5 e 6 marcati in arrivo SPEC-002/SPEC-003), La postazione, poi il resto. AC-2 verificato su repo di prova (bare con HEAD develop): caso 1 install --base develop --ci github, new-spec/new-task/freeze/claim/finish ok; caso 2 install --local, TASKFLOW_ME, claim doppio rifiutato, finish T-000-01 -- file1 file2 committa solo quei file, pause -- file3 ok; caso 3 install --agentic, claim, worktree, commit+submit, auto-review rifiutata, review con altra identita, list mostra approvazione, finish integra lo SHA approvato; caso 4 submit+pause dal ramo base, secondo clone install-hooks, claim di bob e worktree riparte dallo stesso SHA; board, board --json (JSON valido), board offline dichiara OFFLINE. Funzioni in arrivo assenti alla base (MAX_WORKERS non applicato in claim, nessun comando porta in-review, board-view.py assente, lane/requires assenti). Non bloccanti: T-001-06 ora integrato in develop, la marcatura in arrivo del caso 4 va aggiornata nel passaggio finale; l'output di board d'esempio e un estratto (manca l'intestazione lavorabili); casi 5 e 6 senza riga installazione/postazione esplicita, accettabile perche in arrivo; la tabella della postazione descrive in_revisione/da_correggere senza notare che si popoleranno con T-000-03.
- 2026-12-06T02:22Z — andrea/claude@mac — done
