---
id: T-048-19
spec: SPEC-048
title: Note e perimetro release 0.7.7
status: done
owner: andrea/worker04819@cloud
claimed_at: 2026-12-22T20:44Z
branch: task/T-048-19-note-e-perimetro-release-0-7-7
delivered_commit: a944eff93de214168fa80dbd2272b64605e52d6b
approved_commit: a944eff93de214168fa80dbd2272b64605e52d6b
review_round: 1
criteria_format: ids
depends_on: T-048-18,T-048-22,T-048-23,T-048-25
covers: R7.AC1
level: base
estimate: 20m
requires: git, python3
external_spec:
external_id:
walden_feature:
walden_task:
created_at: 2026-12-21T14:59Z
review_mode: report
delivery_base: 3e30a1a6251c417d67feff60f2aa5ae2e666285f
model: claude-opus-5-6
review_report: reviews/T-048-19/round-1.json
review_model: claude-opus-5-6
---

# T-048-19 — Note e perimetro release 0.7.7

## Obiettivo
Preparare note sintetiche e dettaglio tecnico v0.7.7 rispetto alla precedente versione.

## File toccati
- `RELEASE_NOTES.md`
- `CHANGELOG.md`

## Ambiente richiesto
- `git`: checkout e revisioni di riferimento.
- `python3`: postazione e verifiche Taskflow. Tag v0.7.6 disponibile localmente.

## Verifica preliminare fattibilità
Prima di modificare file verificare spec congelata, dipendenze, checkout, policy rami, gate umani e disponibilità dell'ambiente di prova. Se manca un prerequisito obbligatorio fermarsi e segnalare il blocco.

## Livello del modello
`base` — verifica meccanica su fonti e formato già definiti.

## Criteri di accettazione
- [ ] AC-1: Note coerenti con quanto verificato: Concept C, periodi, limiti, install/upgrade, uso interno e dipendenze; non anticipare esiti post release.
- [ ] AC-2: Riconciliare il diff da v0.7.6 con i commit del prototipo, documentarlo separatamente da Impact Explorer e verificare prima del tag che il candidato v0.7.7 contenga `tools/task-auto.sh` e conservi entrambi i commit e28c9ba e 6a0197f.

## Verifica
```bash
git diff --stat v0.7.6..HEAD && grep -nF 0.7.7 RELEASE_NOTES.md CHANGELOG.md
```
Esito atteso: codice 0 e riscontro documentato di entrambi i criteri.

## Note
Verifica di blocco comune: T-048-21. Prima di deliver riallineare develop e ripetere le prove mirate. Registrare SHA, comandi, esiti ed eventuali limiti.

## Log
- 2026-12-22T20:44Z — andrea/worker04819@cloud — claim (era todo)
- 2026-12-22T20:44Z — andrea/worker04819@cloud — preflight ok: git python3
- 2026-12-22T20:44Z — andrea/orchestratore@cloud — deliver a944eff93de214168fa80dbd2272b64605e52d6b — owner andrea/worker04819@cloud — Note e changelog 0.7.7, task-auto documentato a parte. Diff riconciliato da eda8b6f (merge v0.7.6 nella storia riscritta): il tag v0.7.6 non e sul remoto e quello locale del Mac punta alla storia precente (1cdb3c4e). task-auto.sh presente; e28c9ba e 6a0197f antenati del candidato. git diff --check ok. — persona=andrea — membro=n/d — modello=claude-opus-5-6
- 2026-12-22T20:46Z — andrea/orchestratore@cloud — review approve a944eff93de214168fa80dbd2272b64605e52d6b — giro 1 — revisore revisore-indipendente/claude-opus-5-6 — reviews/T-048-19/round-1.json — persona=revisore-indipendente/claude-opus-5-6 — membro=n/d — modello=claude-opus-5-6
- 2026-12-22T20:46Z — andrea/worker04819@cloud — done
