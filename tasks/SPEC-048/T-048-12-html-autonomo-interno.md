---
id: T-048-12
spec: SPEC-048
title: HTML autonomo interno
status: done
owner: and5irons/worker04812@andferriw2
claimed_at: 2026-12-22T10:09Z
branch: task/T-048-12-html-autonomo-interno
delivered_commit: 8b4a36675dd640e4508593bda4737b6b7aad2d6d
approved_commit: 8b4a36675dd640e4508593bda4737b6b7aad2d6d
review_round: 4
criteria_format: ids
depends_on: T-048-11
covers: R5.AC1
level: forte
estimate: 40m
requires: git, python3
external_spec:
external_id:
walden_feature:
walden_task:
created_at: 2026-12-21T14:59Z
review_mode: report
delivery_base: 1e725fb8971ba05541bddd61124f31dc28519c6f
model: claude-sonnet-5.5
tokens: 819900
cache_tokens: 13555637
cost_usd: 5.1276
credits: 512.76
credit_source: estimated
usage_breakdown: review|claude-sonnet-5.5|653404|8793848|3.7800|11|0;worker|claude-sonnet-5.5|166496|4761789|1.3476|4|0
review_report: reviews/T-048-12/round-4.json
review_model: claude-sonnet-5.5
authorized_review_round: 
---

# T-048-12 — HTML autonomo interno

## Obiettivo
Preparare il download HTML autonomo interno dal modello condiviso con asset e interazioni locali.

