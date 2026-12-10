# Collaudo reale SPEC-015 — Ramo base protetto e progetti multi-repo

Data: 2026-12-10
Task: `T-015-05`
Owner: `valerio/claude@mac` · Revisore: `valerio/codex@mac`

---

## Parte 1 · Repo GitHub con `develop` protetto, `STATE_BRANCH` e `FINISH_MODE=pr` (AC-1)

Repository di prova pubblico creato su GitHub:
`https://github.com/valerio-svg/taskflow-collaudo-spec015-pr`

### 1.1 Installazione e protezione del ramo `develop`

```bash
bash install.sh --agentic --state-branch taskflow/state --finish-mode pr --base develop --ci none .
```

Output rilevante:

```text
✓ .taskflow (base: develop)
✓ .taskflow: STATE_BRANCH=taskflow/state (stato separato da develop: lo crea il primo comando di stato)
✓ .taskflow: FINISH_MODE=pr
✓ Hook attivi (core.hooksPath=tools/hooks)
✗ Ramo di stato taskflow/state mancante: lo crea dal ramo develop il primo comando di stato (es. claim) dal checkout di develop.
```

Protezione attivata su `develop` via API GitHub (`enforce_admins: true`, `required_pull_request_reviews`):

```bash
gh api -X PUT repos/valerio-svg/taskflow-collaudo-spec015-pr/branches/develop/protection \
  --input - <<'JSON'
{
  "required_status_checks": null,
  "enforce_admins": true,
  "required_pull_request_reviews": { "required_approving_review_count": 0 },
  "restrictions": null
}
JSON
```

Verifica del blocco dei push diretti su `develop`:

```bash
git push origin develop
```

```text
remote: error: GH006: Protected branch update failed for refs/heads/develop.
remote:
remote: - Changes must be made through a pull request.
 ! [remote rejected] develop -> develop (protected branch hook declined)
```

### 1.2 Ciclo completo del task `T-000-01` (da `freeze` a `finish` in modalità PR)

```bash
bash tools/task.sh new-spec "Saluto applicativo"
bash tools/task.sh new-task SPEC-000 "Aggiorna src/app.txt"
# freeze crea il ramo di stato taskflow/state da develop; si committano spec e task lì e si congela
bash tools/task.sh freeze SPEC-000
bash tools/task.sh claim T-000-01
bash tools/task.sh worktree T-000-01
```

Output:

```text
→ Creato il ramo di stato taskflow/state da develop (e3098a25ffa5).
✓ Sei sul ramo di stato taskflow/state: da qui si gestiscono spec e task.
...
✓ SPEC-000 congelata: i task sono prenotabili.
✓ T-000-01 prenotato da valerio/claude@mac.
Preflight T-000-01 su valerio/claude@mac:
  ok     nessun requires: bastano git e shell
Preparing worktree (new branch 'task/T-000-01-aggiorna-src-app-txt')
HEAD is now at e3098a2 chore: installa flusso agentic con STATE_BRANCH e FINISH_MODE=pr
```

Sviluppo nella worktree, `submit`, `deliver`, `review` (da `valerio/codex@mac`) e `finish`:

```bash
(cd ../pr-repo.worktrees/T-000-01 && echo "v2" >> src/app.txt && git add src/app.txt && git commit -m "T-000-01: aggiorna src/app.txt a v2" && bash tools/task.sh submit T-000-01)
bash tools/task.sh deliver T-000-01 b102a528eb805399b0e2ef4f2695657e6bd3c595 valerio/claude@mac "src/app.txt aggiornato a v2"
TASKFLOW_ME=valerio/codex@mac bash tools/task.sh review T-000-01 --report referto-ac1.json
bash tools/task.sh finish T-000-01
```

Output:

```text
✓ T-000-01 pubblicato: b102a528eb805399b0e2ef4f2695657e6bd3c595
✓ T-000-01: consegna registrata in-review per b102a528eb805399b0e2ef4f2695657e6bd3c595.
✓ T-000-01: revisione registrata.
Automatic merge went well; stopped before committing as requested
✓ Controlli superati.
✓ Ramo di integrazione integra/T-000-01 pubblicato: b80f2ad2c5062b74dd21da1ab263b766ab82d4b6 (merge di b102a528eb805399b0e2ef4f2695657e6bd3c595 su develop).
→ PR aperta: https://github.com/valerio-svg/taskflow-collaudo-spec015-pr/pull/1
✓ Controlli superati.
✓ T-000-01 in integrazione: PR https://github.com/valerio-svg/taskflow-collaudo-spec015-pr/pull/1 verso develop. Quando è unita: task.sh sync.
```

