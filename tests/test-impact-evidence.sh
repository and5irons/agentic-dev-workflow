#!/usr/bin/env bash
# T-048-06: referti, gate e documenti soltanto in una fixture Git sintetica.
set -euo pipefail
cd "$(dirname "$0")/.."
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null GIT_ALLOW_PROTOCOL=''
python3 -B - <<'PY'
from copy import deepcopy
import json
from pathlib import Path
from subprocess import check_output
import sys
from tempfile import TemporaryDirectory

from tools.impact_evidence import collect_evidence
from tools.impact_sources import load_sources, MAX_DOCUMENT

SID = 'SPEC-001'
TASK, BLOCK = 'T-001-01', 'T-001-02'
SHA, OLD, INTEGRATION = 'a' * 40, 'b' * 40, 'c' * 40
REQ = f'specs/{SID}/requirements.md'
REPORT = f'reviews/{TASK}/round-2.json'


def git(*args):
    return check_output(['git', '-c', 'user.name=test', '-c', 'user.email=test@example.org',
                         '-c', 'core.hooksPath=/dev/null', *args], cwd=root, text=True).strip()


def write(path, text):
    file = root / path
    file.parent.mkdir(parents=True, exist_ok=True)
    file.write_text(text, encoding='utf-8')


def task(tid, fields):
    body = ''.join(f'{k}: {v}\n' for k, v in fields.items())
    write(f'tasks/{SID}/{tid}-test.md', f'---\nid: {tid}\nspec: {SID}\n{body}---\n'
          '## Criteri di accettazione\n- [x] AC-1: primo\n- [ ] AC-7: secondo\n## Note\n- [ ] altro\n')


def snapshot():
    task(TASK, normal)
    task(BLOCK, block)
    git('add', '--', '.taskflow', 'specs', 'tasks', 'reviews', 'tools')
    git('commit', '-qm', 'stato')
    board = dict(source=dict(commit=git('rev-parse', 'HEAD'), ref='state'),
                 specs=[dict(id=SID)], tasks=[dict(id=t, spec=SID) for t in (TASK, BLOCK)])
    return load_sources(root, board, SID)


def one(rows, kind, status, criterion=''):
    matches = [f for f in rows if f.kind == kind and f.status == status and f.criterion == criterion]
    assert len(matches) == 1, (kind, status, rows)
    return matches[0]


def only_git(event, args):
    if event == 'subprocess.Popen':
        assert args[0] == 'git', args[0]
    assert event != 'os.system'


