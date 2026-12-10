# Retrospettiva di SPEC-003

Finalizzata il 2026-12-10 dopo la revisione approvata di T-003-07 (giro 3). I due rilievi sono risolti; non occorre aprire nuovi task.

Misure dallo snapshot Git 5467a4d268e72a54ea1089a063c5f364976db000. Tempi in secondi.

| task | attivo_s | attesa_s | totale_s | attesa_revisione_s | attesa_umana_s | rilavorazione_s | preflight_falliti_s | sessioni_abbandonate_s | sprecato_s | coordinamento_s | giri_respinti | preflight_falliti | sessioni_abbandonate | token | token_misure | token_mancanti | livello | modello |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| T-003-01 | n/d | n/d | 17220 | n/d | 16980 | 0 | 0 | 0 | 0 | n/d | 0 | 0 | 0 | n/d | 0 | 1 |  |  |
| T-003-02 | n/d | n/d | 1020 | n/d | 60 | n/d | 0 | 0 | n/d | n/d | 1 | 0 | 0 | n/d | 0 | 2 |  |  |
| T-003-03 | n/d | n/d | 480 | n/d | 0 | 0 | 0 | 0 | 0 | n/d | 0 | 0 | 0 | n/d | 0 | 1 |  |  |
| T-003-04 | n/d | n/d | 960 | n/d | 0 | 0 | 0 | 0 | 0 | n/d | 0 | 0 | 0 | n/d | 0 | 1 |  |  |
| T-003-05 | 780 | 75120 | 75900 | 73440 | 1680 | 0 | 0 | 0 | 0 | n/d | 0 | 0 | 0 | n/d | 0 | 4 |  |  |
| T-003-06 | 600 | 39600 | 40200 | 39240 | 360 | 0 | 0 | 0 | 0 | n/d | 0 | 0 | 0 | n/d | 0 | 2 |  |  |
| T-003-07 | n/d | n/d | n/d | 24180 | 98520 | 1560 | 0 | 0 | 1560 | n/d | 2 | 0 | 0 | n/d | 0 | 4 |  |  |
| T-003-08 | 240 | 720 | 960 | 480 | 240 | 0 | 0 | 0 | 0 | n/d | 0 | 0 | 0 | n/d | 0 | 2 |  |  |
| TOTALE | n/d | n/d | n/d | n/d | 119280 | n/d | 0 | 0 | n/d | n/d | 3 | 0 | 0 | n/d | 0 | 17 |  |  |
| LIVELLO_MODELLO | 3180 | n/d | n/d | n/d | n/d | n/d | n/d | n/d | n/d | n/d | 3 | 0 | 0 | n/d | 0 | 17 | forte | n/d |

## Candidati di miglioramento

### Revisione · provenienza-misure

Riferimento per la decisione: retro:SPEC-003:revisione-provenienza-misure.
Stato: risolto con il collaudo reale approvato. Le misure mancanti restano `n/d`.

- [T-003-07, giro 1](../../reviews/T-003-07/round-1.json)
- [T-003-07, giro 2](../../reviews/T-003-07/round-2.json)

Per i prossimi collaudi, conservare le versioni dell’ambiente, i comandi, l’output e gli esiti insieme al task. Non serve una nuova skill.

### Revisione · retro-non-generata

Riferimento per la decisione: retro:SPEC-003:revisione-retro-non-generata.
Stato: risolto separando le metriche reali dalle evidenze del repository di prova.

- [T-003-07, giro 1](../../reviews/T-003-07/round-1.json)
- [T-003-07, giro 2](../../reviews/T-003-07/round-2.json)

Per i prossimi collaudi, identificare sempre repository e spec di origine. I preflight falliti nel repository di prova non vanno conteggiati in SPEC-003.

## Evidenze del collaudo reale su macOS (AVD)

La tabella `T-003-01..T-003-08` e i candidati qui sopra provengono dalla retrospettiva generata per la vera SPEC-003. Le evidenze seguenti sono state aggiunte a mano e includono una retrospettiva del repository di prova: il suo candidato `Sonda · android-emulator` è parte della trascrizione, non una decisione aperta di SPEC-003.

