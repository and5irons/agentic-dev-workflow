---
id: T-001-07
spec: SPEC-001
title: Collaudo della postazione sulla fattoria stessa
status: done
owner: andrea/codex@mac
claimed_at: 2026-12-08T11:46Z
branch: task/T-001-07-collaudo-su-se-stessa
depends_on: T-001-02,T-001-03,T-001-05,T-001-06
created_at: 2026-12-06
approved_commit: 75e8e39031e7433e051f4975c51024119bec7cc0
review_mode: report
delivered_commit: 75e8e39031e7433e051f4975c51024119bec7cc0
delivery_base: 7423e0db4a48f3444b9478cbd8247a35cd11cb1d
review_round: 1
review_report: reviews/T-001-07/round-1.json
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
- 2026-12-08T11:51Z — andrea/codex@mac — deliver 75e8e39031e7433e051f4975c51024119bec7cc0 — owner andrea/codex@mac — Pilota su due cloni della fattoria e remoto bare isolato: due owner visibili, adozione verificata, modalità offline esplicita. macOS Bash 3.2: 491 ok, 0 falliti. Linux da verificare. — persona=andrea — membro=n/d — modello=n/d
- 2026-12-08T22:41Z — andrea/revisore@cloud — review approve 75e8e39031e7433e051f4975c51024119bec7cc0 — giro 1 — revisore andrea/revisore@cloud — reviews/T-001-07/round-1.json — persona=andrea — membro=n/d — modello=n/d
- 2026-12-08T22:48Z — andrea/codex@mac — done
