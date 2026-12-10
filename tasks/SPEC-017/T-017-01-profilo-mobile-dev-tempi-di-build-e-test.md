---
id: T-017-01
spec: SPEC-017
title: Profilo mobile-dev: tempi di build e test mirati Android/Robolectric
status: done
level: base
owner: andrea/sonnet@mac
claimed_at: 2026-12-10T08:14Z
branch: task/T-017-01-profilo-mobile-dev-tempi-di-build-e-test
depends_on:
created_at: 2026-12-10T08:12Z
approved_commit: 212a2ed7379367de7e157c122c440136938d2c3c
review_mode: report
delivered_commit: 212a2ed7379367de7e157c122c440136938d2c3c
delivery_base: 79f561eb03ca241ac699079c05505a3688935219
review_round: 1
review_report: reviews/T-017-01/round-1.json
---

# T-017-01 — Profilo mobile-dev: tempi di build e test mirati Android/Robolectric

## Obiettivo
Aggiornare il profilo `mobile-dev` (Markdown e TOML Codex) con linee guida concrete per evitare timeout Gradle/Robolectric su progetti Android/KMP durante lo sviluppo.

## File toccati
- `scaffold/common/agents/mobile-dev.md`
- `scaffold/common/agents/codex/mobile-dev.toml`

## Criteri di accettazione
- [ ] AC-1: `scaffold/common/agents/mobile-dev.md` documenta il ciclo rapido Android: compilazione mirata dei test Kotlin (`compile...UnitTestKotlin`) durante edit-fix, singola esecuzione test filtrata con `--tests` e `--max-workers=2` a codice pronto, esclusione di suite pesanti/pixel-parity non richieste dagli `AC-N`, e nota sul warning innocuo di Robolectric (`Android SDK 36 requires Java 21` con `@Config(sdk = [34])` su JDK 17).
- [ ] AC-2: `scaffold/common/agents/codex/mobile-dev.toml` è rigenerato/allineato con `scaffold/common/agents/build-codex.py` e contiene le stesse indicazioni operative.
- [ ] AC-3: `bash tools/task.sh check` e `bash tests/test.sh` passano senza regressioni.

## Note
Task completamente disgiunto da `tools/task.sh`: lavorabile in parallelo a qualsiasi altro task.

## Log
- 2026-12-10T08:14Z — andrea/sonnet@mac — claim (era todo)
- 2026-12-10T08:14Z — andrea/sonnet@mac — preflight ok
- 2026-12-10T08:26Z — andrea/orchestratore@mac — deliver 212a2ed7379367de7e157c122c440136938d2c3c — owner andrea/sonnet@mac — mobile-dev.md + mobile-dev.toml (build-codex.py); task.sh check ok; tests/test.sh 654 ok 0 fail — persona=andrea — membro=n/d — modello=github-copilot/claude-sonnet-5.5
- 2026-12-10T08:29Z — andrea/sonnet@mac — review approve 212a2ed7379367de7e157c122c440136938d2c3c — giro 1 — revisore andrea/codex@mac — reviews/T-017-01/round-1.json — persona=andrea — membro=n/d — modello=github-copilot/gpt-5.3-codex
- 2026-12-10T08:29Z — andrea/sonnet@mac — done
