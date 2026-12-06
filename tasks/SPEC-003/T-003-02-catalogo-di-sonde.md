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
- 2026-12-06T07:53Z — andrea/revisore@cloud — review changes e207c3552b213d4a289768ca39ec85d30c5c243d — AC-1/RF-2 network:<host>: falso positivo dietro proxy. param/network.sh considera ok ogni exit di curl diverso da 6/7/28, ma con HTTPS_PROXY un host negato o inesistente dà exit 56 (CONNECT 403): provato qui, run.sh network:example.invalid e network:blocked-host-xyz.example -> 'ok: ... raggiungibile' rc=0. Proprio il caso proxy/lista di accesso che la sonda deve scoprire. Correggere (es. ok solo se curl -w '%{http_code}' != 000, oppure 5/6/7/28/35?/56 come manca) e aggiungere un test con un curl finto che esce 56. Resto verificato: test.sh 255 ok/0 falliti, bash -n su tutte le sonde, install copia probes/ e param/ eseguibili, perimetro rispettato, merge-tree con 2f77c46 pulito e test sul merge 298 ok. Non bloccanti: shim macOS senza CLT (git/python3/xcodebuild/xcrun/java) possono aprire il dialogo di installazione, valutare xcode-select -p prima; adb devices avvia il server adb (effetto dichiarato, accettabile o controllare 5037 prima); al timeout run.sh uccide solo la bash della sonda, i figli restano orfani; PROBE_TIMEOUT non numerico non validato; criteri AC non spuntati nel file del task sul ramo.