> **Nota operativa emersa nel collaudo:** se `origin` usa un alias SSH personalizzato (es. `git@github-valerio:…`) invece di `github.com`, `task.sh` non riconosce il provider e stampa l'istruzione per aprire la PR a mano. Impostando `origin` su `git@github.com:…` e nel `.git/config` locale `url."git@github-valerio:".insteadOf "git@github.com:"`, `git` continua a usare l'alias SSH dedicato mentre `task.sh` riconosce GitHub e apre la PR automaticamente via `gh`.

Postazione durante `integrating`:

```text
Postazione — origin/taskflow/state (remote), codice su origin/develop
Strati: PR/CI github · Herdr locale non disponibile
Worker attivi: 0 su 2

in_integrazione
  T-000-01   valerio/claude@mac Aggiorna src/app.txt  [PR: https://github.com/valerio-svg/taskflow-collaudo-spec015-pr/pull/1] · PR #1 aperta · CI non disponibile
```

### 1.3 Merge della PR e chiusura con `task.sh sync`

```bash
gh pr merge 1 --merge --repo valerio-svg/taskflow-collaudo-spec015-pr
bash tools/task.sh sync
bash tools/task.sh list
bash tools/task.sh check
git fetch origin develop && git show origin/develop:src/app.txt
```

Output:

```text
✓ Controlli superati.
✓ T-000-01 chiuso: integrazione unita in develop.
✓ Worktree rimossa: /private/tmp/collaudo-spec015/pr-repo.worktrees/T-000-01
SPEC       STATO    CORSIA     TITOLO
SPEC-000   done     corrente   Saluto applicativo

TASK       STATO        OWNER              CORSIA     LIVELLO  TITOLO
T-000-01   done         valerio/claude@mac corrente   base     Aggiorna src/app.txt [consegna=b102a528eb805399b0e2ef4f2695657e6bd3c595] [approvazione=b102a528eb805399b0e2ef4f2695657e6bd3c595] [giro=1]
✓ Controlli superati.
v1
v2
```

Ultimo commit su `origin/develop`: `0981671 Merge pull request #1 from valerio-svg/integra/T-000-01`.

---

## Parte 2 · Hub con due repository fratelli (`api` e `web`) fino alla chiusura della spec (AC-2)

Struttura del collaudo: un repo `hub` (base `develop`) e due repo fratelli `api` (base `develop`) e `web` (base `integration`), ciascuno con il proprio remoto `origin`.

Configurazione `.taskflow` dell'hub:

```bash
BASE_BRANCH=develop
REMOTE=origin
BRANCH_PREFIX=task/
PUSH=1
BRANCHES=1
AGENTIC=1
REPOS="api=../api web=../web"
BASE_BRANCH_web=integration
```

> **Nota operativa emersa nel collaudo:** se un repo fratello ha `BASE_BRANCH_<nome>=main` (o `master`) con `FINISH_MODE=merge`, `finish` rifiuta il push diretto su `main` (`L'integrazione verso main spetta a una persona tramite il gate del remoto`). Per integrare su `main` occorre `FINISH_MODE_<nome>=pr`.

### 2.1 Creazione spec `SPEC-000` e due task cross-repo (`T-000-01` su `api`, `T-000-02` su `web` dipendente da `T-000-01`)

```bash
bash tools/task.sh freeze SPEC-000
bash tools/task.sh list
bash tools/task.sh available
```

Output:

```text
✓ Controlli superati.
✓ SPEC-000 congelata: i task sono prenotabili.
SPEC       STATO    CORSIA     TITOLO
SPEC-000   frozen   corrente   Nuovo endpoint e vista web

TASK       STATO        OWNER              CORSIA     LIVELLO  REPO       TITOLO
T-000-01   todo                            corrente   base     api        Aggiungi endpoint /status su api
T-000-02   todo                            corrente   base     web        Mostra /status sulla pagina web
T-000-01   todo       Aggiungi endpoint /status su api
```

### 2.2 Esecuzione `T-000-01` (`repo: api`, base `develop`)

```bash
bash tools/task.sh claim T-000-01
bash tools/task.sh worktree T-000-01
(cd ../hub.worktrees/T-000-01 && echo "/status" >> src/endpoint.txt && git add src/endpoint.txt && git commit -m "T-000-01: aggiungi /status in api" && bash ../hub/tools/task.sh submit T-000-01)
bash tools/task.sh deliver T-000-01 f30992c733376e4b4aa6a74ca57370a2270c2b36 valerio/claude@mac "endpoint /status aggiunto"
TASKFLOW_ME=valerio/codex@mac bash tools/task.sh review T-000-01 --report referto-t1.json
bash tools/task.sh finish T-000-01
bash tools/task.sh available
```

