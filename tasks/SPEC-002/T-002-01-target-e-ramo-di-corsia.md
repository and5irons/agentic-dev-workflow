---
id: T-002-01
spec: SPEC-002
title: Campo target, ramo di corsia al freeze, validazioni
status: done
owner: andrea/claude@mac
claimed_at: 2026-12-06T02:45Z
branch: task/T-002-01-target-e-ramo-di-corsia
depends_on: 
created_at: 2026-12-06
approved_commit: 548a39b93f9af20c9ef3eaceb654c91136205933
---

# T-002-01 — Campo target, ramo di corsia al freeze, validazioni

## Obiettivo
Le spec hanno `target`; il freeze di una spec non corrente crea `lane/SPEC-NNN-slug` da develop.

## File toccati
- `scaffold/common/tools/task.sh`
- `tools/task.sh`
- `tests/test.sh`
- `scaffold/common/specs/_TEMPLATE.md`
- `specs/_TEMPLATE.md`

## Criteri di accettazione
- [ ] Spec senza `target` trattate come `corrente` (compatibilità)
- [ ] `freeze` di una spec `futura` crea e pubblica il ramo di corsia e lo registra in `lane_branch`
- [ ] `check` rifiuta target sconosciuti, `lane_branch` mancante e dipendenze da corrente verso futura
- [ ] `bash tests/test.sh` verde su Linux e macOS, nessuna regressione

## Note
RF-1, RF-3, RF-7.

## Log
- 2026-12-06T02:45Z — andrea/claude@mac — claim (era todo)
- 2026-12-06T02:49Z — andrea/revisore@cloud — review approve 548a39b93f9af20c9ef3eaceb654c91136205933 — RF-1/RF-3/RF-7 verificati. cmp task.sh identici, bash -n ok, tests/test.sh 218 ok 0 falliti (Linux). Prove manuali in sandbox: freeze futura/2.0/v3 crea lane/SPEC-NNN-slug da develop e scrive target+lane_branch nel commit di freeze (spec ancora draft, spec_frozen_part coerente); target sconosciuto rifiutato da CLI e da file senza commit ne' modifiche; retry di transact (push develop rifiutato una volta) ok; PUSH=0 da .taskflow crea ramo solo locale; check accetta dipendenze nella stessa spec e corsia->corrente. Note non bloccanti: ramo di corsia gia' esistente sul remoto riusato senza verificare che sia antenato di develop (non testato); push del ramo fallito lascia spec frozen con lane_branch senza ramo, check non lo rileva (messaggio di recupero corretto); regex versioni esclude nomi come release-2/next; lane_branch valorizzato con target corrente non segnalato; specs/_TEMPLATE.md del repo da allineare sul ramo base dopo l'integrazione (finish rifiuta specs/ per design, comportamento compatibile nel frattempo).
- 2026-12-06T02:50Z — andrea/claude@mac — done
