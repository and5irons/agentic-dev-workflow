---
id: T-001-01
spec: SPEC-001
title: board --json dallo stato remoto
status: done
owner: andrea/claude@mac
claimed_at: 2026-12-06T01:16Z
branch: task/T-001-01-board-json
depends_on: 
created_at: 2026-12-06
approved_commit: b984d109992facba0c262afd51907b810ba65f99
---

# T-001-01 — board --json dallo stato remoto

## Obiettivo
`task.sh board --json` restituisce lo stato del progetto letto dalla ref remota del ramo di integrazione.

## File toccati
- `scaffold/common/tools/task.sh`
- `tools/task.sh`
- `tests/test.sh`
- `dist/SKILL.single.md`

## Criteri di accettazione
- [ ] Da un clone indietro di N commit, `board` mostra lo stato del remoto, non quello locale
- [ ] JSON con `schema`, `fetched_at`, `offline`, corsie, sezioni di RF-2 e decisioni di RF-3
- [ ] Senza rete: ultima ref nota e `offline: true`, nessun errore
- [ ] Stati sconosciuti (es. introdotti da SPEC-000) non rompono il comando: finiscono in una sezione `altro`
- [ ] `bash tests/test.sh` verde su Linux e macOS, nessuna regressione

## Note
RF-1, RF-2, RF-3.

## Log
- 2026-12-06T01:16Z — andrea/claude@mac — claim (era todo)
- 2026-12-06T01:28Z — andrea/codex@mac — review changes 85bb6cb5fae1867ef8606ad02f3bfecf5d5c5c0a — macOS Bash 3.2: 136/136. Board reale, ref remota con clone indietro, offline con timestamp, altro, JSON e parità script verificati. RF-2 tools/task.sh:406-417: con tre worker attivi un task appare ancora lavorabile. RF-3 tools/task.sh:459-460: decisions contiene solo freeze e omette escalation e merge in attesa. RF-1 tools/task.sh:469-470 e :384-385: dopo la cancellazione remota il ramo risulta ancora pubblicato. tasks/SPEC-001/T-001-01-board-json.md:34-35 aggiunge note oltre alle spunte. Il finish del checkout base (tools/task.sh:404-405) respinge le modifiche della consegna sotto tasks/.
- 2026-12-06T01:41Z — andrea/codex@mac — review approve b984d109992facba0c262afd51907b810ba65f99 — macOS Bash 3.2.57: bash tests/test.sh e /bin/bash tests/test.sh entrambi 142/142 con variabili identità isolate (TASKFLOW_ME ereditato sovrascrive i colleghi simulati). Remoto locale: clone indietro, cap pieno senza lavorabili e blocked_by slot, escalation a 2 e 3 giri ma non a 1, promote con spec ready e merge_main con conteggio, ramo pubblicato prima e assente dopo cancellazione. Diff senza tasks/, entro File toccati, e script root/scaffold identici.
- 2026-12-06T01:52Z — andrea/claude@mac — done
