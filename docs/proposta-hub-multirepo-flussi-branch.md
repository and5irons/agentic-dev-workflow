# Proposta evolutiva — Macro-requisito su Hub multi-repo con flussi di branch per repository e governo da Dashboard

## 1. Contesto e bisogno operativo

In un progetto gestito con struttura `hub-multi-repo`:
- I requisiti nascono come **un unico macro-requisito sull'hub** (es. una funzionalità o un fix cross-platform che coinvolge app Android, app iOS, config o moduli condivisi).
- Una volta congelato il macro-requisito sull'hub, devono partire le **lavorazioni prenotate sui singoli repository fratelli**, ma **ogni repository fratello ha un proprio flusso di branch permanenti**:

| Repo (`REPOS`, esempio) | Store / Prod | Release / Test | Sviluppo corrente | Branch separati |
|---|---|---|---|---|
| `android` | `master` | `release` | `develop` | feature/fix dedicati |
| `ios` | `master` *(o `main`)* | `develop-4.0.n` | `develop` | feature/fix dedicati |
| `config` | — | — | `develop` | branch per versione/spec |

### Flusso desiderato end-to-end
1. **Macro-requisito unico su hub:** creato in `draft`, rivisto e congelato (`freeze`) anche direttamente dalla dashboard.
2. **Prenotazione obbligatoria dall'hub:** ogni lavorazione sui repo fratelli parte sempre da un task prenotato sull'hub (`claim`), così nessun agente o sviluppatore tocca codice senza lock remoto.
3. **Lavorazione isolata sul ramo giusto del fratello:** `worktree` stacca il ramo di lavoro dal ramo corretto **di quel repository** (es. `release` su `android`, `develop-4.0.n` su `ios` per un fix in collaudo; oppure `develop` per uno sviluppo standard; oppure un branch separato esplicito).
4. **Consegna e revisione indipendente:** `submit` → `deliver` → `review` (con referto JSON su SHA consegnato).
5. **Chiusura con merge multi-ramo (primario + backport) e conferma sull'hub:**
   - `finish` integra lo SHA approvato sul ramo primario del repo fratello (es. `release` su `android`, `develop-4.0.n` su `ios`).
   - Il sistema registra automaticamente i **backport dovuti** sui rami secondari dello stesso repo fratello (es. `develop`) in `backport_pending`.
   - Una volta completati anche i backport, lo stato finale viene **confermato sull'hub**; la macro-spec passa a `done` solo quando tutti i task **e** tutti i backport sono chiusi e confermati sull'hub.

---

## 2. Limiti attuali (`v0.5.0`)

Oggi `agentic-dev-workflow` supporta già `REPOS`, `BASE_BRANCH_<repo>`, `FINISH_MODE_<repo>`, `spec_type`, `base_branch`, `merge_into`, `backport_pending` e freeze da dashboard, ma presenta 4 limiti rispetto a questo flusso:

1. **Rami permanenti solo globali in `.taskflow`:** `BRANCH_DEV`, `BRANCH_RELEASE`, `BRANCH_STORE` e `HOTFIX_MERGE_INTO` sono definiti una sola volta a livello di hub, non per singolo repository fratello (`_<repo>`).
2. **`base_branch` e `merge_into` solo a livello di SPEC:** una singola macro-spec su hub può dichiarare un solo `base_branch` e un solo `merge_into`. Se un repo fratello deve partire da `release` (`merge_into: release, develop`) e un altro da `develop-4.0.n` (`merge_into: develop-4.0.n, develop`), oggi si è costretti a spezzare il macro-requisito in più spec separate.
3. **Chiusura backport non ancora integrata nel ciclo completo multi-repo:** manca un comando uniforme (e una vista chiara in dashboard) per eseguire/confermare il backport sui rami secondari del repo fratello e chiudere il cerchio sull'hub.
4. **Dashboard (`board-view.py`) non ancora orientata al macro-requisito multi-repo:** serve visibilità immediata per piattaforma/repo, rami base/destinazione di ogni task, stato prenotazioni, backport pendenti e azioni guidate dalla dashboard.

---

## 3. Requisiti funzionali

### RF-1 — Configurazione dei rami permanenti per repository in `.taskflow`
Estendere `.taskflow` (e `tools/init-wizard.sh` / `tools/task.sh check`) con suffisso `_<repo>` per i repository dichiarati in `REPOS`:

```ini
BRANCH_STORE_android=master
BRANCH_RELEASE_android=release
BRANCH_DEV_android=develop
HOTFIX_MERGE_INTO_android="release, develop"

BRANCH_STORE_ios=master
BRANCH_RELEASE_ios=develop-4.0.n
BRANCH_DEV_ios=develop
HOTFIX_MERGE_INTO_ios="develop-4.0.n, develop"
```

