# Flusso di sviluppo

Leggi [WORKFLOW.md](WORKFLOW.md) e la configurazione in `.taskflow`. Se `AGENTIC=1`,
usa il [flusso agentico](AGENTIC.md) e applica il ruolo assegnato dall'orchestratore.
Prima di modificare codice, verifica task, spec congelata e worktree. Registra
consegne e verdetti con gli strumenti del repository.

Quando in `.taskflow` è attivo `REQUIRE_HUMAN_TEST=1`, le responsabilità sono
separate: l'agente esegue *deliver + review* (implementazione, consegna e
revisione indipendente), mentre la *verifica manuale* e l'*autorizzazione a
merge/push* spettano all'umano tramite `bash tools/task.sh confirm-test <task>`
prima di `finish`. Il bypass `--skip-human-test` è consentito solo su istruzione
esplicita dell'utente.
