---
id: T-000-03
spec: SPEC-000
title: Consegna ripetibile con deliver
status: done
owner: andrea/codex@mac
claimed_at: 2026-12-06T08:04Z
branch: task/T-000-03-consegna-deliver
depends_on: T-000-02
created_at: 2026-12-04
approved_commit: 78e838b275c34309421ec5c4c2e75008cd1b867a
---

# T-000-03 — Consegna ripetibile con deliver

## Obiettivo
Registrare la consegna di un commit preciso e rilasciare lo slot di scrittura.

## File toccati
- `scaffold/common/tools/task.sh`
- `tests/test.sh`

## Criteri di accettazione
- [ ] Il worker consegna da un checkout pulito. L'orchestratore usa deliver per convalidare l'owner e lo SHA, registrare in-review e liberare lo slot.
- [ ] In locale il commit è leggibile dal Git condiviso. In remoto un secondo clone recupera lo SHA registrato.
- [ ] Ripetere la stessa consegna non apre un nuovo giro. Un’interruzione dopo il push lascia metadati leggibili e il retry completa la transizione.

## Note
RF-2, RF-3. Valutare submit come alias di compatibilità con il comando precedente.

## Log
- 2026-12-06T08:04Z — andrea/codex@mac — claim (era todo)
- 2026-12-06T08:13Z — andrea/revisore@cloud — review changes affa357bd1e0d16ed6775bfed63c866b7cad7807 — Criterio 1 non dimostrato: dopo deliver il task in-review non è più revisionabile né integrabile (review: 'non è in-progress'; finish/_assert_mine: 'non è in-progress (stato: in-review)'), verificato in un repo locale agentico con submit+deliver; il flusso spec in-review -> SHA approvato -> done resta senza uscita salvo pause. Estendere _review_apply (in-review con delivered_commit = SHA) e _finish_agentic/_assert_mine allo stato in-review, con test end-to-end deliver->review->finish. Il resto è ok: owner/SHA/base/checkout sporco rifiutati, slot liberato (board 0/2, claim successivi riusciti), retry idempotente senza commit, test.sh 325 ok, bash -n ok
- 2026-12-06T08:22Z — andrea/revisore@cloud — review approve 78e838b275c34309421ec5c4c2e75008cd1b867a — Rilievo bloccante risolto: review accetta in-review solo con delivered_commit = SHA (SHA diverso rifiutato), resta valido da in-progress; finish accetta in-review solo con approved_commit = delivered_commit e punta invariata (ramo mosso o non-owner rifiutati); self-review rifiutata; e2e claim->worktree->submit->deliver->review->finish provato a mano in locale e coperto dai test locale e remoto. Deliver ripetuto: 'nessuna modifica, gia registrata', nessun commit. Pause da in-review coerente con la tabella (attesa di revisione -> suspended), giro conservato, claim azzera delivered_commit. Merge develop integro: preflight/usage/dispatch presenti con deliver, merge-tree pulito, diff solo task.sh+test.sh. bash -n ok, test.sh 354 ok 0 falliti (develop 321). Note: review changes da in-review lascia in-review (changes-requested e ripresa sono di T-000-04); test xcode-select fuori tema ma innocuo.
- 2026-12-06T08:24Z — andrea/codex@mac — done
