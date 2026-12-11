---
id: T-041-03
spec: SPEC-041
title: Profili agente e guide: ispezione helper UI, verifica statica/runtime e separazione test manuale
status: in-progress
owner: andrea/worker-3@mac
claimed_at: 2026-12-11T15:19Z
branch: task/T-041-03-profili-agente-e-guide-ispezione-helper
delivered_commit:
approved_commit: 
review_round:
criteria_format: ids
depends_on: T-038-05
level: base
requires:
external_spec:
external_id:
created_at: 2026-12-11T14:27Z
---

# T-041-03 — Profili agente e guide: ispezione helper UI, verifica statica/runtime e separazione test manuale

## Obiettivo
Aggiornare i profili agente (`reviewer.md`, `ios-dev.md`, `mobile-dev.md` + Codex) e `AGENTIC.md`/`AGENTS.md` con obbligo di ispezione helper/extension UI, distinzione verifica statica/runtime e separazione deliver/review vs test manuale umano.

## File toccati
- `agents/reviewer.md`
- `scaffold/common/agents/ios-dev.md`
- `scaffold/common/agents/mobile-dev.md`
- `AGENTIC.md`
- `scaffold/common/AGENTIC.md`
- `AGENTS.md`
- `scaffold/common/AGENTS.md`
- `tests/test-agent-profiles-ui-review.sh` (nuovo)

## Ambiente richiesto
Solo git, bash e python3.

## Livello del modello
- `base`.

## Criteri di accettazione
- [ ] AC-1: `agents/reviewer.md`, `scaffold/common/agents/ios-dev.md` e `scaffold/common/agents/mobile-dev.md` (e gli eventuali profili Codex se rigenerati) richiedono di leggere per intero i file modificati e ispezionare helper, classi base ed extension chiamati anche su righe non toccate dal diff.
- [ ] AC-2: Nel referto sui criteri UI è richiesto di dichiarare esplicitamente se la verifica è stata solo statica/build o anche a runtime.
- [ ] AC-3: `AGENTIC.md` e `AGENTS.md` (+ `scaffold/common/`) separano chiaramente deliver+review (agente) da conferma test manuale + merge/push (umano) quando `REQUIRE_HUMAN_TEST=1`.
- [ ] AC-4: `bash tests/test-agent-profiles-ui-review.sh` + `bash tools/task.sh check` passano.

## Note

## Log
- 2026-12-11T15:19Z — andrea/worker-3@mac — claim (era todo)
- 2026-12-11T15:19Z — andrea/worker-3@mac — preflight ok
