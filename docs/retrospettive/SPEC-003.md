# Retrospettiva di SPEC-003

Misure dallo snapshot Git 6600576b45d7c8d9a4e12e8d93219ef4a031cd72. Tempi in secondi. Lo snapshot appartiene al repository temporaneo del collaudo SPEC-003.

| task | attivo_s | attesa_s | totale_s | attesa_revisione_s | attesa_umana_s | rilavorazione_s | preflight_falliti_s | sessioni_abbandonate_s | sprecato_s | coordinamento_s | giri_respinti | preflight_falliti | sessioni_abbandonate | token | token_misure | token_mancanti |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| T-003-01 | n/d | n/d | n/d | 0 | 0 | 0 | 1 | 0 | 1 | n/d | 0 | 2 | 0 | n/d | 0 | 0 |
| TOTALE | n/d | n/d | n/d | 0 | 0 | 0 | 1 | 0 | 1 | n/d | 0 | 2 | 0 | n/d | 0 | 0 |

## Candidati di miglioramento

### Sonda · android-emulator

Riferimento per la decisione: retro:SPEC-003:sonda-android-emulator.
Stato: aperta.


Riuso da verificare: agents/mobile-dev.md.
Se il riuso non copre il problema, valuta una nuova skill o un nuovo profilo.

## Riproduzione del preflight negativo

Il collaudo usa un repository agentico locale temporaneo con `SPEC-003` e
`T-003-01`, prenotato da `andrea/codex@mac`. Il task ha
`requires: android-emulator, git` e usa la sonda installata.

- macOS 27.2.1, build 26B131, arm64.
- SDK in `/Users/andre/Library/Android/sdk`. Android Emulator 37.3.10.0,
  build 16970787. Git 2.54.0 (Apple Git-157).
- `ANDROID_HOME` e `ANDROID_SDK_ROOT` puntavano all’SDK. La directory
  `emulator` dell’SDK era la prima del `PATH`. `ANDROID_AVD_HOME` puntava
  a una cartella temporanea vuota.

Estratto della prova, eseguita nel clone temporaneo.

```text
$ emulator -list-avds
exit=0; cartella AVD vuota
$ bash tools/probes/android-emulator.sh
exit=1
$ bash tools/task.sh preflight T-003-01
  manca  android-emulator   nessun AVD — crea un dispositivo: avdmanager create avd -n test -k "system-images;android-35;google_apis;arm64-v8a" (o Device Manager in Android Studio)
  ok     git                git version 2.54.0 (Apple Git-157)
✗ Ambiente incompleto per T-003-01: manca android-emulator.
exit=1
$ bash tools/task.sh worktree T-003-01 "$scratch/worktree"
  manca  android-emulator   nessun AVD — crea un dispositivo: avdmanager create avd -n test -k "system-images;android-35;google_apis;arm64-v8a" (o Device Manager in Android Studio)
  ok     git                git version 2.54.0 (Apple Git-157)
✗ Checkout non aperto: manca android-emulator. Procurati le capacità, passa il task (pause) o usa --skip-preflight "motivo".
exit=1
$ bash tools/task.sh retro SPEC-003 --metrics
$ bash tools/task.sh retro SPEC-003
```

Eventi Git da cui il comando ha ricavato i due KO.

```text
- 2026-12-09T05:55Z — andrea/codex@mac — preflight ko: manca android-emulator — durata_s=0
- 2026-12-09T05:55Z — andrea/codex@mac — preflight ko: manca android-emulator — durata_s=1
```

Il comando `worktree` ha restituito 1 e la directory di destinazione era
assente. `retro SPEC-003 --metrics` ha misurato 1 s per due preflight
falliti. Il tempo di lavoro evitato resta `n/d`.

## Prova positiva da completare

Serve una macchina del membro indicato da `who-can`, con un dispositivo
reale configurato nell’SDK. Sul clone di prova con squadra confermata,
salvare l’output di `emulator -list-avds`, `task.sh who-can T-003-01`,
`task.sh preflight T-003-01` e `task.sh worktree T-003-01 <percorso>`.
Annotare identità, versione dell’emulatore e riga `ok` della sonda.
Rigenerare le metriche e la bozza con `task.sh retro SPEC-003` dopo la prova.
