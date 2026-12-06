---
id: T-006-02
spec: SPEC-006
title: Livelli e persona@macchina in team.tsv, who-can --mine
status: done
owner: andrea/claude@mac
claimed_at: 2026-12-06T09:07Z
branch: task/T-006-02-livelli-e-squadre
delivered_commit:
approved_commit: 33e71b97b4b72cf7d25a841fa4a207136672a863
review_round:
criteria_format: ids
depends_on: T-003-04,T-006-01
created_at: 2026-12-06
---

# T-006-02 — Livelli e persona@macchina in team.tsv, who-can --mine

## Obiettivo
Ogni membro della squadra ha persona, macchina e livelli; ciascuno vede la propria squadra.

## File toccati
- `scaffold/common/team.tsv`
- `scaffold/stacks/`
- `scaffold/common/tools/task.sh`
- `tests/test.sh`

## Criteri di accettazione
- [ ] AC-1: `team.tsv` ha le colonne `persona@macchina` e `livelli`; `check` le valida.
- [ ] AC-2: `who-can` esclude i membri `base` per i task `forte`; `--mine` limita alla squadra della persona corrente.
- [ ] AC-3: Analisi e revisione non sono assegnabili a un membro solo `base`.
- [ ] AC-4: `bash tests/test.sh` verde, nessuna regressione.

## Note

## Log
- 2026-12-06T09:07Z — andrea/claude@mac — claim (era todo)
- 2026-12-06T09:17Z — andrea/revisore@cloud — review approve 33e71b97b4b72cf7d25a841fa4a207136672a863 — Worktree a 33e71b9: bash -n ok; tests/test.sh 396 ok 0 falliti (develop 385), tutti i test di develop presenti + 11 nuovi. Diff solo nei File toccati (team.tsv common e stacks godot/kmp/web, task.sh, tests/test.sh). AC-1: intestazione con persona@macchina e livelli nei 4 preset; check rifiuta persona@macchina senza @ o con spazi, livelli vuoti, sconosciuti (medio, FORTE), accetta 'forte,base'. AC-2 a mano: task forte esclude membro solo base, task base lo include insieme ai forte; --mine per persona (TASKFLOW_ME=andrea, andrea/codex@pc, ANDREA/x@y tengono Andrea@mac; bob nessuno), opzione sconosciuta rifiutata. AC-3: check rifiuta specialista/revisore (e orchestratore) solo base; sufficiente: il ruolo è legato al membro in team.tsv e claim non conosce il ruolo. Preflight ko elenca ancora chi dichiara la capacità mancante (ios-simulator: sviluppatore-ios). Valutazioni: team.tsv a 8 colonne di T-003-04 fallisce check con 'manca la colonna persona@macchina/livelli': accettabile (AC-1 chiede le colonne, preset da confermare integrati oggi). Note non bloccanti: tu@macchina passa la validazione, una squadra confermata senza sostituirlo dà --mine vuoto (proporre rifiuto del segnaposto dopo conferma); con intestazione vecchia check aggiunge errori a cascata fuorvianti per riga; --mine vuoto stampa 'nessun membro dichiara tutte le capacità richieste' anche se il filtro è la persona; orchestratore forte obbligatorio va oltre RF-2 (analisi/scomposizione/revisione); claim non riverifica la validità di team.tsv, solo la conferma; AC non spuntati nel file del task (come T-006-01); README non aggiornato (fuori perimetro); merge-tree con T-000-04 conflitta su scaffold/common/tools/task.sh.
- 2026-12-06T09:18Z — andrea/claude@mac — done
