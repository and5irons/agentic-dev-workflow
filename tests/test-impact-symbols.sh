#!/usr/bin/env bash
# T-048-04, R3.AC2: solo checkout Git temporanei, nessun compilatore richiesto.
set -euo pipefail
cd "$(dirname "$0")/.."
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null GIT_ALLOW_PROTOCOL=''
python3 -B - <<'PY'
from dataclasses import replace
from pathlib import Path
from subprocess import check_output
from tempfile import TemporaryDirectory
from unittest.mock import patch

from tools import impact_diff as git, impact_sources as src
from tools.impact_symbols import collect_symbols


def run(root, *args):
    return check_output(['git', '-c', 'user.name=test', '-c', 'user.email=test@example.org',
                         '-c', 'core.hooksPath=/dev/null', *args], cwd=root, text=True).strip()


def commit(root, files):
    for path, content in files.items():
        file = root / path
        if content is None:
            file.unlink()
        else:
            file.parent.mkdir(exist_ok=True, parents=True)
            file.write_text(content, encoding='utf-8')
    run(root, 'add', '--', *files)
    run(root, 'commit', '-qm', 'fixture')
    return run(root, 'rev-parse', 'HEAD')


def delta(root, before, after):
    root.mkdir()
    run(root, 'init', '-q', '-b', 'develop')
    base = commit(root, before)
    tip = commit(root, after)
    return dict(delivery_base=base, delivered_commit=tip, approved_commit=tip, status='done')


def fixture(updated):
    v = 2 if updated else 1
    last = 'New' if updated else 'Gone'
    name = 'Renamed' if updated else 'Original'
    files = {'src/demo.py': f'''# class NotReal: pass
class Same:
    """class Fake: pass"""
class Edit:
    x = {v}
class {last}:
    y = {v}
class {name}:
    label = 'same payload'
'''}
    for ext, header, modifier, body in (
            ('java', 'package app.demo;', 'public final', 'int x = %s;'),
            ('kt', 'package app.demo', 'open', 'val x = %s'),
            ('swift', 'import Foundation', 'final', 'let x = %s')):
        files['src/demo.' + ext] = f'''{header}
// class NotReal {{}}
class Same {{ /* }} class Fake {{ */ }}
{modifier} class Edit {{ {body % v} }} class {last} {{ {body % (10 + v)} }}
class {name} {{ {body % 42} }}
'''
    return files


