---
id: T-034-01
spec: SPEC-034
title: Documenta flusso completo e prompt onboarding collega in README, WORKFLOW e AGENTIC
status: done
level: base
estimate: 15m
owner: andrea/sonnet@mac
claimed_at: 2026-12-10T16:55Z
branch: task/T-034-01-documenta-flusso-completo-e-prompt-onboa
delivered_commit: 1de995801bda580cde3deade666b3869a3914e6a
approved_commit: 1de995801bda580cde3deade666b3869a3914e6a
review_round: 1
criteria_format: ids
depends_on:
requires:
external_spec:
external_id:
created_at: 2026-12-10T16:49Z
review_mode: report
delivery_base: afbe15887492c8b2d3553728c6ca4de6f79f5c47
review_report: reviews/T-034-01/round-1.json
---

# T-034-01 — Documenta flusso completo e prompt onboarding collega in README, WORKFLOW e AGENTIC

## Obiettivo
Aggiungere in `README.md`, `WORKFLOW.md` e `AGENTIC.md` (radice e scaffold) il flusso chiaro per chi si unisce a un progetto già configurato (senza reinstallare) e il prompt pronto in 5 passi per la sua AI.

## File toccati
- `README.md`
- `WORKFLOW.md`
- `scaffold/common/WORKFLOW.md`
- `AGENTIC.md`
- `scaffold/common/AGENTIC.md`

## Criteri di accettazione
- [ ] AC-1: `README.md` spiega chiaramente il flusso tra prima installazione e ingresso di un secondo collega (che non deve rilanciare `install.sh`) e include il prompt pronto da copiare con tutti e 5 i passi sicuri (senza commit, push, freeze o claim): `git pull` su `develop` pulito, `install-hooks` + `check`, verifica percorsi repo fratelli in `.taskflow`, avvio dashboard `avvia.sh`, riepilogo spec/task (`list`) + domanda su `team.tsv`.
- [ ] AC-2: `WORKFLOW.md` / `scaffold/common/WORKFLOW.md` e `AGENTIC.md` / `scaffold/common/AGENTIC.md` richiamano il flusso di ingresso del collega senza reinstallare e le coppie radice↔scaffold sono identiche byte per byte (`diff -u` exit 0).
- [ ] AC-3: `bash tools/task.sh check` passa senza regressioni (e nessun nuovo percorso non documentato rompe AC-1 di `T-010-04` in `AGENTIC.md`).

## Note

## Log
- 2026-12-10T16:55Z — andrea/sonnet@mac — claim (era todo)
- 2026-12-10T16:56Z — andrea/sonnet@mac — preflight ok
- 2026-12-10T17:27Z — andrea/orchestratore@mac — deliver 1de995801bda580cde3deade666b3869a3914e6a — owner andrea/sonnet@mac — flusso completo prima installazione vs secondo collega + prompt pronto 5 passi in README, WORKFLOW e AGENTIC (radice e scaffold allineati); check ok — persona=andrea — membro=n/d — modello=github-copilot/claude-sonnet-5.5
- 2026-12-10T17:32Z — andrea/orchestratore@mac — review approve 1de995801bda580cde3deade666b3869a3914e6a — giro 1 — revisore andrea/opus-revisore@mac — reviews/T-034-01/round-1.json — persona=andrea — membro=n/d — modello=github-copilot/claude-opus-5.5
- 2026-12-10T17:32Z — andrea/sonnet@mac — done
