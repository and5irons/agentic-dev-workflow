# Retrospettiva di SPEC-000: pilota della fattoria agentica

Scheda curata a mano per [T-000-10](../../tasks/SPEC-000/T-000-10-retrospettiva-e-azioni-di-miglioramento.md)
(RF-9 di [SPEC-000](../../specs/SPEC-000-fattoria-agentica.md)). La base è la bozza
generata con `bash tools/task.sh retro SPEC-000` e riletta con
`bash tools/task.sh retro SPEC-000 --metrics`. Il marker di bozza è stato rimosso:
una nuova esecuzione di `retro` non sovrascrive questa scheda.

Le proposte qui sotto restano **proposte** finché una persona non le conferma o
le scarta in `docs/decisioni.md` (voce non ancora scritta: T-000-10 non tocca quel file).

## Fonti

| Fonte | Cosa contiene |
|---|---|
| [docs/pilota-esiti.md](../pilota-esiti.md) | Prove eseguite: clone fresco, file singolo, Herdr 0.9.5 con `pi`, due cloni distinti, fixture locale con `MAX_WORKERS=1` e blocco del terzo giro. |
| [docs/pilota-mac-dell.md](../pilota-mac-dell.md) | Piano delle due fasi (Mac con una sessione per volta, poi due cloni sullo stesso remoto). |
| [docs/pilota-metriche.md](../pilota-metriche.md) | Formato delle misure, regole `ND`/`NA`, baseline con un agente singolo. |
| `tasks/SPEC-000/*.md` e `reviews/T-000-0{5,6,7,8,9}/` | Log dei task con SHA delle consegne e dei referti. |

## Misure

Misure automatiche dallo snapshot Git `0d36cf115a70293ec0efc4becb385fba47cba615`
(output di `retro SPEC-000 --metrics`). Tempi in secondi, `n/d` = non disponibile.

| task | attivo_s | attesa_s | totale_s | attesa_revisione_s | attesa_umana_s | rilavorazione_s | sessioni_abbandonate_s | giri_respinti | sessioni_abbandonate | token |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| T-000-01 | n/d | n/d | 720 | n/d | 240 | 0 | 0 | 0 | 0 | n/d |
| T-000-02 | n/d | n/d | 23280 | n/d | 180 | 0 | 0 | 0 | 0 | n/d |
| T-000-03 | n/d | n/d | 1200 | n/d | 120 | n/d | 0 | 1 | 0 | n/d |
| T-000-04 | 360 | 53100 | 53460 | 1260 | 51840 | 0 | 0 | 0 | 0 | n/d |
| T-000-05 | 900 | 900 | 1800 | 600 | 240 | 600 | 0 | 1 | 0 | n/d |
| T-000-06 | 300 | 1140 | 1440 | 1020 | 120 | 0 | 0 | 0 | 0 | n/d |
| T-000-07 | 240 | 360 | 600 | 300 | 60 | 0 | 0 | 0 | 0 | n/d |
| T-000-08 | 240 | 480 | 720 | 300 | 180 | 0 | 0 | 0 | 0 | n/d |
| T-000-09 | 39780 | 144180 | 183960 | 60 | 0 | 0 | 39540 | 0 | 2 | n/d |
| T-000-10 | n/d | n/d | n/d | 0 | 0 | 0 | 0 | 0 | 0 | n/d |
| T-000-11 | 900 | 73920 | 74820 | 71820 | 2100 | 0 | 0 | 0 | 0 | n/d |
| T-000-12 | 120 | 240 | 360 | 240 | 0 | 0 | 0 | 0 | 0 | n/d |
| TOTALE | n/d | n/d | n/d | n/d | 184680 | n/d | 39540 | 2 | 2 | n/d |

Il totale attivo noto è 42840 s (riga `LIVELLO_MODELLO`), ma copre solo i task con
`attivo_s` disponibile. T-000-10 è ancora in corso: la sua riga non è completa e non
va sommata.

### Dati mancanti (dichiarati, non stimati)

- **Token e costi API:** `n/d` per tutti i task (`token_misure` = 0). Il client non li
  espone alla CLI e non esiste un TSV del pilota con token reali. Nessun costo API è riportato.
- **Tempo attivo** `n/d` per T-000-01, T-000-02, T-000-03 e T-000-10.
- **Modello effettivo:** `modello=n/d` nelle note di consegna e di referto di T-000-09 e
  T-000-11 e colonna `modello` vuota nel report.
