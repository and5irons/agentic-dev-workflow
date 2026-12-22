---
id: T-048-16
spec: SPEC-048
title: Distribuzione install e upgrade
status: done
owner: and5irons/worker04816@andferriw2
claimed_at: 2026-12-22T11:01Z
branch: task/T-048-16-distribuzione-install-e-upgrade
delivered_commit: ecdda5da7bb87b02f1c4f0195b46e1368c3dd9e1
approved_commit: ecdda5da7bb87b02f1c4f0195b46e1368c3dd9e1
review_round: 1
criteria_format: ids
depends_on: T-048-14
covers: R6.AC3
level: forte
estimate: 40m
requires: git, python3
external_spec:
external_id:
walden_feature:
walden_task:
created_at: 2026-12-21T14:59Z
review_mode: report
delivery_base: 84ef96b3a07d6016fb63d2771a45af64277c3597
model: claude-sonnet-5.5
tokens: 383350
cache_tokens: 2924461
cost_usd: 1.5080
credits: 150.80
credit_source: estimated
usage_breakdown: worker|claude-sonnet-5.5|383350|2924461|1.5080|3|0
review_report: reviews/T-048-16/round-1.json
review_model: claude-sonnet-5.5
---

# T-048-16 — Distribuzione install e upgrade

## Obiettivo
Distribuire esplicitamente i moduli insieme a board-view in installazione e upgrade usando le regole esistenti.

## File toccati
- `install.sh`
- `tests/test-impact-install.sh`

## Ambiente richiesto
- `git`: checkout e revisioni di riferimento.
- `python3`: postazione e verifiche Taskflow.

## Verifica preliminare fattibilità
Prima di modificare file verificare spec congelata, dipendenze, checkout, policy rami, gate umani e disponibilità dell'ambiente di prova. Se manca un prerequisito obbligatorio fermarsi e segnalare il blocco.

## Livello del modello
`forte` — valutare casi limite e attendibilità delle prove per R6.AC3.

## Criteri di accettazione
- [ ] AC-1: In directory Git temporanee installare da zero e aggiornare una precedente installazione con configurazione personalizzata; confrontare moduli e scaffold, preservare dati e motore esistenti.
- [ ] AC-2: Aprire la pagina installata in mono e hub con dati legacy, SDD e Walden locale senza AI o grafi; non installare task-auto.

## Verifica
```bash
bash tests/test-impact-install.sh && bash tests/test-sdd-wizard-install.sh
```
Esito atteso: codice 0 e riscontro documentato di entrambi i criteri.

## Note
Verifica di blocco comune: T-048-21. Prima di deliver riallineare develop e ripetere le prove mirate. Registrare SHA, comandi, esiti ed eventuali limiti.

## Esito verifica (worker, SHA 5453a9ce0d225d8570cd282476ba66bef1e4af6d)
- `install.sh`: copia sempre `tools/impact_*.py` (12 moduli di `scaffold/common/tools/`) accanto a `board-view.py`, come il resto del motore; nessuna nuova chiave, VERSION e dist/ invariati (T-048-20), task-auto non incluso.
- `bash tests/test-impact-install.sh` → OK (~15 s). AC-1: installazione da zero e `--upgrade` di un'installazione precedente (senza moduli, dashboard e VERSION vecchie, `.taskflow`/`team.tsv`/dati/`probes.local` personalizzati, motore legacy): moduli e strumenti `cmp` con lo scaffold, dati e configurazione invariati, `--update` idempotente. AC-2: dashboard installata avviata davvero (`--readonly`, 127.0.0.1) su mono legacy, mono SDD + Walden locale senza CLI, hub con REPOS: home e `/impact` 200 per ogni spec, alberi invariati, nessun grafo, bytecode o `task-auto.sh`; dashboard senza moduli ancora utilizzabile (nessun pulsante, `/impact` rifiutata).
- Prova di mutazione: con `install.sh` precedente il test fallisce (39 FAIL).
- `bash tests/test-sdd-wizard-install.sh` → 91 ok, 0 falliti. Suite completa non lanciata (T-048-21).
- Limiti: `dist/SKILL.single.md` non incorpora la dashboard (invariato, come da design); i test non sono agganciati a `tests/test.sh`.

## Log
- 2026-12-22T11:01Z — and5irons/worker04816@andferriw2 — claim (era todo)
- 2026-12-22T11:01Z — and5irons/worker04816@andferriw2 — preflight ok: git python3
- 2026-12-22T11:01Z — and5irons/worker04816@andferriw2 — preflight ok: git python3
- 2026-12-22T11:07Z — and5irons/worker04816@andferriw2 — deliver 5453a9ce0d225d8570cd282476ba66bef1e4af6d — owner and5irons/worker04816@andferriw2 — install.sh distribuisce impact_*; tests/test-impact-install.sh e test-sdd-wizard-install.sh ok — persona=and5irons — membro=worker04816 — modello=claude-sonnet-5.5 — token=82839
- 2026-12-22 — riparazione metadati: delivered_commit ricalcolato (5453a9c → ecdda5d) dopo la riscrittura della storia; contenuto identico, ramo ricreato.
- 2026-12-22T14:38Z — Andrea@andferriw2 — review approve ecdda5da7bb87b02f1c4f0195b46e1368c3dd9e1 — giro 1 — revisore and5irons/reviewer04816@andferriw2 — reviews/T-048-16/round-1.json — persona=and5irons — membro=n/d — modello=claude-sonnet-5.5
- 2026-12-22T14:43Z — and5irons/worker04816@andferriw2 — done — token=300511
