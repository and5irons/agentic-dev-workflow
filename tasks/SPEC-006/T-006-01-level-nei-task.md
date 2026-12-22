---
id: T-006-01
spec: SPEC-006
title: level: nei task e validazione
status: done
owner: andrea/claude@mac
claimed_at: 2026-12-06T08:51Z
branch: task/T-006-01-level-nei-task
delivered_commit:
approved_commit: 93d732b7f18ba3be78226e138f21768ef2b66b50
review_round:
criteria_format: ids
depends_on: 
created_at: 2026-12-06
---

# T-006-01 — level: nei task e validazione

## Obiettivo
Ogni task dichiara se basta un modello base o serve uno forte.

## File toccati
- `scaffold/common/tools/task.sh`
- `scaffold/common/tasks/_TEMPLATE.md`
- `scaffold/stacks/godot/tasks/_TEMPLATE.md`
- `tests/test.sh`

## Criteri di accettazione
- [ ] AC-1: Il template ha `level:` (default `forte`) e una riga di motivo.
- [ ] AC-2: `check` rifiuta valori diversi da `base` e `forte`; i task senza `level:` valgono `forte`.
- [ ] AC-3: `list` e `board --json` mostrano il livello.
- [ ] AC-4: `bash tests/test.sh` verde, nessuna regressione.

## Note

## Log
- 2026-12-06T08:51Z — andrea/claude@mac — claim (era todo)
- 2026-12-06T09:05Z — andrea/revisore@cloud — review approve 93d732b7f18ba3be78226e138f21768ef2b66b50 — Worktree separata a 93d732b: bash -n ok; tests/test.sh 385 ok 0 falliti (develop 380 ok), tutti i test di develop presenti + 5 nuovi. Diff solo sui 4 File toccati (+39/-9). AC-1: level: forte e sezione Livello del modello con motivo in common e godot. AC-2: check rifiuta medio/Base/'forte # commento' con messaggio per task; level assente o vuoto valido e vale forte; CRLF e spazi in coda accettati come base. AC-3: list colonna LIVELLO dopo CORSIA (forte di default), board --json level per task. Parser board: su questo repo board --json identico a develop salvo la chiave level (attention, non_collegati, branch_head 22, lanes uguali), board testuale identico; campo 19 in coda, regole su 15-18 invariate. board-view.py legge solo --json; test su list con grep 'T-xxx *stato' e CORSIA verdi. Note: tools/task.sh del repo non sincronizzato (fuori perimetro); valori non validi esposti grezzi in list/json (check li segnala); merge-tree con T-000-04 conflitta su scaffold/common/tools/task.sh.
- 2026-12-06T09:05Z — andrea/claude@mac — done
