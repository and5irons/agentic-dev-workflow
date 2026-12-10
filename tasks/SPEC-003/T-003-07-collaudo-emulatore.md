---
id: T-003-07
spec: SPEC-003
title: Collaudo su un task che richiede un emulatore
status: done
owner: andrea/sonnet@mac
claimed_at: 2026-12-10T09:51Z
branch: task/T-003-07-collaudo-emulatore
delivered_commit: 0ae24fc867c6a172ca8e9237e40bf3745273aa72
approved_commit: 0ae24fc867c6a172ca8e9237e40bf3745273aa72
review_round: 3
criteria_format: ids
depends_on: T-003-03,T-003-06
created_at: 2026-12-06
review_mode: report
delivery_base: 58bbf75ddda018e90b0dfbb7fe602d1dea7d30b4
review_report: reviews/T-003-07/round-3.json
authorized_review_round: 
---

# T-003-07 — Collaudo su un task che richiede un emulatore

## Obiettivo
Un task che richiede un emulatore non fa partire un agente che non lo ha, e il giro produce la sua retrospettiva.

## File toccati
- `docs/retrospettive/SPEC-003.md`
- `tests/test.sh`

## Criteri di accettazione
- [ ] AC-1: Su una macchina senza AVD il preflight di un task con `requires: android-emulator` fallisce prima di aprire il checkout.
- [ ] AC-2: `who-can` indica il membro della squadra che lo dichiara; su quella macchina il preflight passa.
- [ ] AC-3: La retrospettiva del giro riporta il preflight fallito come tempo evitato e almeno un candidato di miglioramento.
- [ ] AC-4: `bash tests/test.sh` verde, nessuna regressione.

## Note


## Log
- 2026-12-08T23:09Z — andrea/codex@mac — claim (era todo)
- 2026-12-08T23:09Z — andrea/codex@mac — preflight ok
- 2026-12-08T23:18Z — andrea/codex@mac — deliver 87956be71839df85381625ac77c8f4fa12e01499 — owner andrea/codex@mac — Suite macOS: 501 ok. SDK reale senza AVD: preflight KO e checkout assente; esito positivo con fixture. Da ripetere su AVD reale. — persona=andrea — membro=n/d — modello=n/d
- 2026-12-09T05:52Z — andrea/revisore@cloud — review changes 87956be71839df85381625ac77c8f4fa12e01499 — giro 1 — revisore andrea/revisore@cloud — reviews/T-003-07/round-1.json — persona=andrea — membro=n/d — modello=n/d
- 2026-12-09T06:03Z — andrea/codex@mac — claim (era changes-requested)
- 2026-12-09T06:20Z — andrea/codex@mac — deliver 1af6ea8919bb138769a5b9ad17307bb083bd9603 — owner andrea/codex@mac — Prova KMP reale su macOS arm64 con membro android andrea@mac-mini-di-andrea: who-can, preflight OK con 1 AVD, apertura worktree, due KO senza AVD visibile, retro SPEC-003 e output/versioni nel documento. Suite macOS verde; test TSV corretto per la pipe su Linux. — persona=andrea — membro=n/d — modello=n/d
- 2026-12-09T06:29Z — andrea/revisore@cloud — review changes 1af6ea8919bb138769a5b9ad17307bb083bd9603 — giro 2 — revisore andrea/revisore@cloud — reviews/T-003-07/round-2.json — persona=andrea — membro=n/d — modello=n/d
- 2026-12-09T06:29Z — andrea/revisore@cloud — escalation: serve una decisione umana per un nuovo giro
- 2026-12-10T09:51Z — andrea/orchestratore@mac — decisione umana: autorizzato giro 3 — Autorizzato giro 3 da Andrea: riprendiamo in carico da agente fermo da ieri
- 2026-12-10T09:51Z — andrea/sonnet@mac — claim (era changes-requested)
- 2026-12-10T09:51Z — andrea/sonnet@mac — preflight ok
- 2026-12-10T09:58Z — andrea/orchestratore@mac — deliver 0ae24fc867c6a172ca8e9237e40bf3745273aa72 — owner andrea/sonnet@mac — giro 3: retrospettiva reale SPEC-003 rigenerata + evidenze collaudo AVD reale su macOS + merge pulito develop — persona=andrea — membro=n/d — modello=github-copilot/claude-sonnet-5.5
- 2026-12-10T10:00Z — andrea/orchestratore@mac — review approve 0ae24fc867c6a172ca8e9237e40bf3745273aa72 — giro 3 — revisore andrea/codex@mac — reviews/T-003-07/round-3.json — persona=andrea — membro=n/d — modello=github-copilot/gpt-5.3-codex
- 2026-12-10T10:00Z — andrea/sonnet@mac — done
