---
id: T-005-02
spec: SPEC-005
title: Pagina web della postazione nel README
status: done
owner: andrea/claude@mac
claimed_at: 2026-12-06T02:23Z
branch: task/T-005-02-pagina-web-nel-readme
delivered_commit:
approved_commit: 2bcb486aa91f6ffd6b8491886b3d549ec2ab590b
review_round:
criteria_format: ids
depends_on: T-005-01,T-001-04
created_at: 2026-12-06
---

# T-005-02 — Pagina web della postazione nel README

## Obiettivo
Quando la pagina web è integrata, il README spiega come aprirla.

## File toccati
- `README.md`

## Criteri di accettazione
- [ ] AC-1: La sezione "La postazione" descrive la pagina web con il comando di avvio e cosa mostra, senza più la marcatura *in arrivo*.
- [ ] AC-2: Il comando è verificato lanciandolo su questo repository.
- [ ] AC-3: `bash tests/test.sh` verde.

## Note
RF-3.

## Log
- 2026-12-06T02:23Z — andrea/claude@mac — claim (era todo)
- 2026-12-06T02:26Z — andrea/revisore@cloud — review approve 2bcb486aa91f6ffd6b8491886b3d549ec2ab590b — Diff solo README.md (+15/-3). AC-1: sezione 'La postazione' > 'Pagina web' senza in arrivo; affermazioni verificate in tools/board-view.py (127.0.0.1:4790, --port 0 porta libera, --every 1-3600 default 20, /status.json, Host solo 127.0.0.1/localhost altrimenti 403, solo stdlib, cartella senza flusso = scheda errore). AC-2: board-view.py --port 0 sulla worktree del commit: / 200 con le 5 colonne, decisioni tue, online, refresh; /status.json 200 con data; Host estraneo 403; cartella senza flusso -> error; processo terminato. AC-3: tests/test.sh 174 ok, 0 falliti. Caso 4: T-001-06 done, coerente con me() e SKIP_CI_META (RF-2).
- 2026-12-06T02:27Z — andrea/claude@mac — done
