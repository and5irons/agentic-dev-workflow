# Pilota Mac e Dell

Il pacchetto base è disponibile sul ramo `main` del repository GitHub privato.
Il collaudo da un clone fresco di `2893b23` ha superato 105 verifiche e ha
rigenerato la distribuzione senza differenze.

## 1. Mac, una sessione per volta

1. Clona da GitHub la cartella della skill in un percorso nuovo. Prova
   l'installazione in un repository di test, con il suo ramo di integrazione.
2. Apri la [coda condivisa](coda-condivisa.md) accanto al pannello agenti di Herdr.
   Tieni visibili l'ID del task e il ruolo attivo.
3. Usa il cap a uno. Dopo il freeze umano, esegui nell'ordine prenotazione,
   worktree, sviluppo, consegna, revisione e integrazione. Apri una sessione
   nuova quando cambia il ruolo. Nel bootstrap l'orchestratore rispetta
   il limite gestendo un task per volta. La ripresa legge i file e i commit
   del progetto.
4. Segna il risultato in coda, l'esito delle prove e i costi misurabili.
   La prova su un solo PC è completata quando un task reale arriva a `done`.

Per la prima prova si può scegliere **Claude Code per il worker** e **Codex per
il revisore**, in sequenza. Specialista e orchestratore possono avere una
configurazione diversa. Per ogni ruolo si può indicare il modello o usare il
default del client. Conserva nel report il client e il modello effettivamente
usati quando il client li rende disponibili.

## 2. Mac e Dell, due cloni

1. Quando il Dell è disponibile, clona il repository privato su entrambe le
   macchine e apri il ramo di integrazione. I due operatori usano identità
   distinte nel flusso e verificano l'accesso Git.
2. Prenota un task indipendente per macchina. Da entrambe le code verifica che
   i responsabili e gli stati appaiano dopo la pubblicazione.
3. Dopo un rilievo, sospendi e riprendi un task nel clone sull'altra macchina,
   usando spec, task e commit. La nuova consegna ha il suo SHA e il suo referto.
4. Registra esiti e differenze rispetto alla prova su un solo Mac. L'accesso
   SSH a una sessione Herdr è facoltativo per vedere il suo terminale. Lo stato
   condiviso dei task arriva dal remoto Git.
