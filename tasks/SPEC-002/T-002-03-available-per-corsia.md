---
id: T-002-03
spec: SPEC-002
title: available e list per corsia
status: done
owner: andrea/claude@mac
claimed_at: 2026-12-06T02:50Z
branch: task/T-002-03-available-per-corsia
depends_on: T-002-01
created_at: 2026-12-06
approved_commit: a3fe1a4b9c8b3599da1b06d5741065839ce95a96
---

# T-002-03 — available e list per corsia

## Obiettivo
`available` mostra di default solo la corsia corrente; `--lane <nome>` e `--all` le altre.

## File toccati
- `scaffold/common/tools/task.sh`
- `tools/task.sh`
- `tests/test.sh`

## Criteri di accettazione
- [ ] Spec futura congelata: i suoi task non compaiono in `available`, compaiono con `--lane futura`
- [ ] `list` mostra la colonna corsia
- [ ] `bash tests/test.sh` verde su Linux e macOS, nessuna regressione

## Note
RF-4.

## Log
- 2026-12-06T02:50Z — andrea/claude@mac — claim (era todo)
- 2026-12-06T02:53Z — andrea/revisore@cloud — review approve a3fe1a4b9c8b3599da1b06d5741065839ce95a96 — Diff solo scaffold/common/tools/task.sh, tools/task.sh, tests/test.sh (+49/-18), task.sh identici (cmp), bash -n ok, tests/test.sh 225 ok 0 falliti. RF-4/AC-1: available di default filtra target=corrente (spec senza target -> corrente via spec_target), --lane futura mostra solo T-001-01 marcato [corsia: futura], --lane 2.0 per nome di versione, --all tutte e tre le corsie, --lane senza nome e opzione sconosciuta rifiutati; test dedicati. AC-2: list ha colonna CORSIA per spec e task, test esistenti su list (grep 'ID *stato', filtro per stato) invariati e verdi; usage aggiornato. Costrutti compatibili con Bash 3.2 (case, ${2:-}, find -maxdepth). Note non bloccanti: board 'lavorabili' include i task della corsia futura senza indicarne la corsia, mentre available li nasconde (JSON ha lanes); argomenti extra dopo --all/--lane X ignorati in silenzio; WORKFLOW.md/SKILL.md e dist/SKILL.single.md non citano --lane (da fare in T-002-06 / rebuild dist); criteri non spuntati nel file del task; macOS non provato direttamente.
- 2026-12-06T02:53Z — andrea/claude@mac — done
