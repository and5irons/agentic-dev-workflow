---
id: SPEC-001
title: Postazione di stato in sola lettura
status: frozen
author: Claude
created_at: 2026-12-06
frozen_at: 2026-12-06T01:00Z
amends:
---

# SPEC-001 — Postazione di stato in sola lettura

Una postazione che mostra, a chi la apre su qualsiasi macchina, lo stato del progetto e della fattoria:
cosa è aperto, cosa si può prendere adesso, chi lavora su cosa e dove, cosa aspetta una decisione umana.
Lo stato viene **dal remoto Git**, quindi include i colleghi che lavorano da altre macchine.
Il primo progetto su cui si usa è questo stesso repository.

## 1. Requisito funzionale

- **RF-1 · Stato dal remoto.** `task.sh board --json` fa `git fetch` del ramo di integrazione e dei rami `task/*`
  e legge spec e task **dalla ref remota**, non dal checkout locale, che può essere indietro o su un altro ramo.
  Senza rete usa l'ultima ref nota e lo dichiara (`"offline": true`, ora dell'ultimo fetch).
- **RF-2 · Sezioni.** Per ogni corsia (vedi SPEC-002; senza SPEC-002 c'è la sola corsia corrente):
  **lavorabili adesso** (spec congelata, dipendenze `done`, slot libero), **in corso** (owner, macchina, agente,
  ramo, da quanto, ultimo commit pubblicato e sua ora), **in revisione** e **da correggere** (giro, SHA),
  **bloccati** (dipendenze aperte, spec in draft), **fatti** di recente.
- **RF-3 · Decisioni umane.** Elenco di ciò che aspetta una persona: spec da congelare, escalation, merge su `main`,
  promozione di una corsia futura (SPEC-002).
- **RF-4 · Attenzione.** Segnalazioni calcolate, ognuna con il task e il motivo: prenotazione senza commit da più di
  N ore; ramo prenotato mai pubblicato; referto riferito a uno SHA superato; task in corso il cui ramo è fermo da N ore;
  due task attivi che dichiarano gli stessi "File toccati"; ramo di corsia futura indietro rispetto a `develop`
  o in conflitto previsto (`git merge-tree`). Soglie in `.taskflow`.
- **RF-5 · Lavoro non collegato.** Rami remoti e PR aperte che non corrispondono a nessun task vengono elencati
  con la proposta di collegamento a un task esistente o di creazione di un task. La postazione non collega da sola:
  il collegamento è un comando esplicito (`task.sh adopt <ramo> T-NNN-NN`), che registra il ramo nel task senza
  riscriverne la storia.
- **RF-6 · Pagina locale.** `tools/board-view.py` serve una pagina in sola lettura su `127.0.0.1` (porta 4790 di
  default), che si rilegge ogni 20 secondi e accetta solo GET. Il testo dei task è mostrato come testo, mai come markup.
  Più progetti nella stessa pagina passando più cartelle. Nessun server condiviso: ognuno apre la sua.
- **RF-7 · Strati facoltativi.** Con `gh` o `glab` autenticati, la postazione aggiunge stato delle PR e della CI.
  Con Herdr raggiungibile, aggiunge lo stato vivo degli agenti di questa macchina (lavora / bloccato / fermo).
  Nessuno dei due decide lo stato di un task: aggiungono colonne. Senza di loro la postazione funziona uguale.
- **RF-8 · Identità.** L'owner ha la forma `persona/agente@macchina` (es. `andrea/claude@mac`, `andrea@dell` per il
  lavoro a mano). La postazione raggruppa per persona e per macchina. I task con owner nel formato vecchio restano leggibili.

## 2. Struttura

- `board` è un sottocomando di `task.sh`: produce JSON con versione dello schema, ora del fetch, corsie, task, decisioni,
  attenzione, lavoro non collegato. Bash + `git` + `awk`, come il resto dello script.
- `tools/board-view.py`: Python 3 con la sola libreria standard. Legge `task.sh board --json`, non rilegge i file da sé.
- Strati facoltativi isolati in funzioni (`_board_prs`, `_board_herdr`) che falliscono in silenzio dichiarandolo nel JSON.

## 3. Impatto sul codice

| Area / file | Nuovo / Modifica | Note |
|---|---|---|
| `scaffold/common/tools/task.sh`, `tools/task.sh` | Modifica | `board`, `adopt`, formato owner |
| `scaffold/common/tools/board-view.py`, `tools/board-view.py` | Nuovo | pagina locale |
| `scaffold/common/.taskflow` | Modifica | soglie di attenzione, porta |
| `install.sh` | Modifica | copia `board-view.py` |
| `tests/test.sh` | Modifica | board su due cloni, attenzione, adopt |
| `README.md`, `scaffold/common/AGENTIC.md` | Modifica | uso della postazione |

**Conflitti con SPEC-000:** i task 01-05 di SPEC-000 cambiano gli stati in `task.sh`. `board` legge quegli stati:
T-001-01 va scritto leggendo gli stati attuali più quelli previsti da SPEC-000 (`in-review`, `changes-requested`)
e trattando come sconosciuto ogni altro valore, così le due spec possono avanzare in parallelo.

## 4. Fuori scopo

- Qualsiasi azione dalla pagina (prenotare, approvare, avviare agenti): la pagina è in sola lettura.
- Un servizio centrale, account, notifiche push. Avvio automatico degli agenti.
- Accesso alla pagina da altre macchine: si usa un tunnel ssh, come per Walden.

## 5. Task

| ID | Obiettivo | Dipende da |
|---|---|---|
| T-001-01 | `board --json` dallo stato remoto, con corsie e sezioni | — |
| T-001-02 | Regole di attenzione e soglie | 01 |
| T-001-03 | Lavoro non collegato e `adopt` | 01 |
| T-001-04 | Pagina locale `board-view.py` | 01 |
| T-001-05 | Strati facoltativi: PR/CI con gh o glab, agenti con Herdr | 04 |
| T-001-06 | Owner `persona/agente@macchina` e commit di metadati senza CI | — |
| T-001-07 | Collaudo sulla fattoria stessa, da due cloni | 02, 03, 05, 06 |
