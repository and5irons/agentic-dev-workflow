# Esiti del pilota

## Verifiche eseguite su Mac

| Prova | Evidenza |
|---|---|
| Clone fresco da GitHub e installazione | Col tag `v0.2.0` allo SHA `d4095e3e622c93e13560a016a7a0bce1ccc953dc`, l’installazione locale agentica in un repo vuoto ha superato `task.sh check`. Ripetuto il 2026-12-10 su `develop` v0.3.0 allo SHA `d7f7f75ba09753e3ab3d5e1c0ec3ae95f3251548`: `install.sh --local --agentic --ci none` + `task.sh check` superato; motore, launcher, board, guida e schema coincidono byte-a-byte con `scaffold/common/`. |
| Distribuzione a file singolo | Nel tag `v0.2.0` il file dichiarava `0.1.0`; rigenerato in `T-000-09` e riallineato a `v0.3.0` (86 blocchi) con `python3 tools/build-single.py`. Riproducibilità verificata con `cmp -s` in una copia temporanea pulita (`tests/pilot.sh --fast`). |
| Avvio reale in Herdr e rilevamento ruolo attivo | Eseguito il 2026-12-10 con `herdr 0.9.5` (server headless attivo su `~/.config/herdr/herdr.sock`, `tools/probes/herdr.sh` → `ok: herdr con server attivo`) e client `pi` (`/Users/vferrerow1/.pi/agent/bin/pi`, manifest Herdr `2026.10.01.1`): `HERDR_ENV=1 TASKFLOW_ME=valerio/pi@mac bash tools/task-herdr.sh <repo> worker-pilota pi --brief brief.txt --no-board` ha aperto il workspace `w1` (`label: worker-pilota`, `pane_id: w1:p1`, `interactive_ready: true`) e inviato il brief (`type: agent_prompted`). `herdr agent list` e `herdr agent get worker-pilota` hanno mostrato il ruolo attivo (`agent: pi`, `terminal_title_stripped: Inlay · repo`); workspace chiuso pulito con `herdr workspace close w1`. |
| Ciclo da shell senza Herdr e handoff fra due cloni distinti | Eseguito il 2026-12-10 (e automatizzato in `tests/pilot.sh`) su due cloni distinti (`clone-a` con `valerio/claude@mac`, `clone-b` con `valerio/codex@mac`) contro un remoto bare condiviso: due task indipendenti (`T-000-01`, `T-000-02`) prenotati in parallelo; `T-000-01` consegnato (`ea6af9e452410c454d1e406641e37a967ae2925d`) e respinto al giro 1 (`changes`) da `valerio/revisore@mac`; ripreso da `clone-b` da Git, corretto (`6d1a6b2d0bca2e575ba80bc8025d96b83ca22792`), approvato al giro 2 (`approve`) e integrato; `T-000-02` consegnato (`1d66908425ec22b929798470efaa3814c78f099f`), approvato e integrato con `--verify`, chiudendo `SPEC-000`. |
| Fixture locale senza push, limite worker e blocco terzo giro | Eseguito il 2026-12-10 (e automatizzato in `tests/pilot.sh`) in repo `--local --agentic` con `MAX_WORKERS=1`: secondo `claim` bloccato per slot pieno; dopo 2 referti `changes` consecutivi il terzo `claim` viene bloccato (`budget esaurito, serve authorize-review`). |
| Prove condivise e suite dedicate | `tests/test-block-checks.sh` (dipendenze, preflight mirato, riuso, concorrenza, gate, invalidazione, corsia futura), `tests/test-herdr.sh`, `tests/test-push-policy.sh` (20/20), `tests/test-ignore-branches.sh`, `tests/test-board-done-order.sh` e `tests/test-board-estimate.sh` tutti verdi su v0.3.0. |

## Misure e baseline

- Le misure automatiche dei giri sono ricostruibili da Git con `bash tools/task.sh retro SPEC-000 --metrics`; i token lato client non esposti dalla CLI restano esplicitamente `n/d` nel [TSV del pilota](pilota-metriche.md), come previsto da `SPEC-000` (criterio 5).
- Per il collaudo della coda a due cloni sullo stesso Mac, vedi [il task T-001-07](../tasks/SPEC-001/T-001-07-collaudo-su-se-stessa.md).
