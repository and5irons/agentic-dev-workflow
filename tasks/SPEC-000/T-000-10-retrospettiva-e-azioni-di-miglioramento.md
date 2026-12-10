---
id: T-000-10
spec: SPEC-000
title: Retrospettiva e azioni di miglioramento
status: done
owner: andrea/sonnet@mac
claimed_at: 2026-12-10T15:06Z
branch: task/T-000-10-retrospettiva-e-azioni-di-miglioramento
depends_on: T-000-09
created_at: 2026-12-04T13:05Z
estimate: 15m
approved_commit: e8f77b44c4171264961f96d24f3af1d077ff37b5
review_mode: report
delivered_commit: e8f77b44c4171264961f96d24f3af1d077ff37b5
delivery_base: 2c71ad7ee17d149121e7e08c9ec3fa2629dedc42
review_round: 1
review_report: reviews/T-000-10/round-1.json
---

# T-000-10 — Retrospettiva e azioni di miglioramento

## Obiettivo
Chiudere il pilota con una retrospettiva che trasformi errori, rilavorazioni e pratiche utili in azioni verificabili per le evolutive.

## File toccati
- `docs/retrospettive/README.md`
- `docs/retrospettive/SPEC-000.md`

## Criteri di accettazione

- [ ] La scheda rimanda agli esiti del pilota e registra cosa è successo con task, commit o prova, impatto e distinzione fra fatti e ipotesi.
- [ ] Ogni azione concordata ha un referente o un task e una verifica prevista. I costi riportati sono misurati, con i dati mancanti indicati esplicitamente.
- [ ] Almeno una lezione ha un'azione concreta e può essere recuperata dall'indice in una nuova sessione o in un clone fresco.

## Note

RF-9. Il report di T-000-09 rimane la fonte delle misure. In retrospettiva collega
quei dati e le osservazioni già raccolte, quindi decidi quali azioni fare entrare
nella prossima evolutiva.

## Log
- 2026-12-10T15:06Z — andrea/sonnet@mac — claim (era todo)
- 2026-12-10T15:06Z — andrea/sonnet@mac — preflight ok
- 2026-12-10T15:12Z — andrea/orchestratore@mac — deliver e8f77b44c4171264961f96d24f3af1d077ff37b5 — owner andrea/sonnet@mac — retrospettiva SPEC-000 curata a mano + indice docs/retrospettive/README.md; task.sh check ok — persona=andrea — membro=n/d — modello=github-copilot/claude-sonnet-5.5
- 2026-12-10T15:13Z — andrea/orchestratore@mac — review approve e8f77b44c4171264961f96d24f3af1d077ff37b5 — giro 1 — revisore andrea/codex@mac — reviews/T-000-10/round-1.json — persona=andrea — membro=n/d — modello=github-copilot/gpt-5.3-codex
- 2026-12-10T15:13Z — andrea/sonnet@mac — done
