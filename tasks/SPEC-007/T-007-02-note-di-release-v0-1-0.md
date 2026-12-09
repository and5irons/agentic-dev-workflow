---
id: T-007-02
spec: SPEC-007
title: Note di release v0.1.0
status: done
owner: andrea/claude@mac
claimed_at: 2026-12-06T08:21Z
branch: task/T-007-02-note-di-release-v0-1-0
depends_on: T-007-01
created_at: 2026-12-06T08:09Z
approved_commit: 038d91413a70685511fc7f2fa7ddf90b1b4c6581
---

# T-007-02 — Note di release v0.1.0

## Obiettivo
Le note della prima release sono pronte per la GitHub Release.

## File toccati
- `docs/release/v0.1.0.md`

## Criteri di accettazione
- [ ] AC-1: `docs/release/v0.1.0.md` elenca contenuto, funzioni *in arrivo* (coerenti con il README), installazione e aggiornamento.
- [ ] AC-2: Ogni comando citato esiste nella versione rilasciata.

## Note
RF-4. Merge su main, tag e pubblicazione restano della persona.

## Log
- 2026-12-06T08:21Z — andrea/claude@mac — claim (era todo)
- 2026-12-06T08:24Z — andrea/revisore@cloud — review changes ea205d7d8c835e37d8364d9b5ec356dd4befd365 — AC-1/RF-4 (Aggiornamento): il testo dice che vengono sostituiti gli strumenti (task.sh, sonde, pagina web, guida agentica) e che restano spec, task, .taskflow e tools/probes.local/, ma tace che install.sh --update sovrascrive anche WORKFLOW.md (put ... WORKFLOW.md always quando UPDATE=1; con la prima installazione invece un WORKFLOW.md esistente resta). Provato su un progetto di prova: una riga aggiunta a WORKFLOW.md e ad AGENTIC.md sparisce dopo --update, mentre .taskflow, spec, specs/_TEMPLATE.md e tools/probes.local/ restano. Aggiungere WORKFLOW.md (e, per completezza, l'hook pre-commit e task-herdr.sh) tra i file sostituiti e avvisare di rivedere le personalizzazioni con git diff WORKFLOW.md AGENTIC.md. Tutto il resto verificato: VERSION 0.1.0; comandi elencati presenti nel dispatch di task.sh; finish T -- file in locale committa solo quei file (provato); install.sh --local --agentic dà PUSH=0 BRANCHES=1 AGENTIC=1 (provato); MAX_WORKERS 1-3 default 2; TASKFLOW_ME/PERSON/AGENT/MACHINE; [skip ci] con SKIP_CI_META; sezioni della postazione e ATTN_CLAIM/PUBLISH/IDLE_HOURS; adopt; board-view 127.0.0.1:4790 --port --open; freeze --target, available --lane/--all, check su target e dipendenze di corsia; requires, 14 sonde incluse param/jdk e network, probes.local, preflight, --skip-preflight; task-herdr claude/codex/cursor/grok; stack generic/godot; CI GitHub/GitLab. In arrivo coerente con il README e davvero assente (nessun deliver, lane-sync, promote, who-can, level). Perimetro: solo docs/release/v0.1.0.md.
- 2026-12-06T08:28Z — andrea/revisore@cloud — review approve 038d91413a70685511fc7f2fa7ddf90b1b4c6581 — Rilievo del giro 1 risolto: Aggiornamento elenca task.sh, task-herdr.sh, board-view.py, hook pre-commit, sonde, AGENTIC.md e WORKFLOW.md come sostituiti (install.sh: put always, WORKFLOW.md always con UPDATE=1) con l'invito a git diff WORKFLOW.md AGENTIC.md; restano spec, task, template, .taskflow, probes.local (update esce prima di template e configurazione). Note risolte: installer attiva hook ed esegue check, commit/push dopo l'installazione, install-hooks per clone; jq richiesto da task-herdr.sh; [skip ci] solo per commit di metadati pubblicato da solo (SKIP_CI_META, rev-list = 0). deliver descritto come disponibile e conforme a cmd_deliver/_deliver_apply/_review_apply/_finish_agentic. In arrivo coerente voce per voce con il README di 133e1f0 (T-000-04 con la stessa frase su changes/pause/claim, T-002-02/04/05 con l'avviso su finish, T-003-04/05/06, SPEC-006); le voci in più (T-000-05..11, T-001-05) sono task todo esistenti e non contraddicono il README. Perimetro: git diff origin/develop...038d914 tocca solo docs/release/v0.1.0.md. Note non bloccanti: deliver con <SHA> invece di <SHA completo>; --agentic in --update non è necessario (AGENTIC resta in .taskflow); a capo irregolare nella prima voce di In arrivo.
- 2026-12-06T08:28Z — andrea/claude@mac — done
