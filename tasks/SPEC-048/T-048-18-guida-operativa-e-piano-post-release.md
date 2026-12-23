---
id: T-048-18
spec: SPEC-048
title: Guida operativa e piano post release
status: done
owner: andrea/worker04818@cloud
claimed_at: 2026-12-22T20:40Z
branch: task/T-048-18-guida-operativa-e-piano-post-release
delivered_commit: ba64d123460bc15819914965706b60bc31bc79f6
approved_commit: ba64d123460bc15819914965706b60bc31bc79f6
review_round: 4
criteria_format: ids
depends_on: T-048-17
covers: R7.AC1, R7.AC3
level: forte
estimate: 25m
requires: git, python3
external_spec:
external_id:
walden_feature:
walden_task:
created_at: 2026-12-21T14:59Z
review_mode: report
delivery_base: a5eee85df18cc174c2df9f7018f5f29c85baa0a0
model: claude-opus-5-6
tokens: 96487
cache_tokens: 2156043
cost_usd: 0.6797
credits: 67.97
credit_source: estimated
usage_breakdown: worker|claude-sonnet-5.5|96487|2156043|0.6797|2|0
review_report: reviews/T-048-18/round-4.json
review_model: claude-opus-5-6
authorized_review_round: 
---

# T-048-18 — Guida operativa e piano post release

## Obiettivo
Documentare utilizzo, fonti e limiti di Impact Explorer, in forma generica e indipendente da qualunque progetto osservato.

## File toccati
- `README.md`
- `docs/impact-explorer.md`

## Ambiente richiesto
- `git`: checkout e revisioni di riferimento.
- `python3`: postazione e verifiche Taskflow.

## Verifica preliminare fattibilità
Prima di modificare file verificare spec congelata, dipendenze, checkout, policy rami, gate umani e disponibilità dell'ambiente di prova. Se manca un prerequisito obbligatorio fermarsi e segnalare il blocco.

## Livello del modello
`base` — verifica meccanica su fonti e formato già definiti.

## Criteri di accettazione
- [ ] AC-1: La guida illustra ingresso, periodi, distinzione config/classi, criticità, dati mancanti ed export a uso interno, con esempio sintetico.
- [ ] AC-2: La guida descrive la consultazione in sola lettura di un progetto osservato in modo generico, con isolamento, confronto prima/dopo e limiti; nessun riferimento a progetti specifici.

## Verifica
```bash
git diff --check && test -s docs/collaudi/SPEC-048-procedura.md
```
Esito atteso: codice 0 e riscontro documentato di entrambi i criteri.

## Note
Ripercorrere la guida su una fixture e revisionare a tavolino la procedura esterna. Verifica di blocco comune: T-048-21. Prima di deliver riallineare develop e ripetere le prove mirate. Registrare SHA, comandi, esiti ed eventuali limiti.

