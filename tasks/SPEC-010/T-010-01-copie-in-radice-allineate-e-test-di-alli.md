---
id: T-010-01
spec: SPEC-010
title: Copie in radice allineate e test di allineamento; suite unica e stabile
status: done
owner: andrea/codex@mac
claimed_at: 2026-12-08T23:18Z
branch: task/T-010-01-copie-in-radice-allineate-e-test-di-alli
depends_on: 
created_at: 2026-12-08T11:21Z
approved_commit: b1c4d2467d9e00642c2c069a31e95432b4a937c6
review_mode: report
delivered_commit: b1c4d2467d9e00642c2c069a31e95432b4a937c6
delivery_base: 4693e227ab707a8e9d31120fdb276e2b40ab03ba
review_round: 1
review_report: reviews/T-010-01/round-1.json
---

# T-010-01 — Copie in radice allineate e test di allineamento; suite unica e stabile

## Obiettivo
Le copie in radice coincidono con lo scaffold e la suite unica è stabile.

## File toccati
- `tools/task.sh`
- `tools/task-herdr.sh`
- `tools/board-view.py`
- `tools/probes/`
- `AGENTIC.md`
- `tests/test.sh`

## Criteri di accettazione
- [ ] AC-1: Le copie di RF-1 sono identiche allo scaffold e un test di `tests/test.sh` fallisce se una diverge.
- [ ] AC-2: `tests/test.sh` esegue `test-herdr.sh` e `test-block-checks.sh` e fallisce se uno dei due fallisce.
- [ ] AC-3: Il test della sonda al timeout passa anche con un `sleep 37` estraneo in esecuzione (provato nel test stesso).

## Note

## Log
- 2026-12-08T23:18Z — andrea/codex@mac — claim (era todo)
- 2026-12-08T23:18Z — andrea/codex@mac — preflight ok
- 2026-12-08T23:21Z — andrea/codex@mac — deliver b1c4d2467d9e00642c2c069a31e95432b4a937c6 — owner andrea/codex@mac — Suite macOS unificata verde, inclusi Herdr e verifiche di blocco; la prova del timeout osserva solo il PID della propria sonda e verifica che un processo indipendente sopravviva. — persona=andrea — membro=n/d — modello=n/d
- 2026-12-09T05:49Z — andrea/revisore@cloud — review approve b1c4d2467d9e00642c2c069a31e95432b4a937c6 — giro 1 — revisore andrea/revisore@cloud — reviews/T-010-01/round-1.json — persona=andrea — membro=n/d — modello=n/d
- 2026-12-09T05:59Z — andrea/codex@mac — done
