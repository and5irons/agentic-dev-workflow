---
id: T-001-05
spec: SPEC-001
title: Strati facoltativi: PR/CI e Herdr
status: done
owner: andrea/codex@mac
claimed_at: 2026-12-08T09:14Z
branch: task/T-001-05-strati-facoltativi
depends_on: T-001-04
created_at: 2026-12-06
approved_commit: 262edf4c00a4b01e2b10ab5dc541e878941dea80
review_mode: report
delivered_commit: 262edf4c00a4b01e2b10ab5dc541e878941dea80
delivery_base: 1347c3bec986ed40087fa9cf66a9c145abb46633
review_round: 2
review_report: reviews/T-001-05/round-2.json
---

# T-001-05 — Strati facoltativi: PR/CI e Herdr

## Obiettivo
Con gh/glab o Herdr disponibili il board aggiunge PR, CI e stato vivo degli agenti.

## File toccati
- `scaffold/common/tools/task.sh`
- `tools/task.sh`
- `tests/test.sh`
- `scaffold/common/tools/board-view.py`
- `tools/board-view.py`

## Criteri di accettazione
- [ ] Senza gh, glab e Herdr il board è identico e lo dichiara (`layers`)
- [ ] Con gh: PR e stato CI accanto al task collegato al ramo; con glab lo stesso su GitLab
- [ ] Con Herdr: stato degli agenti di questa macchina accanto al task; mai usato per decidere lo stato del task
- [ ] `bash tests/test.sh` verde su Linux e macOS, nessuna regressione

## Note
RF-7. Test con comandi finti nel PATH.

## Log
- 2026-12-07T14:36Z — andrea/codex@mac — claim (era todo)
- 2026-12-07T14:36Z — andrea/codex@mac — preflight ok
- 2026-12-07T14:41Z — andrea/codex@mac — deliver 79bf1e8050b3d8b8c37c8511caa8c67ae52dac26 — owner andrea/codex@mac — bash tests/test.sh su macOS Bash 3.2: 459 ok, 0 falliti. Verifiche con gh, glab e Herdr simulati; GitHub interrogato sul remoto reale, nessuna PR collegata; Herdr 0.9.5 reale con stato fixture in un server isolato. Restano da verificare Linux e GitLab reale.
- 2026-12-08T08:47Z — andrea/revisore@cloud — review changes 79bf1e8050b3d8b8c37c8511caa8c67ae52dac26 — giro 1 — revisore andrea/revisore@cloud — reviews/T-001-05/round-1.json
- 2026-12-08T09:14Z — andrea/codex@mac — claim (era changes-requested)
- 2026-12-08T09:18Z — andrea/codex@mac — deliver 262edf4c00a4b01e2b10ab5dc541e878941dea80 — owner andrea/codex@mac — Seconda consegna dopo changes e merge develop. Herdr done viene mostrato come fermo nel JSON, in pagina e nel terminale. Test di regressione dedicato superato. Bash 3.2 su macOS: 485 ok, 0 falliti. — persona=andrea — membro=n/d — modello=n/d
- 2026-12-08T11:16Z — andrea/revisore@cloud — review approve 262edf4c00a4b01e2b10ab5dc541e878941dea80 — giro 2 — revisore andrea/revisore@cloud — reviews/T-001-05/round-2.json — persona=andrea — membro=n/d — modello=n/d
- 2026-12-08T11:25Z — andrea/codex@mac — done
