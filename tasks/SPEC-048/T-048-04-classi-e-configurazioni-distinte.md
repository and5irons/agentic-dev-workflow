---
id: T-048-04
spec: SPEC-048
title: Classi e configurazioni distinte
status: in-progress
owner: and5irons/worker04804@andferriw2
claimed_at: 2026-12-21T17:09Z
branch: task/T-048-04-classi-e-configurazioni-distinte
delivered_commit: 
approved_commit: 
review_round: 2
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
review_mode: report
delivery_base: 234b41738928dc98f6e61a3b2b624cb84d14fa2d
model: gpt-6.3-astra
tokens: 203699
cache_tokens: 2607104
cost_usd: 3.8030
credits: 380.30
credit_source: estimated
usage_breakdown: review|gpt-6.3-astra|105120|1173287|1.7189|4|0;worker|gpt-6.3-astra|98579|1433817|2.0841|4|0
review_report: reviews/T-048-04/round-2.json
review_model: gpt-6.3-astra
authorized_review_round: 3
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
- 2026-12-21T16:48Z — and5irons@andferriw2 — deliver b48e9838af0ec18c163c5d349e708162fce9d118 — owner and5irons/worker04804@andferriw2 — Worker: bash tests/test-impact-symbols.sh AC-1 e AC-2 superati, copie scaffold identiche. — persona=and5irons — membro=n/d — modello=gpt-6.3-astra — token=60975
- 2026-12-21T16:50Z — and5irons@andferriw2 — review changes b48e9838af0ec18c163c5d349e708162fce9d118 — giro 1 — revisore and5irons/reviewer04804@andferriw2 — reviews/T-048-04/round-1.json — persona=and5irons — membro=n/d — modello=gpt-6.3-astra — token=45356
- 2026-12-21T16:50Z — and5irons/worker04804@andferriw2 — claim (era changes-requested)
- 2026-12-21T16:51Z — and5irons/worker04804@andferriw2 — preflight ok: git python3
- 2026-12-21T16:53Z — and5irons@andferriw2 — deliver 466516b2e5389103bbd47de17291d22694e3f099 — owner and5irons/worker04804@andferriw2 — Giro 2: worker bash tests/test-impact-symbols.sh AC-1 e AC-2 OK, cmp scaffold e git diff --check OK — persona=and5irons — membro=n/d — modello=gpt-6.3-astra — token=37604
- 2026-12-21T16:56Z — and5irons@andferriw2 — review changes 466516b2e5389103bbd47de17291d22694e3f099 — giro 2 — revisore and5irons/reviewer04804r2@andferriw2 — reviews/T-048-04/round-2.json — persona=and5irons — membro=n/d — modello=gpt-6.3-astra — token=59764
- 2026-12-21T16:56Z — and5irons@andferriw2 — escalation: serve una decisione umana per un nuovo giro
- 2026-12-21T17:08Z — and5irons@andferriw2 — decisione umana: autorizzato giro 3 — Autorizzazione esplicita utente al terzo giro: correggere gli identificatori Java troncati e le eliminazioni nei file svuotati, con test di regressione e revisione indipendente.
- 2026-12-21T17:09Z — and5irons/worker04804@andferriw2 — claim (era changes-requested)
- 2026-12-21T17:09Z — and5irons/worker04804@andferriw2 — preflight ok: git python3
