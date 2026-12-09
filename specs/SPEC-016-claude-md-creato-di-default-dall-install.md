---
id: SPEC-016
title: CLAUDE.md creato di default dall'installer
status: draft
author: andrea/claude@cloud
created_at: 2026-12-09T08:26Z
frozen_at:
amends: SPEC-014
target: corrente
lane_branch:
---

# SPEC-016 — CLAUDE.md creato di default dall'installer

Origine: revisione di T-014-01. L'AC-3 di SPEC-014 (RF-5) fa creare `CLAUDE.md` solo con squadra `claude` o
`--claude-md`. Claude Code legge `CLAUDE.md` e non `AGENTS.md`: chi installa senza `--team` e usa Claude Code non
riceve più le istruzioni del flusso. Questo contraddice il principio di SPEC-014 ("il default non cambia").

## 1. Requisito funzionale

- **RF-1 · Default invariato.** `install.sh` crea `CLAUDE.md` (o ne aggiunge la sezione) come prima di SPEC-014, in
  ogni installazione, con o senza `--team`.
- **RF-2 · Opt-out esplicito.** `--no-claude-md` salta la creazione di `CLAUDE.md` per chi non usa Claude Code;
  `AGENTS.md` continua a ricevere la sezione una sola volta. Se `CLAUDE.md` esiste già, la sezione si aggiunge una
  sola volta anche con `--no-claude-md`? No: con `--no-claude-md` un `CLAUDE.md` esistente non viene toccato.
- **RF-3 · Hook.** `task.sh install-hooks` non sovrascrive un `core.hooksPath` già impostato altrove: avvisa e
  stampa la riga da aggiungere al pre-commit esistente, come `install.sh`; `--force` lo forza.

## 2. Struttura
`install.sh`, `task.sh` (comando `install-hooks`), README.

## 3. Impatto sul codice
| Area / file | Nuovo / Modifica | Note |
|---|---|---|
| `install.sh` | Modifica | CLAUDE.md di default, `--no-claude-md` |
| `scaffold/common/tools/task.sh`, `tools/task.sh` | Modifica | `install-hooks` rispetta `core.hooksPath` |
| `README.md` | Modifica | opzioni |
| `tests/test.sh` | Modifica | default, opt-out, hook |

## 4. Fuori scopo
Altre modifiche ai default dell'installer.

## 5. Task
| Task | Titolo | Dipende da |
|---|---|---|
| T-016-01 | CLAUDE.md di default, --no-claude-md e install-hooks che rispetta hooksPath | T-014-02 |
