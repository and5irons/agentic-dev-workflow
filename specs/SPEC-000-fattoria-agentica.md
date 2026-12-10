---
id: SPEC-000
title: Fattoria agentica di sviluppo
status: frozen
author: Codex
created_at: 2026-12-04
frozen_at: 2026-12-06T01:00Z
amends:
---

# SPEC-000 — Fattoria agentica di sviluppo

## 1. Requisiti funzionali

- **RF-1 · Ripresa da Git.** Una sessione nuova per specialista, orchestratore, worker o
  revisore può riprendere la propria fase senza cronologia. Lo specialista legge
  `specs/`, le regole del progetto e `docs/decisioni.md`. L'orchestratore legge
  `task.sh list`, dipendenze, prenotazioni, rami, consegne e referti. Worker e revisore
  ricevono un brief di task e partono ogni volta in una sessione nuova.
- **RF-2 · Parallelismo.** Un task prenotato ha un solo writer, un ramo e una worktree.
  Il limite è 2 worker attivi per progetto in condizioni normali, configurabile fra 1 e 3.
  Prenotazione e acquisizione di uno slot avvengono nella stessa transazione. Una consegna
  o sospensione libera lo slot. Una correzione deve acquisirne uno di nuovo.
- **RF-3 · Consegna.** Il worker trasmette SHA e nota da un checkout pulito.
  `deliver`, eseguito dall'orchestratore, convalida la consegna e porta il task in
  `in-review`. In remoto il commit deve essere disponibile
  al revisore dopo il push. In locale deve esistere nel Git condiviso dalle worktree.
  Un ritorno di errore lascia il precedente stato autorevole leggibile e il comando ripetibile.
- **RF-4 · Revisione indipendente.** Per ogni consegna il revisore riceve spec congelata,
  criteri con ID stabili, diff e SHA. Rilancia le verifiche pertinenti e per ogni criterio
  produce `passato`, `fallito` o `non verificabile`, con comando e risultato, evidenza
  osservata o motivo dell'impossibilità. L'approvazione richiede tutti i criteri passati.
  Un referto incompleto, di un altro task o riferito a uno SHA superato non abilita l'integrazione.
- **RF-5 · Correzioni ed escalation.** Un referto negativo porta a `changes-requested`.
  Eventuali modifiche richiedono un nuovo `deliver` e un nuovo revisore in sessione fresca.
  Ogni referto valido consuma un giro, anche se il suo SHA viene superato in seguito.
  Esauriti i due giri, se il task richiede ancora una revisione passa a `changes-requested`
  con escalation all'utente o allo specialista. Il terzo giro richiede una decisione
  umana registrata. Un crash senza referto valido si recupera sullo stesso giro.
- **RF-6 · Autorità.** Il freeze richiede un'azione umana esplicita. Solo l'orchestratore
  può registrare il verdetto sul ramo di integrazione e integrare task approvati. Il
  revisore ha sorgenti in sola lettura e spazio temporaneo scrivibile per le prove.
  Il worker non può eseguire il merge su `develop` o su `main`. Il merge su `main`
  resta a una persona abilitata. Qualsiasi modifica a un ramo dopo il referto invalida
  automaticamente la possibilità di integrare lo SHA precedente.
- **RF-7 · Client intercambiabili.** Herdr è un adattatore facoltativo per aprire,
  osservare e chiudere sessioni. Lo stesso brief, checkout e passaggio di consegne
  devono funzionare da terminale, IDE o app con accesso al checkout. Lo stato del
  task è quello registrato da Git sul ramo di integrazione. Client e modello
  possono essere scelti separatamente per specialista, orchestratore, worker e
  revisore. Se il modello è omesso si usa il default del client. Un modello
  esplicito non disponibile richiede una scelta esplicita prima di avviare il ruolo.
- **RF-8 · Pilota misurabile.** Per task si registrano durata effettiva, tempo trascorso
  incluse le attese, token disponibili per ruolo e risultato del primo giro. I token
  indisponibili sono segnati come tali. Il report include una baseline con un unico
  agente, stessi criteri e condizioni comparabili, e dichiara le differenze misurabili.
- **RF-9 · Retrospettiva riutilizzabile.** Errori significativi, verifiche mancanti,
  rilavorazioni e pratiche riuscite si registrano quando emergono. A fine pilota e
  per ogni evolutiva si riesaminano le osservazioni rilevanti e si concordano azioni
  verificabili. Ogni azione ha un referente o un task e una prova per chiuderla.
  La spec successiva richiama le lezioni pertinenti nei criteri, nelle decisioni
  o nel piano di test.
