# Collaudo della postazione sulla fattoria

Collaudo del 2026-12-08 su macOS con i due cloni della fattoria in due
cartelle e un remoto Git bare temporaneo. Il ramo di partenza era il
secondo genitore di `v0.2.0`, `9df5844dc3a596c581ffb1879fcde05b8c133cec`.
Nel remoto di prova è stato copiato anche il ramo di T-002-04 per provare
la ripresa. Le prenotazioni e l’adozione del collaudo sono avvenute sul
remoto temporaneo.

| Passo | Misura osservata |
|---|---|
| Il clone A prenota T-001-07 con `collaudo/codex@clone-a` | Il clone B, con `HEAD` ancora allo SHA iniziale, mostra T-001-07 `in-progress` con il suo owner. |
| L’owner `andrea/codex@mac` sospende T-002-04 dal ramo base con `bash tools/task.sh pause T-002-04 "Ripresa sul secondo clone"`. Il clone B prenota con `collaudo/terminale@clone-b` e `bash tools/task.sh claim T-002-04` | Con `bash tools/task.sh board --json`, entrambi mostrano gli stessi due stati e owner. |
| Il clone B pubblica `feature/postazione-prova` | Il ramo compare in `non_collegati` dopo il fetch della postazione. |
| Il clone B esegue `adopt feature/postazione-prova T-006-05` | Il clone A, dopo il fetch, mostra il ramo in T-006-05 e lo toglie da `non_collegati`. |
| Il remoto del clone A diventa irraggiungibile | `offline` vale `true` e la postazione conserva la vista precedente, in cui il ramo figura ancora tra i non collegati. Ripristinato il remoto, compare l’adozione. |

## Cosa ha mostrato la postazione

Le prenotazioni e l’adozione sono risultate visibili anche dal checkout
indietro. Abbiamo confrontato i JSON dei due cloni per ID, owner e stato.
Durante il guasto simulato la vista era coerente con l’ultima ref nota,
ma rimaneva indietro di un’operazione. Al ritorno della rete, il fetch ha
aggiornato la vista.

Il remoto bare non offriva PR o CI. Herdr è stato disabilitato nella
fixture per isolare il comportamento di Git. In questo scenario gli
strati facoltativi risultavano indisponibili e i task restavano visibili.
Il pilota prova lo scambio di stato tra due cloni sul Mac. Il passaggio
tra Mac e Dell fa parte del collaudo su due macchine.

## Verifiche

- Git in due cloni con identità distinte, fetch da checkout indietro,
  adozione e passaggio offline → online verificati con asserzioni sul JSON.
- Suite generale su Bash 3.2, 491 verifiche passate.
- Resta da eseguire la suite Linux sulla consegna di questa scheda.
