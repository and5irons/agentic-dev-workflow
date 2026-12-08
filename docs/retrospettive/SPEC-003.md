# Retrospettiva di SPEC-003

Collaudo del preflight Android su macOS con un repository temporaneo e
il binario dell’emulatore dell’SDK locale. Ho impostato `ANDROID_AVD_HOME`
su una cartella vuota per riprodurre un ambiente senza dispositivi configurati.

| Prova | Risultato |
|---|---|
| `worktree` con `requires: android-emulator` e SDK reale | La sonda ha restituito «nessun AVD». La cartella della worktree era ancora assente. |
| `who-can` sullo stesso task | Ha indicato il membro di prova `android` con identità `revisore@android`, che dichiara la capacità richiesta. |
| `worktree` con un `emulator -list-avds` simulato | La sonda ha trovato un AVD e ha aperto la worktree. Il passaggio con un AVD Android realmente configurato è ancora da verificare. |
| `retro SPEC-000` sul repository di prova | Ha citato i due KO e aperto un candidato per la sonda `android-emulator`. Il report TSV ha misurato 1 s complessivo di preflight falliti. |

Il KO ha evitato l’apertura del checkout e l’avvio del lavoro sulla
macchina senza AVD. Il tempo che avrebbe richiesto quel lavoro è `n/d`.

## Candidato di miglioramento

Prima di assegnare un task strumentale, verificare con `who-can` se esiste
un membro compatibile e far girare il preflight nel suo clone. Se l’AVD
manca, usare il profilo `mobile-dev` e le sonde già presenti per
documentare la configurazione prima di valutare un nuovo profilo.

La decisione è aperta. La prova di chiusura è un preflight con esito
positivo su una macchina con AVD reale, seguito dall’apertura della
worktree. Il log deve riportare l’identità usata e l’esito della sonda.
