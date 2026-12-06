---
id: T-003-01
spec: SPEC-003
title: requires: nei task e validazione in check
status: done
owner: andrea/claude@mac
claimed_at: 2026-12-06T02:54Z
branch: task/T-003-01-requires-nei-task
delivered_commit:
approved_commit: 0171021ddf060c06d086b2265aa940755b6e418f
review_round:
criteria_format: ids
depends_on: 
created_at: 2026-12-06
---

# T-003-01 — requires: nei task e validazione in check

## Obiettivo
Lo specialista dichiara l'ambiente richiesto nel task e `check` lo valida contro il catalogo.

## File toccati
- `scaffold/common/tools/task.sh`
- `scaffold/common/tasks/_TEMPLATE.md`
- `scaffold/stacks/godot/tasks/_TEMPLATE.md`
- `tests/test.sh`

## Criteri di accettazione
- [ ] AC-1: Il template ha `requires:` e la sezione "Ambiente richiesto" con il motivo di ogni capacità.
- [ ] AC-2: `check` fallisce su una capacità non presente nel catalogo né in `tools/probes.local/`, indicando il task.
- [ ] AC-3: Task esistenti senza `requires:` restano validi e valgono come "solo git e shell".
- [ ] AC-4: `bash tests/test.sh` verde, nessuna regressione.

## Note
RF-1.

## Log
- 2026-12-06T02:54Z — andrea/claude@mac — claim (era todo)
- 2026-12-06T02:58Z — andrea/revisore@cloud — review approve 0171021ddf060c06d086b2265aa940755b6e418f — Worktree separata a 0171021 (Linux, bash 5.2; bash 3.2 non provato, costrutti compatibili). AC-1: template comune con requires: vuoto e sezione Ambiente richiesto con motivo per capacità; godot con requires: godot4 e motivo. AC-2: catalogo base = RF-2 (git, network:<host>, python3, node, jdk<N>, android-sdk, android-emulator, adb-device, xcode, ios-simulator, godot4, gh, glab, herdr); check in progetto installato fallisce indicando 'T-000-01: capacità sconosciuta' per kubectl, jdk, jdk17x, JDK17, network:, network:../x, ../x, x/y, git;rm; accetta virgola, spazio e virgola+spazio, jdk17/jdk8, network:host[:porta], sonde in tools/probes/ e tools/probes.local/ (anche nome:param), anche da sottocartella. AC-3: template comune e task senza requires: validi; task reali del repo passano check con lo scaffold task.sh. AC-4: bash -n ok; tests/test.sh 237 ok 0 falliti (develop 225, +12 nuovi); diff solo sui 4 File toccati; merge-tree con develop pulito. Non bloccanti: requires non quotato nel for, un glob come * viene espanso (fallisce comunque ma il messaggio mostra i nomi dei file); host di network: poco stretto (a..b, porta 99999 accettati); tools/task.sh del repo ora diverge dallo scaffold (non in File toccati, come per T-000-02) e non valida requires: sui task del repo, da riallineare in un task dedicato.
- 2026-12-06T07:41Z — andrea/claude@mac — done
