---
id: T-031-01
spec: SPEC-031
title: Preset --team ios, profilo ios-dev (Claude e Codex), init-wizard e test
status: done
level: base
estimate: 15m
owner: valerio/claude@mac
branch: task/T-031-01-preset-team-ios-profilo-ios-dev-claude-e
claimed_at: 2026-12-10T15:26Z
depends_on:
created_at: 2026-12-10T16:10Z
approved_commit: 71474e1c08bb6c4cf34cac65987fc7d3f13212d8
review_mode: report
delivered_commit: 71474e1c08bb6c4cf34cac65987fc7d3f13212d8
delivery_base: 98873e9d76d97c7fa2cb00bb605afea301ccfead
review_round: 1
review_report: reviews/T-031-01/round-1.json
---

# T-031-01 — Preset --team ios, profilo ios-dev (Claude e Codex), init-wizard e test

## Obiettivo
Aggiungere il preset `--team ios` e il profilo agente `ios-dev` (Markdown Claude Code + TOML Codex) in `install.sh`,
`init-wizard.sh` e scaffold, con suite di test dedicata.

## File toccati
- `scaffold/stacks/ios/team.tsv`
- `scaffold/common/agents/ios-dev.md`
- `scaffold/common/agents/codex/ios-dev.toml`
- `install.sh`
- `tools/init-wizard.sh`
- `scaffold/common/tools/init-wizard.sh`
- `tests/test-team-ios.sh`

## Criteri di accettazione
- [ ] AC-1: `scaffold/common/agents/ios-dev.md` contiene le istruzioni dell'agente iOS (SwiftUI/UIKit, MVVM, Networking/KMP, Build/dispositivi, Accessibilità) e `scaffold/common/agents/codex/ios-dev.toml` coincide con l'output di `python3 scaffold/common/agents/build-codex.py`.
- [ ] AC-2: `install.sh --team ios` (e `--team ios --client claude`) genera `team.tsv` da confermare da `scaffold/stacks/ios/team.tsv` e copia `.claude/agents/ios-dev.md` e `.codex/agents/ios-dev.toml`; confermato `team.tsv`, `task.sh check` passa.
- [ ] AC-3: `tools/init-wizard.sh` e `scaffold/common/tools/init-wizard.sh` sono identici e includono il preset `ios`; `bash tests/test-team-ios.sh`, `bash tests/test-init-wizard.sh` e `bash tools/task.sh check` passano.

## Note
Test isolati in `tests/test-team-ios.sh`.

## Log
- 2026-12-10T15:26Z — valerio/claude@mac — claim (era todo)
- 2026-12-10T15:26Z — valerio/claude@mac — preflight ok
- 2026-12-10T15:33Z — valerio/claude@mac — deliver 71474e1c08bb6c4cf34cac65987fc7d3f13212d8 — owner valerio/claude@mac — Aggiunto preset --team ios (scaffold/stacks/ios/team.tsv), profilo ios-dev (Markdown Claude Code + TOML Codex generato da build-codex.py), supporto in install.sh e init-wizard.sh, suite tests/test-team-ios.sh (19/19 ok), test-init-wizard.sh e task.sh check verdi. — persona=valerio — membro=n/d — modello=n/d
- 2026-12-10T15:33Z — valerio/revisore@mac — review approve 71474e1c08bb6c4cf34cac65987fc7d3f13212d8 — giro 1 — revisore valerio/revisore@mac — reviews/T-031-01/round-1.json — persona=valerio — membro=n/d — modello=n/d
- 2026-12-10T15:33Z — valerio/claude@mac — done