Il collaudo è stato eseguito su questo Mac in un repository di prova
temporaneo (`/tmp/adw-T-003-07-giro3/repo`, creato con
`install.sh --local --agentic --team kmp --ci none`, senza remoto). Il repo di
prova ha una spec `SPEC-000` e un task `T-000-01` con `requires:
android-emulator`. Il nome `SPEC-000` è voluto: non collide con la
retrospettiva del vero SPEC-003. Il repo di prova è stato rimosso a fine
collaudo. Gli output qui sotto sono grezzi e non ritoccati. Sostituiscono la
trascrizione del giro 1, che veniva da un'altra macchina e non era
verificabile.

Esito, in sintesi:

- `who-can T-000-01` indica il membro `sviluppatore` (andrea@mac, mobile-dev).
- Con `ANDROID_AVD_HOME` vuoto il preflight esce con 1 e `worktree` non apre il
  checkout (`test ! -e .../work` riesce).
- Con l'AVD reale `Pixel_9_Pro_XL` il preflight passa e `worktree` apre il ramo
  `task/T-000-01-collaudo-android-reale`.
- `sw_vers` e `uname -m` sono l'output reale di questo Mac: `adb version`
  conferma `Running on Darwin 27.2.0 (arm64)`.
- `adb devices -l` elenca un telefono fisico, non un emulatore avviato:
  l'emulatore non è mai stato avviato, la sonda `adb-device` conta quel telefono.

### Trascrizione del collaudo (repo di prova)

