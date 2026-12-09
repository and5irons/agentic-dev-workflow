# Retrospettiva di SPEC-003

Misure dallo snapshot Git a1e6c70b0446553dadcea4f0cad00a7fef7f2a09. Tempi in secondi. Lo snapshot è del repository KMP temporaneo usato nel collaudo.

| task | attivo_s | attesa_s | totale_s | attesa_revisione_s | attesa_umana_s | rilavorazione_s | preflight_falliti_s | sessioni_abbandonate_s | sprecato_s | coordinamento_s | giri_respinti | preflight_falliti | sessioni_abbandonate | token | token_misure | token_mancanti |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| T-003-01 | n/d | n/d | n/d | 0 | 0 | 0 | 0 | 0 | 0 | n/d | 0 | 2 | 0 | n/d | 0 | 0 |
| TOTALE | n/d | n/d | n/d | 0 | 0 | 0 | 0 | 0 | 0 | n/d | 0 | 2 | 0 | n/d | 0 | 0 |

## Candidati di miglioramento

### Sonda · android-emulator

Riferimento per la decisione: retro:SPEC-003:sonda-android-emulator.
Stato: aperta.


Riuso da verificare: android (team.tsv), .claude/agents/mobile-dev.md, .codex/agents/mobile-dev.toml.
Se il riuso non copre il problema, valuta una nuova skill o un nuovo profilo.

## Evidenze del collaudo sul Mac

Il repository di prova usa un remoto bare locale. La spec del collaudo è
`SPEC-003`. Il task `T-003-01` richiede `android-emulator` e il membro
`android` della squadra KMP confermata usa l’identità
`andrea@mac-mini-di-andrea`. Il profilo installato è `mobile-dev`.

Le due prove KO usano lo stesso SDK e una cartella AVD vuota. La prova
positiva usa l’AVD configurato sul Mac. Prima di aprire il checkout, il KO
ha fermato il flusso. Il report conta due KO e mostra 0 s alla
risoluzione del cronometro. Il tempo di lavoro evitato resta `n/d`.

### Versioni e squadra

```text
$ sw_vers
ProductName:		macOS
ProductVersion:		27.2.1
BuildVersion:		26B131
$ uname -m
arm64
ANDROID_HOME=/Users/andre/Library/Android/sdk
Identità Taskflow=andrea/codex@mac-mini-di-andrea
$ emulator -version | head -1
Android emulator version 37.3.10.0 (build_id 16970787) (CL:N/A)
$ adb version | head -1
Android Debug Bridge version 1.0.41
$ bash /Users/andre/Desktop/workspace/adw-T-003-07/install.sh --agentic --team kmp --ci none /tmp/adw-T-003-07-reale.7ATK2J/repo
$ cat team.tsv
# confermato: collaudo richiesto da Andrea
membro	persona@macchina	ruolo	profilo	client	modello	effort	skill	capacità	livelli
android	andrea@mac-mini-di-andrea	worker	mobile-dev	codex	default	medium	-	git, android-sdk, android-emulator, adb-device	forte
```

### Comandi e output di preflight, worktree e retrospettiva

```text
$ grep "^requires:" "$task_file"
requires: android-emulator
$ bash tools/task.sh freeze SPEC-003
✓ SPEC-003 congelata: i task sono prenotabili.
$ bash tools/task.sh claim T-003-01
✓ T-003-01 prenotato da andrea/codex@mac-mini-di-andrea.
$ bash tools/task.sh who-can T-003-01
Chi può fare T-003-01 (level: forte; requires: android-emulator):
  android            andrea@mac-mini-di-andrea worker       mobile-dev   codex/default  [forte]
La dichiarazione è un'indicazione: la prova è task.sh preflight T-003-01 sulla macchina di chi lavora.
$ env ANDROID_AVD_HOME=/tmp/adw-T-003-07-reale.7ATK2J/avd-vuoto emulator -list-avds
$ env ANDROID_AVD_HOME=/tmp/adw-T-003-07-reale.7ATK2J/avd-vuoto bash tools/task.sh preflight T-003-01
Preflight T-003-01 su andrea/codex@mac-mini-di-andrea:
  manca  android-emulator   nessun AVD — crea un dispositivo: avdmanager create avd -n test -k "system-images;android-35;google_apis;arm64-v8a" (o Device Manager in Android Studio)
Chi dichiara le capacità mancanti:
  android-emulator: android
✗ Ambiente incompleto per T-003-01: manca android-emulator.
exit=1
$ env ANDROID_AVD_HOME=/tmp/adw-T-003-07-reale.7ATK2J/avd-vuoto bash tools/task.sh worktree T-003-01 /tmp/adw-T-003-07-reale.7ATK2J/work
Preflight T-003-01 su andrea/codex@mac-mini-di-andrea:
  manca  android-emulator   nessun AVD — crea un dispositivo: avdmanager create avd -n test -k "system-images;android-35;google_apis;arm64-v8a" (o Device Manager in Android Studio)
Chi dichiara le capacità mancanti:
  android-emulator: android
✗ Checkout non aperto: manca android-emulator. Procurati le capacità, passa il task (pause) o usa --skip-preflight "motivo".
exit=1
$ test \! -e /tmp/adw-T-003-07-reale.7ATK2J/work
$ emulator -list-avds
Pixel_9_Pro
$ bash tools/probes/android-sdk.sh
ok: Android SDK in /Users/andre/Library/Android/sdk
$ bash tools/probes/android-emulator.sh
ok: 1 AVD con /Users/andre/Library/Android/sdk/emulator/emulator
$ bash tools/probes/adb-device.sh
ok: 2 dispositivi adb
$ bash tools/task.sh preflight T-003-01
Preflight T-003-01 su andrea/codex@mac-mini-di-andrea:
  ok     android-emulator   1 AVD con /Users/andre/Library/Android/sdk/emulator/emulator
✓ Ambiente pronto per T-003-01.
$ bash tools/task.sh worktree T-003-01 /tmp/adw-T-003-07-reale.7ATK2J/work
Preflight T-003-01 su andrea/codex@mac-mini-di-andrea:
  ok     android-emulator   1 AVD con /Users/andre/Library/Android/sdk/emulator/emulator
Preparing worktree (new branch 'task/T-003-01-collaudo-android-reale')
HEAD is now at a1e6c70 task(T-003-01): preflight ok [skip ci]
$ git -C /tmp/adw-T-003-07-reale.7ATK2J/work branch --show-current
task/T-003-01-collaudo-android-reale
$ bash tools/task.sh retro SPEC-003
Bozza aggiornata: docs/retrospettive/SPEC-003.md
$ bash tools/task.sh retro SPEC-003 --metrics
```

### Eventi Git letti dal report

```text
- 2026-12-09T06:16Z — andrea/codex@mac-mini-di-andrea — preflight ko: manca android-emulator — durata_s=0
- 2026-12-09T06:16Z — andrea/codex@mac-mini-di-andrea — preflight ko: manca android-emulator — durata_s=0
- 2026-12-09T06:16Z — andrea/codex@mac-mini-di-andrea — preflight ok: android-emulator
- 2026-12-09T06:16Z — andrea/codex@mac-mini-di-andrea — preflight ok: android-emulator
```
