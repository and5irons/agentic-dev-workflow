#!/usr/bin/env bash
set -eu

here="$(cd "$(dirname "$0")" && pwd -P)"
root="$(cd "$here/.." && pwd -P)"
# La stessa copia è eseguibile anche da scaffold/common/tools.
if [ ! -f "$root/install.sh" ]; then root="$(cd "$here/../../.." && pwd -P)"; fi
command -v python3 >/dev/null 2>&1 || { echo 'init-wizard: serve Python 3.' >&2; exit 1; }
exec python3 - "$root" "$@" 3<&0 <<'PY'
import argparse
import datetime
import getpass
import os
import re
import shlex
import shutil
import socket
import subprocess
import sys
from pathlib import Path


def output(*command, cwd=None):
    result = subprocess.run(command, cwd=cwd, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL,
                            universal_newlines=True)
    return result.stdout.strip() if result.returncode == 0 else ''


GRAPHIFY_URL = 'https://github.com/Graphify-Labs/graphify'
WALDEN_GO_INSTALL = 'go install github.com/andrearaponi/walden/cmd/walden@v0.10.4'
WALDEN_RELEASE_URL = 'https://github.com/andrearaponi/walden'


def walden_install_hint():
    # Unica istruzione coerente con la piattaforma: mai installazione o download automatici.
    if shutil.which('go') is not None:
        return WALDEN_GO_INSTALL
    return WALDEN_RELEASE_URL


def find_walden_bin():
    found = shutil.which('walden')
    if found:
        return found
    local_bin = Path.home() / '.local' / 'bin' / 'walden'
    if local_bin.is_file() and os.access(str(local_bin), os.X_OK):
        return str(local_bin)
    return None


def walden_probe_status(scaffold):
    probe = scaffold / 'common' / 'tools' / 'probes' / 'walden.sh'
    result = subprocess.run(['bash', str(probe)], stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                            universal_newlines=True)
    detail = result.stdout.strip()
    if result.returncode == 0:
        return True, detail, find_walden_bin()
    return False, detail, None


def resolve_spec_engine(args, questions, scaffold):
    if args.spec_engine is not None:
        engine = args.spec_engine
        if not questions.interactive:
            questions.answers.pop('SPEC_ENGINE', None)
    elif not questions.interactive:
        engine = questions.ask('SPEC_ENGINE', 'Motore delle specifiche (SPEC_ENGINE)', 'sdd', ('sdd', 'walden', 'legacy'))
    elif os.isatty(3):
        engine = questions.ask('SPEC_ENGINE', 'Motore delle specifiche (SPEC_ENGINE)', 'sdd', ('sdd', 'walden', 'legacy'))
    else:
        engine = 'sdd'

    walden_ok, walden_detail, walden_bin = False, '', None
    if engine == 'walden':
        walden_ok, walden_detail, walden_bin = walden_probe_status(scaffold)
        if not walden_ok:
            hint = walden_install_hint()
            print('⚠ CLI walden non disponibile o non compatibile ({}).'.format(walden_detail), file=sys.stderr)
            print('  Nessuna installazione automatica eseguita. Installa manualmente:', file=sys.stderr)
            print('    {}'.format(hint), file=sys.stderr)
            if questions.interactive:
                engine = questions.ask(
                    'SPEC_ENGINE_FALLBACK',
                    'CLI walden non disponibile/compatibile. Scegli fallback',
                    'sdd',
                    ('sdd', 'legacy'),
                )
    return engine, walden_ok, walden_detail, walden_bin


def walden_preview(target, spec_engine, walden_ok, walden_detail, init_walden):
    if spec_engine != 'walden':
        return 'Motore specifiche: {}'.format(spec_engine)
    if walden_ok:
        if (target / '.walden').is_dir():
            return 'Motore specifiche: walden ({}; directory .walden/ già presente).'.format(walden_detail)
        if init_walden:
            return ("Motore specifiche: walden ({}; directory .walden/ assente — verrà inizializzata "
                    "con 'walden repo init' via --init-walden).".format(walden_detail))
        return ("Motore specifiche: walden ({}; directory .walden/ assente — esegui 'walden repo init' "
                "nel progetto o usa --init-walden).".format(walden_detail))
    return ('Avviso: CLI walden non disponibile o non compatibile ({}). '
            'Nessuna installazione automatica eseguita. Installa manualmente: {}'.format(
                walden_detail, walden_install_hint()))


