---
id: T-003-02
spec: SPEC-003
title: Catalogo di sonde e sonde di progetto
status: in-progress
owner: andrea/claude@mac
claimed_at: 2026-12-06T07:44Z
branch: task/T-003-02-catalogo-di-sonde
delivered_commit:
approved_commit: 
review_round:
criteria_format: ids
depends_on: T-003-01
created_at: 2026-12-06
---

# T-003-02 — Catalogo di sonde e sonde di progetto

## Obiettivo
Una sonda per capacità dice in pochi secondi se l'ambiente corrente la offre.

## File toccati
- `scaffold/common/tools/probes/`
- `install.sh`
- `tests/test.sh`

## Criteri di accettazione
- [ ] AC-1: Sonde di base per le capacità elencate in RF-2, ognuna ≤10 s, senza effetti collaterali, una riga di output e exit 0/1.
- [ ] AC-2: Ogni `manca` porta un suggerimento concreto (comando o pagina) per procurarsi la capacità.
- [ ] AC-3: Le sonde in `tools/probes.local/` del progetto si aggiungono al catalogo e possono sostituirne una di base.
- [ ] AC-4: Test con comandi finti nel PATH per i casi ok e manca di almeno android-emulator, xcode e godot4.
- [ ] AC-5: `bash tests/test.sh` verde, nessuna regressione.

## Note
RF-2. `android-emulator` verifica un AVD elencato e il binario dell'emulatore, senza avviarlo.

## Log
- 2026-12-06T07:44Z — andrea/claude@mac — claim (era todo)