sys.addaudithook(only_git)
with TemporaryDirectory() as tmp:
    root = Path(tmp).resolve()
    git('init', '-q')
    write('.taskflow', 'AGENTIC=1\nREQUIRE_HUMAN_TEST=1\ntouch EXECUTED\n')
    write('tools/task.sh', 'touch EXECUTED; exit 1\n')
    write(f'specs/{SID}-sample.md', f'---\nid: {SID}\nspec_engine: sdd\n---\n')
    write(REQ, '- **R1.AC1**: primo\n- `R1.AC2`: secondo\n- R1.AC3: scoperto\n'
          'R1.AC1: chiarimento in prosa\n```\n- R2.AC1: esempio\n```\n> - R2.AC2: citazione\n')
    write(f'specs/{SID}/design.md', 'design')
    normal = dict(status='integrating', owner='writer', covers='R1.AC1', delivered_commit=SHA,
                  approved_commit=SHA, review_round=2, review_report=REPORT, criteria_format='ids',
                  integration_commit=INTEGRATION, pr_url='https://example.invalid/pr')
    block = dict(status='todo', covers='R1.AC2', block_profile='suite', block_check_commit=SHA,
                 block_check_status='failed', block_check_exit=1, block_check_command='touch EXECUTED')
    report = dict(task=TASK, round=2, sha=OLD, reviewer='reviewer', verdict='approve', criteria=[
        dict(id='AC-1', outcome='passato', evidence='Solo build, runtime non eseguito'),
        dict(id='AC-7', outcome='passato', evidence='Runtime eseguito: browser reale')])
    write(REPORT, json.dumps(report))
    first = snapshot()
    original = deepcopy(first)
    # Il checkout non è la fonte: simulare una correzione non ancora registrata.
    report['sha'] = SHA
    write(REPORT, json.dumps(report))
    write('.taskflow', 'REQUIRE_HUMAN_TEST=0\n')
    result = collect_evidence(first)
    assert original == first
    gaps = result.obstacles
    assert len(gaps) == 6 and all(f.revision == first.version.commit for f in gaps)
    missing = one(gaps, 'coverage', 'missing')
    assert missing.ac == ('R1.AC3',) and missing.source == REQ and not missing.tasks
    stale = one(gaps, 'review', 'stale')
    assert (stale.sha, stale.round, stale.source, stale.tasks, stale.ac) == (OLD, 2, REPORT, (TASK,), ('R1.AC1',))
    assert not any(f.kind == 'criterion' for f in result.facts)
    pending = one(gaps, 'pr', 'pending')
    assert (pending.tasks, pending.sha) == ((TASK,), INTEGRATION)
    assert one(gaps, 'block_check', 'failed').tasks == (BLOCK,)
    assert one(gaps, 'manual_test', 'missing').sha == SHA
    normal['status'] = 'in-review'
    assert one(collect_evidence(snapshot()).obstacles, 'pr', 'failed').sha == INTEGRATION
    normal['integration_commit'] = 'non valido'
    assert one(collect_evidence(snapshot()).obstacles, 'pr', 'failed').sha == ''
    normal['status'] = 'integrating'
    del normal['integration_commit']
    assert one(collect_evidence(snapshot()).obstacles, 'pr', 'pending').sha == ''
    normal['integration_commit'] = INTEGRATION
    print('AC-1 OK: AC scoperto anche con prosa, SHA superato, SHA PR pendente/chiusa, blocco fallito e conferma assente')

    normal.update(status='done', manual_test_commit=OLD)
    block.update(status='done', block_check_status='passed', block_check_exit=0)
    current = snapshot()
    result = collect_evidence(current)
    assert one(result.facts, 'review', 'passed').sha == SHA
    assert one(result.facts, 'manual_test', 'not_applicable').source == '.taskflow'
    assert not any(f.kind == 'manual_test' for f in result.obstacles)
    assert one(result.facts, 'criterion', 'passed', 'AC-1').proof == 'static'
    assert one(result.facts, 'criterion', 'passed', 'AC-7').proof == 'runtime'
    assert one(result.facts, 'block_check', 'passed').sha == SHA
    assert one(result.obstacles, 'block_validity', 'unknown').value is None
    historical = collect_evidence(current, version=first.version, period='closing')
    assert one(historical.obstacles, 'review', 'stale').period == 'closing'
    assert one(historical.obstacles, 'manual_test', 'missing').revision == first.version.commit

    write('.taskflow', 'REQUIRE_HUMAN_TEST="1"\n')
    assert one(collect_evidence(snapshot()).obstacles, 'manual_test', 'stale').sha == OLD
    normal['manual_test_commit'] = SHA
    assert one(collect_evidence(snapshot()).facts, 'manual_test', 'passed').sha == SHA
    write('.taskflow', 'REQUIRE_HUMAN_TEST=$(touch EXECUTED)\n')
    normal.update(status='changes-requested', approved_commit='')
    report.update(verdict='changes', quality_findings=[dict(severity='blocking', category='qualita',
                  location='src/example.py:2', evidence='motivo')])
    report['criteria'][0].update(outcome='fallito', evidence='Runtime fallito: test UI')
    report['criteria'][1].update(outcome='non verificabile', evidence='runtime non disponibile')
    write(REPORT, json.dumps(report))
    gaps = collect_evidence(snapshot()).obstacles
    assert one(gaps, 'manual_test', 'unknown').reason
    assert one(gaps, 'review', 'failed').round == 2
    assert one(gaps, 'criterion', 'failed', 'AC-1').proof == 'runtime'
    assert one(gaps, 'criterion', 'unknown', 'AC-7').proof == 'unknown'
    assert one(gaps, 'quality', 'failed').location == 'src/example.py:2'

    for invalid in (dict(report, round=1), dict(report, task=BLOCK), dict(report, reviewer='writer'),
                    dict(report, criteria=report['criteria'][:1]), dict(report, verdict='approve'),
                    dict(report, criteria=report['criteria'] * 2)):
        write(REPORT, json.dumps(invalid))
        assert one(collect_evidence(snapshot()).obstacles, 'review', 'unknown').source == REPORT
    for text in ('{', 'x' * (MAX_DOCUMENT + 1)):
        write(REPORT, text)
        assert one(collect_evidence(snapshot()).obstacles, 'review', 'unknown').reason
    (root / REPORT).unlink()
    (root / REPORT).symlink_to(root / '.taskflow')
    write(REQ, 'nessun AC leggibile')
    block.update(block_check_status='')
    gaps = collect_evidence(snapshot()).obstacles
    assert one(gaps, 'review', 'unknown').source == REPORT
    assert one(gaps, 'coverage', 'unknown').reason
    assert one(gaps, 'block_check', 'missing').tasks == (BLOCK,)
    assert one(collect_evidence(current, deadline=0).obstacles, 'review', 'unknown').reason
    normal.update(status='done', review_report='', review_round='', review_mode='report')
    block.update(block_check_status='running')
    write('.taskflow', 'AGENTIC=1\n')
    result = collect_evidence(snapshot())
    assert one(result.obstacles, 'review', 'missing').tasks == (TASK,)
    assert one(result.obstacles, 'block_check', 'pending').tasks == (BLOCK,)
    assert one(result.facts, 'manual_test', 'not_applicable').source == '.taskflow'
    assert not any(f.proof == 'runtime' for f in result.facts)
    assert not (root / 'EXECUTED').exists()
    print('AC-2 OK: gate off, statico/runtime/ignoto, conferme per SHA, validità distinta, lettura Git isolata')
PY