def walden_init_requested(args, questions, target, spec_engine, walden_ok):
    if spec_engine != 'walden':
        return False
    if (target / '.walden').is_dir():
        return False
    if not walden_ok:
        if args.init_walden:
            print('⚠ --init-walden ignorato: CLI walden non disponibile o non compatibile.', file=sys.stderr)
        return False
    if args.init_walden:
        return True
    if not questions.interactive:
        return False
    print("Directory .walden/ assente: eseguire ora 'walden repo init' nel progetto? [y/N]: ",
          end='', file=sys.stderr, flush=True)
    return questions.input.readline().strip().lower() in ('y', 'yes', 's', 'si', 'sì')


def graphify_status(target):
    # Stato del Knowledge Graph nel progetto: (graph.json presente, graphify nel PATH).
    return (target / 'graphify-out' / 'graph.json').is_file(), shutil.which('graphify') is not None


def graphify_preview(target, requested, is_multirepo=False):
    exists, installed = graphify_status(target)
    label = 'Knowledge Graph (hub)' if is_multirepo else 'Knowledge Graph'
    if exists:
        return '{}: graphify-out/graph.json esiste già (aggiornalo con: graphify update .).'.format(label)
    if installed:
        return '{}: assente; '.format(label) + ('verrà creato con graphify (--with-graphify).' if requested
                                                else 'puoi crearlo con --with-graphify o dalla dashboard.')
    return ('Avviso: graphify non è installato, il {} non sarà creato (non è bloccante). '
            'Installalo da {} e poi esegui: graphify'.format(label, GRAPHIFY_URL))


def subrepo_graphs_preview(repos_value, requested):
    if not repos_value:
        return ''
    if shutil.which('graphify') is None:
        return ('Grafi AST sottorepository (REPOS): graphify non è installato, non saranno creati '
                '(opt-in non bloccante).')
    if requested:
        return ('Grafi AST sottorepository (REPOS): verranno generati nei sottorepo locali raggiungibili '
                '(graphify update ., 0 token LLM, --with-subrepo-graphs); gli URL remoti non clonati saranno saltati.')
    return ('Grafi AST sottorepository (REPOS): opt-in separato dal grafo dell\'hub (mai automatico; '
            'usa --with-subrepo-graphs o conferma al prompt interattivo).')


def graphify_requested(args, questions, target, is_multirepo=False):
    # Con --with-graphify la creazione è richiesta; in interattivo la si propone se graphify c'è e il grafo manca.
    if args.with_graphify:
        return True
    exists, installed = graphify_status(target)
    if not questions.interactive or exists or not installed:
        return False
    scope = " dell'hub" if is_multirepo else ''
    print('Creare ora il Knowledge Graph{} con graphify? (yes/no) [no]: '.format(scope),
          end='', file=sys.stderr, flush=True)
    return questions.input.readline().strip().lower() in ('y', 'yes', 's', 'si', 'sì')


def subrepo_graphs_requested(args, questions, settings):
    # Opt-in esplicito per i grafi AST locali nei sottorepository (SPEC-040 RF-1): mai automatico in non-interattivo.
    if not settings.get('REPOS'):
        return False
    if args.with_subrepo_graphs:
        return True
    if not questions.interactive or shutil.which('graphify') is None:
        return False
    print('Generare anche i grafi AST locali (graphify update ., 0 token LLM) nei sottorepository locali raggiungibili in REPOS? [y/N]: ',
          end='', file=sys.stderr, flush=True)
    return questions.input.readline().strip().lower() in ('y', 'yes', 's', 'si', 'sì')


