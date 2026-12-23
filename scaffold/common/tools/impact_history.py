"""Piano e chiusura alla revisione di stato, mai al checkout corrente."""
from __future__ import annotations

import re
from dataclasses import dataclass
from datetime import datetime
from time import monotonic
from typing import Optional

if __package__:
    from . import impact_sources as sources
else:
    import impact_sources as sources

MAX_CHANGES = 128


@dataclass
class History:
    # Gli SHA delle Version identificano esclusivamente oggetti dell'hub.
    freeze: Optional[sources.Version]
    done: Optional[sources.Version]
    done_at: Optional[str]  # data del commit; per il piano vale freeze.spec['frozen_at']
    issues: dict  # periodo non disponibile -> motivo; allegati mancanti in Version.issues


def _transitions(root, commit, spec_id, deadline):
    def git(limit, *args):
        return sources._git(root, deadline, limit, *args)

    if git(16, 'rev-parse', '--is-shallow-repository').strip() != 'false':
        raise sources.SourceError('cronologia troncata (shallow)')

    # Il primo genitore è il ramo di stato. Filtrare per ID, non per slug:
    # la rinomina può avvenire anche nello stesso commit del freeze.
    log = git(sources.MAX_DOCUMENT, 'log', '--first-parent', '--no-show-signature',
              '--no-notes', '--format=%H %cI %P', f'--max-count={MAX_CHANGES + 1}',
              commit, '--', f'specs/{spec_id}.md', f':(glob)specs/{spec_id}-*.md')
    changes = log.splitlines()
    if len(changes) > MAX_CHANGES:
        raise sources.SourceError('troppe revisioni del manifest')

    def manifest(revision):
        tree = git(sources.MAX_DOCUMENT, 'ls-tree', '-z', revision, '--', 'specs/')
        match = None
        for row in tree.split('\0')[:-1]:
            meta, path = row.split('\t', 1)
            if re.fullmatch(rf'specs/{spec_id}(?:-[^/]+)?\.md', path):
                mode, kind, oid = meta.split()
                if kind != 'blob' or mode not in ('100644', '100755') or match:
                    raise sources.SourceError('manifest storico non regolare o ambiguo')
                match = (path, oid)
        return match

    remaining = sources.MAX_TOTAL

    def state(entry):
        nonlocal remaining
        if not entry:
            raise sources.SourceError('manifest storico assente')
        text = git(min(remaining, sources.MAX_DOCUMENT), 'cat-file', 'blob', entry[1])
        remaining -= len(text.encode('utf-8'))
        fields = sources._fields(text)
        keys = []
        for line in text.splitlines()[1:]:
            if line.strip() == '---':
                break
            key = line.partition(':')[0].strip()
            if key in ('id', 'status', 'frozen_at'):
                keys.append(key)
        if fields.get('id') != spec_id or len(set(keys)) != len(keys):
            raise sources.SourceError('identità o stato del manifest ambiguo')
        return fields.get('status'), fields.get('frozen_at', '')

    events = {}
    previous = None
    status, date = None, ''
    for line in reversed(changes):
        parts = line.split()
        if len(parts) < 2 or len(parts) > MAX_CHANGES + 2:
            raise sources.SourceError('riga di cronologia assente o eccessiva')
        sha, timestamp, *parents = parts
        if not all(sources.SHA.fullmatch(oid) for oid in (sha, *parents)):
            raise sources.SourceError('revisione storica non valida')
        # Verificare il vero genitore, non assumere che il log filtrato sia continuo.
        parent = manifest(parents[0]) if parents else None
        if parent != previous:
            raise sources.SourceError('storia del manifest discontinua')
        previous = manifest(sha)
        new, frozen_at = state(previous)
        if new in ('draft', 'parked') and status in (None, 'draft', 'parked') and not frozen_at:
            status = new
            continue
        if new != status:
            for other in parents[1:]:
                if state(manifest(other)) != (status, date):
                    raise sources.SourceError('genitori discordanti nella transizione di stato')
            if status == 'draft' and new == 'frozen':
                try:
                    instant = datetime.fromisoformat(frozen_at.replace('Z', '+00:00'))
                    if instant.tzinfo is None:
                        raise ValueError
                except ValueError as exc:
                    raise sources.SourceError('frozen_at assente o non valido') from exc
                # L'istante è introdotto dal freeze e deve restare invariato;
                # l'orologio del committer non è il riferimento del piano.
                date = frozen_at
                events['freeze'] = (sha, timestamp)
            elif status in ('frozen', 'ready') and new == 'done':
                events['done'] = (sha, timestamp)
            elif (status, new) != ('frozen', 'ready'):
                raise sources.SourceError('transizione di stato assente o ambigua')
        if not date or frozen_at != date:
            raise sources.SourceError('frozen_at incoerente nella cronologia')
        status = new
    if previous != manifest(commit) or 'freeze' not in events:
        raise sources.SourceError('transizione a frozen non dimostrata')
    return events


def load_history(data: sources.Sources, *, deadline=None) -> History:
    """Legge solo lo SHA osservato da load_sources. Deadline assoluta monotonic."""
    if deadline is None:
        deadline = monotonic() + sources.DEFAULT_TIMEOUT
    root = data.repos['hub'].root
    spec_id = data.version.spec['id']
    commit = data.version.commit
    try:
        if data.version.spec.get('status') in ('draft', 'parked'):
            raise sources.SourceError('spec in bozza, nessun freeze')
        if (not sources.SPEC.fullmatch(spec_id) or not sources.SHA.fullmatch(commit)
                or root is None or (root / '.git').is_symlink()):
            raise sources.SourceError('fonte di stato non valida')
        events = _transitions(root, commit, spec_id, deadline)
    except sources.SourceError as exc:
        return History(None, None, None, {'freeze': str(exc), 'done': str(exc)})

    versions, issues = {}, {}
    for period, (sha, _) in events.items():
        try:
            versions[period] = sources.read_version(root, sha, spec_id, deadline=deadline)
        except sources.SourceError as exc:
            issues[period] = str(exc)
    if 'done' not in events:
        issues['done'] = 'spec non chiusa'
    return History(versions.get('freeze'), versions.get('done'),
                   events['done'][1] if 'done' in versions else None, issues)
