---
id: T-000-02
spec: SPEC-000
title: Worktree locali, prenotazione e cap dei worker
status: todo
owner:
claimed_at:
branch:
depends_on: T-000-01
created_at: 2026-12-04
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