```text
# --- ambiente ---
$ sw_vers
ProductName:		macOS
ProductVersion:		27.2.1
BuildVersion:		26B131
exit=0
$ uname -m
arm64
exit=0
$ echo ANDROID_HOME=$ANDROID_HOME
ANDROID_HOME=/Users/andferriw2/Library/Android/sdk
$ emulator -list-avds
Pixel_9_Pro_XL
exit=0
$ emulator -version | head -1
Android emulator version 37.3.10.0 (build_id 16970787) (CL:N/A)
$ adb devices -l
List of devices attached
r4cetsx4yhhavc5l       device usb:34668544X product:ruby_eea model:22101316G device:ruby transport_id:1

exit=0
$ adb version
Android Debug Bridge version 1.0.41
Version 34.0.4-10411341
Installed as /opt/homebrew/bin/adb
Running on Darwin 27.2.0 (arm64)
exit=0
# --- squadra ---
$ cat team.tsv
# Squadra del progetto (SPEC-003 RF-4), preset "kmp". È una proposta: rivedi membri, client, modelli e capacità
# dichiarate, poi conferma scrivendo chi e quando dopo "confermato:" (es. "# confermato: andrea 2026-12-06").
# Finché non è confermata, task.sh check fallisce e la modalità agentica non assegna task.
# Colonne separate da TAB. persona@macchina: di chi è il membro (sostituisci andrea@mac, es. andrea@mac).
# capacità: nomi del catalogo delle sonde (tools/probes/), separati da virgole. livelli: base, forte o entrambi;
# specialista e revisore devono avere forte, un membro solo base prende solo task level: base.
# confermato: collaudo richiesto da Andrea
membro	persona@macchina	ruolo	profilo	client	modello	effort	skill	capacità	livelli
specialista	andrea@mac	specialista	-	claude	opus	high	-	git	forte
sviluppatore	andrea@mac	worker	mobile-dev	claude	sonnet	medium	-	git, jdk17, android-sdk, android-emulator, adb-device	base, forte
sviluppatore-ios	andrea@mac	worker	mobile-dev	codex	default	medium	-	git, jdk17, xcode, ios-simulator	base, forte
revisore	andrea@mac	revisore	mobile-dev	codex	default	high	-	git, jdk17, android-sdk	forte
exit=0
# --- flusso ---
$ bash tools/task.sh claim T-000-01
✓ Controlli superati.
✓ T-000-01 prenotato da andrea/sonnet@mac.
exit=0
$ bash tools/task.sh who-can T-000-01
Chi può fare T-000-01 (level: forte; requires: android-emulator):
  sviluppatore       andrea@mac       worker       mobile-dev   claude/sonnet  [base forte]
La dichiarazione è un'indicazione: la prova è task.sh preflight T-000-01 sulla macchina di chi lavora.
exit=0
# --- KO: cartella AVD vuota ---
$ env ANDROID_AVD_HOME=/tmp/adw-T-003-07-giro3/avd-vuoto emulator -list-avds
exit=0
$ env ANDROID_AVD_HOME=/tmp/adw-T-003-07-giro3/avd-vuoto bash tools/task.sh preflight T-000-01
Preflight T-000-01 su andrea/sonnet@mac:
  manca  android-emulator   nessun AVD — crea un dispositivo: avdmanager create avd -n test -k "system-images;android-35;google_apis;arm64-v8a" (o Device Manager in Android Studio)
✓ Controlli superati.
Chi dichiara le capacità mancanti:
  android-emulator: sviluppatore
✗ Ambiente incompleto per T-000-01: manca android-emulator.
exit=1
$ env ANDROID_AVD_HOME=/tmp/adw-T-003-07-giro3/avd-vuoto bash tools/task.sh worktree T-000-01 /tmp/adw-T-003-07-giro3/work
Preflight T-000-01 su andrea/sonnet@mac:
  manca  android-emulator   nessun AVD — crea un dispositivo: avdmanager create avd -n test -k "system-images;android-35;google_apis;arm64-v8a" (o Device Manager in Android Studio)
✓ Controlli superati.
Chi dichiara le capacità mancanti:
  android-emulator: sviluppatore
✗ Checkout non aperto: manca android-emulator. Procurati le capacità, passa il task (pause) o usa --skip-preflight "motivo".
exit=1
$ test ! -e /tmp/adw-T-003-07-giro3/work
exit=0
# --- OK: AVD reale ---
$ bash tools/probes/android-sdk.sh
ok: Android SDK in /Users/andferriw2/Library/Android/sdk
exit=0
$ bash tools/probes/android-emulator.sh
ok: 1 AVD con /Users/andferriw2/Library/Android/sdk/emulator/emulator
exit=0
$ bash tools/probes/adb-device.sh
ok: 1 dispositivi adb
exit=0
$ bash tools/task.sh preflight T-000-01
Preflight T-000-01 su andrea/sonnet@mac:
  ok     android-emulator   1 AVD con /Users/andferriw2/Library/Android/sdk/emulator/emulator
✓ Controlli superati.
✓ Ambiente pronto per T-000-01.
exit=0
$ bash tools/task.sh worktree T-000-01 /tmp/adw-T-003-07-giro3/work
Preflight T-000-01 su andrea/sonnet@mac:
  ok     android-emulator   1 AVD con /Users/andferriw2/Library/Android/sdk/emulator/emulator
✓ Controlli superati.
Preparing worktree (new branch 'task/T-000-01-collaudo-android-reale')
HEAD is now at 538fab6 task(T-000-01): preflight ok
exit=0
$ git -C /tmp/adw-T-003-07-giro3/work branch --show-current
task/T-000-01-collaudo-android-reale
exit=0
# --- retrospettiva ---
$ bash tools/task.sh retro SPEC-000
Bozza aggiornata: docs/retrospettive/SPEC-000.md
exit=0
$ bash tools/task.sh retro SPEC-000 --metrics
task	attivo_s	attesa_s	totale_s	attesa_revisione_s	attesa_umana_s	rilavorazione_s	preflight_falliti_s	sessioni_abbandonate_s	sprecato_s	coordinamento_s	giri_respinti	preflight_falliti	sessioni_abbandonate	token	token_misure	token_mancanti	livello	modello
T-000-01	n/d	n/d	n/d	0	0	0	0	0	0	n/d	0	2	0	n/d	0	0		
TOTALE	n/d	n/d	n/d	0	n/d	0	0	0	0	n/d	0	2	0	n/d	0	0		
exit=0
```

### Retrospettiva generata dal repo di prova

Output di `task.sh retro SPEC-000` nel repo di prova (file
`docs/retrospettive/SPEC-000.md`). I due preflight KO sono il tempo evitato:
l'agente non è partito e il checkout non è stato aperto. Il report conta
`preflight_falliti=2` con `preflight_falliti_s=0`, perché ogni KO è stato
risolto in 0 s (`durata_s=0`). Il tempo di lavoro evitato non è stimabile e
resta `n/d`. Il candidato di miglioramento è la sonda `android-emulator`,
con decisione aperta `retro:SPEC-000:sonda-android-emulator`.

