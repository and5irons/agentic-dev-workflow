---
id: T-001-02
spec: SPEC-001
title: Regole di attenzione e soglie
status: in-progress
owner: andrea/claude@mac
claimed_at: 2026-12-06T02:28Z
branch: task/T-001-02-attenzione
depends_on: T-001-01
created_at: 2026-12-06
approved_commit: 4d50d5649a63c66a81a40399d09a8aa10ee2cbed
---

# T-001-02 — Regole di attenzione e soglie

## Obiettivo
La sezione `attenzione` del board segnala i casi di RF-4 con task e motivo.

## File toccati
- `scaffold/common/tools/task.sh`
- `tools/task.sh`
- `tests/test.sh`
- `scaffold/common/.taskflow`

## Criteri di accettazione
- [ ] Un test per ogni regola di RF-4, con fixture in un remoto locale
- [ ] Soglie (ore) configurabili in `.taskflow`, con valori di default documentati
- [ ] Conflitto previsto tra rami calcolato con `git merge-tree`, senza toccare i checkout
- [ ] `bash tests/test.sh` verde su Linux e macOS, nessuna regressione

## Note
RF-4. La regola sulla corsia futura si attiva solo se SPEC-002 è presente.

## Log
- 2026-12-06T02:28Z — andrea/claude@mac — claim (era todo)
- 2026-12-06T02:34Z — andrea/revisore@cloud — review approve 4d50d5649a63c66a81a40399d09a8aa10ee2cbed — RF-4: 13 test con fixture su remoto locale (prenotazione senza commit, mai pubblicato, ramo fermo con fuso +01:00, referto superato, corsia indietro, conflitto merge-tree, checkout intatti, corsia allineata); stessi_file verificato con righe sintetiche (stati attivi, segnaposto escluso) e sul repo reale. Soglie ATTN_* da .taskflow di origin/develop, default 4/8/24 nello scaffold. merge-tree: rc 0/1 provati, fallback storico provato con git finto (rc 129). epoch() = python su 10 casi (Z, +01:00, -05:30, +0100, frazioni, bisestili, 2100). JSON valido con virgolette e backslash. Due task.sh identici, bash -n ok, tests/test.sh 187 ok 0 falliti (git 2.43, mawk). Diff solo nei 4 File toccati.
