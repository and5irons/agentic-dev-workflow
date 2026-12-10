---
id: T-017-07
spec: SPEC-017
title: Ponte post-retrospettiva verso SKILL.md e graphify --update
status: done
level: base
owner: gentili76/pi@mac
claimed_at: 2026-12-10T10:17Z
branch: task/T-017-07-ponte-post-retrospettiva-verso-skill-md
depends_on: T-013-01
created_at: 2026-12-10T08:12Z
approved_commit: 3208b84554c721608a565b95fa3e19f0312dba5d
review_mode: report
delivered_commit: 3208b84554c721608a565b95fa3e19f0312dba5d
delivery_base: 6152d1dc18543c935c86360270e6a677fa224e05
review_round: 1
review_report: reviews/T-017-07/round-1.json
---

# T-017-07 — Ponte post-retrospettiva verso SKILL.md e graphify --update

## Obiettivo
Fornire uno script autonomo `tools/retro-apply.sh` che trasforma i candidati approvati di una retrospettiva in bozze `SKILL.md` e, se `graphify` è installato, aggiorna il knowledge graph con `graphify --update`.

## File toccati
- `tools/retro-apply.sh`
- `scaffold/common/tools/retro-apply.sh`
- `tests/test-retro-apply.sh`

## Criteri di accettazione
- [ ] AC-1: `tools/retro-apply.sh <file-retrospettiva> [--skills-dir <dir>] [--dry-run]` estrae i candidati `crea` marcati come approvati nella retrospettiva e genera una bozza `SKILL.md` valida (con frontmatter `name` e `description`) per ciascuno, senza sovrascrivere file esistenti salvo `--force`.
- [ ] AC-2: Con `--graphify` (o automaticamente se `graphify-out/` esiste e il comando `graphify` è nel `PATH`), invoca `graphify --update`; se `graphify` non è installato stampa un avviso non bloccante e termina con exit 0.
- [ ] AC-3: `tools/retro-apply.sh` e `scaffold/common/tools/retro-apply.sh` sono identici; `bash tests/test-retro-apply.sh` copre generazione `SKILL.md`, `--dry-run`, assenza e mock di `graphify`; `bash tools/task.sh check` passa.

## Note
Dipende da `T-013-01` (retrospettiva automatica a chiusura spec) ed è completamente disgiunto da `tools/task.sh`.

## Log
- 2026-12-10T10:17Z — gentili76/pi@mac — claim (era todo)
- 2026-12-10T10:17Z — gentili76/pi@mac — preflight ok
- 2026-12-10T10:20Z — gentili76/pi@mac — deliver 3208b84554c721608a565b95fa3e19f0312dba5d — owner gentili76/pi@mac — Passati bash tests/test-retro-apply.sh, task.sh check, bash -n e diff --check. Graphify verificato con mock e assenza simulata; suite generale non rieseguita. — persona=gentili76 — membro=n/d — modello=n/d
- 2026-12-10T10:21Z — gentili76/pi-review@mac — review approve 3208b84554c721608a565b95fa3e19f0312dba5d — giro 1 — revisore gentili76/pi-review@mac — reviews/T-017-07/round-1.json — persona=gentili76 — membro=n/d — modello=n/d
- 2026-12-10T10:21Z — gentili76/pi@mac — done
