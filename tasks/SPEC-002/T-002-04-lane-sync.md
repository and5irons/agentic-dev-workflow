---
id: T-002-04
spec: SPEC-002
title: lane-sync e dati di divergenza
status: done
owner: andrea/codex@mac
claimed_at: 2026-12-08T11:12Z
branch: task/T-002-04-lane-sync
depends_on: T-002-02
created_at: 2026-12-06
approved_commit: 271dd07dbcbf151fe9892108fb71b41f43847b2e
review_mode: report
delivered_commit: 271dd07dbcbf151fe9892108fb71b41f43847b2e
delivery_base: a1546add1464e3dbffe36c660543a350410ea163
review_round: 1
review_report: reviews/T-002-04/round-1.json
---

# T-002-04 — lane-sync e dati di divergenza

## Obiettivo
`lane-sync` porta develop nella corsia; il board riceve commit di ritardo e conflitto previsto.

## File toccati
- `scaffold/common/tools/task.sh`
- `tools/task.sh`
- `tests/test.sh`

## Criteri di accettazione
- [ ] `lane-sync` usa merge, mai rebase; con conflitto si ferma senza lasciare stati a metà
- [ ] Il board espone `indietro_di` e `conflitto_previsto` per ogni corsia
- [ ] `bash tests/test.sh` verde su Linux e macOS, nessuna regressione

## Note
RF-5. Fornisce dati a T-001-02.

## Log
- 2026-12-08T11:12Z — andrea/codex@mac — claim (era todo)
- 2026-12-08T11:13Z — andrea/codex@mac — preflight ok
- 2026-12-08T11:22Z — andrea/codex@mac — deliver 271dd07dbcbf151fe9892108fb71b41f43847b2e — owner andrea/codex@mac — bash tests/test.sh su macOS Bash 3.2: 479 ok, 0 falliti. Corsie locali e remote: merge, nessuna worktree residua al conflitto, metriche board. Linux da verificare. — persona=andrea — membro=n/d — modello=n/d
- 2026-12-08T22:40Z — andrea/revisore@cloud — review approve 271dd07dbcbf151fe9892108fb71b41f43847b2e — giro 1 — revisore andrea/revisore@cloud — reviews/T-002-04/round-1.json — persona=andrea — membro=n/d — modello=n/d
- 2026-12-08T22:48Z — andrea/codex@mac — done