- **Build e costo CI reali:** non registrati. I valori 230 s e 0,12 EUR citati nella consegna di
  T-000-08 vengono dalla fixture sintetica `tests/fixtures/pilota-metriche.tsv` e **non** sono misure del pilota.
- **Baseline con un agente singolo:** nessuna misura trovata in `docs/pilota-esiti.md` né nel
  repository. Il confronto fattoria/baseline previsto da RF-8 non è quindi eseguito.
- **Prova fisica Mac–Dell:** non eseguita. La SPEC-000 è stata emendata per accettare due
  cloni distinti, anche sulla stessa macchina (T-000-09, AC-2).
- **Coordinamento** (`coordinamento_s`) `n/d` per ogni task.

## Cosa è successo

I fatti sono verificabili da Git: task, SHA e referti indicati.

### F1 · Un referto negativo ha trovato un difetto reale in T-000-03

- **Evidenza.** Review `changes` su `affa357bd1e0d16ed6775bfed63c866b7cad7807`
  (log di T-000-03, 2026-12-06T08:13Z): dopo `deliver` il task `in-review` non era
  né revisionabile né integrabile. Approvato in giro 2 su
  `78e838b275c34309421ec5c4c2e75008cd1b867a` (08:22Z), `done` alle 08:24Z.
- **Impatto misurato.** `giri_respinti`=1, `totale_s`=1200. `rilavorazione_s` resta `n/d`.
- **Verifica dopo la correzione (fatto).** Il revisore ha riportato `tests/test.sh` con 354 ok e 0 falliti
  e il flusso `claim` → `worktree` → `submit` → `deliver` → `review` → `finish` provato a mano.
- **Ipotesi.** Il caso `deliver` → `review` → `finish` end-to-end non era coperto prima della consegna.

### F2 · Un secondo difetto sostanziale in T-000-05, trovato da prova manuale del revisore

- **Evidenza.** `reviews/T-000-05/round-1.json`, SHA `f25acd1f91f2beba2d862056c9c57b033f51f8b5`,
  AC-3 `fallito`: `delivery_base` registrava il `HEAD` del checkout di controllo e non la
  base dello SHA revisionato. Con un commit applicativo entrato in `develop` prima di
  `deliver`, `finish` senza `--verify` integrava senza prove sulla combinazione effettiva.
  Corretto in `5f779ee7acd2a13c122284092fe1ab23f3af816b`, approvato in `round-2.json`.
- **Impatto misurato.** `giri_respinti`=1, `rilavorazione_s`=600, `totale_s`=1800.
  La consegna dichiarava 451 test verdi: la suite non copriva questo caso.
- **Ipotesi.** Nei test mancava lo scenario «`develop` avanza prima di `deliver`».
  Il revisore l'ha trovato perché ha riprodotto il flusso a mano.

### F3 · Tre task hanno richiesto una seconda consegna dopo un merge di `develop`

- **Evidenza (log dei task).** T-000-02: approvato su `be687ebf…`, poi riapprovato su
  `2f77c467b3befa3ea0dcec4b5c682b3c04778e73` dopo il merge di `develop`.
  T-000-04: `d090bd4912dba721907e4e052dae5662701edd12` → `a072d8eb58ac5885bf794421aa2526ddc9de1e3b`
  («Riapertura della consegna dopo merge develop», sospensione e nuovo `claim`).
  T-000-11: `61fcf45ed3cca9bac08753ee68d252adbde6af2b` → `ffc0a76b14fed1b1f2307c77cd2fd26b4a4ec267`
  («Riapertura per integrare develop e sottoporre il nuovo SHA al giro 2»).
  In T-000-04 il revisore ha confermato che il diff era identico riga per riga a quello approvato.
- **Impatto misurato.** Un secondo giro di revisione per ciascun task e un nuovo `deliver`.
  Per T-000-04 `attesa_s`=53100 e per T-000-11 `attesa_s`=73920, ma in gran parte attesa
  umana o di revisione: il report non separa quanto sia dovuto al merge.
- **Ipotesi.** `develop` avanzava in parallelo sugli stessi file del motore (`tools/task.sh`).
  Il costo in tempo del solo rework non è misurato.

### F4 · T-000-09 è stato sospeso due volte, con 39540 s contati come sessioni abbandonate

