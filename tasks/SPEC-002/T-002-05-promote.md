---
id: T-002-05
spec: SPEC-002
title: promote con gate umano
status: done
owner: andrea/codex@mac
claimed_at: 2026-12-08T22:55Z
branch: task/T-002-05-promote
depends_on: T-002-02,T-002-04
created_at: 2026-12-06
approved_commit: 495c3985b1863cc2bd5b577fb1be81bfc541d44f
review_mode: report
delivered_commit: 495c3985b1863cc2bd5b577fb1be81bfc541d44f
delivery_base: c2e506a602581f50587c01f47c1a4e60f1b78055
review_round: 1
review_report: reviews/T-002-05/round-1.json
---

# T-002-05 — promote con gate umano

## Obiettivo
`promote SPEC-NNN --into develop|release/*` integra la corsia in un colpo solo.

## File toccati
- `scaffold/common/tools/task.sh`
- `tools/task.sh`
- `tests/test.sh`

## Criteri di accettazione
- [ ] Rifiutato con task non `done`, corsia indietro, o owner che non sia una persona (`persona` senza `/agente`)
- [ ] Dopo `promote`: un solo merge nel ramo scelto, target `corrente`, spec `done`, ramo di corsia conservato fino a cancellazione manuale
- [ ] `bash tests/test.sh` verde su Linux e macOS, nessuna regressione

## Note
RF-6.

## Log
- 2026-12-08T22:55Z — andrea/codex@mac — claim (era todo)
- 2026-12-08T22:55Z — andrea/codex@mac — preflight ok
- 2026-12-08T23:01Z — andrea/codex@mac — deliver 495c3985b1863cc2bd5b577fb1be81bfc541d44f — owner andrea/codex@mac — bash tests/test.sh su macOS Bash 3.2: 499 ok, 0 falliti. Collaudi locale e remoto con gate persona, spec pronta e allineata, merge su develop o release e pubblicazione atomica. Linux da verificare. — persona=andrea — membro=n/d — modello=n/d
- 2026-12-09T05:46Z — andrea/revisore@cloud — review approve 495c3985b1863cc2bd5b577fb1be81bfc541d44f — giro 1 — revisore andrea/revisore@cloud — reviews/T-002-05/round-1.json — persona=andrea — membro=n/d — modello=n/d
- 2026-12-09T05:56Z — andrea/codex@mac — done