def answers_from(path):
    values = {}
    if path is None:
        return values
    for number, line in enumerate(path.read_text(encoding='utf-8').splitlines(), 1):
        if not line.strip() or line.lstrip().startswith('#'):
            continue
        key, sep, value = line.partition('=')
        key, value = key.strip(), value.strip()
        if not sep or not re.fullmatch(r'[A-Za-z][A-Za-z0-9_]*', key) or key in values:
            raise ValueError('riga {} di {}: chiave mancante, duplicata o non valida'.format(number, path))
        if value[:1] in ('"', "'") and value.endswith(value[0]):
            value = value[1:-1]
        values[key] = value
    return values


class Questions:
    def __init__(self, path):
        self.answers = answers_from(path)
        self.interactive = path is None
        self.input = os.fdopen(3, encoding='utf-8') if self.interactive else None

    def ask(self, key, label, default='', choices=()):
        if self.interactive:
            prompt = '{}{} [{}]: '.format(label, ' (' + '/'.join(choices) + ')' if choices else '', default)
            print(prompt, end='', file=sys.stderr, flush=True)
            line = self.input.readline()
            if not line:
                raise ValueError('input terminato; usa --answers per la modalità non interattiva')
            value = line.strip() or default
        else:
            value = self.answers.pop(key, default)
        if re.search(r'[\x00-\x1f\x7f]', value):
            raise ValueError('{}: carattere di controllo non ammesso'.format(key))
        if choices and value not in choices:
            raise ValueError('{}: scegli {}'.format(key, ', '.join(choices)))
        return value

    def complete(self):
        if self.answers:
            raise ValueError('risposte sconosciute o non pertinenti: ' + ', '.join(sorted(self.answers)))


def shell_file(template, settings):
    lines = []
    remaining = dict(settings)
    for line in template.splitlines():
        key = line.split('=', 1)[0]
        if key in remaining:
            lines.append(key + '=' + shlex.quote(remaining.pop(key)))
        else:
            lines.append(line)
    lines += ['{}={}'.format(key, shlex.quote(value)) for key, value in remaining.items()]
    return '\n'.join(lines) + '\n'


def branch_name(target, key, value):
    if value.startswith('-') or output('git', 'check-ref-format', '--branch', value, cwd=target) != value or not value:
        raise ValueError('{}: nome ramo non valido: {!r}'.format(key, value))
    return value


def normalized_name(label):
    return re.sub(r'[^a-zA-Z0-9._-]+', '-', label).strip('-').lower()


def permanent_branches_for(ask, target, base, repo=None):
    # Rami permanenti opzionali e politica di default dei fix; salvati solo se valorizzati.
    suffix = '_' + repo if repo else ''
    scope = ' di ' + repo if repo else ''
    k_dev, k_rel, k_sto, k_fix = 'BRANCH_DEV' + suffix, 'BRANCH_RELEASE' + suffix, 'BRANCH_STORE' + suffix, 'HOTFIX_MERGE_INTO' + suffix
    dev = ask(k_dev, 'Ramo permanente di sviluppo{} ({})'.format(scope, k_dev), '' if repo else base)
    if dev:
        branch_name(target, k_dev, dev)
    release = ask(k_rel, 'Ramo permanente di rilascio/collaudo{} ({}, vuoto = nessuno)'.format(scope, k_rel))
    store = ask(k_sto, 'Ramo permanente di produzione/store{} ({}, vuoto = nessuno)'.format(scope, k_sto))
    named = {k_dev: dev, k_rel: release, k_sto: store}
    for key, value in named.items():
        if value:
            branch_name(target, key, value)
    values = [value for value in named.values() if value]
    if len(values) != len(set(values)):
        raise ValueError('{}, {} e {} devono essere rami distinti'.format(k_dev, k_rel, k_sto))
    dev_for_fix = dev or base
    default_fix = ', '.join(dict.fromkeys([release, dev_for_fix])) if release else ''
    fix = ask(k_fix, 'Rami di destinazione dei fix{} ({}, separati da virgola, vuoto = nessuna politica)'.format(scope, k_fix), default_fix)
    targets = [item.strip() for item in fix.split(',')] if fix.strip() else []
    for item in targets:
        branch_name(target, k_fix, item)
    if len(targets) != len(set(targets)):
        raise ValueError('{}: rami duplicati'.format(k_fix))
    named[k_fix] = ', '.join(targets)
    return {key: value for key, value in named.items() if value}


