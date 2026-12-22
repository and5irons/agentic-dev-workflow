---
id: T-042-03
spec: SPEC-042
title: Tracciabilita nativa task.sh trace, campo covers: nei task, brief e riepilogo in finish/retro
status: done
owner: andrea/worker-1@mac
claimed_at: 2026-12-14T20:58Z
branch: task/T-042-03-trace-nativo-covers-brief-e-finish-retro
delivered_commit: 3f25f552b06b05304e6972c4a4dcea825d5a0791
approved_commit: 3f25f552b06b05304e6972c4a4dcea825d5a0791
review_round: 1
criteria_format: ids
depends_on: T-042-02
level: forte
requires:
estimate: 45m
external_spec:
external_id:
created_at: 2026-12-14T16:19Z
review_mode: report
delivery_base: bedbe83fd4329a1c222a1b82c8bbc951bcbc1a9b
review_report: reviews/T-042-03/round-1.json
---

# T-042-03 — Tracciabilita nativa task.sh trace, campo covers: nei task, brief e riepilogo in finish/retro

## Obiettivo
Collegare i task atomici autonomi agli AC EARS tramite il campo `covers:`, introdurre `task.sh trace SPEC-NNN [--json|--markdown]`, arricchire `task.sh brief` con il contesto SDD e includere la matrice di copertura alla chiusura della spec (`finish` e `retro`).

## File toccati
- `tasks/_TEMPLATE.md`
- `scaffold/common/tasks/_TEMPLATE.md`
- `tools/task.sh`
- `scaffold/common/tools/task.sh`
- `tests/test-sdd-trace-brief-finish.sh` (nuovo)

## Ambiente richiesto
Solo git, bash e python3 (zero dipendenze esterne).

## Verifica preliminare fattibilità
Verificare che `bash`, `git` e `python3` siano eseguibili nell'ambiente corrente prima di modificare file.

## Livello del modello
- `forte`: matrice di tracciabilità `AC → Task → Referto`, estensione `brief` e chiusura spec senza regressioni sui flussi multi-repo/PUSH_CODE.

## Criteri di accettazione
- [ ] AC-1: `tasks/_TEMPLATE.md` e `scaffold/common/tasks/_TEMPLATE.md` includono il campo opzionale `covers:` (lista ID AC separati da virgola, es. `R1.AC1, R1.AC2`), supportato anche via `--covers "R1.AC1,..."` in `task.sh new-task`.
- [ ] AC-2: `task.sh trace SPEC-NNN [--json|--markdown]` mappa ogni `R*.AC*` di `requirements.md` ai task `T-NNN-NN` che lo dichiarano in `covers:`, al loro stato (`todo`/`in-progress`/`in-review`/`done`) e all'esito dell'ultimo referto di revisione, segnalando esplicitamente i buchi (AC non coperti da nessun task, AC riferiti da task ma inesistenti in `requirements.md`, AC non ancora verificati).
- [ ] AC-3: `task.sh brief T-NNN-NN [worker|revisore]` include automaticamente i percorsi `specs/SPEC-NNN/{requirements,design}.md` e riporta il testo EARS + `Acceptance check:` di ciascun AC elencato in `covers:`.
- [ ] AC-4: Alla chiusura dell'ultimo task di una spec SDD in `finish`, il riepilogo stampa la copertura `trace` e la bozza di retrospettiva `docs/retrospettive/SPEC-NNN.md` include la tabella/sintesi `trace`. `tools/task.sh` e `scaffold/common/tools/task.sh` sono identici; `bash tests/test-sdd-trace-brief-finish.sh` + `bash tools/task.sh check` passano.

## Note

## Log
- 2026-12-14T20:58Z — andrea/worker-1@mac — claim (era todo)
- 2026-12-14T20:58Z — andrea/worker-1@mac — preflight ok
- 2026-12-14T20:58Z — andrea/worker-1@mac — preflight ok
- 2026-12-14T21:30Z — andrea/orchestratore@mac — deliver 3f25f552b06b05304e6972c4a4dcea825d5a0791 — owner andrea/worker-1@mac — test-sdd-trace-brief-finish.sh 89/89, test-sdd-spec-phases.sh 143/143, test-retro-apply.sh e task.sh check ok — persona=andrea — membro=n/d — modello=n/d
- 2026-12-14T21:35Z — andrea/orchestratore@mac — review approve 3f25f552b06b05304e6972c4a4dcea825d5a0791 — giro 1 — revisore andrea/revisore@mac — reviews/T-042-03/round-1.json — persona=andrea — membro=n/d — modello=n/d
- 2026-12-14T21:35Z — andrea/worker-1@mac — done
