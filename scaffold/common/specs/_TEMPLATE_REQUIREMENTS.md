# {{ID}} — {{TITLE}} · Requisiti

> Documento dei requisiti in notazione **EARS** (*Easy Approach to Requirements Syntax*, `SPEC_ENGINE=sdd`).
> Compila i requisiti prima di approvare la fase con `tools/task.sh approve-phase {{ID}} requirements`.
>
> Forme EARS ammesse per ogni criterio `R*.AC*`:
> - **Ubiquitous**: `The system SHALL <azione osservabile>.`
> - **Event-driven**: `WHEN <evento>, the system SHALL <azione osservabile>.`
> - **State-driven**: `WHILE <stato>, the system SHALL <azione osservabile>.`
> - **Optional feature**: `WHERE <condizione/feature>, the system SHALL <azione osservabile>.`
> - **Unwanted behavior**: `IF <condizione anomala>, THEN the system SHALL <azione osservabile>.`

## Contesto e obiettivo
Descrivi brevemente il problema da risolvere, il valore atteso e i destinatari.

## Requisiti funzionali

### R1 — Titolo del requisito funzionale
Breve descrizione dell'intento del requisito `R1`.

- **R1.AC1**: WHEN <evento o input>, the system SHALL <comportamento osservabile>.
  - Acceptance check: `<comando di verifica o prova osservabile>`
- **R1.AC2**: IF <condizione di errore o caso limite>, THEN the system SHALL <comportamento atteso>.
  - Acceptance check: `<comando di verifica o prova osservabile>`

## Requisiti non funzionali

- **NFR1**: The system SHALL <vincolo di performance, sicurezza, compatibilità o affidabilità>.
  - Acceptance check: `<metrica o comando di verifica>`

## Vincoli

- **C1**: <vincolo tecnico, organizzativo, di piattaforma o di retrocompatibilità>.

## Fuori scopo

- <elemento esplicitamente escluso da {{ID}}>
