---
id: T-048-21
spec: SPEC-048
title: Verifica di blocco prima del rilascio
status: done
owner: Andrea@andferriw2
claimed_at: 2026-12-23T14:10Z
branch:
delivered_commit:
approved_commit:
review_round:
criteria_format: ids
depends_on: T-048-01,T-048-02,T-048-03,T-048-04,T-048-05,T-048-06,T-048-07,T-048-08,T-048-09,T-048-10,T-048-11,T-048-12,T-048-13,T-048-14,T-048-15,T-048-16,T-048-17,T-048-18,T-048-19,T-048-20,T-048-22,T-048-23,T-048-24,T-048-25,T-048-26,T-048-27
covers: R7.AC2
level: forte
estimate: 60m
requires: git, python3
block_profile: impact-077
external_spec:
external_id:
walden_feature:
walden_task:
created_at: 2026-12-21T14:59Z
block_check_status: running
block_check_run: bbfee29c17b52ed6c2d11d5c49378032314710c0
block_check_key: ee9a21becc756024ba97f102408517b4affe9823
block_check_commit: 3dc9adf3858de58bf6e5b7523a122448f476b2d8
block_check_input: b1aab53a34da78ff6f41e5e03291583d0f8c545f
block_check_command: 156abffb4dc16d28851153eb02217ccaf11ddc33
block_check_environment: git-python3-bash
block_check_exit: 
---

# T-048-21 — Verifica di blocco prima del rilascio

## Obiettivo
Registrare la suite integrata obbligatoria sul codice di develop con block-check, non tramite claim ordinario.

## File toccati
Nessun file applicativo: solo registrazione automatica sul task.

## Ambiente richiesto
- `git`: checkout e revisioni di riferimento.
- `python3`: postazione e verifiche Taskflow. Bash, Git, Python 3 e prerequisiti delle suite integrate, con spazio per worktree temporanee.

## Verifica preliminare fattibilità
Prima di modificare file verificare spec congelata, dipendenze, checkout, policy rami, gate umani e disponibilità dell'ambiente di prova. Se manca un prerequisito obbligatorio fermarsi e segnalare il blocco.

## Livello del modello
`forte` — valutare casi limite e attendibilità delle prove per R7.AC2.

## Criteri di accettazione
- [ ] AC-1: Tutte le dipendenze done e prova completa con exit 0 registrata per SHA, ambiente e input correnti.
- [ ] AC-2: Prima di main lo stesso comando con --status risponde 0; altrimenti sospendere la promozione e ripetere la verifica dopo correzione.

## Verifica
```bash
bash tools/task.sh block-check T-048-21 --env git-python3-bash -- bash -ec 'for t in tests/test-impact-*.sh tests/test-board-performance.sh tests/test-board-sdd.sh tests/test-board-in-progress-specs.sh tests/test.sh; do bash "$t"; done'
```
Esito atteso: codice 0 e riscontro documentato di entrambi i criteri.

## Note
Orchestratore dal ramo base aggiornato. Per il gate aggiungere `--status` subito dopo T-048-21. Registrazione automatica tramite block-check; nessun claim, deliver o modifica manuale.

## Log
- 2026-12-23T10:55Z — andrea/worker-sonnet@mac — block-check avvio bca240af316317fb4c688bfbfeaaac2ce661dc30 — 801c75bff8137b1ab32bdeb00382bf49a177855f — impact-077 — git-python3-bash — input c0e6876d010cdfbabe4920e1d09717702e4dbea2 — bash -ec for\ t\ in\ tests/test-impact-\*.sh\ tests/test-board-performance.sh\ tests/test-board-sdd.sh\ tests/test-board-in-progress-specs.sh\ tests/test.sh\;\ do\ bash\ \"\$t\"\;\ done 
- 2026-12-23T11:13Z — andrea/worker-sonnet@mac — block-check passed bca240af316317fb4c688bfbfeaaac2ce661dc30 — 801c75bff8137b1ab32bdeb00382bf49a177855f — exit 0
- 2026-12-23T14:10Z — Andrea@andferriw2 — block-check avvio bbfee29c17b52ed6c2d11d5c49378032314710c0 — 3dc9adf3858de58bf6e5b7523a122448f476b2d8 — impact-077 — git-python3-bash — input b1aab53a34da78ff6f41e5e03291583d0f8c545f — bash -ec for\ t\ in\ tests/test-impact-\*.sh\ tests/test-board-performance.sh\ tests/test-board-sdd.sh\ tests/test-board-in-progress-specs.sh\ tests/test.sh\;\ do\ bash\ \"\$t\"\;\ done 
