---
id: T-048-04
spec: SPEC-048
title: Classi e configurazioni distinte
status: in-progress
owner: and5irons/worker04804@andferriw2
claimed_at: 2026-12-21T16:41Z
branch: task/T-048-04-classi-e-configurazioni-distinte
delivered_commit:
approved_commit: 
review_round:
criteria_format: ids
depends_on: T-048-03
covers: R3.AC2
level: forte
estimate: 70m
requires: git, python3
external_spec:
external_id:
walden_feature:
walden_task:
created_at: 2026-12-21T14:58Z
---

# T-048-04 — Classi e configurazioni distinte

## Obiettivo
Classificare simboli prima/dopo e configurazioni senza dedurre classi dal numero di file.

## File toccati
- `tools/impact_symbols.py`
- `scaffold/common/tools/impact_symbols.py`
- `tests/test-impact-symbols.sh`

## Ambiente richiesto
- `git`: checkout e revisioni di riferimento.
- `python3`: postazione e verifiche Taskflow.

## Verifica preliminare fattibilità
Prima di modificare file verificare spec congelata, dipendenze, checkout, policy rami, gate umani e disponibilità dell'ambiente di prova. Se manca un prerequisito obbligatorio fermarsi e segnalare il blocco.

## Livello del modello
`forte` — valutare casi limite e attendibilità delle prove per R3.AC2.

## Criteri di accettazione
- [ ] AC-1: Su fixture Python, Kotlin, Swift e Java con più dichiarazioni distinguere classi nuove, cambiate, invariate ed eliminate, gestendo rinomina e omonimia.
- [ ] AC-2: Configurazioni JSON conteggiate separatamente una volta per path e repo, mai valori; costrutti non supportati riportano limite e non zero.

## Verifica
```bash
bash tests/test-impact-symbols.sh && cmp tools/impact_symbols.py scaffold/common/tools/impact_symbols.py
```
Esito atteso: codice 0 e riscontro documentato di entrambi i criteri.

## Note
Scrivere la prova dedicata su fixture sintetiche e mantenere identiche le due copie. Verifica di blocco comune: T-048-21. Prima di deliver riallineare develop e ripetere le prove mirate. Registrare SHA, comandi, esiti ed eventuali limiti.

## Log
- 2026-12-21T16:41Z — and5irons/worker04804@andferriw2 — claim (era todo)
- 2026-12-21T16:41Z — and5irons/worker04804@andferriw2 — preflight ok: git python3