- **RF-10 · Verifiche proporzionate.** Ogni task ha prove mirate ai propri criteri.
  Build Gradle complete, suite ampie e altre verifiche costose possono essere
  criteri di un unico task di verifica, dipendente dai task del blocco. Lo
  specialista assegna i controlli al livello adatto prima del freeze. L'orchestratore
  esegue o accoda in CI le verifiche di blocco e registra il risultato. Una verifica
  obbligatoria fallita o mancante blocca la promozione del blocco verso `main`.

## 2. Struttura

### Stato e transizioni

Il file del task sul ramo di integrazione è il registro autorevole. Contiene owner,
ramo, SHA della consegna corrente, numero di giro, esito, eventuale escalation e riferimento al referto
committato. Il log registra le transizioni e le decisioni umane. Le decisioni tecniche
dello specialista vanno in `docs/decisioni.md`, con data, motivazione e link a spec o task.
Gli ID dei criteri esistono prima del freeze e restano stabili.

| Da | Operazione | A |
|---|---|---|
| `todo` o `suspended` | `claim` con spec frozen, dipendenze pronte e slot libero | `in-progress` |
| `in-progress` | L'orchestratore esegue `deliver` per uno SHA raggiungibile e consegnato da un checkout pulito | `in-review` |
| `in-review` | L'orchestratore valida e registra un referto con tutti i criteri passati | `in-review` con SHA approvato |
| `in-review` | Referto negativo, o SHA superato e budget automatico esaurito | `changes-requested` |
| `changes-requested` | Ripresa autorizzata, slot disponibile e limite rispettato | `in-progress` |
| `in-review` con SHA approvato | Integrazione dell'esatto commit da parte dell'orchestratore | `done` |
| Task attivo o in attesa di revisione | Sospensione con commit salvato e handoff registrato | `suspended` |

Una modifica del puntatore del ramo mentre il task è in revisione rende il referto
inutilizzabile per l'integrazione anche prima che venga registrata una nuova consegna.
La sospensione e il cambio di owner conservano il contatore dei giri e lo storico,
ma richiedono una consegna e una revisione nuove. Una correzione o un rerun non
possono riazzerare il budget del task. L'integrazione registra il codice e `done`
con un unico aggiornamento della ref di integrazione. Se cambia la base applicativa,
si rieseguono sulla combinazione effettiva le prove mirate interessate. I controlli
ampi pianificati per il blocco si eseguono sul codice integrato. Se il ramo del
task va corretto o ribasato e cambia SHA, serve un nuovo referto.

### Referto e permessi

Ogni referto JSON contiene ID del task, ID del giro, SHA completo, identità del
revisore, esito per ogni criterio, evidenze e verdetto. La modalità agentica valida
il formato con Python 3 e la libreria standard. Il revisore restituisce il file da una
sessione in sola lettura sul sorgente, usando stdout o una cartella temporanea. In
uno spazio di verifica separato può creare cache e artefatti. L'orchestratore valida
il referto, lo registra in `reviews/<task>/` e aggiorna il task nella stessa transazione.
Il worker consegna commit e note di test ma le sue note non sostituiscono il referto.

| Attore | Operazioni autorizzate |
|---|---|
| Persona responsabile | Freeze esplicito, decisione sull'escalation, merge su `main` |
| Specialista | Proposta di spec, criteri, task e decisioni versionate |
| Orchestratore | Prenotazione e handoff, registrazione di consegne e referti, merge su ramo di integrazione |
| Worker | Scrittura nella worktree assegnata e pubblicazione del proprio ramo tramite i permessi previsti |
| Revisore | Lettura dello snapshot, esecuzione delle prove in area temporanea, restituzione del referto |

`TASKFLOW_ME` identifica l'attore nel registro. L'autorità va fatta rispettare al di
fuori della semplice etichetta. Sul remoto si usano credenziali distinte e regole
di ramo. In locale si separa il checkout di controllo da quelli di lavoro e si
limitano scritture e credenziali delle sessioni. Worktree sotto lo stesso utente
con accesso in scrittura a tutto il Git comune non costituiscono un confine di permessi.
L'avvio esplicito del freeze e il merge su `main` richiedono un accesso umano al di
fuori di quello consegnato agli agenti.

### Modalità Git e adattatori

- **Locale con worktree.** La nuova modalità usa commit locali, mutex nel Git comune,
  rami e checkout separati. La modalità locale classica senza rami resta disponibile.
  Il passaggio tra client in modalità locale avviene sulla stessa macchina.
- **Remota.** Il ramo di integrazione condiviso serializza gli aggiornamenti di stato.
  Le operazioni usano lo stato corrente e rivalidano owner, slot e SHA a ogni retry.
  Una macchina diversa riprende solo commit e metadati pubblicati.
- **Herdr o avvio diretto.** Lo stesso brief entra in ogni sessione. Herdr può aprire
  il checkout e lanciare il client. L'avvio diretto funziona usando un checkout e
  leggendo il brief, anche da un IDE o app che abbia accesso ai file. Nessuna
  transizione consulta Herdr per decidere lo stato del task.

