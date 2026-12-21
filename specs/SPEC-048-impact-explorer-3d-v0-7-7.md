---
id: SPEC-048
title: Impact Explorer 3D v0.7.7
status: frozen
author: and5irons/specialista@andferriw2
created_at: 2026-12-21T14:57Z
frozen_at: 2026-12-21T15:16Z
amends:
target: corrente
lane_branch:
external_spec:
external_id:
walden_feature:
spec_type: standard
base_branch: develop
merge_into: develop
spec_engine: sdd
phase_requirements: approved
phase_design: approved
phase_tasks: approved
---

# SPEC-048 — Impact Explorer 3D v0.7.7

## 1. Requisito funzionale

Dalla postazione, aprire per ogni specifica una pagina isometrica interattiva che spieghi risultato, lavoro residuo e impatto verificabile fino a classi, configurazioni e prove. Requisiti normativi e controlli: [requirements.md](SPEC-048/requirements.md).

## 2. Struttura

[Design, riferimenti Concept C e piano di verifica](SPEC-048/design.md). SDD nativo per questa spec, senza cambiare il default della factory. Integrazione standard `develop → develop`, corsia corrente. **0.7.7 è la versione di rilascio**, non una corsia parallela.

## 3. Impatto sul codice

| Area | Modifica prevista |
|---|---|
| `tools/board-view.py`, nuovi `tools/impact_*.py` e copie in `scaffold/common/tools/` | Accesso su richiesta, lettori locali, modello, scena, tabella ed export |
| `install.sh`, `tests/` | Distribuzione e verifiche isolate di installazione, upgrade e regressione |
| `README.md`, `docs/collaudi/`, note e marcatori versione, `dist/` | Istruzioni, prove e artefatti riproducibili |

## 4. Fuori scopo e gate

Nessuna scrittura dell'Explorer sui repository osservati, nessuna modifica al motore o al prototipo `tools/task-auto.sh`. Prima dello sviluppo: approvazioni umane requirements → design → tasks, poi freeze umano. Review indipendente sugli SHA; `confirm-test` se attivato. Prima del merge umano su main: T-048-21 valido. Decisione del responsabile: mantenere lo sviluppo parallelo `tools/task-auto.sh` nei sorgenti di main e nel tag v0.7.7. T-048-22 è **successivo** alla pubblicazione, non è un prerequisito per il tag. Nessuna modifica a progetto osservato.

## 5. Task

| Task | Obiettivo | Stima | Dipendenze (suffissi) |
|---|---|---:|---|
| [T-048-01](../tasks/SPEC-048/T-048-01-contratto-di-impatto-e-fonti-locali.md) | Contratto di impatto e fonti locali | 40m | — |
| [T-048-02](../tasks/SPEC-048/T-048-02-piano-storico-al-freeze.md) | Piano storico al freeze | 55m | 01 |
| [T-048-03](../tasks/SPEC-048/T-048-03-diff-git-attribuibili-per-repository.md) | Diff Git attribuibili per repository | 65m | 01 |
| [T-048-04](../tasks/SPEC-048/T-048-04-classi-e-configurazioni-distinte.md) | Classi e configurazioni distinte | 70m | 03 |
| [T-048-05](../tasks/SPEC-048/T-048-05-relazioni-e-grafi-locali-opzionali.md) | Relazioni e grafi locali opzionali | 45m | 01 |
| [T-048-06](../tasks/SPEC-048/T-048-06-evidenze-e-gate-di-chiusura.md) | Evidenze e gate di chiusura | 60m | 01 |
| [T-048-07](../tasks/SPEC-048/T-048-07-criticita-motivata-e-sintesi-pm.md) | Criticità motivata e sintesi PM | 40m | 06 |
| [T-048-08](../tasks/SPEC-048/T-048-08-confronto-e-consuntivo-verificabile.md) | Confronto e consuntivo verificabile | 50m | 02,04,05,07 |
| [T-048-09](../tasks/SPEC-048/T-048-09-pagina-e-tabella-accessibile.md) | Pagina e tabella accessibile | 45m | 08 |
| [T-048-10](../tasks/SPEC-048/T-048-10-scena-isometrica-concept-c.md) | Scena isometrica Concept C | 65m | 09 |
| [T-048-11](../tasks/SPEC-048/T-048-11-navigazione-e-dettaglio-interattivo.md) | Navigazione e dettaglio interattivo | 55m | 10 |
| [T-048-12](../tasks/SPEC-048/T-048-12-html-autonomo-interno.md) | HTML autonomo interno | 40m | 11 |
| [T-048-13](../tasks/SPEC-048/T-048-13-esportazione-png-e-stampa-pdf.md) | Esportazione PNG e stampa PDF | 40m | 12 |
| [T-048-14](../tasks/SPEC-048/T-048-14-pulsante-e-pagina-su-richiesta.md) | Pulsante e pagina su richiesta | 60m | 13 |
| [T-048-15](../tasks/SPEC-048/T-048-15-regressione-isolamento-e-sola-lettura.md) | Regressione isolamento e sola lettura | 45m | 14 |
| [T-048-16](../tasks/SPEC-048/T-048-16-distribuzione-install-e-upgrade.md) | Distribuzione install e upgrade | 40m | 14 |
| [T-048-17](../tasks/SPEC-048/T-048-17-collaudo-browser-e-confronto-visivo.md) | Collaudo browser e confronto visivo | 45m | 16 |
| [T-048-18](../tasks/SPEC-048/T-048-18-guida-operativa-e-piano-post-release.md) | Guida operativa e piano post release | 25m | 17 |
| [T-048-19](../tasks/SPEC-048/T-048-19-note-e-perimetro-release-0-7-7.md) | Note e perimetro release 0.7.7 | 20m | 18 |
| [T-048-20](../tasks/SPEC-048/T-048-20-versione-e-bundle-0-7-7.md) | Versione e bundle 0.7.7 | 15m | 19 |
| [T-048-21](../tasks/SPEC-048/T-048-21-verifica-di-blocco-prima-del-rilascio.md) | Verifica di blocco prima del rilascio | 60m | 01,02,03,04,05,06,07,08,09,10,11,12,13,14,15,16,17,18,19,20 |