def settings_for(questions, target):
    ask = questions.ask
    structure = ask('STRUCTURE', 'Struttura', 'mono-repo', ('mono-repo', 'protected-pr', 'hub-multi-repo'))
    remote_develop = output('git', 'rev-parse', '--verify', 'refs/remotes/origin/develop', cwd=target)
    current = output('git', 'symbolic-ref', '--short', 'HEAD', cwd=target)
    base = branch_name(target, 'BASE_BRANCH', ask('BASE_BRANCH', 'Ramo base', 'develop' if remote_develop else current or 'develop'))
    if not re.fullmatch(r'[A-Za-z0-9._/-]+', base):
        raise ValueError('BASE_BRANCH: usa lettere, cifre, /, ., _ o - per la compatibilità con la CI')
    default_state = 'taskflow/state' if base != 'taskflow/state' else 'taskflow/status'
    state = ask('STATE_BRANCH', 'Ramo di stato (vuoto = ramo base)', default_state if structure == 'protected-pr' else '')
    if state:
        branch_name(target, 'STATE_BRANCH', state)
        if state in (base, 'main', 'master') or state.startswith('lane/'):
            raise ValueError('STATE_BRANCH: usa un ramo separato, diverso da main, master e lane/*')
    elif structure == 'protected-pr':
        raise ValueError('protected-pr richiede STATE_BRANCH separato')
    push = ask('PUSH', 'Usare il remoto per il workflow', '1' if output('git', 'remote', 'get-url', 'origin', cwd=target) or structure == 'protected-pr' else '0', ('0', '1'))
    if structure == 'protected-pr' and push != '1':
        raise ValueError('protected-pr richiede PUSH=1')
    settings = {'BASE_BRANCH': base, 'STATE_BRANCH': state, 'FINISH_MODE': 'pr' if structure == 'protected-pr' else 'merge',
                'PUSH': push, 'BRANCHES': '1', 'AGENTIC': '1'}
    template = ask('BRANCH_TEMPLATE', 'Template dei rami task (vuoto = default)')
    if template:
        tokens = {'prefix': 'task/', 'id': 'T-000-00', 'slug': 'esempio', 'spec': 'SPEC-000', 'date': '20261201'}
        sample = template
        for key, value in tokens.items():
            sample = sample.replace('{' + key + '}', value)
        sample = sample.rstrip('-_./')
        if not ('{id}' in template or '{slug}' in template) or any(ch in sample for ch in '{}'):
            raise ValueError('BRANCH_TEMPLATE: usa {id} o {slug}; altri segnaposto: {prefix}, {spec}, {date}')
        branch_name(target, 'BRANCH_TEMPLATE', sample)
        if sample in (base, state, 'main', 'master') or sample.startswith('lane/'):
            raise ValueError('BRANCH_TEMPLATE: genera un nome di ramo riservato')
    ignored = ask('IGNORE_BRANCHES', 'Rami da ignorare nella postazione (nomi/glob separati da spazi)')
    if "'" in ignored:
        raise ValueError("IGNORE_BRANCHES: apostrofo non supportato dalla postazione")
    settings.update(BRANCH_TEMPLATE=template, IGNORE_BRANCHES=ignored)
    settings.update(permanent_branches_for(ask, target, base))
    for key, label in [('PUSH_META', 'Push dei metadati'), ('PUSH_CODE', 'Push del codice')]:
        settings[key] = ask(key, label + ' (vuoto = eredita PUSH)', '', ('', '0', '1'))
    maximum = ask('MAX_WORKERS', 'Numero massimo di worker', '100')
    if not re.fullmatch(r'[0-9]{1,3}', maximum) or not 1 <= int(maximum) <= 100:
        raise ValueError('MAX_WORKERS deve essere un intero da 1 a 100')
    settings['MAX_WORKERS'] = str(int(maximum))
    if structure == 'hub-multi-repo':
        repos = ask('REPOS', 'Repo fratelli (nome=percorso-o-URL, separati da spazi)').split()
        if not repos:
            raise ValueError('hub-multi-repo richiede almeno un repo in REPOS')
        seen = set()
        for item in repos:
            name, sep, source = item.partition('=')
            if not sep or not source or not re.fullmatch(r'[a-zA-Z][a-zA-Z0-9_]*', name) or name in seen | {'hub'}:
                raise ValueError('REPOS: voce non valida o duplicata: ' + item)
            seen.add(name)
            key = 'BASE_BRANCH_' + name
            settings[key] = branch_name(target, key, ask(key, 'Ramo base di ' + name, base))
            key = 'FINISH_MODE_' + name
            settings[key] = ask(key, 'Integrazione di ' + name, 'merge', ('merge', 'pr'))
            if settings[key] == 'pr' and push != '1':
                raise ValueError(key + '=pr richiede PUSH=1')
            settings.update(permanent_branches_for(ask, target, settings['BASE_BRANCH_' + name], repo=name))
        settings['REPOS'] = ' '.join(repos)
    return structure, settings


