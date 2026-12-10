---
id: T-018-01
spec: SPEC-018
title: Campo estimate nei task e dati claimed_at/estimate in board --json
status: done
level: base
owner: andrea/sonnet@mac
claimed_at: 2026-12-10T10:44Z
branch: task/T-018-01-campo-estimate-nei-task-e-dati-claimed-a
delivered_commit: d2625c42ddc92bf8db7bf95716a2921882d262f8
approved_commit: d2625c42ddc92bf8db7bf95716a2921882d262f8
review_round: 2
criteria_format: ids
depends_on: T-015-04
requires:
external_spec:
external_id:
created_at: 2026-12-10T09:44Z
review_mode: report
delivery_base: 62719db202c22f134bd1e57afe929fb8fa77f955
review_report: reviews/T-018-01/round-2.json
---

# T-018-01 — Campo estimate nei task e dati claimed_at/estimate in board --json

## Obiettivo
Supportare il campo opzionale `estimate:` nei task (anche via `claim --estimate`) ed esporre `claimed_at`, `estimate` e `estimated_end` in `task.sh board --json` e `task.sh board`.

## File toccati
Atomico: 1–2 file applicativi logici (≤ 10–15 min), disgiunti dagli altri task paralleli; test nuovi in file dedicati.
- `tools/task.sh`
- `scaffold/common/tools/task.sh`
- `tests/test-board-estimate.sh`

## Criteri di accettazione
- [ ] AC-1: `task.sh claim T-NNN-NN --estimate <durata>` salva `estimate:` nel front matter del task (accetta `15m`, `1h`, `1h30m`, `2h`, o minuti interi fino a `120`; rifiuta formati non validi e rifiuta/segnala durate superiori a `2h` / `120m` invitando a spezzare il task in sotto-task); senza `--estimate` preserva eventuale `estimate:` già presente o lo lascia vuoto. Anche `task.sh check` valida `estimate:` sui task non `done` segnalando se supera `2h`.
- [ ] AC-2: `task.sh board --json` espone `claimed_at`, `estimate` e `estimated_end` (ISO UTC `claimed_at + estimate` se entrambi validi, altrimenti `""`) sui task; `task.sh board` testuale mostra in modo compatto orario di presa in carico e macrostima nella sezione `in_corso`.
- [ ] AC-3: `tools/task.sh` e `scaffold/common/tools/task.sh` sono identici; `bash tests/test-board-estimate.sh` e `bash tools/task.sh check` passano senza regressioni.

## Note

## Log
- 2026-12-10T10:13Z — andrea/sonnet@mac — claim (era todo)
- 2026-12-10T10:15Z — andrea/sonnet@mac — preflight ok
- 2026-12-10T10:27Z — andrea/orchestratore@mac — deliver 2ba5302b354229821fab95a907fd1e9a23cead1a — owner andrea/sonnet@mac — claim --estimate (max 2h) + check + claimed_at/estimate/estimated_end in board --json e board; test-board-estimate ok — persona=andrea — membro=n/d — modello=github-copilot/claude-sonnet-5.5
- 2026-12-10T10:30Z — andrea/orchestratore@mac — review approve 2ba5302b354229821fab95a907fd1e9a23cead1a — giro 1 — revisore andrea/codex@mac — reviews/T-018-01/round-1.json — persona=andrea — membro=n/d — modello=github-copilot/gpt-5.3-codex
- 2026-12-10T10:40Z — andrea/sonnet@mac — suspended: riallineamento merge T-017-05
- 2026-12-10T10:40Z — andrea/sonnet@mac — claim (era suspended)
- 2026-12-10T10:40Z — andrea/orchestratore@mac — deliver 1b7cb073c7d019354544bb41aa791e6aa0919f98 — owner andrea/sonnet@mac — riallineamento merge T-017-05 (--member + --estimate); test-clients-pi + test-board-estimate + check ok — persona=andrea — membro=n/d — modello=github-copilot/claude-sonnet-5.5
- 2026-12-10T10:44Z — andrea/sonnet@mac — claim (era in-review)
- 2026-12-10T10:44Z — andrea/orchestratore@mac — deliver d2625c42ddc92bf8db7bf95716a2921882d262f8 — owner andrea/sonnet@mac — rimosso marker conflitto residuo in usage(); 0 marker residui, task.sh identico a scaffold, test-clients-pi + test-board-estimate + check ok — persona=andrea — membro=n/d — modello=github-copilot/claude-sonnet-5.5
- 2026-12-10T10:45Z — andrea/orchestratore@mac — review approve d2625c42ddc92bf8db7bf95716a2921882d262f8 — giro 2 — revisore andrea/codex@mac — reviews/T-018-01/round-2.json — persona=andrea — membro=n/d — modello=github-copilot/gpt-5.3-codex
- 2026-12-10T10:46Z — andrea/sonnet@mac — done
