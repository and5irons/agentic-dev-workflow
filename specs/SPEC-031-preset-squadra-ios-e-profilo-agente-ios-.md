---
id: SPEC-031
title: Preset squadra iOS e profilo agente ios-dev
status: frozen
author: valerio/claude@mac
created_at: 2026-12-10T16:10Z
frozen_at: 2026-12-10T15:26Z
amends: SPEC-003
target: corrente
lane_branch:
spec_type: standard
base_branch: develop
merge_into: develop
---

# SPEC-031 — Preset squadra iOS e profilo agente ios-dev

## 1. Requisito funzionale

Aggiungere uno stack/preset `ios` dedicato allo sviluppo iOS nativo (Swift/SwiftUI/UIKit/MVVM, KMP opzionale,
Xcode/simulatore, accessibilità):

- **RF-1 · Profilo agente `ios-dev`.** `scaffold/common/agents/ios-dev.md` (per Claude Code) e il corrispondente
  `scaffold/common/agents/codex/ios-dev.toml` generato da `build-codex.py` definiscono le istruzioni per l'agente
  iOS (SwiftUI/UIKit in migrazione, MVVM senza sovraingegnerizzazione, networking Swift esistente e KMP opzionale
  con rigenerazione progetto via `.yml`, configurazioni target/schemi Xcode e differenze simulatore/dispositivo
  fisico/dispositivi medici, accessibilità VoiceOver/Dynamic Type/contrasto/44×44 pt).
- **RF-2 · Preset `--team ios`.** `scaffold/stacks/ios/team.tsv` propone una squadra iOS da confermare con profilo
  `ios-dev` e sonde `git, xcode, ios-simulator`. `install.sh --team ios` (anche con `--client claude`) installa
  `team.tsv`, `.claude/agents/ios-dev.md` e `.codex/agents/ios-dev.toml`.
- **RF-3 · Wizard e test.** `tools/init-wizard.sh` (e la copia in `scaffold/common/tools/init-wizard.sh`) includono
  `ios` tra i preset e lo rilevano per progetti Xcode/`.yml`/`Package.swift`. `tests/test-team-ios.sh` verifica
  installazione, `--client claude`, parità scaffold/Codex TOML e `task.sh check`.

## 2. Struttura
Nuovo preset `scaffold/stacks/ios/team.tsv`, profilo `scaffold/common/agents/ios-dev.md` +
`scaffold/common/agents/codex/ios-dev.toml`, aggiornamento di `install.sh` e `init-wizard.sh`, suite isolata
`tests/test-team-ios.sh`.

## 3. Impatto sul codice
| Area / file | Nuovo / Modifica | Note |
|---|---|---|
| `scaffold/stacks/ios/team.tsv` | Nuovo | Squadra iOS con profilo `ios-dev` |
| `scaffold/common/agents/ios-dev.md` | Nuovo | Profilo agente iOS (Claude Code) |
| `scaffold/common/agents/codex/ios-dev.toml` | Nuovo | Profilo Codex generato da `build-codex.py` |
| `install.sh` | Modifica | Supporto `--team ios` e copia profilo `ios-dev` |
| `tools/init-wizard.sh`, `scaffold/common/tools/init-wizard.sh` | Modifica | Preset `ios` e rilevamento progetti iOS |
| `tests/test-team-ios.sh` | Nuovo | Test isolati per preset e profilo iOS |

## 4. Fuori scopo
Modifiche al profilo `mobile-dev` esistente o ai preset `kmp`, `godot`, `web`, `generic`.

## 5. Task
| Task | Titolo | Livello | Dipende da |
|---|---|---|---|
| T-031-01 | Preset --team ios, profilo ios-dev (Claude e Codex), init-wizard e test | base | — |
