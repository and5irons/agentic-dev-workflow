---
id: T-044-03
spec: SPEC-044
title: Check automatico nuove release GitHub alla prima apertura CLI con cache TTL e fallback offline
status: done
owner: andrea/worker-1@mac
claimed_at: 2026-12-16T08:46Z
branch: task/T-044-03-check-automatico-nuove-release-github-al
delivered_commit: 1f3fd48270ca66e85e3e763795519b0f831f7d5f
approved_commit: 1f3fd48270ca66e85e3e763795519b0f831f7d5f
review_round: 1
criteria_format: ids
depends_on: T-044-02
covers:
level: forte
requires:
external_spec:
external_id:
walden_feature:
walden_task:
created_at: 2026-12-16T08:38Z
review_mode: report
delivery_base: 52054613b8c4ba2f861d7a1e64808a5d5bf9a4cc
model: gemini-4-neon
tokens: 2460262
review_report: reviews/T-044-03/round-1.json
review_model: gemini-4-neon
---

# T-044-03 — Check automatico nuove release GitHub alla prima apertura CLI con cache TTL e fallback offline

## Obiettivo
Introdurre il controllo automatico non bloccante di nuove release GitHub alla prima apertura da CLI (`tools/task.sh` e `tools/avvia.sh`) con cache locale TTL e degradazione silenziosa offline.

## File toccati
- `tools/task.sh`
- `scaffold/common/tools/task.sh`
- `tools/avvia.sh`
- `scaffold/common/tools/avvia.sh`
- `tests/test-cli-update-check.sh`

## Ambiente richiesto
Senza `requires:` il task chiede solo git e shell. Altrimenti una riga per capacità, con il motivo:
- `android-emulator`: es. i test strumentali girano su un AVD.

## Verifica preliminare fattibilità
Gate obbligatorio pre-implementazione: prima di scrivere codice o consumare token, il worker verifica che build e suite di test richieste dal task siano effettivamente eseguibili nell'ambiente corrente. Se manca la toolchain o un prerequisito bloccante (es. Xcode non aggiornato o SDK assente), si ferma subito e segnala il blocco senza modificare file.

## Livello del modello
- `forte`: perché serve un modello forte (es. area nuova, scelte di progetto). Scrivi `level: base` se il lavoro è
  meccanico e i criteri bastano a guidarlo: costa meno token.

## Criteri di accettazione
- [ ] AC-1: Alla prima invocazione da CLI (`task.sh` / `avvia.sh`), viene confrontata la versione locale (`tools/VERSION` / `VERSION`) con l'ultima release GitHub (`and5irons/agentic-dev-workflow`, configurabile per test tramite env) e stampato un avviso non bloccante su stderr quando esiste una release più recente.
- [ ] AC-2: Il risultato viene memorizzato in cache locale (`.git/taskflow-update-check`, TTL 24h), rispetta `TASKFLOW_NO_UPDATE_CHECK=1`, non sporca mai l'output JSON (`board --json`, `trace --json`, `validate-spec --json`) e degrada silenziosamente offline o con timeout breve.
- [ ] AC-3: `tests/test-cli-update-check.sh` verifica release nuova, release già aggiornata, cache TTL, disattivazione e fallback offline.

## Note

## Log
- 2026-12-16T08:46Z — andrea/worker-1@mac — claim (era todo)
- 2026-12-16T08:46Z — andrea/worker-1@mac — preflight ok
- 2026-12-16T08:48Z — andrea/worker-1@mac — deliver 1f3fd48270ca66e85e3e763795519b0f831f7d5f — owner andrea/worker-1@mac — Check automatico release GitHub in task.sh e avvia.sh con cache TTL 24h — persona=andrea — membro=n/d — modello=gemini-4-neon — token=2460262
- 2026-12-16T08:49Z — and5irons@andferriw2 — review approve 1f3fd48270ca66e85e3e763795519b0f831f7d5f — giro 1 — revisore andrea/reviewer@mac — reviews/T-044-03/round-1.json — persona=andrea — membro=n/d — modello=gemini-4-neon
- 2026-12-16T08:49Z — andrea/worker-1@mac — done