- Se una chiave `_<repo>` è assente, ricade sulla chiave globale (`BRANCH_DEV`, `BRANCH_RELEASE`, `BRANCH_STORE`, `HOTFIX_MERGE_INTO`) o su `BASE_BRANCH_<repo>`.
- `task.sh check` valida che i nomi ramo siano sintatticamente validi e coerenti con i repo dichiarati in `REPOS`.

### RF-2 — Politica branch per-task derivata da `spec_type` + `repo:` (con override esplicito)
Consentire di mantenere **un unico macro-requisito sull'hub** (`SPEC-NNN`) con task su repo diversi che risolvono ciascuno il proprio flusso di branch:

- Nel front matter del task (`tasks/SPEC-NNN/T-NNN-NN-*.md`) supportare campi opzionali:
  - `base_branch:` (se omesso, derivato da `spec_type` della spec + configurazione del `repo:` del task)
  - `merge_into:` (lista separata da virgola o `none`; se omessa, derivata da `spec_type` + `repo:`)
- Regole di risoluzione automatica per un task con `repo: <r>`:
  - `spec_type: standard` → `base_branch = BRANCH_DEV_<r>`, `merge_into = BRANCH_DEV_<r>`
  - `spec_type: hotfix` → `base_branch = BRANCH_RELEASE_<r>`, `merge_into = HOTFIX_MERGE_INTO_<r>` (es. `android`: `release, develop`; `ios`: `develop-4.0.n, develop`)
  - `spec_type: standalone` → `base_branch` esplicito, `merge_into: none`
  - `spec_type: custom` → `base_branch` e `merge_into` espliciti sul task (o sulla spec se uguali per tutti)
- `worktree`, `deliver`, `review` e `finish` devono risolvere `task_primary_target` e `init_backports` leggendo prima il task (poi fallback alla spec, poi alla config del repo).

### RF-3 — Comando `backport` e conferma chiusura sull'hub
- Al `finish` di un task con `merge_into` multi-ramo (es. `release, develop`):
  1. Integra lo SHA approvato nel primo ramo (`release` / `develop-4.0.n`).
  2. Imposta `backport_pending` con i rami residui (`develop`) sul file task nell'hub.
  3. La macro-spec non passa a `done` finché esistono `backport_pending` aperti.
- Introdurre `bash tools/task.sh backport T-NNN-NN --into <ramo>` (o `--all`):
  - Esegue cherry-pick / merge dello SHA approvato sul ramo secondario del repo fratello (o apre PR se `FINISH_MODE_<repo>=pr`).
  - Registra commit/PR nel log del task sull'hub, aggiorna `backport_pending` e, quando vuoto, conferma la chiusura definitiva del task sull'hub.
  - Quando tutti i task e tutti i backport della macro-spec sono confermati sull'hub, la spec passa a `done` (e genera la retrospettiva).

### RF-4 — Governo del flusso dalla Dashboard (`tools/board-view.py`)
Estendere la dashboard web per gestire direttamente il flusso hub → repo fratelli → hub:
1. **Vista Macro-Spec multi-repo:**
   - Mostra per ogni spec l'avanzamento complessivo e il dettaglio raggruppato per `repo:`.
   - Per ogni task mostra esplicitamente: `repo`, `base_branch`, `merge_into`, stato prenotazione (`owner`), eventuale `backport_pending`.
2. **Azioni esplicite dalla dashboard (CSRF-safe, locali):**
   - **Freeze** della macro-spec in bozza esteso con riepilogo dei rami base/merge risolti per ogni repo prima della conferma.
   - **Avvio lavorazione prenotata** (comando/azione guidata per `claim` + `worktree` sul repo fratello corretto).
   - **Sezione "Backport e conferme su Hub" in *Decisioni tue*:** elenca i task integrati sul ramo primario ma ancora in attesa di backport sui rami secondari, con azione di avvio/conferma backport.
3. **Indicatori di attenzione:**
   - Segnala rami fuori flusso nei repo fratelli, backport mancanti o lavori chiusi nel repo fratello non ancora confermati sull'hub.

### RF-5 — Criteri di accettazione
- [ ] `task.sh check` accetta e valida `BRANCH_STORE_<repo>`, `BRANCH_RELEASE_<repo>`, `BRANCH_DEV_<repo>`, `HOTFIX_MERGE_INTO_<repo>`.
- [ ] Una singola `SPEC-NNN` (`spec_type: hotfix`) con task su due repo fratelli apre automaticamente la worktree di ciascuno dal proprio `BRANCH_RELEASE_<repo>`.
- [ ] `finish` integra sul ramo primario del fratello e popola `backport_pending` sul task nell'hub.
- [ ] `backport` completa il merge sui rami secondari e conferma la chiusura sull'hub; la spec passa a `done` solo a backport conclusi.
- [ ] La dashboard mostra per ogni task `repo`, `base_branch`, `merge_into`, `backport_pending` e consente freeze e gestione/monitoraggio dei backport.
- [ ] Test automatici end-to-end (`tests/test.sh`) con hub + due repo fratelli con rami permanenti distinti.
