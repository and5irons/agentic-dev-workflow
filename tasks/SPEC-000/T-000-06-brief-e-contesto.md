---
id: T-000-06
spec: SPEC-000
title: Brief e contesto persistente dei ruoli
status: done
owner: andrea/codex@mac
claimed_at: 2026-12-06T23:34Z
branch: task/T-000-06-brief-e-contesto
depends_on: T-000-04
created_at: 2026-12-04
approved_commit: d6ad019fa8b510e96b41888ed938e078b19ca999
review_mode: report
delivered_commit: d6ad019fa8b510e96b41888ed938e078b19ca999
review_round: 1
review_report: reviews/T-000-06/round-1.json
---

# T-000-06 — Brief e contesto persistente dei ruoli

## Obiettivo
Rendere ripetibile il riavvio di tutti e quattro i ruoli leggendo soltanto il repository.

## File toccati
- `SKILL.md`
- `scaffold/common/AGENTIC.md`
- `scaffold/common/AGENTS.md`
- `docs/decisioni.md`
- `agents/reviewer.md`

## Criteri di accettazione
- [ ] Lo specialista riparte da spec e decisioni versionate. L’orchestratore ricostruisce coda e revisioni dai comandi e dai file del repo.
- [ ] Nel brief di un'evolutiva lo specialista consulta l'indice delle retrospettive e richiama le lezioni pertinenti nei criteri, nel piano di test o nel registro delle decisioni.
- [ ] I brief worker e reviewer indicano task, criterio, checkout e SHA richiesti. Il profilo reviewer prescrive prove autonome e sessione nuova.
- [ ] Il brief specifica quali verifiche il task deve eseguire e quali sono assegnate al task di verifica del blocco, con il relativo ID.
- [ ] Due client diversi ricevono gli stessi materiali minimi senza bisogno di esportare la cronologia.
- [ ] Ogni ruolo può usare un client e un modello propri. Il brief indica il modello richiesto quando impostato, e il report registra quello effettivo quando il client lo comunica.

## Note
RF-1, RF-4, RF-7. L’eventuale nome del profilo indica una responsabilità, senza diventare una fonte di autorità.

## Log
- 2026-12-06T23:34Z — andrea/codex@mac — claim (era todo)
- 2026-12-06T23:34Z — andrea/codex@mac — preflight ok
- 2026-12-06T23:39Z — andrea/codex@mac — deliver d6ad019fa8b510e96b41888ed938e078b19ca999 — owner andrea/codex@mac — bash tests/test.sh su macOS: 425 passati, 0 falliti. Frontmatter validato; due cloni freschi producono lo stesso brief con fonti da Git e installer verificato per guida, istruzioni e schema. Prova di portabilità dei materiali senza avviare i client.
- 2026-12-06T23:56Z — andrea/revisore@cloud — review approve d6ad019fa8b510e96b41888ed938e078b19ca999 — giro 1 — revisore andrea/revisore@cloud — reviews/T-000-06/round-1.json
- 2026-12-06T23:58Z — andrea/codex@mac — done