### Verifiche per task e per blocco

| Livello | Responsabilità | Quando si esegue |
|---|---|---|
| Task | Lo specialista indica i criteri e le prove mirate. Il worker le esegue e il revisore riesegue quelle pertinenti sullo SHA consegnato. | Alla consegna e in revisione. Esempi: test del comportamento modificato, analisi del modulo o verifica del diff per documentazione. |
| Blocco | Lo specialista definisce il perimetro e i comandi ampi. L'orchestratore li accoda una volta come task dedicato con dipendenze esplicite e registra esito e artefatti. | Quando i task del blocco sono integrati. Esempi: build Gradle completa, suite multi-modulo o assemblaggio release. |

Lo specialista anticipa una compilazione o verifica più ampia quando il rischio
del singolo task lo richiede, per esempio per modifiche alla configurazione Gradle,
alle dipendenze condivise o alla generazione del codice. Ogni criterio obbligatorio
ha un responsabile e una prova nel livello assegnato prima del freeze. Un task può
essere `done` dopo le prove mirate previste. Il blocco è pronto per il merge umano
verso `main` quando anche i task di verifica obbligatori sono passati.

Il risultato del blocco registra SHA eseguito, profilo, ambiente e impronta degli
input della build. L'orchestratore riusa una prova riuscita e pertinente se quegli
input sono rimasti identici, anche dopo un commit di soli metadati. Se gli input
cambiano o la corrispondenza è incerta, si rieseguono i controlli interessati.
L'approvazione del revisore resta valida soltanto sullo SHA che ha revisionato.
Una verifica di blocco fallita apre un rilievo con l'evidenza e resta bloccante
fino alla correzione e all'esecuzione richiesta.

### Bootstrap del pilota

Questa bozza è preparata nel repo `claudeskill` come richiesto. Il codice resta
nella cartella autonoma `agentic-dev-workflow`. Prima del freeze, la spec e i task
approvati vengono portati una sola volta nel Git della cartella autonoma, dove
vivranno anche i rami da sviluppare, revisionare e integrare. Da quel momento
il repo della cartella autonoma tiene lo stato operativo.

Il bootstrap parte dal motore già disponibile. Per i primi task la separazione fra
consegna, prova indipendente e integrazione si applica manualmente usando Git e
i file del task fino all'attivazione dei relativi comandi. Il test finale ripete
il flusso con i comandi implementati e la cronologia dei referti in Git.

Il pacchetto della skill si verifica partendo da un clone fresco di GitHub.
La cartella contiene `SKILL.md`, installer, scaffold e distribuzione in file singolo.
Una prova installa il flusso in un repository di test e verifica che le istruzioni
e le risorse siano disponibili senza riferimenti a checkout locali preesistenti.

Il pilota si svolge in due fasi, descritte nel [piano del pilota](../docs/pilota-mac-dell.md).
Nella **prima fase** si esegue un ciclo intero per volta, con un solo worker attivo e una nuova
sessione quando subentra il revisore. Si tiene visibile la coda e il pannello Herdr.
Nella **seconda fase** si usano **due cloni e identità operative distinti** sullo stesso remoto Git
(anche sulla stessa macchina, senza richiedere un secondo PC) e fino a due worker su task indipendenti.
Il passaggio di uno stesso task tra cloni avviene dopo il salvataggio, con un solo writer attivo.

### Retrospettive

L'indice e le schede vivono in [docs/retrospettive/](../docs/retrospettive/). Ogni scheda
collega l'osservazione a task, commit o prova riproducibile, descrive l'impatto e
separa i fatti dalle ipotesi sulla causa. Tempo, token e tentativi aggiuntivi si
riportano quando misurabili, con riferimento alle metriche del pilota. Un valore
indisponibile resta tale. I successi ripetibili indicano anche quando vale la pena
riutilizzarli.

Lo specialista rilegge l'indice prima di scrivere un'evolutiva. L'orchestratore
mantiene le azioni aperte collegate alla coda e, a fine ciclo, verifica che ogni
azione abbia una prova o un follow-up esplicito. Un problema ricorrente aggiorna
la voce esistente se richiede lo stesso intervento.

## 3. Impatto sul codice

I percorsi sono relativi alla cartella autonoma.

| Area | Modifica prevista |
|---|---|
| `scaffold/common/tools/task.sh`, `scaffold/common/.taskflow`, `install.sh` | Stati, transazioni, cap, worktree locale, consegna, referto e integrazione |
| `scaffold/common/tasks/_TEMPLATE.md`, `scaffold/stacks/godot/tasks/_TEMPLATE.md` | Criteri stabili e prerequisiti per evidenze ripetibili |
| `scaffold/common/AGENTIC.md`, `scaffold/common/AGENTS.md`, `docs/decisioni.md` | Brief, ruoli e ripresa senza cronologia |
| `scaffold/common/tools/task-herdr.sh` | Adattatore Herdr con avvio separato per task o revisione |
| `tests/`, `dist/SKILL.single.md` | Casi di regressione, pilota riproducibile e pacchetto aggiornato |
| `docs/retrospettive/` | Evidenze, azioni, esiti e lezioni da riusare nelle evolutive |
| `docs/verifiche-di-blocco.md` | Ripartizione dei controlli, prerequisiti per riusare una prova ed esiti |

