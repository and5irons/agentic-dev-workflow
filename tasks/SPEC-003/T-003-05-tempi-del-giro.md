---
id: T-003-05
spec: SPEC-003
title: Tempi del giro e tempo sprecato
status: in-progress
owner: andrea/codex@mac
claimed_at: 2026-12-07T14:26Z
branch: task/T-003-05-tempi-del-giro
delivered_commit:
approved_commit: 
review_round:
criteria_format: ids
depends_on: T-000-04,T-000-08
created_at: 2026-12-06
---

# T-003-05 — Tempi del giro e tempo sprecato

## Obiettivo
A fine giro si sa quanto tempo è stato lavoro, attesa e spreco, per task e in totale.

## File toccati
- `scaffold/common/tools/task.sh`
- `tests/fixtures/retro-log/`
- `tests/test.sh`

## Criteri di accettazione
- [ ] AC-1: `task.sh retro SPEC-NNN --metrics` ricava dai log e da Git le voci di RF-5 per ogni task e in totale.
- [ ] AC-2: Tempo sprecato = giri respinti + preflight falliti + sessioni abbandonate; le attese sono riportate a parte.
- [ ] AC-3: I token compaiono dove il client li ha registrati; altrove `n/d`, mai zero o stimati.
- [ ] AC-4: Il formato è compatibile con quello di T-000-08.
- [ ] AC-5: `bash tests/test.sh` verde, nessuna regressione.

## Note
RF-5. Test su log di esempio con un giro respinto, un preflight ko e una pausa.

## Log
- 2026-12-07T14:26Z — andrea/codex@mac — claim (era todo)
- 2026-12-07T14:26Z — andrea/codex@mac — preflight ok
