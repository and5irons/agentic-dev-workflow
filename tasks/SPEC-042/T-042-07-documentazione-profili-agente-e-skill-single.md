---
id: T-042-07
spec: SPEC-042
title: Documentazione, profili agente e rigenerazione dist/SKILL.single.md
status: done
owner: andrea/worker-1@mac
claimed_at: 2026-12-14T23:11Z
branch: task/T-042-07-documentazione-profili-agente-e-skill-single
delivered_commit: 25e6fccbff4b8c27718e1abe044a8a18a6a29911
approved_commit: 25e6fccbff4b8c27718e1abe044a8a18a6a29911
review_round: 1
criteria_format: ids
depends_on: T-042-05, T-042-06
level: base
requires:
estimate: 30m
external_spec:
external_id:
created_at: 2026-12-14T16:19Z
review_mode: report
delivery_base: 8ef898d32d4df9ef8b0d8f2e1013845c90960b80
review_report: reviews/T-042-07/round-1.json
---

# T-042-07 — Documentazione, profili agente e rigenerazione dist/SKILL.single.md

## Obiettivo
Aggiornare tutta la documentazione della factory e le copie in `scaffold/common/` per riflettere lo **Spec-Driven Development nativo (`SPEC_ENGINE=sdd`) come default** (notazione EARS, 3 fasi `requirements → design → tasks`, `validate-spec`, `approve-phase`, `trace`), la continuità dei task atomici autonomi e l'opzione **adapter Walden (`SPEC_ENGINE=walden`)**, rigenerando `dist/SKILL.single.md`.

## File toccati
- `AGENTIC.md`
- `scaffold/common/AGENTIC.md`
- `WORKFLOW.md`
- `scaffold/common/WORKFLOW.md`
- `AGENTS.md`
- `scaffold/common/AGENTS.md`
- `SKILL.md`
- `README.md`
- `dist/SKILL.single.md`

## Ambiente richiesto
Solo git, bash e python3 (`python3 tools/build-single.py`).

## Verifica preliminare fattibilità
Verificare che `python3 tools/build-single.py` e `bash tools/task.sh check` siano eseguibili nell'ambiente corrente prima di modificare file.

## Livello del modello
- `base`: aggiornamento documentale coerente e rigenerazione del file singolo.

## Criteri di accettazione
- [ ] AC-1: `AGENTIC.md`, `WORKFLOW.md`, `AGENTS.md`, `SKILL.md` e `README.md` documentano `SPEC_ENGINE=sdd` come default (EARS + `requirements.md` + `design.md` + `validate-spec` + `approve-phase` + `trace`), la continuità dei task atomici autonomi (`covers:`) e le opzioni `SPEC_ENGINE=walden` (adapter opzionale) e `SPEC_ENGINE=legacy`.
- [ ] AC-2: Le copie in `scaffold/common/{AGENTIC.md,WORKFLOW.md,AGENTS.md}` sono allineate ai rispettivi file in radice.
- [ ] AC-3: `dist/SKILL.single.md` è rigenerato con `python3 tools/build-single.py` senza differenze residue rispetto ai sorgenti.
- [ ] AC-4: `bash tools/task.sh check` passa senza errori o avvisi.

## Note

## Log
- 2026-12-14T23:11Z — andrea/worker-1@mac — claim (era todo)
- 2026-12-14T23:11Z — andrea/worker-1@mac — preflight ok
- 2026-12-14T23:11Z — andrea/worker-1@mac — preflight ok
- 2026-12-14T23:17Z — andrea/orchestratore@mac — deliver 25e6fccbff4b8c27718e1abe044a8a18a6a29911 — owner andrea/worker-1@mac — docs, parita' scaffold/common, dist/SKILL.single.md (86 blocchi) e task.sh check ok — persona=andrea — membro=n/d — modello=n/d
- 2026-12-14T23:18Z — andrea/orchestratore@mac — review approve 25e6fccbff4b8c27718e1abe044a8a18a6a29911 — giro 1 — revisore andrea/revisore@mac — reviews/T-042-07/round-1.json — persona=andrea — membro=n/d — modello=n/d
- 2026-12-14T23:18Z — andrea/worker-1@mac — done
