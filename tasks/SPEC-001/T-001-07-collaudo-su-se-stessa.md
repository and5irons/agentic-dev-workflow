---
id: T-001-07
spec: SPEC-001
title: Collaudo della postazione sulla fattoria stessa
status: in-progress
owner: andrea/codex@mac
claimed_at: 2026-12-08T11:46Z
branch: task/T-001-07-collaudo-su-se-stessa
depends_on: T-001-02,T-001-03,T-001-05,T-001-06
created_at: 2026-12-06
approved_commit: 
---

# T-001-07 — Collaudo della postazione sulla fattoria stessa

## Obiettivo
La postazione segue lo sviluppo di questo repository da due cloni (Mac e Dell, o due cartelle).

## File toccati
- `docs/retrospettive/postazione.md`

## Criteri di accettazione
- [ ] Due cloni prenotano un task ciascuno: entrambe le postazioni mostrano owner e stato dopo il push
- [ ] Un ramo creato a mano compare tra i non collegati e viene adottato
- [ ] Retrospettiva con cosa la postazione non ha mostrato o ha mostrato male
- [ ] `bash tests/test.sh` verde su Linux e macOS, nessuna regressione

## Note
Il collaudo usa SPEC-001 e SPEC-002 stesse come lavoro da seguire.

## Log
- 2026-12-08T11:46Z — andrea/codex@mac — claim (era todo)
- 2026-12-08T11:47Z — andrea/codex@mac — preflight ok
