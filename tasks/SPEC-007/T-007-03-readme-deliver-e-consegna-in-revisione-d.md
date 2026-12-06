---
id: T-007-03
spec: SPEC-007
title: README: deliver e consegna in revisione disponibili
status: done
owner: andrea/claude@mac
claimed_at: 2026-12-06T08:25Z
branch: task/T-007-03-readme-deliver-e-consegna-in-revisione-d
depends_on: 
created_at: 2026-12-06T08:25Z
approved_commit: 133e1f0ccf9fc2d68e351c41b3c223f8a160aeb1
---

# T-007-03 — README: deliver e consegna in revisione disponibili

## Obiettivo
Il README descrive come disponibile la consegna con `deliver` (T-000-03, integrato) e lascia *in arrivo* solo i giri di revisione (T-000-04).

## File toccati
- `README.md`

## Criteri di accettazione
- [ ] AC-1: Caso 3 e tabella della postazione descrivono `deliver T-… <SHA> <owner> "nota"` (stato *in revisione*, slot liberato, ripetibile) come disponibile, con i comandi esatti di `task.sh`.
- [ ] AC-2: Restano *in arrivo* i giri di revisione con referto per criterio, lo stato *da correggere* dopo un verdetto negativo e l'escalation (T-000-04), senza altre affermazioni false.

## Note
RF-1. Nato dopo l'integrazione di T-000-03, avvenuta durante la scrittura delle note di release (T-007-02).

## Log
- 2026-12-06T08:25Z — andrea/claude@mac — claim (era todo)
- 2026-12-06T08:28Z — andrea/revisore@cloud — review approve 133e1f0ccf9fc2d68e351c41b3c223f8a160aeb1 — AC-1: caso 3 e tabella descrivono deliver come disponibile con la sintassi di cmd_deliver (deliver T-… <SHA completo> <owner> "nota", dal ramo base: require_base); _deliver_apply convalida owner della prenotazione e SHA = punta pubblicata, porta in-review, retry con lo stesso SHA senza modifiche (TRANSACTION_CHANGED=0), slot liberato (require_worker_slot e board contano solo in-progress); _review_apply e _finish_agentic accettano in-review solo per delivered_commit; submit→review→finish da in-progress ancora valido. Provato in un repo locale agentico: deliver, retry 'nessuna modifica', workers.active=0, changes lascia in-review con round 1, submit e deliver di un nuovo SHA rifiutati, pause+claim+deliver del nuovo SHA ok, review dello SHA vecchio rifiutata, approve+finish ok. AC-2: T-000-04 (referto, da correggere, escalation) resta in arrivo e nessun comando imposta changes-requested. Perimetro: solo README.md. Nota non bloccante: lo SHA consegnato è in board --json e /status.json (delivered_commit), non nel testo di board né nella pagina.
- 2026-12-06T08:28Z — andrea/claude@mac — done
