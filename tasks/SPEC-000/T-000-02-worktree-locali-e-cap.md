---
id: T-000-02
spec: SPEC-000
title: Worktree locali, prenotazione e cap dei worker
status: in-progress
owner: andrea/codex@mac
claimed_at: 2026-12-06T01:23Z
branch: task/T-000-02-worktree-locali-e-cap
depends_on: T-000-01
created_at: 2026-12-04
approved_commit: be687ebf38cb27ee7a97aad4dbbf7309f89eacd0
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
