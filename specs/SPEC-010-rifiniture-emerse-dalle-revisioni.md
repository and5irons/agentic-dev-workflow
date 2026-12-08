---
id: SPEC-010
title: Rifiniture emerse dalle revisioni
status: frozen
author: andrea/claude@mac
created_at: 2026-12-08T11:21Z
frozen_at: 2026-12-08T22:40Z
amends: SPEC-000
target: corrente
lane_branch:
---

# SPEC-010 — Rifiniture emerse dalle revisioni

## 1. Requisito funzionale

Le revisioni indipendenti hanno lasciato rilievi non bloccanti che nessun task copre. Questa spec li chiude.

- **RF-1 · Copie in radice.** Il repository usa gli stessi strumenti che installa: `tools/task.sh`,
  `tools/task-herdr.sh`, `tools/board-view.py`, `tools/probes/` e `AGENTIC.md` coincidono con lo scaffold, e un test
  della suite fallisce se divergono. Da qui in avanti ogni task che modifica lo scaffold aggiorna anche la copia.
- **RF-2 · Suite unica e stabile.** `tests/test.sh` esegue anche `tests/test-herdr.sh` e `tests/test-block-checks.sh`;
  il test "al timeout si fermano anche i processi lanciati dalla sonda" non dipende da processi di altre suite
  (cerca solo i processi del proprio gruppo o un marcatore unico).
- **RF-3 · Livello anche al claim.** In modalità agentica con `team.tsv` confermato, `claim` di un task `forte`
  rifiuta l'identità corrente se la sua persona non ha nella squadra un membro `forte` con le capacità richieste;
  un messaggio dice chi può farlo (`who-can`).
- **RF-4 · Input sicuri.** Il testo libero che finisce nel log (motivi di `pause`, `review`, `authorize-review`,
  `--skip-preflight`, note di `deliver`) non può spezzare il file del task: a capo e caratteri di controllo diventano
  spazi. `check` non espande `*` né altri glob in `requires`. A squadra confermata, `check` rifiuta il segnaposto
  `tu@macchina`.
- **RF-5 · Progetti nuovi.** La guida agentica non rimanda a `docs/decisioni.md` e `docs/retrospettive/` se non
  esistono, oppure l'installer li crea vuoti con una riga di spiegazione.
- **RF-6 · Finish pulito.** Se il comando di `--verify` lascia file non tracciati, `finish` li elenca nel messaggio
  di errore e non li lascia senza dirlo.

## 2. Struttura
Motore (`task.sh`), installer, guida agentica, test. Nessun cambio di formato dei dati.

## 3. Impatto sul codice
| Area / file | Nuovo / Modifica | Note |
|---|---|---|
| `scaffold/common/tools/task.sh`, `tools/task.sh` | Modifica | RF-3, RF-4, RF-6 |
| `tools/task-herdr.sh`, `tools/board-view.py`, `tools/probes/`, `AGENTIC.md` | Modifica | RF-1 |
| `tests/test.sh` | Modifica | RF-1, RF-2 e test dei RF |
| `scaffold/common/AGENTIC.md`, `install.sh` | Modifica | RF-5 |

## 4. Fuori scopo
Nuove funzioni; cambi allo schema del referto o a `team.tsv`.

## 5. Task
| Task | Titolo | Dipende da |
|---|---|---|
| T-010-01 | Copie in radice allineate e test di allineamento; suite unica e stabile | — |
| T-010-02 | Livello anche al claim | T-010-01 |
| T-010-03 | Input sicuri nel log, glob in requires, segnaposto in team.tsv | T-010-01 |
| T-010-04 | Guida per progetti nuovi e finish pulito dopo --verify | T-010-01 |
