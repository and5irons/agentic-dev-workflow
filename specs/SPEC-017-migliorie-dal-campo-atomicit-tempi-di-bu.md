---
id: SPEC-017
title: Migliorie dal campo: atomicità, tempi di build Android e parallelismo
status: frozen
author: andrea/orchestratore@mac
created_at: 2026-12-10T08:12Z
frozen_at: 2026-12-10T08:13Z
amends:
target: corrente
lane_branch:
---

# SPEC-017 — Migliorie dal campo: atomicità, tempi di build Android e parallelismo

Origine: primo utilizzo reale di `agentic-dev-workflow` su progetto multi-modulo Android/KMP/CMP con due sviluppatori in parallelo (`segnalazioni-factory-SPEC-000.md`). Raccoglie 7 migliorie atomiche e indipendenti per ridurre i tempi di ciclo, evitare blocchi tra colleghi e migliorare la visibilità operativa in postazione.

## 1. Requisito funzionale

- **RF-1 · Profilo `mobile-dev` veloce su Android/Robolectric.** Il profilo `mobile-dev` (Markdown e TOML per Codex) indica una sequenza rapida: compilazione mirata dei test Kotlin durante edit-fix, singola esecuzione filtrata per classe con `--max-workers=2` a codice pronto, esclusione di suite lente/pixel-parity non richieste dagli `AC-N`, e nota sul warning innocuo di Robolectric (SDK 36 / JDK 17 con `@Config(sdk = [34])`).
- **RF-2 · Regola di atomicità dei task.** Template `new-task` e `WORKFLOW.md` (radice e scaffold) esplicitano la regola operativa di atomicità: task piccoli (1–2 file applicativi logici, effort target ≤ 10–15 minuti) e test isolati in file dedicati per massimizzare il parallelismo tra colleghi ed evitare conflitti.
- **RF-3 · Filtro `IGNORE_BRANCHES` in postazione.** `.taskflow` supporta un parametro opzionale `IGNORE_BRANCHES` (lista separata da spazi di nomi/glob di rami long-lived o protetti, es. `release develop_avant 3.1.*`) che `task.sh board` esclude dalla sezione `non_collegati`. Default vuoto (comportamento invariato).
- **RF-4 · Hook locale `post-worktree.sh`.** `task.sh worktree`, dopo `git worktree add`, esegue automaticamente `tools/hooks.local/post-worktree.sh` se presente ed eseguibile, passando radice del clone principale e percorso della worktree (es. per copiare `local.properties` o lanciare codegen locali). Se l'hook fallisce, il comando lo segnala chiaramente.
- **RF-5 · Owner dal modello effettivo e supporto client `pi`.** `clients.sh` supporta nativamente il client `pi` (e modelli `provider/id`, inclusi `github-copilot/...`). In `claim` / `who-can`, quando si seleziona un membro da `team.tsv` per `level:` (`base`/`forte`), l'identità owner può derivare automaticamente il modello configurato così che la postazione mostri il modello reale utilizzato.
- **RF-6 · Politica push separata `PUSH_META` e `PUSH_CODE`.** `.taskflow` supporta i flag opzionali `PUSH_META` e `PUSH_CODE` (default: ereditano `PUSH`). Con `PUSH_META=1` e `PUSH_CODE=0`, i commit di coordinamento (`freeze`, `claim`, `pause`, `review` di metadati) vengono pushati subito per aggiornare la postazione del team, mentre `submit` e il push del codice in `finish` restano locali fino ad autorizzazione.
- **RF-7 · Ponte post-retrospettiva verso `SKILL.md` e `graphify`.** Uno script/comando dedicato (`tools/retro-apply.sh` o opzione collegata alla retrospettiva) trasforma i candidati approvati della retrospettiva in bozze `SKILL.md` pronte e, se il comando `graphify` è disponibile nell'ambiente, propone/esegue l'aggiornamento incrementale del grafo (`graphify --update`).

## 2. Struttura
- Profili agente Android/KMP: `scaffold/common/agents/mobile-dev.md`, `scaffold/common/agents/codex/mobile-dev.toml`
- Documentazione e template: `WORKFLOW.md`, `tasks/_TEMPLATE.md` e copie in `scaffold/common/`
- Script CLI e configurazione: `tools/task.sh`, `tools/clients.sh`, `tools/retro-apply.sh` e copie in `scaffold/common/`, `scaffold/common/.taskflow`, `scaffold/stacks/*/team.tsv`
- Test dedicati e disgiunti: `tests/test-ignore-branches.sh`, `tests/test-post-worktree.sh`, `tests/test-clients-pi.sh`, `tests/test-push-policy.sh`, `tests/test-retro-apply.sh` (per evitare conflitti su `tests/test.sh`)

## 3. Impatto sul codice
| Area / file | Nuovo / Modifica | Note |
|---|---|---|
| `scaffold/common/agents/mobile-dev.md`, `scaffold/common/agents/codex/mobile-dev.toml` | Modifica | Regole tempi build/test Android e Robolectric |
| `WORKFLOW.md`, `tasks/_TEMPLATE.md`, `scaffold/common/WORKFLOW.md`, `scaffold/common/tasks/_TEMPLATE.md` | Modifica | Regola task atomici e parallelizzabili |
| `tools/task.sh`, `scaffold/common/tools/task.sh`, `scaffold/common/.taskflow` | Modifica | `IGNORE_BRANCHES`, hook `post-worktree.sh`, owner da modello, `PUSH_META`/`PUSH_CODE` |
| `tools/clients.sh`, `scaffold/common/tools/clients.sh`, `scaffold/stacks/*/team.tsv` | Modifica | Supporto client `pi` e modelli `provider/id` |
| `tools/retro-apply.sh`, `scaffold/common/tools/retro-apply.sh` | Nuovo | Generazione `SKILL.md` da candidati retrospettiva + hook `graphify --update` |
| `tests/test-*.sh` | Nuovo | Suite isolate per singolo task |

Rischi: i task `T-017-03`, `T-017-04`, `T-017-05` e `T-017-06` toccano sezioni diverse di `tools/task.sh` (e la sua copia in `scaffold/common/tools/task.sh`); vanno integrati in sequenza sul binario `task.sh`, mentre `T-017-01`, `T-017-02` e `T-017-07` sono completamente disgiunti e parallelizzabili.

## 4. Fuori scopo
- Modifiche alla struttura di `SPEC-015` (multi-repo e `FINISH_MODE=pr`) o `SPEC-013` (generazione automatica della retrospettiva al `finish`).
- Rimozione di `PUSH=0|1`: deve restare pienamente retrocompatibile.

## 5. Task
| Task | Titolo | Livello | Dipende da |
|---|---|---|---|
| T-017-01 | Profilo mobile-dev: tempi di build e test mirati Android/Robolectric | base | — |
| T-017-02 | Regola task atomici e parallelizzabili in template e WORKFLOW | base | — |
| T-017-03 | IGNORE_BRANCHES in .taskflow per filtrare non_collegati in board | base | — |
| T-017-04 | Hook opzionale post-worktree.sh alla creazione della worktree | base | — |
| T-017-05 | Owner automatico dal modello in team.tsv e supporto client pi | forte | — |
| T-017-06 | Politica push separata PUSH_META e PUSH_CODE | forte | — |
| T-017-07 | Ponte post-retrospettiva verso SKILL.md e graphify --update | base | T-013-01 |
