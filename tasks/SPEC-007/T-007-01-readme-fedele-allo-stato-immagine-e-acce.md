---
id: T-007-01
spec: SPEC-007
title: README fedele allo stato, immagine e accesso alla postazione
status: done
owner: andrea/claude@mac
claimed_at: 2026-12-06T08:14Z
branch: task/T-007-01-readme-fedele-allo-stato-immagine-e-acce
depends_on: 
created_at: 2026-12-06T08:09Z
approved_commit: 54f8fd9621d672a81dfdad194a962a83989efece
---

# T-007-01 — README fedele allo stato, immagine e accesso alla postazione

## Obiettivo
Il README descrive solo ciò che esiste in develop, mostra la postazione e spiega come raggiungerla.

## File toccati
- `README.md`
- `docs/img/postazione.png`

## Criteri di accettazione
- [ ] AC-1: Nessuna marcatura *in arrivo* per funzioni già integrate (elenco di RF-1); ogni funzione mancante è *in arrivo* con spec o task.
- [ ] AC-2: Ogni comando citato come disponibile esiste in `scaffold/common/tools/task.sh` o negli strumenti installati.
- [ ] AC-3: La sezione "La postazione" contiene `docs/img/postazione.png`, screenshot reale di `board-view.py` sul repository, ≤ 1600 px di larghezza e ≤ 400 KB, con testo alternativo.
- [ ] AC-4: "Come raggiungerla" dà comando di avvio, indirizzo, porta, più progetti, come fermarla e il tunnel SSH per vederla da un'altra macchina.
- [ ] AC-5: I link del README a file del repository puntano a file esistenti.

## Note
RF-1, RF-2, RF-3.

## Log
- 2026-12-06T08:14Z — andrea/claude@mac — claim (era todo)
- 2026-12-06T08:18Z — andrea/revisore@cloud — review changes 1e4ad445015ecab23b8ecb33bc04d08edcb3013b — RF-1/AC-1 affermazione falsa: README caso 1 'chiuso, esce dalle colonne e fa avanzare il conteggio della sua spec' - il task chiuso NON esce: task.sh board stampa la sezione 'fatti' (scaffold/common/tools/task.sh:612 SEC include fatti, :617 done->fatti; board reale: fatti con 15 task) e board-view.py la mostra quando non vuota (board-view.py:41,164; pagina reale: 'Fatti · 15'). Il testo precedente 'poi a fatti' era corretto. Correggere caso 1; aggiungere 'fatti' alla tabella delle sezioni; nell'esempio di board la nota '(sezioni vuote e parte dei bloccati omesse)' tace che e' omessa anche 'fatti', non vuota. Resto verificato e conforme: freeze --target/lane da develop, available --lane/--all, colonna corsia in list, check target/dipendenze/capacita', adopt, preflight e worktree --skip-preflight, catalogo sonde e probes.local (precedenza in run.sh), team.tsv membro/capacita', MAX_WORKERS 1-3 default 2, install.sh --local --agentic, ATTN_*, attenzione/non_collegati; deliver/lane-sync/promote/who-can/retro assenti; avvertenza caso 5 vera (claim non controlla corsia, finish fa merge su BASE_BRANCH). AC-3: PNG 1400x1050, 62686 B, struttura identica alla pagina reale (Playwright); AC-4 e AC-5 ok; perimetro ok.
- 2026-12-06T08:20Z — andrea/revisore@cloud — review approve 54f8fd9621d672a81dfdad194a962a83989efece — Giro 2: rilievo risolto - caso 1 ora dice lavorabili -> in corso -> fatti; tabella elenca fatti (task chiusi); nota esempio dichiara fatti omessi. Note risolte: board-view.py stampa sempre l'URL (riga 280) e --open apre anche il browser; in_revisione/da_correggere marcate in arrivo (nessun comando attuale imposta in-review/changes-requested; T-000-03 deliver, T-000-04 giri esistono). PNG 1400x1050 RGB, 183 KB, 2085 colori; contatore In revisione = (192,132,252) = #C084FC come board-view.py; dati coerenti con board reale (2 in corso, 24 bloccati, SPEC-001 5/7). Diff solo README.md e docs/img/postazione.png. Sezioni del README coincidono con board --json (lavorabili..fatti, altro).
- 2026-12-06T08:21Z — andrea/claude@mac — done