I task che toccano gli stessi file del motore sono ordinati tramite dipendenze.
Il caso di regressione prioritario è un merge con una revisione valida per un vecchio SHA.
Altri errori da riprodurre sono due claim concorrenti per l'ultimo slot, push rifiutato,
interruzione dopo la pubblicazione, e ripresa del task in un secondo clone.

## 4. Fuori scopo

- Servizio centralizzato, dashboard nuova e sincronizzazione di sessioni o credenziali.
- Release automatica su `main`, approvazione autonoma del freeze e migrazione delle vecchie chat.
- Adattamenti per tutti gli hosting o branch protection al primo pilota. Il remoto di
  prova deve offrire i permessi di ramo richiesti oppure usare un ambiente equivalente controllato.

## 5. Task

| ID | Obiettivo | Dipende da |
|---|---|---|
| T-000-01 | Stati, transizioni e criteri con ID | — |
| T-000-02 | Worktree locali, prenotazione e cap | 01 |
| T-000-03 | Consegna ripetibile con `deliver` | 02 |
| T-000-04 | Referto per criterio e budget di revisione | 03 |
| T-000-05 | Integrazione, identità operative e gate umani | 04 |
| T-000-06 | Brief e contesto persistente dei ruoli | 04 |
| T-000-07 | Avvio diretto e adattatore Herdr | 06 |
| T-000-08 | Metriche per task e baseline | 04 |
| T-000-09 | Autocollaudo con sostituzione del client | 08, 11 |
| T-000-10 | Retrospettiva del pilota e azioni di miglioramento | 09 |
| T-000-11 | Verifiche di blocco e riuso delle evidenze | 05, 07 |

## 6. Criteri di accettazione del pilota

1. **Sul Mac**, una spec piccola congelata da una persona guida un task completo.
   Lo specialista prepara il brief, il worker consegna e una sessione nuova lo
   revisiona. Con cap a uno, sviluppo, consegna, revisione e integrazione si
   susseguono. Il pannello Herdr mostra il ruolo attivo e la coda riflette i passaggi.
2. **Su due cloni distinti dello stesso remoto** (anche sulla stessa macchina, senza
   richiedere un secondo PC), i due operatori usano identità operative distinte. Due task
   indipendenti possono proseguire in parallelo. Uno riceve un rilievo, viene salvato
   e sospeso. L'altro clone lo riprende da Git con un'identità, client o modello diverso,
   senza importare chat. Il nuovo commit riceve un referto nuovo e il risultato diventa
   visibile in entrambe le code.
3. I test dimostrano che referti incompleti, SHA superati, un terzo giro automatico
   e permessi insufficienti bloccano le azioni previste. La chiusura del task può
   essere ricostruita da un clone fresco.
4. Un clone fresco da GitHub installa la skill in un repo di prova e usa i file
   del pacchetto. Il collaudo include un avvio senza Herdr, una verifica locale
   con worktree senza push e il rifiuto di un terzo claim con cap a due.
5. Si registrano durata, token quando disponibili, esito al primo giro, attese e
   costo del coordinamento. Si documenta la baseline a singolo agente. Due task
   bastano per convalidare il passaggio di consegne e produrre misure iniziali.
6. La retrospettiva collega almeno un'osservazione a una prova o a un commit e
   traduce una lezione in un test, una modifica di processo o un task di follow-up.
   Da un clone fresco un altro client risale dall'indice alla lezione e alla sua azione.
7. I due task di sviluppo superano le proprie prove mirate. Un task di verifica
   dipendente da entrambi esegue una sola build ampia sul blocco integrato.
   Il report registra quante build ampie sono state eseguite, la durata e
   l'eventuale costo CI. Una prova fallita o superata dagli input blocca il
   gate di rilascio fino alla verifica sul blocco corretto.

## 7. Decisioni da confermare al freeze

- **Budget.** La bozza interpreta «due giri» come due revisioni automatiche totali.
  Se ne serve una terza, anche per uno SHA cambiato dopo l'approvazione, si scala
  a una persona.
- **Cap.** Due writer attivi di default, massimo tre configurabile. Specialista,
  orchestratore e revisore non occupano uno slot worker.
- **Registrazione del referto.** Il revisore produce il contenuto in sola lettura.
  L'orchestratore lo importa e aggiorna Git tramite il comando di revisione.