- **Evidenza.** Log di T-000-09: sospensioni del 2026-12-08T22:38Z e del 2026-12-10T14:05Z
  («restano le prove fisiche con Herdr e macchina Dell + baseline»). Consegna finale
  `0ec03c02f6363b5f8d1b78e571ff1b49b1b716ec`, approvata al giro 1 (`reviews/T-000-09/round-1.json`,
  AC-1..AC-5 `passato`), con prova reale Herdr 0.9.5 + `pi` (`w1`, `agent_prompted`)
  riportata in [docs/pilota-esiti.md](../pilota-esiti.md).
- **Impatto misurato.** `totale_s`=183960, `attivo_s`=39780, `attesa_s`=144180,
  `sessioni_abbandonate`=2, `sessioni_abbandonate_s`=39540, `sprecato_s`=39540.
- **Ipotesi.** La metrica conta come «abbandono» il tempo fra sospensione e ripresa;
  è plausibile che gran parte sia attesa di prerequisiti fisici (client, Herdr, seconda macchina)
  e non lavoro perso. Il log non permette di verificarlo.

### F5 · Le revisioni hanno lasciato rilievi non bloccanti, poi indirizzati

- **Evidenza.** T-000-01 (review approve `644187c5…`): `tools/task.sh` del repo non aggiornato,
  macOS bash 3.2 non verificato perché senza CI. T-000-07 (`f0c87dc1…`): riallineare
  `AGENTIC.md` allo scaffold e gestire `docs/decisioni.md` assente. T-000-11 (`ffc0a76b…`):
  `pgrep` globale fragile, suite non aggregate in `tests/test.sh`, claim forte a un worker base.
  Questi punti sono diventati RF-1..RF-6 di [SPEC-010](../../specs/SPEC-010-rifiniture-emerse-dalle-revisioni.md)
  e T-000-12 ha allineato `tools/` allo scaffold (`3a92874707b1ecdcb64d677412c17e5cf84d73d3`).
- **Impatto.** Non misurato; nessun tempo di recupero registrato.

### F6 · Pratiche riuscite da ripetere

- **Revisore in sessione fresca con prova manuale** (F1, F2): ha trovato due difetti che la suite del worker non vedeva.
- **Passaggio da Git fra due cloni** (T-000-09, AC-2): ripresa dello stesso task con altra identità, nuovo SHA
  (`1d66908425…`, `6d1a6b2d0b…` nella fixture di `tests/pilot.sh`), senza importare chat.
- **Task piccoli** (T-000-12, T-000-07, T-000-08): 360, 600 e 720 s di totale misurati.
  Che la piccola dimensione sia la causa dei tempi brevi resta un'ipotesi.
- **Pilota ripetibile:** `bash tests/pilot.sh --fast` e `bash tests/pilot.sh --clone <remoto> <ramo>` riproducono clone
  fresco, file singolo, due cloni, `MAX_WORKERS=1` e terzo giro bloccato.
- **Dichiarare i limiti nel referto.** I revisori hanno scritto «Non verificato: macOS bash 3.2»
  (T-000-01, T-000-02) invece di presentarlo come passato.

### F7 · Questa retrospettiva generata non ha trovato candidati

- **Evidenza.** La bozza di `retro SPEC-000` riportava «I log letti non contengono problemi ricorrenti».
  I referti negativi di T-000-03 e T-000-05 non hanno `categoria=nome` in `evidence`, né i log
  hanno `manuale=nome`, che servono a raggruppare i problemi (`AGENTIC.md`).
- **Ipotesi.** Con le categorie F1 e F2 sarebbero comparsi come candidati. Non verificato.

## Azioni concordate

Stato di ogni azione: **proposta** (da confermare in `docs/decisioni.md`) o **in corso/chiusa** quando
esiste già un task. Nessun referente è un nome non presente nel repository: si indica il ruolo o il task.

