---
id: T-014-01
spec: SPEC-014
title: Installer: hook esistenti, ramo di release, AGENTS.md e CLAUDE.md
status: done
owner: andrea/haiku@cloud
claimed_at: 2026-12-09T08:08Z
branch: task/T-014-01-installer-hook-esistenti-ramo-di-release
depends_on: 
level: base
requires:
created_at: 2026-12-09T07:57Z
approved_commit: 69091f5f36c35c231375b47b44e4a52df25068c6
review_mode: report
delivered_commit: 69091f5f36c35c231375b47b44e4a52df25068c6
delivery_base: 6590349b22d360b676ca092e9ca768dbc783ca6a
review_round: 1
review_report: reviews/T-014-01/round-1.json
---

# T-014-01 — Installer: hook esistenti, ramo di release, AGENTS.md e CLAUDE.md

## Obiettivo
L'installer non disattiva più hook esistenti, usa il ramo di release reale e tratta AGENTS.md come CLAUDE.md.

## File toccati
- `install.sh`
- `scaffold/ci/github/.github/workflows/taskflow.yml`
- `README.md`
- `tests/test.sh`

## Criteri di accettazione
- [ ] AC-1: con `core.hooksPath` già impostato su un altro percorso, `install.sh` non lo cambia, avvisa e stampa la riga da aggiungere al pre-commit esistente; `--hooks-path tools/hooks` lo forza; vuoto o già `tools/hooks` → come oggi (test).
- [ ] AC-2: `--release-branch <nome>` o il rilevamento (`origin/HEAD`, poi `main`/`master`) determinano il ramo di release nella CI installata; in un repo con `master` la CI non contiene `main` (test).
- [ ] AC-3: un `AGENTS.md` esistente riceve la sezione del flusso una sola volta (marcatore); `CLAUDE.md` si crea solo se esiste già, se la squadra usa `claude` o con `--claude-md` (test, anche reinstallazione).
- [ ] AC-4: il prompt guidato del README propone `--team kmp|godot|web|generic` accanto a `--stack`.
- [ ] AC-5: Build e test passano, nessuna regressione

## Note

## Log
- 2026-12-09T08:08Z — andrea/haiku@cloud — claim (era todo)
- 2026-12-09T08:08Z — andrea/haiku@cloud — preflight ok
- 2026-12-09T08:18Z — andrea/orchestratore@cloud — deliver 69091f5f36c35c231375b47b44e4a52df25068c6 — owner andrea/haiku@cloud — installer: hook, ramo di release, AGENTS/CLAUDE.md, 540 verdi — persona=andrea — membro=n/d — modello=haiku
- 2026-12-09T08:23Z — andrea/orchestratore@cloud — review approve 69091f5f36c35c231375b47b44e4a52df25068c6 — giro 1 — revisore andrea/revisore@cloud — reviews/T-014-01/round-1.json — persona=andrea — membro=n/d — modello=sonnet
- 2026-12-09T08:26Z — andrea/orchestratore@cloud — done
