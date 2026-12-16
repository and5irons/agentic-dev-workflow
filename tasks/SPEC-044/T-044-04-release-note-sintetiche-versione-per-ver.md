---
id: T-044-04
spec: SPEC-044
title: Release note sintetiche versione per versione, allineamento scaffold e rigenerazione SKILL.single.md
status: done
owner: andrea/worker-1@mac
claimed_at: 2026-12-16T08:49Z
branch: task/T-044-04-release-note-sintetiche-versione-per-ver
delivered_commit: fa95bbb051b10bf5d5d8dd3385043c93ce124ba4
approved_commit: fa95bbb051b10bf5d5d8dd3385043c93ce124ba4
review_round: 1
criteria_format: ids
depends_on: T-044-03
covers:
level: forte
requires:
external_spec:
external_id:
walden_feature:
walden_task:
created_at: 2026-12-16T08:38Z
review_mode: report
delivery_base: 93e0216a683c1cb41692485a60361384a1ac27c3
model: gemini-4-neon
tokens: 1390936
review_report: reviews/T-044-04/round-1.json
review_model: gemini-4-neon
---

# T-044-04 — Release note sintetiche versione per versione, allineamento scaffold e rigenerazione SKILL.single.md

## Obiettivo
Creare `RELEASE_NOTES.md` con una frase chiara per ogni item migliorato versione per versione (`v0.1.0` → `v0.7.1`), allineare `scaffold/common/` e rigenerare `dist/SKILL.single.md` (senza tagliare ancora `0.7.2`).

## File toccati
- `RELEASE_NOTES.md`
- `README.md`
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
- [ ] AC-1: `RELEASE_NOTES.md` raccoglie tutte le versioni rilasciate (`v0.1.0` .. `v0.7.1`) con una sola frase sintetica per ogni item migliorato di versione in versione, ed è referenziato in `README.md`.
- [ ] AC-2: `dist/SKILL.single.md` è rigenerato con `python3 tools/build-single.py` e tutti i file in `scaffold/common/` sono allineati alla radice.
- [ ] AC-3: `bash tools/task.sh check` e tutti i test nuovi/impattati passano senza errori, lasciando `VERSION` su `0.7.1` in attesa del tuning utente prima della `0.7.2`.

## Note

## Log
- 2026-12-16T08:49Z — andrea/worker-1@mac — claim (era todo)
- 2026-12-16T08:49Z — andrea/worker-1@mac — preflight ok
- 2026-12-16T08:53Z — andrea/worker-1@mac — deliver fa95bbb051b10bf5d5d8dd3385043c93ce124ba4 — owner andrea/worker-1@mac — RELEASE_NOTES.md, pulizia header dashboard e rigenerazione SKILL.single.md — persona=andrea — membro=n/d — modello=gemini-4-neon — token=1390936
- 2026-12-16T08:53Z — and5irons@andferriw2 — review approve fa95bbb051b10bf5d5d8dd3385043c93ce124ba4 — giro 1 — revisore andrea/reviewer@mac — reviews/T-044-04/round-1.json — persona=andrea — membro=n/d — modello=gemini-4-neon
- 2026-12-16T08:53Z — andrea/worker-1@mac — done