## File toccati
- `tools/impact_export.py`
- `scaffold/common/tools/impact_export.py`
- `tools/impact_controls.py`
- `scaffold/common/tools/impact_controls.py`
- `tools/impact_page.py`
- `scaffold/common/tools/impact_page.py`
- `tools/impact_scene.py`
- `scaffold/common/tools/impact_scene.py`
- `tests/test-impact-export.sh`
- `tools/impact_controls.py` e copia `scaffold/common/tools/impact_controls.py` (filtri iniziali validati, `initialState`, parametro `notice`)
- `tools/impact_page.py` e copia `scaffold/common/tools/impact_page.py` (parametro `notice` e stile dell'avviso)
- `tools/impact_scene.py` e copia `scaffold/common/tools/impact_scene.py` (riga di legenda lunga spezzata, residuo advisory T-048-10)
- `tests/test-impact-controls.sh`, `tests/test-impact-scene.sh` (asserzioni su `filters` e sulla lunghezza della legenda)

## Ambiente richiesto
- `git`: checkout e revisioni di riferimento.
- `python3`: postazione e verifiche Taskflow. Per la prova interattiva usare un browser locale e una fixture sintetica; distinguere controlli statici da runtime. Collaudo completo: T-048-17.

## Verifica preliminare fattibilità
Prima di modificare file verificare spec congelata, dipendenze, checkout, policy rami, gate umani e disponibilità dell'ambiente di prova. Se manca un prerequisito obbligatorio fermarsi e segnalare il blocco.

## Livello del modello
`forte` — valutare casi limite e attendibilità delle prove per R5.AC1.

## Criteri di accettazione
- [ ] AC-1: Il file include periodo, filtri, provenienza e avviso interno; non contiene token, path assoluti, codice sorgente, valori grezzi o azioni sul progetto.
- [ ] AC-2: Fixture con testo contenente chiusure di script resta inerte; documento senza riferimenti di rete, esplorabile localmente.

## Verifica
```bash
bash tests/test-impact-export.sh && for f in export controls scene page; do cmp tools/impact_$f.py scaffold/common/tools/impact_$f.py; done
```
Esito atteso: codice 0 e riscontro documentato di entrambi i criteri.

## Note
Scrivere la prova dedicata su fixture sintetiche e mantenere identiche le due copie. Verifica di blocco comune: T-048-21. Prima di deliver riallineare develop e ripetere le prove mirate. Registrare SHA, comandi, esiti ed eventuali limiti.

## Log
- 2026-12-22T09:06Z — and5irons/worker04812@andferriw2 — claim (era todo)
- 2026-12-22T09:06Z — and5irons/worker04812@andferriw2 — preflight ok: git python3
- 2026-12-22T09:11Z — and5irons/worker04812@andferriw2 — deliver 243d0c7bbc11df9bf06b3ac0d8e49ac6fd11a13e — owner and5irons/worker04812@andferriw2 — HTML autonomo interno: impact_export (avviso uso interno, periodo, filtri, fonti, omissione di percorsi/credenziali/URL, nessuna rete). Prove: tests/test-impact-export.sh, controls, scene, page, cmp copie scaffold (tutte ok, <10s). Controlli UI solo statici + logica node dei filtri iniziali; runtime a T-048-17. — persona=and5irons — membro=n/d — modello=claude-sonnet-5.5 — token=74414
- 2026-12-22T09:15Z — and5irons/reviewer04812@andferriw2 — review changes 243d0c7bbc11df9bf06b3ac0d8e49ac6fd11a13e — giro 1 — revisore and5irons/reviewer04812@andferriw2 — reviews/T-048-12/round-1.json — persona=and5irons — membro=n/d — modello=claude-sonnet-5.5 — token=327956
- 2026-12-22T09:15Z — and5irons/worker04812@andferriw2 — claim (era changes-requested)
- 2026-12-22T09:18Z — and5irons/worker04812@andferriw2 — deliver 6835b7a70effe034079940d77076866560138f22 — owner and5irons/worker04812@andferriw2 — Rilavorazione giro 1: omissione credenziali con (?<![A-Za-z0-9]) (GITHUB_TOKEN=, DB_PASSWORD=, OPENAI_API_KEY=), Authorization: Bearer/Basic/Token, query con &amp;/\u0026; layer validato sui piani presenti (scene.present_planes); SVG_NAMESPACE condiviso; File toccati aggiornati. Prove: test-impact-export (anche IMPACT_REQUIRE_NODE=1), controls, scene, page, cmp export/controls/scene/page con scaffold: ok. — persona=and5irons — membro=n/d — modello=claude-sonnet-5.5 — token=47010
- 2026-12-22T09:21Z — and5irons/reviewer04812@andferriw2 — review changes 6835b7a70effe034079940d77076866560138f22 — giro 2 — revisore and5irons/reviewer04812b@andferriw2 — reviews/T-048-12/round-2.json — persona=and5irons — membro=n/d — modello=claude-sonnet-5.5 — token=131620
- 2026-12-22T09:21Z — and5irons/reviewer04812@andferriw2 — escalation: serve una decisione umana per un nuovo giro
- 2026-12-22T09:22Z — and5irons@andferriw2 — decisione umana: autorizzato giro 3 — Giro 3 autorizzato: l'utente ha preapprovato fino a 4 giri di revisione per task su SPEC-048 (gate di qualita invariati); resta un solo giro dopo questo.
- 2026-12-22T09:23Z — and5irons/worker04812@andferriw2 — claim (era changes-requested)
- 2026-12-22T09:23Z — and5irons/worker04812@andferriw2 — preflight ok: git python3
- 2026-12-22T09:25Z — and5irons/worker04812@andferriw2 — deliver e993434f028b4a84a2ace0315936cbf7d1b9f3bf — owner and5irons/worker04812@andferriw2 — Rilavorazione giro 2: omissione credenziali tolleranti alle virgolette (&quot; &#x27; &#39; &#34;, letterali e JSON-escapate, valori quotati con spazi) in un solo passaggio sul documento finale; SECRET_KEY/AWS_SECRET_ACCESS_KEY; lookbehind _START e escape JSON (\n,\u003e) anche per [indirizzo omesso]. Test: forme .env/YAML/JSON con e senza virgolette (HTML e JSON), markup/JSON/script intatti, end-to-end. Prove: IMPACT_REQUIRE_NODE=1 test-impact-export, controls, scene, page, cmp export/controls/scene/page con scaffold: ok. — persona=and5irons — membro=n/d — modello=claude-sonnet-5.5 — token=43119
- 2026-12-22T09:29Z — and5irons/reviewer04812@andferriw2 — review approve e993434f028b4a84a2ace0315936cbf7d1b9f3bf — giro 3 — revisore and5irons/reviewer04812c@andferriw2 — reviews/T-048-12/round-3.json — persona=and5irons — membro=n/d — modello=claude-sonnet-5.5 — token=152461
- 2026-12-22T10:08Z — and5irons/worker04812@andferriw2 — escalation: consegna superata e budget di revisione esaurito
- 2026-12-22T10:08Z — and5irons@andferriw2 — decisione umana: autorizzato giro 4 — Giro 4 autorizzato (ultimo): l'utente ha preapprovato fino a 4 giri per task su SPEC-048. Il codice e' approvato al giro 3; il commit di pulizia (rimozione .pyc, file task ripristinato) richiede una nuova consegna da rivedere.
- 2026-12-22T10:09Z — and5irons/worker04812@andferriw2 — claim (era changes-requested)
- 2026-12-22T10:09Z — and5irons/worker04812@andferriw2 — deliver 8b4a36675dd640e4508593bda4737b6b7aad2d6d — owner and5irons/worker04812@andferriw2 — Giro 4: pulizia, rimossi .pyc e ripristinato file task sul ramo; nessuna modifica funzionale. Prove: export (IMPACT_REQUIRE_NODE=1), controls, scene, page, cmp scaffold ok. — persona=and5irons — membro=n/d — modello=claude-sonnet-5.5 — token=1953
- 2026-12-22T10:11Z — and5irons/reviewer04812@andferriw2 — review approve 8b4a36675dd640e4508593bda4737b6b7aad2d6d — giro 4 — revisore and5irons/reviewer04812@andferriw2 — reviews/T-048-12/round-4.json — persona=and5irons — membro=n/d — modello=claude-sonnet-5.5 — token=41367
- 2026-12-22T10:11Z — and5irons/worker04812@andferriw2 — done
