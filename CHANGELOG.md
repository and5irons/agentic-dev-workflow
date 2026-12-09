# Changelog

## 0.3.0

- Corsie future con `lane-sync` e `promote` (gate umano), collaudate end-to-end.
- `tools/avvia.sh`: postazione in background con `--stato` e `--stop`; si apre anche all'avvio dei ruoli.
- Worktree in `../<repo>.worktrees/`, rimosse al finish se pulite; `check` sulle dipendenze della spec.
- `retro` con bozza, candidati riusa/crea e misure per livello e modello.
- Copie in radice allineate allo scaffold e verificate da un test.

## 0.2.0

- Referto di revisione per criterio con budget di giri e decisione umana oltre il secondo.
- Squadra per tecnologia (`install.sh --team`), livelli `base|forte`, `who-can`.
- Corsie per le evolutive future e verifiche di blocco.

## 0.1.0

- Skill autonoma derivata da spec-task-workflow 1.2.0.
- Worktree per task, consegna via Git, revisione indipendente sullo SHA e integrazione del commit approvato.
- Passaggio tra cloni con `submit → pause → claim → worktree`.
- Launcher Herdr per aprire sessioni nuove con Claude Code, Codex, Cursor Agent CLI e Grok Build.