## Log
- 2026-12-22T15:40Z — and5irons/worker04818@andferriw2 — claim (era todo)
- 2026-12-22T15:40Z — and5irons/worker04818@andferriw2 — preflight ok: git python3
- 2026-12-22T16:10Z — and5irons/worker04818@andferriw2 — deliver f58e87779d36b6ba6b164872217ad116dc69f810 — owner and5irons/worker04818@andferriw2 — Solo doc: git diff --check, link e percorsi esistenti, assenza riferimenti a progetti, task.sh check, test-doc-graphify-multirepo/impact-isolation/impact-install ok; guida provata su fixture sintetica in copia isolata read-only (confronto prima/dopo vuoto). tests/test.sh non e' stata riallineata: 609 ok/104 falliti identici su develop pulito (preesistenti, ambiente). — persona=and5irons — membro=n/d — modello=claude-sonnet-5.5 — token=67755
- 2026-12-22T16:13Z — Andrea@andferriw2 — review changes f58e87779d36b6ba6b164872217ad116dc69f810 — giro 1 — revisore revisore-indipendente/claude-sonnet-5.5 — reviews/T-048-18/round-1.json — persona=revisore-indipendente/claude-sonnet-5.5 — membro=n/d — modello=claude-sonnet-5.5
- 2026-12-22T16:13Z — Andrea@andferriw2 — risalita livello: base → forte dopo review changes dello SHA f58e87779d36b6ba6b164872217ad116dc69f810
- 2026-12-22T16:14Z — and5irons/worker04818@andferriw2 — claim (era changes-requested)
- 2026-12-22T16:18Z — and5irons/worker04818@andferriw2 — deliver 624a5a33a4b0394085726230c8f8e14fa8f727d1 — owner and5irons/worker04818@andferriw2 — Giro 2, solo doc: ritorno alla dashboard in cima, creato da script solo con JavaScript su http/https; HTML autonomo = sorgente di /impact salvato con curl (verificato: file riaperto da file:// in Chrome senza link; DOM salvato da http con link); limite aggiunto in sez. 10. Ramo allineato a develop. git diff --check, task.sh check, test-doc-graphify-multirepo/impact-install/impact-isolation ok. — persona=and5irons — membro=n/d — modello=claude-sonnet-5.5 — token=28732
- 2026-12-22T20:07Z — andrea/orchestratore@cloud — review changes 624a5a33a4b0394085726230c8f8e14fa8f727d1 — giro 2 — revisore revisore-indipendente/claude-opus-5-6 — reviews/T-048-18/round-2.json — persona=revisore-indipendente/claude-opus-5-6 — membro=n/d — modello=claude-opus-5-6
- 2026-12-22T20:07Z — andrea/orchestratore@cloud — escalation: serve una decisione umana per un nuovo giro
- 2026-12-22T20:08Z — andrea — decisione umana: autorizzato giro 3 — Andrea autorizza in chat il terzo giro (registrato da Claude): correzione della riga sulle configurazioni, solo .json
- 2026-12-22T20:08Z — andrea/worker04818@cloud — claim (era changes-requested)
- 2026-12-22T20:08Z — andrea/worker04818@cloud — preflight ok: git python3
- 2026-12-22T20:10Z — andrea/orchestratore@cloud — deliver ea3d037375a7678c89fe468f412e93263b15364b — owner andrea/worker04818@cloud — Giro 3 (autorizzato da Andrea), solo doc: configurazioni = solo .json, YAML nei limiti, 503 finche non si apre la dashboard, simbolo ? chiarito. Ramo allineato a develop. git diff --check, test-doc-graphify-multirepo, test-impact-install, test-impact-isolation ok. — persona=andrea — membro=n/d — modello=claude-opus-5-6
- 2026-12-22T20:15Z — andrea/orchestratore@cloud — review changes ea3d037375a7678c89fe468f412e93263b15364b — giro 3 — revisore revisore-indipendente/claude-opus-5-6 — reviews/T-048-18/round-3.json — persona=revisore-indipendente/claude-opus-5-6 — membro=n/d — modello=claude-opus-5-6
- 2026-12-22T20:15Z — andrea/orchestratore@cloud — escalation: serve una decisione umana per un nuovo giro
- 2026-12-22T20:40Z — andrea — decisione umana: autorizzato giro 4 — Andrea autorizza in chat i giri necessari fino alle 21:59 del 22/12, solo correzioni di testo (registrato da Claude)
- 2026-12-22T20:40Z — andrea/worker04818@cloud — claim (era changes-requested)
- 2026-12-22T20:40Z — andrea/orchestratore@cloud — deliver ba64d123460bc15819914965706b60bc31bc79f6 — owner andrea/worker04818@cloud — Giro 4, solo doc: Esc, criticita e 18 correzioni da un controllo riga per riga sul codice e in Chrome. git diff --check e test-doc-graphify-multirepo ok. Presuppone T-048-25 (lato osservato con la dashboard reale). — persona=andrea — membro=n/d — modello=claude-opus-5-6
- 2026-12-22T20:43Z — andrea/orchestratore@cloud — review approve ba64d123460bc15819914965706b60bc31bc79f6 — giro 4 — revisore revisore-indipendente/claude-opus-5-6 — reviews/T-048-18/round-4.json — persona=revisore-indipendente/claude-opus-5-6 — membro=n/d — modello=claude-opus-5-6
- 2026-12-22T20:44Z — andrea/worker04818@cloud — done
