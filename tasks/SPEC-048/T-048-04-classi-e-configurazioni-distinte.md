---
id: T-048-04
spec: SPEC-048
title: Classi e configurazioni distinte
status: done
owner: and5irons/worker04804@andferriw2
claimed_at: 2026-12-21T17:15Z
branch: task/T-048-04-classi-e-configurazioni-distinte
delivered_commit: 8f57ffd4d0359d5c90ede627db59d01cd140ebb3
approved_commit: 8f57ffd4d0359d5c90ede627db59d01cd140ebb3
review_round: 4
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
delivery_base: 5d6865b730444e32767f316690293c47d9b998c1
model: gpt-6.3-astra
tokens: 393821
cache_tokens: 5780281
cost_usd: 7.5028
credits: 750.28
credit_source: estimated
usage_breakdown: review|gpt-6.3-astra|221684|2640203|3.6655|8|0;worker|gpt-6.3-astra|172137|3140078|3.8373|8|0
review_report: reviews/T-048-04/round-4.json
review_model: gpt-6.3-astra
authorized_review_round: 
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
- 2026-12-21T17:12Z — and5irons@andferriw2 — deliver 7a0e6dd6774bcf523c78191c6c649386b7b55a0f — owner and5irons/worker04804@andferriw2 — Giro 3: worker bash tests/test-impact-symbols.sh AC-1 e AC-2 OK, 192 casi simboli monetari Java, regressioni file svuotati e aggiunte inverse, cmp scaffold e git diff --check OK — persona=and5irons — membro=n/d — modello=gpt-6.3-astra — token=39351
- 2026-12-21T17:14Z — and5irons@andferriw2 — review changes 7a0e6dd6774bcf523c78191c6c649386b7b55a0f — giro 3 — revisore and5irons/reviewer04804r3@andferriw2 — reviews/T-048-04/round-3.json — persona=and5irons — membro=n/d — modello=gpt-6.3-astra — token=60147
- 2026-12-21T17:14Z — and5irons@andferriw2 — escalation: serve una decisione umana per un nuovo giro
- 2026-12-21T17:15Z — and5irons@andferriw2 — decisione umana: autorizzato giro 4 — Decisione utente: autorizzato giro 4 T-048-04 per validazione integrale identificatori e regressioni Java/Kotlin/Swift. Per il resto di SPEC-048 autorizzati fino a quattro giri per task, senza bypass dei controlli.
- 2026-12-21T17:15Z — and5irons/worker04804@andferriw2 — claim (era changes-requested)
- 2026-12-21T17:16Z — and5irons/worker04804@andferriw2 — preflight ok: git python3
- 2026-12-21T17:18Z — and5irons@andferriw2 — deliver 8f57ffd4d0359d5c90ede627db59d01cd140ebb3 — owner and5irons/worker04804@andferriw2 — Giro 4: worker bash tests/test-impact-symbols.sh AC-1 e AC-2 OK, regressione Swift e 8322 casi Unicode supplementari, cmp scaffold e git diff --check OK — persona=and5irons — membro=n/d — modello=gpt-6.3-astra — token=34207
- 2026-12-21T17:20Z — and5irons@andferriw2 — review approve 8f57ffd4d0359d5c90ede627db59d01cd140ebb3 — giro 4 — revisore and5irons/reviewer04804r4@andferriw2 — reviews/T-048-04/round-4.json — persona=and5irons — membro=n/d — modello=gpt-6.3-astra — token=56417
- 2026-12-21T17:21Z — and5irons/worker04804@andferriw2 — done