def team_for(questions, scaffold, preset, clients):
    ask = questions.ask
    identity = '{}@{}'.format(normalized_name(getpass.getuser()) or 'utente',
                             normalized_name(socket.gethostname().split('.')[0]) or 'macchina')
    base_actor = ask('PERSON', 'Persona@macchina predefinita per la squadra', identity)
    profiles = {}
    for level, default in [('BASE', 'claude'), ('FORTE', 'claude'), ('REVIEWER', 'codex')]:
        client = ask('CLIENT_' + level, 'Client ' + level, default, clients)
        model = ask('MODEL_' + level, 'Modello ' + level + ' (default oppure provider/id)', 'default') or 'default'
        profiles[level] = (client, model)
    template = (scaffold / 'common' if preset == 'generic' else scaffold / 'stacks' / preset) / 'team.tsv'
    rows = []
    for line in template.read_text(encoding='utf-8').splitlines():
        if not line or line.startswith('#') or line.startswith('membro\t'):
            rows.append(line)
            continue
        row = line.split('\t')
        member, role = row[0], row[2]
        row[1] = ask('PERSON_' + member.replace('-', '_'), 'Persona@macchina di ' + member, base_actor)
        if not re.fullmatch(r'[A-Za-z0-9._-]+@[A-Za-z0-9._-]+', row[1]) or row[1] == 'tu@macchina':
            raise ValueError('identità non valida per {}: usa persona@macchina'.format(member))
        if role == 'worker' and 'base' in row[9] and 'forte' in row[9]:
            lightweight = list(row)
            lightweight[0] += '-base'
            lightweight[4:6], lightweight[9] = profiles['BASE'], 'base'
            rows.append('\t'.join(lightweight))
            row[9] = 'forte'
        row[4:6] = profiles['REVIEWER' if role == 'revisore' else 'BASE' if row[9] == 'base' else 'FORTE']
        rows.append('\t'.join(row))
    confirmer = ask('CONFIRMED_BY', 'Chi conferma la squadra', base_actor)
    if not confirmer:
        raise ValueError('CONFIRMED_BY non può essere vuoto')
    return '\n'.join('# confermato: {} {}'.format(confirmer, datetime.date.today()) if line == '# confermato:' else line
                     for line in rows) + '\n'


