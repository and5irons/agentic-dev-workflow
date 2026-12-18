# Flusso di sviluppo

Leggi [WORKFLOW.md](WORKFLOW.md) e la configurazione in `.taskflow`. Se `AGENTIC=1`,
usa il [flusso agentico](AGENTIC.md) e applica il ruolo assegnato dall'orchestratore.
Prima di modificare codice, verifica task, spec congelata e worktree. Registra
consegne e verdetti con gli strumenti del repository.

Il motore predefinito delle specifiche per i nuovi progetti è **Spec-Driven Development
nativo** (`SPEC_ENGINE=sdd`, puro Markdown + Git, zero dipendenze esterne): ogni spec
usa `specs/SPEC-NNN/requirements.md` (notazione EARS `R1.AC1` + `Acceptance check:`) e
`specs/SPEC-NNN/design.md`, validati con `bash tools/task.sh validate-spec SPEC-NNN [--json]`
e sigillati per fase da una persona con `bash tools/task.sh approve-phase SPEC-NNN requirements|design|tasks`
prima di `freeze` (bypass esplicito `--skip-sdd-check "<motivo>"`). I task restano
**task atomici autonomi** (`tasks/SPEC-NNN/T-NNN-NN-*.md`) con `covers:` tracciati via
`bash tools/task.sh trace SPEC-NNN [--json|--markdown]`. In alternativa sono supportati
l'**adapter opzionale Walden** (`SPEC_ENGINE=walden` o `--walden-feature <slug>`,
`sync-walden-tasks`, `new-task --walden-task`, sonda `tools/probes/walden.sh`: CLI mai
installata automaticamente e file `.walden/` mai modificati a mano) e il fallback
`SPEC_ENGINE=legacy` (default retrocompatibile sui progetti esistenti, anche in `--upgrade` opt-in).

Per riprendere una fase agentica, usa la sezione del tuo ruolo e il brief
portabile in [AGENTIC.md](AGENTIC.md). Verifica task, checkout, SHA e prove
assegnate dai file versionati e dal registro Git. Quando prepari un’evolutiva,
parti dall’indice in `docs/retrospettive/README.md` e collega le lezioni
pertinenti a criteri, test o decisioni.

Quando in `.taskflow` è attivo `REQUIRE_HUMAN_TEST=1`, le responsabilità sono
separate: l'agente esegue *deliver + review* (implementazione, consegna e
revisione indipendente), mentre la *verifica manuale* e l'*autorizzazione a
merge/push* spettano all'umano tramite `bash tools/task.sh confirm-test <task>`
prima di `finish`. Il bypass `--skip-human-test` è consentito solo su istruzione
esplicita dell'utente.

**Delega sempre a subagenti asincroni (o Herdr) — finestra principale sempre libera:**
quando prendi in carico un task (implementazione, revisione o analisi), avvia **sempre**
un subagente asincrono (`subagent` con `async: true` / `pi-subagents`) oppure una
sessione dedicata con **Herdr** (`tools/task-herdr.sh`) nella worktree del task. Non
eseguire lavori lunghi nella finestra di conversazione principale: la sessione principale
deve restare **sempre libera e reattiva** affinché eventuali riscontri o richieste
immediate dell'utente non finiscano mai in coda.

**Autonomia del task dopo il check iniziale:** una volta approvata e congelata la
spec e preso in carico un task, concentra tutti i check e gli eventuali permessi o
chiarimenti bloccanti **all'inizio** (preflight, fattibilità build/test, policy rami);
superato il check iniziale, conduci il task in autonomia fino al termine senza
richieste intermedie all'utente (fermandoti solo per blocchi reali, escalation a
budget esaurito o gate finale `REQUIRE_HUMAN_TEST=1`).