| ID | Da | Azione | Referente o task | Verifica prevista | Stato |
|---|---|---|---|---|---|
| A-1 | F5 | Riallineare copie in radice, suite unica, livello al claim, input sicuri, guida per progetti nuovi. | [SPEC-010](../../specs/SPEC-010-rifiniture-emerse-dalle-revisioni.md): T-010-01..T-010-05, T-000-12 | Test di allineamento `tools/` e `AGENTIC.md` allo scaffold (T-010-01); `bash tests/test.sh` verde; i task di SPEC-010 `done`. Al momento della scheda T-010-04 risulta `in-review` | In corso |
| A-2 | F7 | Aggiungere `categoria=nome` a ogni rilievo del referto e `manuale=nome` ai passi manuali ripetuti. | Revisore (profilo `agents/reviewer.md`) e orchestratore; meccanismo già in [SPEC-003](../../specs/SPEC-003-prerequisiti-squadra-e-retrospettiva.md) e [SPEC-013](../../specs/SPEC-013-retrospettiva-automatica-e-un-solo-abbon.md) | La prossima `bash tools/task.sh retro SPEC-NNN` mostra almeno un candidato raggruppato per categoria quando ci sono rilievi | Proposta |
| A-3 | F1, F2, F3 | Per ogni task che tocca `tools/task.sh` o lo scaffold: eseguire il merge di `develop` e le prove mirate prima di `deliver`, e coprire con un test il caso «`develop` avanza prima di `deliver`». | Orchestratore della prossima evolutiva, nel brief del worker; correzione di base già in T-000-05 (`5f779ee7…`). Visibilità del ritardo di `develop`: [SPEC-025](../../specs/SPEC-025-postazione-ritardo-e-allineamento-di-dev.md) (`done`) | Nel prossimo ciclo `retro --metrics` mostra zero task con seconda consegna dovuta a un merge di `develop` (log senza «Riapertura … merge develop») | Proposta |
| A-4 | Dati mancanti | Raccogliere un TSV reale del ciclo con token per ruolo, modello effettivo, build e costo CI, e una baseline con un agente singolo sugli stessi criteri. | Orchestratore della prossima evolutiva. Formato: [docs/pilota-metriche.md](../pilota-metriche.md) (T-000-08). Modello nell'owner: T-017-05 (`done`) | `bash tools/task.sh retro SPEC-NNN --pilot <tsv>` produce token, modello e baseline senza `n/d` non giustificati. Dove il client non li comunica resta `ND` dichiarato | Proposta |
| A-5 | F4 | Spezzare i task di collaudo con prerequisiti fisici (Herdr, secondo clone o macchina) in task atomici e dichiarare i prerequisiti in `requires`, così un task non resta sospeso in attesa. | Specialista che prepara la prossima spec; regola di atomicità già in [SPEC-017](../../specs/SPEC-017-migliorie-dal-campo-atomicit-tempi-di-bu.md) RF-2 (T-017-02, `done`); preflight di [SPEC-003](../../specs/SPEC-003-prerequisiti-squadra-e-retrospettiva.md) | Nel prossimo collaudo `sessioni_abbandonate` = 0 nel report e nessun `suspended` per prerequisiti | Proposta |
| A-6 | Dati mancanti | Decidere se serve la prova su due macchine fisiche. Il pilota ha provato due cloni distinti sullo stesso Mac; il collaudo a due cloni è già in [T-001-07](../../tasks/SPEC-001/T-001-07-collaudo-su-se-stessa.md) (`done`), ma nessun task copre due macchine. | Persona responsabile del progetto (decide). Nessun task esiste: va creato solo se la persona lo richiede | Se richiesta: referto con esito per ogni criterio e identità distinte sulle due macchine. Altrimenti il limite resta dichiarato in questa scheda | Da decidere |
| A-7 | F5, F6 | Nei brief e nei referti dichiarare le prove non eseguibili (macOS bash 3.2, Linux, CI assente) invece di ometterle. | Revisore; il profilo `agents/reviewer.md` e `AGENTIC.md` prevedono già `non verificabile` con il motivo | Ogni referto ha `non verificabile` o una nota esplicita per ogni prova non rilanciata | Proposta |

Le specifiche `SPEC-014`, `SPEC-015`, `SPEC-017` e `SPEC-018`..`SPEC-027` nascono da segnalazioni e feedback
sull'uso reale (si veda l'origine di ciascuna spec). Non sono qui presentate come risposta a
una lezione precisa del pilota, tranne i collegamenti indicati nella tabella.

## Cosa entra nella prossima evolutiva

Priorità proposta: A-4 e A-3 (colmano il dato mancante e il costo ricorrente di rework), poi A-2 e A-5.
A-1 prosegue nei task già esistenti. A-6 si apre solo se una verifica su due macchine è richiesta.
La spec successiva richiama le lezioni F1–F4 e F7 nei criteri o nel piano di test.

## Chiusura delle azioni

Un'azione si chiude quando la «Verifica prevista» ha un esito osservato (comando, referto o SHA)
annotato in questa scheda con data. A fine di ogni evolutiva l'orchestratore controlla che ogni
azione abbia una prova o un follow-up esplicito.
