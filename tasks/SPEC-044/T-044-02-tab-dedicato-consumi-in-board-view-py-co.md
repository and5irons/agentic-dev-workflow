---
id: T-044-02
spec: SPEC-044
title: Tab dedicato Consumi in board-view.py con vista gerarchica Spec -> Task, modello e agente
status: done
owner: andrea/worker-1@mac
claimed_at: 2026-12-16T08:42Z
branch: task/T-044-02-tab-dedicato-consumi-in-board-view-py-co
delivered_commit: 0b0151199cba2f60d621929e0ea9bcc7a5955b02
approved_commit: 0b0151199cba2f60d621929e0ea9bcc7a5955b02
review_round: 1
criteria_format: ids
depends_on: T-044-01
covers:
level: forte
requires:
external_spec:
external_id:
walden_feature:
walden_task:
created_at: 2026-12-16T08:38Z
review_mode: report
delivery_base: eeddf5491932589415f02fe3fd8ae227f6efc589
model: gemini-4-neon
tokens: 2292113
review_report: reviews/T-044-02/round-1.json
review_model: gemini-4-neon
---

# T-044-02 — Tab dedicato Consumi in board-view.py con vista gerarchica Spec -> Task, modello e agente

## Obiettivo
Aggiungere il tab dedicato `Consumi` in `tools/board-view.py` (e `scaffold/common/tools/board-view.py`) con riepilogo per modello e per agente/macchina e vista gerarchica Spec → singoli Task.

## File toccati
- `tools/board-view.py`
- `scaffold/common/tools/board-view.py`
- `tests/test-board-consumption-tab.sh`

## Ambiente richiesto
Senza `requires:` il task chiede solo git e shell. Altrimenti una riga per capacità, con il motivo:
- `android-emulator`: es. i test strumentali girano su un AVD.

## Verifica preliminare fattibilità
Gate obbligatorio pre-implementazione: prima di scrivere codice o consumare token, il worker verifica che build e suite di test richieste dal task siano effettivamente eseguibili nell'ambiente corrente. Se manca la toolchain o un prerequisito bloccante (es. Xcode non aggiornato o SDK assente), si ferma subito e segnala il blocco senza modificare file.

## Livello del modello
- `forte`: perché serve un modello forte (es. area nuova, scelte di progetto). Scrivi `level: base` se il lavoro è
  meccanico e i criteri bastano a guidarlo: costa meno token.

## Criteri di accettazione
- [ ] AC-1: `board-view.py` espone il tab `Consumi` (`?tab=consumi`) nella navigazione a portale del progetto.
- [ ] AC-2: Il tab `Consumi` mostra il riepilogo globale (token totali, task misurati/non misurati, ripartizione per modello e per agente/macchina) e la vista gerarchica per Spec generale (es. totale spec → dettaglio singoli task con token, barra proporzionale, modello worker/revisore, agente/owner e repo).
- [ ] AC-3: I task privi di misura vengono mostrati chiaramente come `n/d` (mai come `0` fittizio), e `tests/test-board-consumption-tab.sh` + `tests/test-board-v064-ui.sh` passano senza regressioni.

## Note

## Log
- 2026-12-16T08:42Z — andrea/worker-1@mac — claim (era todo)
- 2026-12-16T08:43Z — andrea/worker-1@mac — preflight ok
- 2026-12-16T08:45Z — andrea/worker-1@mac — deliver 0b0151199cba2f60d621929e0ea9bcc7a5955b02 — owner andrea/worker-1@mac — Tab dedicato Consumi in board-view.py con gerarchia Spec -> Task — persona=andrea — membro=n/d — modello=gemini-4-neon — token=2292113
- 2026-12-16T08:46Z — and5irons@andferriw2 — review approve 0b0151199cba2f60d621929e0ea9bcc7a5955b02 — giro 1 — revisore andrea/reviewer@mac — reviews/T-044-02/round-1.json — persona=andrea — membro=n/d — modello=gemini-4-neon
- 2026-12-16T08:46Z — andrea/worker-1@mac — done
