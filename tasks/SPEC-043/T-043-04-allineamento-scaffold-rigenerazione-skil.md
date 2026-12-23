---
id: T-043-04
spec: SPEC-043
title: Allineamento scaffold, rigenerazione SKILL.single.md, suite completa e preparazione 0.7.1
status: done
owner: andrea/worker-1@mac
claimed_at: 2026-12-16T08:08Z
branch: task/T-043-04-allineamento-scaffold-rigenerazione-skil
delivered_commit: 3d57b5d47f97a5903d4b759e48d1786cd39b7459
approved_commit: 3d57b5d47f97a5903d4b759e48d1786cd39b7459
review_round: 1
criteria_format: ids
depends_on: T-043-03
covers:
level: forte
requires:
external_spec:
external_id:
walden_feature:
walden_task:
created_at: 2026-12-16T07:53Z
review_mode: report
delivery_base: 07020467db2a6048da7905bc68180b1746e53695
review_report: reviews/T-043-04/round-1.json
---

# T-043-04 — Allineamento scaffold, rigenerazione SKILL.single.md, suite completa e preparazione 0.7.1

## Obiettivo
Verificare l'allineamento tra radice e `scaffold/common/`, rigenerare `dist/SKILL.single.md`, eseguire la suite completa di test e preparare i metadati della release `0.7.1` (`VERSION`, `tools/VERSION`, `CHANGELOG.md`).

## File toccati
- `VERSION`
- `tools/VERSION`
- `scaffold/common/tools/VERSION`
- `CHANGELOG.md`
- `dist/SKILL.single.md`

## Ambiente richiesto
Senza `requires:` il task chiede solo git e shell. Altrimenti una riga per capacità, con il motivo:
- `android-emulator`: es. i test strumentali girano su un AVD.

## Verifica preliminare fattibilità
Gate obbligatorio pre-implementazione: prima di scrivere codice o consumare token, il worker verifica che build e suite di test richieste dal task siano effettivamente eseguibili nell'ambiente corrente. Se manca la toolchain o un prerequisito bloccante (es. Xcode non aggiornato o SDK assente), si ferma subito e segnala il blocco senza modificare file.

## Livello del modello
- `forte`: perché serve un modello forte (es. area nuova, scelte di progetto). Scrivi `level: base` se il lavoro è
  meccanico e i criteri bastano a guidarlo: costa meno token.

## Criteri di accettazione
- [ ] AC-1: `VERSION`, `tools/VERSION` e `scaffold/common/tools/VERSION` sono allineati a `0.7.1` e `CHANGELOG.md` documenta le novità della `0.7.1`.
- [ ] AC-2: `dist/SKILL.single.md` è rigenerato con `python3 tools/build-single.py` e allineato allo scaffold.
- [ ] AC-3: `bash tools/task.sh check` e l'intera suite di test (`tests/test.sh` e tutti i `tests/test-*.sh`) passano senza errori.

## Note

## Log
- 2026-12-16T08:08Z — andrea/worker-1@mac — claim (era todo)
- 2026-12-16T08:08Z — andrea/worker-1@mac — preflight ok
- 2026-12-16T08:21Z — andrea/worker-1@mac — deliver 3d57b5d47f97a5903d4b759e48d1786cd39b7459 — owner andrea/worker-1@mac — Autonomia post-claim, allineamento scaffold, dist/SKILL.single.md e preparazione 0.7.1 — persona=andrea — membro=n/d — modello=n/d
- 2026-12-16T08:21Z — and5irons@andferriw2 — review approve 3d57b5d47f97a5903d4b759e48d1786cd39b7459 — giro 1 — revisore andrea/reviewer@mac — reviews/T-043-04/round-1.json — persona=andrea — membro=n/d — modello=n/d
- 2026-12-16T08:21Z — andrea/worker-1@mac — done