Output:

```text
✓ T-000-01 prenotato da valerio/claude@mac.
Preflight T-000-01 su valerio/claude@mac nel repo api (/private/tmp/collaudo-spec015/hub-test/api):
  ok     nessun requires: bastano git e shell
Preparing worktree (new branch 'task/T-000-01-aggiungi-endpoint-status-su-api')
✓ T-000-01 pubblicato nel repo api: f30992c733376e4b4aa6a74ca57370a2270c2b36
✓ T-000-01: consegna registrata in-review per f30992c733376e4b4aa6a74ca57370a2270c2b36.
✓ T-000-01: revisione registrata.
✓ Integrato il commit approvato f30992c733376e4b4aa6a74ca57370a2270c2b36 in develop del repo api: 5a3f0c947c37591127b035e473c69cd96d6ad398.
✓ T-000-01 chiuso: integrato il commit approvato f30992c733376e4b4aa6a74ca57370a2270c2b36 nel repo api.
✓ Worktree rimossa: /private/tmp/collaudo-spec015/hub-test/hub.worktrees/T-000-01
T-000-02   todo       Mostra /status sulla pagina web
```

### 2.3 Esecuzione `T-000-02` (`repo: web`, base `integration`) e chiusura della spec

```bash
bash tools/task.sh claim T-000-02
bash tools/task.sh worktree T-000-02
(cd ../hub.worktrees/T-000-02 && echo "view:/status" >> src/page.txt && git add src/page.txt && git commit -m "T-000-02: mostra /status in web" && bash ../hub/tools/task.sh submit T-000-02)
bash tools/task.sh deliver T-000-02 f85440924d1ed12e6e67d4942f24c5c25562163f valerio/claude@mac "vista /status aggiunta"
TASKFLOW_ME=valerio/codex@mac bash tools/task.sh review T-000-02 --report referto-t2.json
bash tools/task.sh finish T-000-02
bash tools/task.sh list
bash tools/task.sh board
bash tools/task.sh check
```

Output:

```text
✓ T-000-02 prenotato da valerio/claude@mac.
Preflight T-000-02 su valerio/claude@mac nel repo web (/private/tmp/collaudo-spec015/hub-test/web):
  ok     nessun requires: bastano git e shell
Preparing worktree (new branch 'task/T-000-02-mostra-status-sulla-pagina-web')
✓ T-000-02 pubblicato nel repo web: f85440924d1ed12e6e67d4942f24c5c25562163f
✓ T-000-02: consegna registrata in-review per f85440924d1ed12e6e67d4942f24c5c25562163f.
✓ T-000-02: revisione registrata.
✓ Integrato il commit approvato f85440924d1ed12e6e67d4942f24c5c25562163f in integration del repo web: c09427d23b352a95cc378dff8167c15e953b5d7f.
✓ T-000-02 chiuso: integrato il commit approvato f85440924d1ed12e6e67d4942f24c5c25562163f nel repo web.
✓ Worktree rimossa: /private/tmp/collaudo-spec015/hub-test/hub.worktrees/T-000-02
Bozza aggiornata: docs/retrospettive/SPEC-000.md
✓ Controlli superati.

SPEC       STATO    CORSIA     TITOLO
SPEC-000   done     corrente   Nuovo endpoint e vista web

TASK       STATO        OWNER              CORSIA     LIVELLO  REPO       TITOLO
T-000-01   done         valerio/claude@mac corrente   base     api        Aggiungi endpoint /status su api [consegna=f30992c733376e4b4aa6a74ca57370a2270c2b36] [approvazione=f30992c733376e4b4aa6a74ca57370a2270c2b36] [giro=1]
T-000-02   done         valerio/claude@mac corrente   base     web        Mostra /status sulla pagina web [consegna=f85440924d1ed12e6e67d4942f24c5c25562163f] [approvazione=f85440924d1ed12e6e67d4942f24c5c25562163f] [giro=1]

Postazione — origin/develop (remote)
Repo fratelli: api (develop, merge, PR/CI non disponibile) · web (integration, merge, PR/CI non disponibile)
fatti
  T-000-01   valerio/claude@mac Aggiungi endpoint /status su api  [repo: api]
  T-000-02   valerio/claude@mac Mostra /status sulla pagina web  [repo: web]
✓ Controlli superati.
```

Verifica del codice integrato sui due repository fratelli:

```text
--- api (origin/develop:src/endpoint.txt) ---
api-v1
/status
--- web (origin/integration:src/page.txt) ---
web-v1
view:/status
```
