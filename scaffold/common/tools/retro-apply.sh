#!/usr/bin/env bash
set -eu

exec python3 - "$@" <<'PY'
import argparse
import json
import re
import shutil
import subprocess
import sys
import tempfile
import unicodedata
from pathlib import Path


def candidates(text):
    in_section, fence, title = False, '', ''
    fields = {}
    for line in [*text.splitlines(), None]:
        if line is None:  # Chiudi l'ultimo candidato anche se finisce con un fence aperto.
            fence, line = '', '# Fine'
        marker = re.match(r'^ {0,3}(`{3,}|~{3,})(.*)$', line)
        if fence:
            if marker and marker[1].startswith(fence) and not marker[2].strip():
                fence = ''
            continue
        if marker:
            fence = marker[1]
            continue
        heading = re.match(r'^ {0,3}(#{1,6})[ \t]+(.+?)\s*$', line)
        if heading:
            depth, name = len(heading[1]), heading[2]
            if depth <= 3 and title:
                if (fields.get('stato') in ('approvata', 'approvato')
                        and fields.get('azione', fields.get('decisione')) == 'crea'):
                    yield title, fields
                title, fields = '', {}
            if depth <= 2:
                in_section = depth == 2 and name.casefold() == 'candidati di miglioramento'
            elif depth == 3 and in_section:
                title = name
            continue
        if title:
            field = re.fullmatch(r'(Stato|Azione|Decisione|Descrizione|Riferimento per la decisione):[ \t]*(.+?)\s*', line, re.I)
            if field:
                key, value = field[1].casefold(), field[2]
                if key in ('stato', 'azione', 'decisione'):
                    value = value.rstrip('.').strip().strip('`').casefold()
                fields[key] = value


def draft(title, fields):
    ascii_title = unicodedata.normalize('NFKD', title).encode('ascii', 'ignore').decode()
    name = re.sub(r'[^a-z0-9]+', '-', ascii_title.lower()).strip('-')[:64].rstrip('-')
    if not name:
        raise ValueError(f'Nome skill non ricavabile dal candidato: {title}')
    description = (fields.get('descrizione') or f'Bozza per il candidato di retrospettiva: {title}')[:1024]
    reference = fields.get('riferimento per la decisione')
    body = f'# {title}\n\nBozza da completare e revisionare prima di installarla.\n'
    if reference:
        body += f'\nRiferimento per la decisione: {reference.rstrip(".")}.\n'
    return name, f'---\nname: {name}\ndescription: {json.dumps(description, ensure_ascii=False)}\n---\n\n{body}'


def save(path, content, force):
    if path.parent.is_symlink():
        raise ValueError(f'Cartella skill con collegamento simbolico: {path.parent}')
    path.parent.mkdir(parents=True, exist_ok=True)
    if not force:
        with path.open('x', encoding='utf-8') as output:
            output.write(content)
        return
    # Sostituisci il file, senza seguire un eventuale collegamento simbolico.
    with tempfile.NamedTemporaryFile(mode='w', encoding='utf-8', dir=path.parent, delete=False) as output:
        temporary = Path(output.name)
    try:
        temporary.write_text(content, encoding='utf-8')
        temporary.chmod(0o644)
        temporary.replace(path)
    finally:
        if temporary.exists():
            temporary.unlink()


def main():
    parser = argparse.ArgumentParser(
        prog='retro-apply.sh', description='Genera bozze SKILL.md da una retrospettiva.',
        epilog='Sotto ## Candidati di miglioramento, aggiungi a ogni ### candidato '
               'le righe Stato: approvata e Azione: crea. Descrizione: è facoltativa. '
               'Percorsi e aggiornamento del grafo sono relativi alla directory corrente.')
    parser.add_argument('retrospettiva', type=Path)
    parser.add_argument('--skills-dir', type=Path, default=Path('skills-drafts'),
                        help='directory di destinazione (default: skills-drafts)')
    parser.add_argument('--force', action='store_true', help='sostituisce le bozze esistenti')
    parser.add_argument('--dry-run', action='store_true', help='non scrive file e non aggiorna il grafo')
    parser.add_argument('--graphify', action='store_true',
                        help='richiede graphify --update anche senza graphify-out/')
    args = parser.parse_args()
    drafts = {}
    for title, fields in candidates(args.retrospettiva.read_text(encoding='utf-8')):
        name, content = draft(title, fields)
        if name in drafts:
            raise ValueError(f'Più candidati generano lo stesso nome skill: {name}')
        drafts[name] = content
    if not drafts:
        print('Nessun candidato approvato con azione crea.')
    for name, content in drafts.items():
        path = args.skills_dir / name / 'SKILL.md'
        if args.dry_run:
            action = 'salterebbe (già esistente)' if not args.force and (path.exists() or path.is_symlink()) else 'scriverebbe'
            print(f'Dry-run: {action} {path}')
            continue
        try:
            save(path, content, args.force)
        except FileExistsError:
            print(f'Ignorato (già esistente): {path}')
        else:
            print(f'Bozza scritta: {path}')
    if args.graphify or Path('graphify-out').is_dir():
        graphify = shutil.which('graphify')
        if not graphify:
            print('Avviso: graphify non è nel PATH; aggiornamento saltato.', file=sys.stderr)
        elif args.dry_run:
            print('Dry-run: eseguirebbe graphify --update')
        else:
            return subprocess.run([graphify, '--update'], check=False).returncode
    return 0


try:
    sys.exit(main())
except (OSError, ValueError) as error:
    sys.exit(f'retro-apply.sh: {error}')
PY
