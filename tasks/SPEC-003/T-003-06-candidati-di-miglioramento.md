---
id: T-003-06
spec: SPEC-003
title: Bozza di retrospettiva con candidati riusa/crea
status: done
owner: andrea/codex@mac
claimed_at: 2026-12-08T11:36Z
branch: task/T-003-06-candidati-di-miglioramento
delivered_commit: f633d2dfa85ac20ff2157aa3ab9a4ddde1ccf519
approved_commit: f633d2dfa85ac20ff2157aa3ab9a4ddde1ccf519
review_round: 1
criteria_format: ids
depends_on: T-003-04,T-003-05
created_at: 2026-12-06
review_mode: report
delivery_base: 5ad50ba81c715b6f63919e822d232f84def4051c
review_report: reviews/T-003-06/round-1.json
---

# T-003-06 — Bozza di retrospettiva con candidati riusa/crea

## Obiettivo
`task.sh retro SPEC-NNN` prepara la retrospettiva con le misure e le proposte di miglioramento.

## File toccati
- `scaffold/common/tools/task.sh`
- `scaffold/common/AGENTIC.md`
- `tests/test.sh`

## Criteri di accettazione
- [ ] AC-1: Scrive `docs/retrospettive/SPEC-NNN.md` in bozza con le misure di T-003-05 e aggiorna l'indice.
- [ ] AC-2: Individua i problemi ricorrenti di RF-6 citando task, giro o log di ciascuna occorrenza.
- [ ] AC-3: Per ogni candidato propone prima il riuso di una skill o di un agente esistente (agents/, skill installate, team.tsv), poi la creazione di uno nuovo.
- [ ] AC-4: Nessuna proposta viene applicata: ognuna resta aperta finché una decisione non è registrata in `docs/decisioni.md`.
- [ ] AC-5: `bash tests/test.sh` verde, nessuna regressione.

## Note
RF-6. Si affianca alla retrospettiva di T-000-10, non la sostituisce.

## Log
- 2026-12-08T11:36Z — andrea/codex@mac — claim (era todo)
- 2026-12-08T11:36Z — andrea/codex@mac — preflight ok
- 2026-12-08T11:46Z — andrea/codex@mac — deliver f633d2dfa85ac20ff2157aa3ab9a4ddde1ccf519 — owner andrea/codex@mac — bash tests/test.sh su macOS Bash 3.2: 497 ok, 0 falliti. Bozza e indice da Git, ricorrenze con prove, ricerca tra profili skill e team, decisioni solo registrate e scheda curata preservata. — persona=andrea — membro=n/d — modello=n/d
- 2026-12-08T22:40Z — andrea/revisore@cloud — review approve f633d2dfa85ac20ff2157aa3ab9a4ddde1ccf519 — giro 1 — revisore andrea/revisore@cloud — reviews/T-003-06/round-1.json — persona=andrea — membro=n/d — modello=n/d
- 2026-12-08T22:46Z — andrea/codex@mac — done
