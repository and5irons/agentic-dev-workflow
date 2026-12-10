---
id: T-015-05
spec: SPEC-015
title: Collaudo reale e guida delle tre configurazioni
status: done
owner: valerio/claude@mac
claimed_at: 2026-12-10T10:18Z
branch: task/T-015-05-collaudo-reale-e-guida-delle-tre-configu
depends_on: T-015-04
level: base
requires:
created_at: 2026-12-09T07:57Z
approved_commit: 8445ca05759b68b40e9fd68c7c962457b479442f
review_mode: report
delivered_commit: 8445ca05759b68b40e9fd68c7c962457b479442f
delivery_base: 6152d1dc18543c935c86360270e6a677fa224e05
review_round: 1
review_report: reviews/T-015-05/round-1.json
---

# T-015-05 — Collaudo reale e guida delle tre configurazioni

## Obiettivo
Le due configurazioni nuove sono collaudate su repository reali e documentate.

## File toccati
- `README.md`
- `scaffold/common/AGENTIC.md`
- `AGENTIC.md`
- `scaffold/common/WORKFLOW.md`
- `WORKFLOW.md`
- `docs/collaudi/SPEC-015.md`

## Criteri di accettazione
- [ ] AC-1: collaudo su un repo GitHub di prova con `develop` protetto (solo PR approvate), `STATE_BRANCH` e `FINISH_MODE=pr`: un task dal claim alla PR unita e al `done`, con comandi e output registrati.
- [ ] AC-2: collaudo su un hub con due repo fratelli: un task per repo fino alla chiusura della spec, con comandi e output registrati.
- [ ] AC-3: la guida descrive le tre configurazioni (mono-repo, ramo protetto, hub + fratelli) con `.taskflow` d'esempio; le copie in radice coincidono con lo scaffold.
- [ ] AC-4: Build e test passano, nessuna regressione

## Note

## Log
- 2026-12-10T10:18Z — valerio/claude@mac — claim (era todo)
- 2026-12-10T10:19Z — valerio/claude@mac — preflight ok
- 2026-12-10T11:13Z — valerio/claude@mac — deliver 8445ca05759b68b40e9fd68c7c962457b479442f — owner valerio/claude@mac — Collaudo reale AC-1 (GitHub develop protetto + STATE_BRANCH + FINISH_MODE=pr, PR #1 unita e chiusa con sync), AC-2 (hub + fratelli api/web fino a spec done), AC-3 (guida 3 configurazioni in README/WORKFLOW/AGENTIC allineate allo scaffold), AC-4 (check, test-herdr, test-ignore-branches, test-block-checks verdi; test.sh 681 ok + 13 fail preesistenti in retro da T-015-03/04, zero regressioni). — persona=valerio — membro=n/d — modello=n/d
- 2026-12-10T11:22Z — valerio/revisore@mac — review approve 8445ca05759b68b40e9fd68c7c962457b479442f — giro 1 — revisore valerio/revisore@mac — reviews/T-015-05/round-1.json — persona=valerio — membro=n/d — modello=n/d
- 2026-12-10T11:23Z — valerio/claude@mac — done
