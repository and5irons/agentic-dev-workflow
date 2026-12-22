---
id: T-003-05
spec: SPEC-003
title: Tempi del giro e tempo sprecato
status: done
owner: andrea/codex@mac
claimed_at: 2026-12-08T09:00Z
branch: task/T-003-05-tempi-del-giro
delivered_commit: d3e9ae3cd510a48a0c70adb91d545cb8cbebcd84
approved_commit: d3e9ae3cd510a48a0c70adb91d545cb8cbebcd84
review_round: 2
criteria_format: ids
depends_on: T-000-04,T-000-08
created_at: 2026-12-06
review_mode: report
delivery_base: ee0febccf270f40e48e5d9b64fa00c1962494257
review_report: reviews/T-003-05/round-2.json
---

# T-003-05 — Tempi del giro e tempo sprecato

## Obiettivo
A fine giro si sa quanto tempo è stato lavoro, attesa e spreco, per task e in totale.

## File toccati
- `scaffold/common/tools/task.sh`
- `tests/fixtures/retro-log/`
- `tests/test.sh`

## Criteri di accettazione
- [ ] AC-1: `task.sh retro SPEC-NNN --metrics` ricava dai log e da Git le voci di RF-5 per ogni task e in totale.
- [ ] AC-2: Tempo sprecato = giri respinti + preflight falliti + sessioni abbandonate; le attese sono riportate a parte.
- [ ] AC-3: I token compaiono dove il client li ha registrati; altrove `n/d`, mai zero o stimati.
- [ ] AC-4: Il formato è compatibile con quello di T-000-08.
- [ ] AC-5: `bash tests/test.sh` verde, nessuna regressione.

## Note
RF-5. Test su log di esempio con un giro respinto, un preflight ko e una pausa.

## Log
- 2026-12-07T14:26Z — andrea/codex@mac — claim (era todo)
- 2026-12-07T14:26Z — andrea/codex@mac — preflight ok
- 2026-12-07T14:35Z — andrea/codex@mac — deliver f516faebeee235ce9808d95b2e30ebf05c0806d1 — owner andrea/codex@mac — bash tests/test.sh su Bash 3.2: 460 ok, 0 falliti. Fixture TSV verificata, esempio con cause coerenti, coordinamento separato dal tempo attivo e totale per ciclo. Il TSV originario di T-000-08 rientra nella verifica strutturale; l'esempio corretto è in tests/fixtures/retro-log/.
- 2026-12-08T08:46Z — andrea/revisore@cloud — review approve f516faebeee235ce9808d95b2e30ebf05c0806d1 — giro 1 — revisore andrea/revisore@cloud — reviews/T-003-05/round-1.json
- 2026-12-08T09:00Z — andrea/codex@mac — suspended: Riapertura per integrare develop e sottoporre il nuovo SHA al giro 2.
- 2026-12-08T09:00Z — andrea/codex@mac — claim (era suspended)
- 2026-12-08T09:04Z — andrea/codex@mac — deliver d3e9ae3cd510a48a0c70adb91d545cb8cbebcd84 — owner andrea/codex@mac — Seconda consegna dopo merge develop. Risolti i conflitti conservando la base per corsia, la durata del preflight e le due sezioni di test. Bash 3.2: 485 ok, 0 falliti. — persona=andrea — membro=n/d — modello=n/d
- 2026-12-08T11:17Z — andrea/revisore@cloud — review approve d3e9ae3cd510a48a0c70adb91d545cb8cbebcd84 — giro 2 — revisore andrea/revisore@cloud — reviews/T-003-05/round-2.json — persona=andrea — membro=n/d — modello=n/d
- 2026-12-08T11:31Z — andrea/codex@mac — done