with TemporaryDirectory() as folder:
    root, peer = Path(folder) / 'hub', Path(folder) / 'peer'
    before, after = fixture(False), fixture(True)
    for ext in ('java', 'kt', 'swift'):
        before['cleared.' + ext], after['cleared.' + ext] = 'class A {} class B {}', ''
        before['filled.' + ext], after['filled.' + ext] = '', 'class A {} class B {}'
    unsupported_names = {'currency.java': '€', 'connector.java': '\u203f', 'emoji.swift': '🚀',
                         'format.swift': '\u200d', 'punctuation.kt': '-', 'ignorable.java': '\u0085',
                         'colon.java': ':', 'constructor.swift': '()'}
    for ext in ('java', 'kt', 'swift'):
        unsupported_names['combining.' + ext] = '\u0301'
    for path, char in unsupported_names.items():
        before[path] = f'class Cafe{char}Bar {{}}'
        after[path] = f'class Cafe{char}Baz {{}}'
    for ext, classes in (
            ('java', 'class Café<T>{} class Next{}'),
            ('kt', 'class Café(val id: Int):Base()\nclass Next:Base()\nclass Bare; class Last'),
            ('swift', 'class Café:Base{}\nclass Next<T>{}')):
        after['boundaries.' + ext] = 'class Block/* note */{}\nclass Line// note\n{}\n' + classes
    before['comments.java'] = 'class Generic<T>{} class Stable/* note */{}'
    after['comments.java'] = '  /* class Generic<T>{} */\n// class Stable{}\n'
    for path in ('broken.java', 'unsupported.kt', 'unsupported.swift', 'invalid.java'):
        before[path] = 'class NotADeletion {}'
    after['invalid.java'] = 'import ;'
    before.update({'old/a.py': 'class Move: pass\n', 'removed.py': 'class A: pass\nclass B: pass\n',
                   'config/app.json': '{"private_key":"oldSecret"}',
                   'alias.kt': 'class A\ntypealias Id = Int\nclass B',
                   'modifier.kt': 'class A\nvalue class Id(val raw: Int)',
                   'dollar.java': 'package app$demo; class Foo$Bar {} class $Stable {}',
                   'ambiguous.py': 'class One: pass\nclass Two: pass\n',
                   'bad.py': 'class Broken(:\n', 'old.json': '{"private_key":"movedSecret"}'})
    after.update({'old/a.py': None, 'new/a.py': before['old/a.py'], 'removed.py': None,
                  'extra.py': 'class A:\n    class Inner: pass\nclass B:\n    class Inner: pass\n',
                  'config/app.json': '{"private_key":"newSecret"}', 'old.json': None,
                  'moved.JSON': before['old.json'], 'opaque.xyz': 'class Unknown {}',
                  'bad.py': 'class NotAnAddition: pass\n', 'local.py': 'if x:\n    class Local: pass\n',
                  'broken.java': 'class Broken {', 'duplicate.py': 'class Twice: pass\nclass Twice: pass\n',
                  'unsupported.swift': 'struct Record {}', 'unsupported.kt': 'object Singleton {}',
                  'fake.java': 'class Real { String x = "} class Fake {"; }',
                  'data.kt': 'data class Row(val id: Int)\nclass Empty\n',
                  'alias.kt': 'class A\ntypealias Id = String\nclass B',
                  'modifier.kt': 'class A\nclass Id(val raw: Int)',
                  'dollar.java': 'package app$demo; class Foo$Baz {} class $Stable {}',
                  'ambiguous.py': 'class Three: pass\nclass Four: pass\n',
                  'json': 'nessun suffisso', 'plain.py': 'flag = True\n'})
    hub = delta(root, before, after)
    other = delta(peer, {'config/app.json': '{}'}, {'config/app.json': '{"id":"peerSecret"}',
                                                     'src/demo.py': 'class Same: pass\n'})
    tasks = {'T-001-01': dict(hub, repo='hub'), 'T-001-02': dict(hub, repo='hub'),
             'T-001-03': dict(other, repo='peer')}
    version = src.Version(hub['delivered_commit'], {'id': 'SPEC-001'}, tasks, {}, {})
    sources = src.Sources('project', {'ref': 'develop', 'base_ref': 'develop'}, version,
                          {'hub': src.Repository(root, 'develop'), 'peer': src.Repository(peer, 'develop')},
                          [], {}, '')
    (root / 'src/demo.py').write_text('class NotCommitted: pass\n')
    read = git.read_blob

    def blobs(sources, delta, side, **kwargs):
        assert not delta.identity.path.lower().endswith('.json')
        return read(sources, delta, side, **kwargs)

    with patch.object(git, 'read_blob', blobs):
        result = collect_symbols(sources)
    assert not result.diff.issues, result.diff.issues
    rows = {(c.fact.identity.repo, c.fact.identity.path, c.fact.identity.symbol): c for c in result.classes}
    assert len(rows) == len(result.classes)
    for ext in ('py', 'java', 'kt', 'swift'):
        path = 'src/demo.' + ext
        prefix = 'app.demo.' if ext in ('java', 'kt') else ''
        actual = {s: c.fact.value for (r, p, s), c in rows.items() if (r, p) == ('hub', path)}
        expected = dict(New='added', Edit='modified', Same='unchanged', Gone='deleted', Renamed='renamed')
        assert actual == {prefix + n: status for n, status in expected.items()}, actual
        renamed = rows['hub', path, prefix + 'Renamed']
        assert renamed.previous.symbol == prefix + 'Original' and renamed.fact.quality == 'partial'
        edit = rows['hub', path, prefix + 'Edit']
        assert edit.fact.identity.module == 'src' and edit.fact.tasks == ('T-001-01', 'T-001-02')
        assert edit.fact.quality == ('observed' if ext == 'py' else 'partial')
        assert edit.delta.before == hub['delivery_base'] and edit.fact.revision == hub['delivered_commit']
    move = rows['hub', 'new/a.py', 'Move']
    assert move.previous.path == 'old/a.py' and move.delta.status == 'R' and move.fact.value == 'unchanged'
    assert rows['peer', 'src/demo.py', 'Same'].fact.value == 'added'
    for name in ('A', 'B'):
        assert rows['hub', 'removed.py', name].fact.value == 'deleted'
        assert rows['hub', 'extra.py', name + '.Inner'].fact.value == 'added'
    assert {s for r, p, s in rows if p == 'data.kt'} == {'Row', 'Empty'}
    assert {s for r, p, s in rows if p == 'fake.java'} == {'Real'}
    assert not {p for r, p, s in rows}.intersection({'alias.kt', 'modifier.kt'})
    renamed = rows['hub', 'dollar.java', 'app$demo.Foo$Baz']
    assert renamed.previous.symbol == 'app$demo.Foo$Bar' and renamed.fact.value == 'renamed'
    assert rows['hub', 'dollar.java', 'app$demo.$Stable'].fact.value == 'unchanged'
    for path in unsupported_names:
        assert not any(p == path for r, p, s in rows), path
    for ext in ('java', 'kt', 'swift'):
        names = {'Block', 'Line', 'Café', 'Next'}
        if ext == 'kt':
            names.update({'Bare', 'Last'})
        actual = {s: c.fact.value for (r, p, s), c in rows.items() if p == 'boundaries.' + ext}
        assert actual == dict.fromkeys(names, 'added'), actual
        for path, status in (('cleared.' + ext, 'deleted'), ('filled.' + ext, 'added')):
            for name in ('A', 'B'):
                change = rows['hub', path, name]
                assert change.delta.status == 'M' and change.fact.value == status
                assert change.previous == (change.fact.identity if status == 'deleted' else None)
    for name in ('Generic', 'Stable'):
        assert rows['hub', 'comments.java', name].fact.value == 'deleted'
    assert result.counts('integrated') == dict(added=32, modified=4, unchanged=6, deleted=14,
                                               renamed=5, configurations=3), result.counts('integrated')
    print('AC-1 OK: quattro linguaggi, corpi e identità qualificate, rinomine, omonimi, lato eliminato')

    assert {(i.repo, i.path) for i in result.configurations} == {
        ('hub', 'config/app.json'), ('peer', 'config/app.json'), ('hub', 'moved.JSON')}
    for key, (item,) in result.configurations.items():
        assert item.fact.unit == 'file' and not key.symbol
        if key.path == 'moved.JSON':
            assert item.previous.path == 'old.json' and item.fact.value == 'renamed'
        elif key.repo == 'hub':
            assert len(item.fact.tasks) == 2
    assert not any(s in repr(result) for s in ('Secret', 'private_key', 'same payload', 'NotCommitted'))
    assert {f.identity.path for f in result.limits} == {'bad.py', 'opaque.xyz', 'local.py', 'duplicate.py',
                                                        'broken.java', 'unsupported.kt', 'unsupported.swift',
                                                        'json', 'ambiguous.py', 'alias.kt', 'modifier.kt',
                                                        'invalid.java', *unsupported_names}
    assert all(f.value is None and f.quality == 'unavailable' and f.reason for f in result.limits)
    assert not {f.identity.path for f in result.limits}.intersection(p for r, p, s in rows)

    def only(path):
        return replace(result.diff, deltas=[d for d in result.diff.deltas if d.identity.path == path])

    for path in unsupported_names:
        limited = collect_symbols(sources, only(path))
        assert limited.counts('integrated')['modified'] is None and limited.limits, path

    repeated = only('config/app.json')
    repeated.deltas.append(replace(repeated.deltas[0], stage='approved'))
    grouped = collect_symbols(sources, repeated, period='closure')
    assert len(grouped.configurations) == 2 and grouped.counts('approved')['configurations'] == 1
    assert grouped.counts('integrated')['configurations'] == 2
    assert all(c.fact.period == 'closure' for group in grouped.configurations.values() for c in group)
    for path in ('bad.py', 'unsupported.kt', 'opaque.xyz', 'ambiguous.py', 'alias.kt', 'modifier.kt'):
        limited = collect_symbols(sources, only(path))
        assert limited.counts('integrated')['added'] is None and limited.limits
    mixed = only('plain.py')
    opaque = replace(only('opaque.xyz').deltas[0], stage='delivered')
    mixed.deltas.append(opaque)
    staged = collect_symbols(sources, mixed)
    assert staged.counts('integrated') == dict(added=0, modified=0, unchanged=0, deleted=0,
                                               renamed=0, configurations=0)
    assert staged.counts('delivered') == dict(added=None, modified=None, unchanged=None, deleted=None,
                                              renamed=None, configurations=0)
    limit, = staged.unclassified
    assert limit.delta == opaque and staged.limits == (limit.fact,) and limit.fact.reason
    expired = collect_symbols(sources, only('extra.py'), deadline=0)
    assert expired.limits and not expired.classes
    missing = collect_symbols(sources, git.ImpactDiff({}, [], {'T-001-03': 'fonte assente'}))
    assert all(n is None for n in missing.counts('integrated').values())
    print('AC-2 OK: configurazioni uniche per repo/path senza lettura dei valori; limiti distinti da zero')
PY
