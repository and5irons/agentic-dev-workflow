---
id: T-001-06
spec: SPEC-001
title: Owner persona/agente@macchina e commit di metadati senza CI
status: done
owner: andrea/claude@mac
claimed_at: 2026-12-06T01:24Z
branch: task/T-001-06-owner-e-commit-metadati
depends_on: 
created_at: 2026-12-06
approved_commit: 58e629bfadd78583f64b9ee0052b81fe9a8f3aae
---

# T-001-06 — Owner persona/agente@macchina e commit di metadati senza CI

## Obiettivo
L'owner segue il formato `persona/agente@macchina` e i commit di soli metadati non fanno partire la CI.

## File toccati
- `scaffold/common/tools/task.sh`
- `tools/task.sh`
- `tests/test.sh`
- `scaffold/common/.taskflow`
- `scaffold/ci/github/.github/workflows/taskflow.yml`
- `scaffold/ci/gitlab/.gitlab-ci.yml`

## Criteri di accettazione
- [ ] `me()` compone l'owner da `TASKFLOW_PERSON`, `TASKFLOW_AGENT` e `TASKFLOW_MACHINE` (default: git user.name, vuoto, hostname breve)
- [ ] I commit di claim/freeze/suspend/review hanno `[skip ci]`; la CI dei metadati resta eseguibile a mano
- [ ] Owner nel formato vecchio ancora riconosciuto da `mine`, `pause`, `finish`
- [ ] `bash tests/test.sh` verde su Linux e macOS, nessuna regressione

## Note
RF-8. Decisione del 06/12, vedi docs/decisioni.md.

## Log
- 2026-12-06T01:24Z — andrea/claude@mac — claim (era todo)
- 2026-12-06T01:36Z — andrea/codex@mac — review changes 538aa0f57377e012d7ce464e1bf697d7ceec4688 — macOS /bin/bash 3.2.57: 141 ok, 0 falliti. Confermati owner composto, override, hostname, legacy ada su due macchine, marker solo per push isolato di freeze/claim/suspend/review, assente in push misto/finish/PUSH=0, workflow_dispatch e script identici. Rilievi: dist/SKILL.single.md:94 fuori da File toccati e tasks/SPEC-001/T-001-06-owner-e-commit-metadati.md:33-36 cambia anche le Note. La consegna modifica il task file e il finish attuale di develop (tools/task.sh:404-405) rifiuta tali diff anche dopo approvazione, riprodotto su remoto locale. tools/task.sh:45-49 interpreta ogni @ o / come formato nuovo: riprodotto con owner storico e git user.name entrambi ada@example.invalid, invisibile a mine con identità predefinita. Il rifiuto di pause per un altro owner lascia intatto il remoto, ma espone FORCE: unbound variable (tools/task.sh:202, preesistente).
- 2026-12-06T01:42Z — andrea/codex@mac — review changes 41aebf8329849a8bcff0f1ad504024da5890a491 — macOS Bash 3.2.57: bash tests/test.sh e /bin/bash tests/test.sh entrambi 141/141 con variabili identità isolate. Remoto locale: owner composto, override, hostname e legacy ada ammessa da due macchine, bea rifiutata. [skip ci] solo in push isolati di freeze/claim/suspend/review, assente in push misto effettivo, nel merge agentico e con PUSH=0. workflow_dispatch presente, script identici, nessun diff sotto tasks/. Restano due rilievi: tools/task.sh:45-49 scarta gli owner storici con @ o /. Riprodotto prenotando col vecchio script e git user.name=ada@example.invalid: il vecchio mine vede il task, il nuovo lo perde a parità di nome. dist/SKILL.single.md:94 resta modificato ed è fuori dai File toccati. Diagnostica preesistente: pause altrui rifiutato con FORCE: unbound variable (tools/task.sh:202).
- 2026-12-06T02:00Z — andrea/codex@mac — review changes 1c213ec105060e0c5ec5b37876dfc63ad1969fa2 — macOS Bash 3.2.57: bash tests/test.sh e /bin/bash tests/test.sh entrambi 144/144 con identità della suite isolate. Con il vecchio script ho creato i task di ada@example.invalid e ada/team: a parità di git user.name, mine/worktree/finish verificati da due macchine; persona con nome diverso respinta. Diff senza tasks/ e dist/, script root/scaffold identici. Rilievi: tools/task.sh:45-50 applica il recupero legacy anche a un owner appena creato nel formato moderno. Con owner ada/codex@mac, git user.name=ada/codex@mac e TASKFLOW_MACHINE=dell, mine e worktree accettano il task malgrado me() sia ada/codex@mac@dell. Inoltre il merge di prova della consegna sulla base be2518bd riproduce un conflitto in tests/test.sh:306 (blocco board di T-001-01 contro blocco identità); lo SHA attuale non è integrabile dal finish. FORCE fuori perimetro come indicato.
- 2026-12-06T02:09Z — andrea/codex@mac — review changes 58e629bfadd78583f64b9ee0052b81fe9a8f3aae — macOS Bash 3.2.57: bash tests/test.sh e /bin/bash tests/test.sh entrambi 163/163 con identità della suite isolate. In due cloni su remoto bare, git user.name=ada@example.invalid e ada/team vengono salvati per intero sui nuovi claim e riconoscono i task storici creati con il vecchio script. Rilievo ancora riproducibile: dopo un claim moderno di ada/codex@mac, nel secondo clone con TASKFLOW_MACHINE=dell e git user.name=ada/codex@mac (TASKFLOW_ME assente), mine mostra il task e worktree lo apre. tools/task.sh:38-50 restituisce il nome completo e lo accetta tramite uguaglianza esatta prima del controllo legacy. Il test tests/test.sh:414-416 prova il nome ada, senza riprodurre la collisione. Merge di prova pulito su 95f08c4: la consegna ha incorporato 021233c e rispetto alla punta mancano solo due commit di metadati. Diff di consegna e risultato del merge limitati ai sei File toccati, senza tasks/, dist/ o README.md; script root/scaffold identici.
- 2026-12-06T02:12Z — andrea — review approve 58e629bfadd78583f64b9ee0052b81fe9a8f3aae — Decisione umana al terzo giro: un git user.name con @ o / vale come identità completa; TASKFLOW_ME e user.name sono etichette, non permessi (AGENTIC.md). Rilievo di Codex accettato come limite noto.
- 2026-12-06T02:12Z — andrea/claude@mac — done
