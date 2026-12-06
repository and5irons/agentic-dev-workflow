---
id: T-000-02
spec: SPEC-000
title: Worktree locali, prenotazione e cap dei worker
status: done
owner: andrea/codex@mac
claimed_at: 2026-12-06T01:23Z
branch: task/T-000-02-worktree-locali-e-cap
depends_on: T-000-01
created_at: 2026-12-04
approved_commit: 2f77c467b3befa3ea0dcec4b5c682b3c04778e73
---

# T-000-02 — Worktree locali, prenotazione e cap dei worker

## Obiettivo
Far lavorare più worker in checkout separati usando commit locali e uno slot per writer.

## File toccati
- `scaffold/common/tools/task.sh`
- `scaffold/common/.taskflow`
- `install.sh`
- `tests/test.sh`

## Criteri di accettazione
- [ ] Una configurazione locale agentica crea rami e worktree senza tentare push. La modalità locale classica senza rami conserva il comportamento precedente.
- [ ] Una corsa fra due richieste per l’ultimo slot ha un solo vincitore. Il default è due e la configurazione rifiuta valori fuori da 1–3.
- [ ] Un riavvio e un handoff rispettano l’owner e la capacità già registrati nel ramo di integrazione.

## Note
RF-2, RF-7. Un mutex nel Git comune protegge le transazioni sullo stesso host.

## Log
- 2026-12-06T01:23Z — andrea/codex@mac — claim (era todo)
- 2026-12-06T02:06Z — andrea/claude@mac — review approve be687ebf38cb27ee7a97aad4dbbf7309f89eacd0 — AC-1..AC-3 verificati sullo SHA in worktree separata: bash tests/test.sh 168 ok 0 falliti (Linux, bash 5), sezioni corsa remota per l'ultimo slot, worktree locali/cap/handoff, MAX_WORKERS fuori 1-3 rifiutato, default 2. Mutex con rilascio solo dalla shell principale presente. Merge di prova su develop attuale (board T-001-01) senza conflitti: 185 ok. Diff solo sui 4 File toccati. Non verificato: macOS bash 3.2. Non bloccante: tools/task.sh del repo resta indietro rispetto allo scaffold (non è tra i File toccati); un task consegnato occupa ancora lo slot finché T-000-03 non introduce in-review.
- 2026-12-06T07:48Z — andrea/revisore@cloud — review approve 2f77c467b3befa3ea0dcec4b5c682b3c04778e73 — Rerevisione dopo merge di develop, worktree separata a 2f77c46: bash -n ok; tests/test.sh 280 ok 0 falliti (develop 2e0dd6e: 237 ok); tutti i test di develop presenti tranne 'modalità locale e agentica incompatibili', rimosso di proposito come nello SHA approvato be687eb; 44 test nuovi (corsa remota ultimo slot, worktree locali senza push, cap/handoff/riavvio, MAX_WORKERS default 2 e 0/4/02/vuoto rifiutati). Patch T-000-02 su merge-base 492e314 identica a quella approvata salvo adattamento a commit_transition per [skip ci] e help owner persona/agente@macchina. Nessuna perdita di develop: cmd_board/attenzione, _board_branches/non_collegati, cmd_adopt, me/owner_is_me/SKIP_CI_META, valid_target/is_lane_target/spec_target/lane_branch, available --lane/--all, list CORSIA, known_capability/CAPABILITIES/requires, ATTN_* presenti. merge-tree con develop pulito; diff da merge-base solo sui 4 File toccati. Non verificato: macOS bash 3.2.
- 2026-12-06T07:51Z — andrea/codex@mac — done
