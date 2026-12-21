#!/usr/bin/env bash
# T-048-07: entrambi i criteri su fonti Git sintetiche, senza rete o workflow.
set -euo pipefail
cd "$(dirname "$0")/.."
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null GIT_ALLOW_PROTOCOL=''
python3 -B - <<'PY'
from copy import deepcopy
from dataclasses import replace
import json
from pathlib import Path
from subprocess import check_output
from tempfile import TemporaryDirectory

from tools.impact_diff import read_diff
from tools.impact_evidence import collect_evidence
from tools.impact_sources import Fact, SourceError, load_sources
from tools.impact_summary import build_summary

SID, CONFIG, FEATURE = 'SPEC-001', 'T-001-01', 'T-001-02'
MANIFEST = f'specs/{SID}-demo.md'
REQ = f'specs/{SID}/requirements.md'
REPORT = f'reviews/{FEATURE}/round-2.json'
GOAL = 'Consentire ai clienti di ricevere promemoria.'
FILE = 'app/reminders.py'


def git(*args):
    return check_output(['git', '-c', 'user.name=test', '-c', 'user.email=test@example.org',
                         '-c', 'core.hooksPath=/dev/null', *args], cwd=root, text=True).strip()


def write(path, value):
    file = root / path
    file.parent.mkdir(parents=True, exist_ok=True)
    file.write_text(value, encoding='utf-8')


def commit(*paths):
    git('add', '--', *paths)
    git('commit', '-qm', 'fixture')
    return git('rev-parse', 'HEAD')


def snapshot():
    for tid, fields in tasks.items():
        data = ''.join(f'{key}: {value}\n' for key, value in fields.items())
        write(f'tasks/{SID}/{tid}-demo.md', f'---\nid: {tid}\nspec: {SID}\n{data}---\n'
              '## Criteri di accettazione\n- [ ] AC-1: prova\n')
    write(REPORT, json.dumps(report))
    board = dict(source=dict(commit=commit('tasks', 'specs', 'reviews'), ref='develop', base_ref='develop'),
                 specs=[dict(id=SID)], tasks=[dict(id=t, spec=SID) for t in tasks])
    return load_sources(root, board, SID)


