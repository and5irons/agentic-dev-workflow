---
id: SPEC-003
title: Prerequisiti d'ambiente, squadra per tecnologia e retrospettiva del giro
status: frozen
author: Claude
created_at: 2026-12-06
frozen_at: 2026-12-06T01:40Z
amends:
target: corrente
lane_branch:
---

# SPEC-003 — Prerequisiti d'ambiente, squadra per tecnologia e retrospettiva del giro

Tre buchi emersi avviando la fattoria: un agente può bruciare token su un task che non può finire perché gli manca
un emulatore o un SDK; la squadra di agenti è generica invece che scelta per la tecnologia del progetto; a fine giro
non sappiamo quanto tempo è andato perso né cosa cambiare. Questa spec si appoggia a SPEC-000 (formato delle metriche
di T-000-08, retrospettiva di T-000-10, giri di revisione di T-000-04) senza modificarla.

## 1. Requisito funzionale

- **RF-1 · Ambiente richiesto, deciso in analisi.** Lo specialista dichiara nel task cosa serve per eseguirlo e
  verificarlo: campo `requires:` (es. `jdk17, android-sdk, android-emulator`) e sezione "Ambiente richiesto" con il
  perché. Un nome sconosciuto al catalogo fa fallire `check`. Un task senza `requires:` vale come "solo git e shell".
- **RF-2 · Catalogo di sonde.** Per ogni capacità esiste una sonda: uno script veloce (≤10 s), senza effetti
  collaterali, che dice `ok` o `manca` con un suggerimento per procurarsela. Il catalogo di base copre almeno
  `git`, `network:<host>`, `python3`, `node`, `jdk<N>`, `android-sdk`, `android-emulator` (un AVD avviabile),
  `adb-device`, `xcode`, `ios-simulator`, `godot4`, `gh`, `glab`, `herdr`. Il progetto aggiunge le sue in `tools/probes.local/`.
- **RF-3 · Preflight prima di lavorare.** `task.sh preflight T-NNN-NN` esegue le sonde del task nell'ambiente
  dell'agente. In modalità agentica lo esegue anche `worktree`, prima di aprire il checkout: se manca qualcosa il task
  non parte, il comando dice cosa manca e quali membri della squadra (RF-4) dichiarano quella capacità. L'esito va nel
  log del task con owner e macchina, così la postazione lo vede. `--skip-preflight "motivo"` è possibile solo con il
  motivo registrato.
- **RF-4 · Squadra scelta per tecnologia, non di default.** `team.tsv` elenca per ogni membro: ruolo, profilo agente
  (es. `mobile-dev`), client, modello, effort, skill e capacità dichiarate. L'installer propone un preset per stack
  (`kmp`, `godot`, `web`, `generic`) ma lo scrive **da confermare**: finché una persona non lo conferma, `check`
  fallisce e la modalità agentica non assegna task. `task.sh who-can T-NNN-NN` elenca i membri compatibili
  con `requires:`; la dichiarazione è un'indicazione, il preflight resta la prova.
- **RF-5 · Tempi del giro.** `task.sh retro SPEC-NNN --metrics` ricava dai log dei task e da Git, per task e in totale:
  lavoro attivo (claim→consegna), attesa revisione, attesa umana (freeze, escalation, approvazione→integrazione),
  rilavorazione (giri respinti), preflight falliti, sessioni abbandonate (pausa senza consegna). **Tempo sprecato** =
  lavoro dei giri respinti + preflight falliti + sessioni abbandonate; le attese sono riportate a parte. Formato
  compatibile con T-000-08; i token entrano dove il client li fornisce, altrimenti `n/d`.
- **RF-6 · Analisi di miglioramento.** `task.sh retro SPEC-NNN` scrive la bozza di `docs/retrospettive/SPEC-NNN.md`
  con le misure di RF-5 e i **candidati di miglioramento**: problemi ricorrenti (stessa sonda mancante, stessa categoria
  di rilievo in revisione, stesso passo manuale ripetuto nelle note) con la proposta di **riusare** una skill o un agente
  già disponibile (cerca in `agents/`, nelle skill installate e in `team.tsv`) prima di proporne uno nuovo. Le proposte
  non si applicano da sole: ognuna richiede una decisione umana registrata in `docs/decisioni.md`.

## 2. Struttura

- `scaffold/common/tools/probes/<capacità>.sh`: una sonda per file, interfaccia comune (stdout una riga, exit 0/1).
- `scaffold/common/team.tsv` e `scaffold/stacks/<stack>/team.tsv`: preset per tecnologia, con la riga `# confermato:`
  vuota finché una persona non la compila.
- `scaffold/common/agents/`: profili agente portabili (Markdown per Claude Code, TOML generato per Codex), a partire
  da `mobile-dev` per lo stack `kmp`.
- `task.sh`: `preflight`, `who-can`, `retro`; `check` valida `requires:` e `team.tsv`.

## 3. Impatto sul codice

| Area / file | Nuovo / Modifica | Note |
|---|---|---|
| `scaffold/common/tools/task.sh` | Modifica | preflight, who-can, retro, check |
| `scaffold/common/tools/probes/` | Nuovo | catalogo di sonde |
| `scaffold/common/tasks/_TEMPLATE.md`, `scaffold/stacks/godot/tasks/_TEMPLATE.md` | Modifica | `requires:` e "Ambiente richiesto" |
| `scaffold/common/team.tsv`, `scaffold/stacks/*/team.tsv`, `scaffold/common/agents/` | Nuovo | squadra per tecnologia |
| `install.sh` | Modifica | preset di squadra da confermare, sonde, agenti |
| `tests/` | Modifica | sonde finte nel PATH, preflight, retro su log di esempio |

Conflitti: `task.sh` è toccato anche da SPEC-000 e SPEC-001. T-003-03 dipende da T-000-02 (worktree); T-003-05 da
T-000-04 (giri) e T-000-08 (formato).

## 4. Fuori scopo

- Installare da sé emulatori, SDK o strumenti mancanti: il preflight dice cosa manca e come procurarlo.
- Stimare token non forniti dal client. Applicare in automatico le proposte della retrospettiva.
- Scegliere da sé modelli o client al posto della persona.

## 5. Task

| ID | Obiettivo | Dipende da |
|---|---|---|
| T-003-01 | `requires:` nei task e validazione in `check` | — |
| T-003-02 | Catalogo di sonde e sonde di progetto | 01 |
| T-003-03 | `preflight` e blocco in `worktree` | 02, T-000-02 |
| T-003-04 | Squadra per tecnologia da confermare e `who-can` | 01 |
| T-003-05 | Tempi del giro e tempo sprecato | T-000-04, T-000-08 |
| T-003-06 | Bozza di retrospettiva con candidati riusa/crea | 04, 05 |
| T-003-07 | Collaudo su un task che richiede un emulatore | 03, 06 |
