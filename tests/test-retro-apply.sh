#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APPLY="$ROOT/tools/retro-apply.sh"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
cmp "$APPLY" "$ROOT/scaffold/common/tools/retro-apply.sh"

cd "$TMP"
mkdir bin
ln -s "$(command -v python3)" bin/python3
# Isola PATH: l'assenza di graphify deve essere riproducibile anche se è installato.
apply() { PATH="$TMP/bin" /bin/bash "$APPLY" "$@"; }

cat > 'Retrospettiva con spazi.md' <<'MD'
## Candidati di miglioramento

### Revisione · qualità build
Riferimento per la decisione: retro:SPEC-017:revisione-qualita-build.
Stato: approvata.
Azione: `crea`.
Descrizione: Bozza: verifica "rapida".

### Consegna del task
Stato: approvato
Decisione: crea

### Proposta aperta
Stato: aperta.
Azione: crea.

### Decisione registrata
Stato: decisione registrata.
Azione: crea.

### Riuso esistente
Stato: approvata.
Azione: riusa.

## Trascrizione del collaudo
```markdown
## Candidati di miglioramento
### Finto candidato
Stato: approvata.
Azione: crea.
```

### Fuori sezione
Stato: approvata.
Azione: crea.
MD
retro='Retrospettiva con spazi.md'
skills='skills di prova'
apply "$retro" --skills-dir "$skills" --dry-run > dry.log
grep -Fq "$skills/revisione-qualita-build/SKILL.md" dry.log
[[ ! -e "$skills" ]]

apply "$retro" --skills-dir "$skills" --graphify > out.log 2> err.log
grep -Fq 'graphify non è nel PATH' err.log
shopt -s nullglob
drafts=("$skills"/*/SKILL.md)
[[ ${#drafts[@]} == 2 ]]
skill="$skills/revisione-qualita-build/SKILL.md"
grep -Fxq 'name: revisione-qualita-build' "$skill"
grep -Fxq 'description: "Bozza: verifica \"rapida\"."' "$skill"
grep -Fxq 'Riferimento per la decisione: retro:SPEC-017:revisione-qualita-build.' "$skill"
[[ -f "$skills/consegna-del-task/SKILL.md" ]]
printf '%s\n' 'Da preservare' > "$skill"
apply "$retro" --skills-dir "$skills" > out.log
grep -Fxq 'Da preservare' "$skill"
apply "$retro" --skills-dir "$skills" --force > out.log
grep -Fxq 'name: revisione-qualita-build' "$skill"

cat > bin/graphify <<'MOCK'
#!/bin/sh
printf '%s\n' "$#:$1" >> graphify.log
MOCK
chmod +x bin/graphify
apply "$retro" --skills-dir "$skills" > out.log
[[ ! -e graphify.log ]]
apply "$retro" --skills-dir "$skills" --graphify > out.log
grep -Fxq '1:--update' graphify.log
rm graphify.log
mkdir graphify-out
apply "$retro" --dry-run > out.log
grep -Fq 'eseguirebbe graphify --update' out.log
[[ ! -e graphify.log && ! -e skills-drafts ]]
apply "$retro" > out.log
grep -Fxq '1:--update' graphify.log
[[ -f skills-drafts/revisione-qualita-build/SKILL.md ]]

printf 'OK: candidati approvati, bozze, scrittura protetta, dry-run e graphify\n'