with TemporaryDirectory() as tmp:
    root = Path(tmp).resolve()
    git('init', '-q', '-b', 'develop')
    write('.taskflow', 'AGENTIC=0\n')
    write(MANIFEST, f'---\nid: {SID}\ntitle: Promemoria\nspec_engine: sdd\n---\n')
    write(REQ, f'## Contesto e obiettivo\n\n{GOAL}\n\n## Requisiti funzionali\n- R1.AC1: dettaglio\n')
    write(f'specs/{SID}/design.md', 'design')
    base = commit('.taskflow', 'specs')
    write('options.json', '{"internal": "VALORE_RISERVATO"}')
    tip = commit('options.json')
    config = dict(title='Preparare le impostazioni', status='done', delivery_base=base,
                  delivered_commit=tip, approved_commit=tip, covers='R1.AC1')
    feature = dict(title='Verificare la ricezione sul telefono', status='todo')
    tasks = {CONFIG: config, FEATURE: feature}
    report = {}
    sources = snapshot()
    write(REQ, '## Obiettivo\nTesto non versionato')
    original = deepcopy(sources)
    diff = read_diff(sources)
    delta, = diff.deltas
    assert delta.stage == 'integrated' and not diff.issues
    checks = collect_evidence(sources)
    summary = build_summary(sources, checks, diff=diff, configurations=[delta.identity])
    assert sources == original and 'VALORE_RISERVATO' not in repr(summary)
    assert summary.change.text == 'Risultato atteso: ' + GOAL
    goal = summary.change.proof
    assert (goal.quality, goal.source, goal.revision) == ('planned', REQ, sources.version.commit)
    integrated, = [s for s in summary.ready if s.proof.kind == 'configuration']
    assert 'configurazione integrata' in integrated.text and integrated.proof.identity == delta.identity
    assert integrated.proof.revision == tip and integrated.proof.tasks == (CONFIG,)
    pending, = summary.missing
    assert pending.proof.tasks == (FEATURE,) and feature['title'] in pending.text
    assert 'non dimostrano' in summary.caution and 'attivazione' in summary.caution and 'rilascio' in summary.caution
    assert all('attiva' not in s.text and 'rilasciata' not in s.text for s in summary.ready)
    # Un limite di attribuzione non diventa né una certezza né uno zero.
    partial = build_summary(sources, checks, diff=replace(diff, issues={CONFIG: 'intervallo ambiguo'}),
                            configurations=[delta.identity])
    assert any('intervallo ambiguo' in s.text and s.proof.value is None for s in partial.missing)
    assert not any(s.proof.kind == 'configuration' for s in partial.ready)
    diff.deltas = [replace(delta, stage='approved')]
    assert not any(s.proof.kind == 'configuration' for s in build_summary(
        sources, checks, diff=diff, configurations=[delta.identity]).ready)
    write(REQ, '```\n## Obiettivo\nNon è un obiettivo\n```\n## Requisiti funzionali\n- R1.AC1: dettaglio\n')
    absent = snapshot()
    unknown = build_summary(absent, collect_evidence(absent)).change
    assert unknown.proof.value is None and unknown.proof.reason and 'n/d' in unknown.text
    # Template distribuiti: né il manifest legacy né il fallback SDD sono obiettivi.
    write(REQ, Path('scaffold/common/specs/_TEMPLATE_REQUIREMENTS.md').read_text(encoding='utf-8'))
    for stack in ('common', 'stacks/godot'):
        template = Path('scaffold', stack, 'specs/_TEMPLATE.md').read_text(encoding='utf-8')
        body = template.split('---\n', 2)[2]
        for engine in ('legacy', 'sdd'):
            manifest = f'---\nid: {SID}\nspec_engine: {engine}\n---\n' + body
            write(MANIFEST, manifest)
            blank = snapshot()
            assert blank.version.spec['engine'] == engine
            change = build_summary(blank, collect_evidence(blank)).change
            assert change.proof.quality == 'unavailable' and change.proof.value is None, (stack, engine, change)
            assert change.proof.reason and change.text == 'n/d — ' + change.proof.reason
    # Un obiettivo compilato nel manifest Godot rimane valido anche con lo stesso incipit.
    game_goal = 'Cosa deve poter fare il giocatore / il sistema. Riprendere la partita dal salvataggio.'
    write(MANIFEST, f'---\nid: {SID}\nspec_engine: sdd\n---\n## 1. Requisito funzionale\n{game_goal}\n')
    game = snapshot()
    change = build_summary(game, collect_evidence(game)).change
    assert (change.proof.quality, change.proof.source, change.proof.value) == ('planned', MANIFEST, game_goal)
    write(MANIFEST, f'---\nid: {SID}\nspec_engine: legacy\n---\n## 1. Requisito funzionale\n{GOAL}\n')
    legacy = snapshot()
    fallback = build_summary(legacy, collect_evidence(legacy)).change
    assert fallback.proof.source == MANIFEST and GOAL in fallback.text
    print('AC-1 OK: obiettivo previsto con fonte o n/d, sola configurazione integrata, lavoro residuo e cautela')

    sha = 'b' * 40
    feature.update(status='changes-requested', delivered_commit=sha, review_round=2, review_report=REPORT)
    finding = dict(severity='blocking', category='duplicazione', location=FILE + '#Outer.Reminder',
                   evidence='Il messaggio è inviato due volte')
    report = dict(task=FEATURE, round=2, sha=sha, reviewer='reviewer', verdict='changes',
                  criteria=[dict(id='AC-1', outcome='passato', evidence='Solo build')],
                  quality_findings=[finding, dict(finding, location=FILE + ':9-22'),
                                    dict(finding, location=FILE + '#New', severity='advisory')])
    current = snapshot()
    evidence = collect_evidence(current)
    summary = build_summary(current, evidence)
    modified = current.identity('hub', 'app', FILE, 'Outer.Reminder')
    risk = summary.criticality(modified, [FEATURE])
    assert risk.identity == modified
    assert risk.label == 'bloccante' and 'duplicazione' in risk.reason and finding['location'] in risk.reason
    assert (risk.proof.source, risk.proof.round, risk.proof.sha, risk.proof.tasks) == (REPORT, 2, sha, (FEATURE,))
    assert any(s.proof == risk.proof for s in summary.missing)
    assert any('verifica statica' in s.text for s in summary.ready)
    assert summary.criticality(modified._replace(symbol=''), [FEATURE]).label == 'bloccante'
    for other in (modified._replace(symbol='New'), modified._replace(symbol='Deleted'),
                  modified._replace(symbol='Reminder'), modified._replace(repo='other'),
                  modified._replace(module='elsewhere'), modified._replace(path='elsewhere/reminders.py')):
        assert summary.criticality(other, [FEATURE]).label == 'non valutata'
    assert summary.criticality(modified, [CONFIG]).label == 'non valutata'
    assert summary.criticality(delta.identity, [CONFIG]).label == 'non valutata'
    local = Fact(delta.identity, 'current', 'criticality', 'media', 'status', 'observed',
                 MANIFEST, current.version.commit, 'Verifica esplicita del responsabile', (CONFIG,))
    assert summary.criticality(delta.identity, [CONFIG], assessment=local).label == 'media'
    for invalid in (replace(local, revision=base), replace(local, identity=modified), replace(local, reason='')):
        assert summary.criticality(delta.identity, [CONFIG], assessment=invalid).label == 'non valutata'
    for status, delivered in [('done', sha), ('in-review', sha), ('changes-requested', tip)]:
        feature.update(status=status, delivered_commit=delivered)
        changed = snapshot()
        result = build_summary(changed, collect_evidence(changed))
        assert result.criticality(modified, [FEATURE]).label == 'non valutata'
        assert not any(s.proof.kind == 'quality' for s in result.missing)
    for mixed in (changed, replace(current, project='altro')):
        try:
            build_summary(mixed, evidence)
        except SourceError:
            pass
        else:
            raise AssertionError('ammessa evidenza di altro progetto o revisione')
    print('AC-2 OK: blocco aperto con ambito, motivo, giro e SHA; nessuna propagazione o deduzione da stato')
PY