```markdown
<!-- taskflow: retrospettiva in bozza -->
# Retrospettiva di SPEC-000 (bozza)

Misure dallo snapshot Git 538fab6dea686eca111accbe96ef069d4362251a. Tempi in secondi.

| task | attivo_s | attesa_s | totale_s | attesa_revisione_s | attesa_umana_s | rilavorazione_s | preflight_falliti_s | sessioni_abbandonate_s | sprecato_s | coordinamento_s | giri_respinti | preflight_falliti | sessioni_abbandonate | token | token_misure | token_mancanti | livello | modello |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| T-000-01 | n/d | n/d | n/d | 0 | 0 | 0 | 0 | 0 | 0 | n/d | 0 | 2 | 0 | n/d | 0 | 0 |  |  |
| TOTALE | n/d | n/d | n/d | 0 | n/d | 0 | 0 | 0 | 0 | n/d | 0 | 2 | 0 | n/d | 0 | 0 |  |  |

## Candidati di miglioramento

### Sonda · android-emulator

Riferimento per la decisione: retro:SPEC-000:sonda-android-emulator.
Stato: aperta.

- [T-000-01, riga 46](../../tasks/SPEC-000/T-000-01-collaudo-android-reale.md#L46)
- [T-000-01, riga 47](../../tasks/SPEC-000/T-000-01-collaudo-android-reale.md#L47)

Riuso da verificare: sviluppatore (team.tsv), .claude/agents/mobile-dev.md, .codex/agents/mobile-dev.toml.
Se il riuso non copre il problema, valuta una nuova skill o un nuovo profilo.
```

Log del task `T-000-01` nel repo di prova, da cui il report ha letto i KO:

```text
## Log
- 2026-12-10T09:53Z — andrea/sonnet@mac — claim (era todo)
- 2026-12-10T09:53Z — andrea/sonnet@mac — preflight ko: manca android-emulator — durata_s=0
- 2026-12-10T09:53Z — andrea/sonnet@mac — preflight ko: manca android-emulator — durata_s=0
- 2026-12-10T09:53Z — andrea/sonnet@mac — preflight ok: android-emulator
- 2026-12-10T09:53Z — andrea/sonnet@mac — preflight ok: android-emulator
```

### Metriche del vero SPEC-003

Output di `bash tools/task.sh retro SPEC-003 --metrics` sul repository reale,
nello stesso istante della bozza sopra. In `T-003-07` `preflight_falliti` è 0:
i KO del collaudo sono stati provocati nel repo di prova, non sul task reale.

```text
task	attivo_s	attesa_s	totale_s	attesa_revisione_s	attesa_umana_s	rilavorazione_s	preflight_falliti_s	sessioni_abbandonate_s	sprecato_s	coordinamento_s	giri_respinti	preflight_falliti	sessioni_abbandonate	token	token_misure	token_mancanti	livello	modello
T-003-01	n/d	n/d	17220	n/d	16980	0	0	0	0	n/d	0	0	0	n/d	0	1		
T-003-02	n/d	n/d	1020	n/d	60	n/d	0	0	n/d	n/d	1	0	0	n/d	0	2		
T-003-03	n/d	n/d	480	n/d	0	0	0	0	0	n/d	0	0	0	n/d	0	1		
T-003-04	n/d	n/d	960	n/d	0	0	0	0	0	n/d	0	0	0	n/d	0	1		
T-003-05	780	75120	75900	73440	1680	0	0	0	0	n/d	0	0	0	n/d	0	4		
T-003-06	600	39600	40200	39240	360	0	0	0	0	n/d	0	0	0	n/d	0	2		
T-003-07	n/d	n/d	n/d	24180	98520	1560	0	0	1560	n/d	2	0	0	n/d	0	4		
T-003-08	240	720	960	480	240	0	0	0	0	n/d	0	0	0	n/d	0	2		
TOTALE	n/d	n/d	n/d	n/d	119280	n/d	0	0	n/d	n/d	3	0	0	n/d	0	17		
LIVELLO_MODELLO	3180	n/d	n/d	n/d	n/d	n/d	n/d	n/d	n/d	n/d	3	0	0	n/d	0	17	forte	n/d
```
