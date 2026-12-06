---
id: T-003-04
spec: SPEC-003
title: Squadra per tecnologia da confermare e who-can
status: done
owner: andrea/claude@mac
claimed_at: 2026-12-06T08:33Z
branch: task/T-003-04-squadra-per-tecnologia
delivered_commit:
approved_commit: b32d30e34176c7bc17052b26cec77d89d284c3e3
review_round:
criteria_format: ids
depends_on: T-003-01
created_at: 2026-12-06
---

# T-003-04 — Squadra per tecnologia da confermare e who-can

## Obiettivo
La squadra di agenti viene scelta per la tecnologia del progetto in impostazione iniziale.

## File toccati
- `scaffold/common/team.tsv`
- `scaffold/stacks/`
- `scaffold/common/agents/`
- `install.sh`
- `scaffold/common/tools/task.sh`
- `tests/test.sh`

## Criteri di accettazione
- [ ] AC-1: `team.tsv` ha per ogni membro ruolo, profilo, client, modello, effort, skill e capacità dichiarate.
- [ ] AC-2: L'installer propone il preset dello stack (`kmp`, `godot`, `web`, `generic`) e lo scrive da confermare.
- [ ] AC-3: Finché `team.tsv` non è confermato da una persona, `check` fallisce e la modalità agentica non assegna task.
- [ ] AC-4: `task.sh who-can T-NNN-NN` elenca i membri le cui capacità coprono `requires:` del task.
- [ ] AC-5: Lo stack `kmp` include il profilo `mobile-dev` (Koin, design system atomico con preview, showcase, Kover) per Claude Code e Codex.
- [ ] AC-6: `bash tests/test.sh` verde, nessuna regressione.

## Note
RF-4. Il profilo mobile-dev parte da quello scritto in claudeskill/agents.

## Log
- 2026-12-06T08:33Z — andrea/claude@mac — claim (era todo)
- 2026-12-06T08:49Z — andrea/revisore@cloud — review approve b32d30e34176c7bc17052b26cec77d89d284c3e3 — AC-1..AC-6 verificati in worktree: bash -n ok; tests/test.sh 380 ok 0 falliti. A mano: install senza --team nessun team.tsv (agentico: suggerimento), --team godot/kmp scrive '# confermato:' vuoto ed exit 0 con check rosso; kmp installa .claude/agents e .codex/agents mobile-dev; --update --team non sovrascrive, --force si'. check rifiuta non confermato (anche spazi/CRLF), membro vuoto/ripetuto, capacita' senza sonda, riga con campi errati, colonna mancante; accetta capacita/ordine diverso, jdk21, network:host. claim agentico rifiutato finche' non confermato, poi assegna. who-can: copertura completa, requires vuoto = tutti, CRLF ok; preflight elenca chi dichiara. build-codex.py rigenera TOML identico, tomllib ok. awk solo POSIX (delete arr, tolower, gsub ERE) provato con mawk. Merge con develop pulito. AC-2 con --team opzionale accettata come lettura di RF-4, da ratificare. Note: colonna mancante -> $0 nei campi (who-can/preflight muti, check pero' rosso); who-can espande glob in requires come check; install --team maschera altri fallimenti di check; AC non spuntati nel task.
- 2026-12-06T08:49Z — andrea/claude@mac — done