def main():
    root = Path(sys.argv[1])
    parser = argparse.ArgumentParser(
        prog='init-wizard.sh', description='Configura il flusso in un repository Git esistente.',
        formatter_class=argparse.RawDescriptionHelpFormatter,
        epilog='''--answers legge righe CHIAVE=valore senza eseguirle; # introduce un commento a inizio riga.
Chiavi: SPEC_ENGINE (sdd|walden|legacy, default sdd), STRUCTURE, BASE_BRANCH, STATE_BRANCH,
BRANCH_TEMPLATE, IGNORE_BRANCHES, BRANCH_DEV (default BASE_BRANCH), BRANCH_RELEASE, BRANCH_STORE (opzionali),
HOTFIX_MERGE_INTO (rami dei fix separati da virgola; default 'release, dev' se c'è BRANCH_RELEASE),
PUSH, PUSH_META, PUSH_CODE, MAX_WORKERS, CI, TEAM, PERSON, CONFIRMED_BY, CONFIRM.
Per ciascun livello BASE, FORTE, REVIEWER: CLIENT_<livello> e MODEL_<livello>.
PERSON_<membro> può sostituire PERSON (usa _ al posto di - nel nome del membro).
Per hub-multi-repo: REPOS, BASE_BRANCH_<repo>, FINISH_MODE_<repo>,
BRANCH_DEV_<repo>, BRANCH_RELEASE_<repo>, BRANCH_STORE_<repo>, HOTFIX_MERGE_INTO_<repo>.
Le chiavi omesse usano i default. Per applicare serve CONFIRM=yes.''')
    parser.add_argument('target', type=Path)
    parser.add_argument('--answers', type=Path)
    parser.add_argument('--dry-run', action='store_true')
    parser.add_argument('--spec-engine', choices=('sdd', 'walden', 'legacy'), default=None,
                        help='motore delle specifiche: sdd (default), walden oppure legacy')
    parser.add_argument('--init-walden', action='store_true',
                        help='con SPEC_ENGINE=walden, esegue walden repo init se .walden/ manca e la CLI è disponibile')
    parser.add_argument('--with-graphify', action='store_true',
                        help='dopo l\'installazione crea il Knowledge Graph dell\'hub eseguendo graphify (se disponibile; mai bloccante)')
    parser.add_argument('--with-subrepo-graphs', action='store_true',
                        help='(opt-in, multi-repo) dopo l\'installazione genera i grafi AST locali (0 token LLM) nei sottorepository locali in REPOS')
    args = parser.parse_args(sys.argv[2:])
    scaffold = root / 'scaffold'
    if not (root / 'install.sh').is_file() or not scaffold.is_dir():
        raise ValueError('esegui il wizard dal repository che distribuisce install.sh e lo scaffold')
    if not args.target.is_dir():
        raise ValueError('cartella inesistente: {}'.format(args.target))
    top = output('git', 'rev-parse', '--show-toplevel', cwd=args.target)
    if not top:
        raise ValueError('target non è un repository Git; esegui prima git init')
    target = Path(top)
    q = Questions(args.answers)
    spec_engine, walden_ok, walden_detail, walden_bin = resolve_spec_engine(args, q, scaffold)
    structure, settings = settings_for(q, target)
    settings['SPEC_ENGINE'] = spec_engine
    origin = output('git', 'remote', 'get-url', 'origin', cwd=target)
    default_ci = 'gitlab' if 'gitlab' in origin else 'github' if 'github' in origin else 'none'
    ci = q.ask('CI', 'Piattaforma CI', default_ci, ('github', 'gitlab', 'none'))
    has_ios = (
        (target / 'Package.swift').exists()
        or (target / 'project.yml').exists()
        or any(target.glob('*.xcodeproj'))
        or any(target.glob('*.xcworkspace'))
    )
    default_stack = (
        'godot' if (target / 'project.godot').exists()
        else 'kmp' if (target / 'settings.gradle.kts').exists()
        else 'ios' if has_ios
        else 'web' if (target / 'package.json').exists()
        else 'generic'
    )
    preset = q.ask('TEAM', 'Preset della squadra', default_stack, ('generic', 'godot', 'ios', 'kmp', 'web'))
    clients = tuple(output('bash', '-c', '. "$1"; client_names', '_', str(scaffold / 'common/tools/clients.sh')).split())
    if not clients:
        raise ValueError('catalogo client non disponibile')
    team = team_for(q, scaffold, preset, clients)
    config = shell_file((scaffold / 'common/.taskflow').read_text(encoding='utf-8'), settings)
    command = ['bash', str(root / 'install.sh'), '--agentic', '--spec-engine', spec_engine, '--team', preset,
               '--stack', 'godot' if preset == 'godot' else 'generic', '--base', settings['BASE_BRANCH'], '--ci', ci]
    if settings['PUSH'] == '0':
        command.append('--local')
    if not any('\tclaude\t' in line for line in team.splitlines() if not line.startswith('#')):
        command.append('--no-claude-md')
    command.append(str(target))
    state = settings['STATE_BRANCH']
    state_ref = None
    refs = ['refs/heads/']
    if settings['PUSH'] == '1':
        refs.insert(0, 'refs/remotes/origin/')
    if state and not any(output('git', 'rev-parse', '--verify', ref + state + '^{commit}', cwd=target) for ref in refs):
        for ref in refs:
            state_ref = output('git', 'rev-parse', '--verify', ref + settings['BASE_BRANCH'] + '^{commit}', cwd=target)
            if state_ref:
                break
        if not state_ref:
            raise ValueError('serve un commit sul ramo base prima di poter creare STATE_BRANCH')
    print('Anteprima: {} ({})'.format(target, structure))
    print('Installazione: ' + ' '.join(shlex.quote(value) for value in command))
    print(walden_preview(target, spec_engine, walden_ok, walden_detail, args.init_walden))
    if state_ref:
        print('Ramo locale da creare: {} (da {})'.format(state, settings['BASE_BRANCH']))
    permanent = [(key, value) for key, value in settings.items()
                 if key in ('BRANCH_DEV', 'BRANCH_RELEASE', 'BRANCH_STORE', 'HOTFIX_MERGE_INTO')
                 or key.startswith(('BRANCH_DEV_', 'BRANCH_RELEASE_', 'BRANCH_STORE_', 'HOTFIX_MERGE_INTO_'))]
    if permanent:
        print('Rami permanenti e politica fix: ' + '; '.join('{}={}'.format(key, value) for key, value in permanent))
    is_multirepo = bool(settings.get('REPOS'))
    print(graphify_preview(target, args.with_graphify, is_multirepo=is_multirepo))
    subrepo_preview = subrepo_graphs_preview(settings.get('REPOS', ''), args.with_subrepo_graphs)
    if subrepo_preview:
        print(subrepo_preview)
    print('--- .taskflow ---\n{}--- team.tsv (proposta) ---\n{}'.format(config, team), end='')
    if settings['PUSH_META'] or settings['PUSH_CODE']:
        print('Nota: PUSH_META/PUSH_CODE sono salvati; valgono solo con un motore che li supporta.')
    print('Nessun commit o push automatico.', flush=True)
    confirm = q.ask('CONFIRM', 'Confermi installazione e squadra?', 'no', ('yes', 'no')) if not args.dry_run or not q.interactive else 'no'
    q.complete()
    if args.dry_run:
        print('Dry-run: nessuna modifica.')
        return 0
    if confirm != 'yes':
        print('Installazione annullata: nessuna modifica.')
        return 0
    for filename in ('.taskflow', 'team.tsv'):
        path = target / filename
        if path.exists() or path.is_symlink():
            raise ValueError('{} esiste già: il wizard prepara solo nuove installazioni'.format(path))
    if state_ref:
        subprocess.run(['git', 'branch', state, state_ref], cwd=target, check=True)
    for filename, data in (('.taskflow', config), ('team.tsv', team)):
        with (target / filename).open('x', encoding='utf-8') as file:
            file.write(data)
    if graphify_requested(args, q, target, is_multirepo=is_multirepo):
        command.insert(2, '--with-graphify')
    if subrepo_graphs_requested(args, q, settings):
        command.insert(2, '--with-subrepo-graphs')
    subprocess.run(command, check=True, stdin=subprocess.DEVNULL,
                   env=dict(os.environ, TASKFLOW_NONINTERACTIVE='1'))
    if walden_init_requested(args, q, target, spec_engine, walden_ok) and walden_bin:
        print("→ Eseguo 'walden repo init' in {}".format(target), flush=True)
        res = subprocess.run([walden_bin, 'repo', 'init'], cwd=target)
        if res.returncode == 0:
            print('✓ Walden inizializzato (.walden/).', flush=True)
        else:
            print("⚠ 'walden repo init' è terminato con errore (exit {}): riprova manualmente nel progetto.".format(res.returncode),
                  file=sys.stderr)
    if state:
        print('Prima di gestire spec e task, porta la configurazione sul ramo di stato {}.'.format(state))
    return 0


try:
    sys.exit(main())
except (OSError, ValueError, subprocess.CalledProcessError) as error:
    sys.exit('init-wizard: {}'.format(error))
PY
