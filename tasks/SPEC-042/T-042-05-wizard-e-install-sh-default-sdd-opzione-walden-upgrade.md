---
id: T-042-05
spec: SPEC-042
title: Wizard e install.sh: default SPEC_ENGINE=sdd, opzione walden/legacy e --upgrade opt-in
status: done
owner: andrea/worker-1@mac
claimed_at: 2026-12-14T21:43Z
branch: task/T-042-05-wizard-e-install-sh-default-sdd-opzione-walden-upgrade
delivered_commit: 2bbef5f122b023120631362ca4da05b3a7ef0f15
approved_commit: 2bbef5f122b023120631362ca4da05b3a7ef0f15
review_round: 1
criteria_format: ids
depends_on: T-042-01, T-042-04
level: base
requires:
estimate: 35m
external_spec:
external_id:
created_at: 2026-12-14T16:19Z
review_mode: report
delivery_base: 6d954f3bde7b695a3d01763575effaf0c163036b
review_report: reviews/T-042-05/round-1.json
---

# T-042-05 — Wizard e install.sh: default SPEC_ENGINE=sdd, opzione walden/legacy e --upgrade opt-in

## Obiettivo
Impostare `SPEC_ENGINE=sdd` (Spec-Driven nativo) come default in `init-wizard.sh` e `install.sh` per i nuovi progetti, offrire la scelta opzionale `walden` o `legacy` e mantenere `--upgrade` opt-in sui progetti esistenti.

## File toccati
- `tools/init-wizard.sh`
- `scaffold/common/tools/init-wizard.sh`
- `install.sh`
- `tests/test-sdd-wizard-install.sh` (nuovo)

## Ambiente richiesto
Solo git, bash e python3 (test con e senza stub `walden` nel `PATH`).

## Verifica preliminare fattibilità
Verificare che `bash`, `git` e `python3` siano eseguibili nell'ambiente corrente prima di modificare file.

## Livello del modello
- `base`: estensione di flag CLI e prompt del wizard seguendo il pattern consolidato di `init-wizard.sh` e `install.sh`.

## Criteri di accettazione
- [ ] AC-1: `install.sh` e `init-wizard.sh` accettano `--spec-engine sdd|walden|legacy` con default `sdd` per i nuovi progetti, scrivendo `SPEC_ENGINE=...` in `.taskflow` e copiando i template `specs/_TEMPLATE_REQUIREMENTS.md` e `specs/_TEMPLATE_DESIGN.md`.
- [ ] AC-2: Quando l'utente seleziona `walden` ma la CLI `walden` non è disponibile/compatibile, né `install.sh` né `init-wizard.sh` la installano mai automaticamente: stampano l'istruzione per piattaforma (`go install ...` se `go` è presente, altrimenti link alle release GitHub) e offrono il fallback a `sdd` o `legacy`; se `walden` è disponibile e `.walden/` manca, il wizard propone esplicitamente `walden repo init` (flag `--init-walden` per test).
- [ ] AC-3: In `install.sh --upgrade` su un progetto esistente senza `SPEC_ENGINE`, il progetto resta in modalità `legacy` (non bloccante) salvo attivazione esplicita (`--spec-engine sdd|walden` o conferma interattiva opt-in), aggiornando comunque i template SDD in `specs/`.
- [ ] AC-4: `tools/init-wizard.sh` e `scaffold/common/tools/init-wizard.sh` sono identici; `bash tests/test-sdd-wizard-install.sh` e `bash tools/task.sh check` passano.

## Note

## Log
- 2026-12-14T21:43Z — andrea/worker-1@mac — claim (era todo)
- 2026-12-14T21:43Z — andrea/worker-1@mac — preflight ok
- 2026-12-14T21:44Z — andrea/worker-1@mac — preflight ok
- 2026-12-14T22:37Z — andrea/orchestratore@mac — deliver 2bbef5f122b023120631362ca4da05b3a7ef0f15 — owner andrea/worker-1@mac — test-sdd-wizard-install.sh 91/91 e task.sh check ok — persona=andrea — membro=n/d — modello=n/d
- 2026-12-14T23:10Z — andrea/orchestratore@mac — review approve 2bbef5f122b023120631362ca4da05b3a7ef0f15 — giro 1 — revisore andrea/revisore@mac — reviews/T-042-05/round-1.json — persona=andrea — membro=n/d — modello=n/d
- 2026-12-14T23:10Z — andrea/worker-1@mac — done
