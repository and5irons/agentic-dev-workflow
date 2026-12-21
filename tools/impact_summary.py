"""Sintesi PM in testo semplice. Nessuna lettura, azione o decisione di rilascio.

Passare fonti, evidenze e diff dello stesso periodo. Le configurazioni sono le
Identity dei file già classificati, non valori o ipotesi basate sull'estensione.
La vista deve fare escape dei testi e mostrare anche i riferimenti di proof.
"""
from __future__ import annotations

import re
from dataclasses import dataclass
from typing import Iterable, NamedTuple, Optional

if __package__:
    from . import impact_sources as src
    from .impact_diff import ImpactDiff
    from .impact_evidence import Check, Evidence
else:
    import impact_sources as src
    from impact_diff import ImpactDiff
    from impact_evidence import Check, Evidence


class Statement(NamedTuple):
    text: str
    proof: src.Fact


class Criticality(NamedTuple):
    identity: src.Identity
    label: str
    reason: str
    proof: Optional[src.Fact]


@dataclass(frozen=True)
class Summary:
    change: Statement
    ready: tuple[Statement, ...]
    missing: tuple[Statement, ...]
    caution: str
    _revision: str
    _blockers: dict[tuple[str, str, str], Check]

    def criticality(self, identity: src.Identity, tasks: Iterable[str], *,
                    assessment: Optional[src.Fact] = None) -> Criticality:
        """Valutazione locale esplicita allo SHA di stato, oppure rilievo aperto.

        Per un simbolo occorre la posizione esatta percorso#nome.qualificato.
        Una riga del file, anche se vicina, non identifica una classe.
        """
        context = self.change.proof
        if identity[:2] != context.identity[:2]:
            raise src.SourceError('progetto o specifica discordante')
        tasks = tuple(tasks)
        location = identity.path + ('#' + identity.symbol if identity.symbol else '')
        # Una posizione priva di modulo è riferibile solo al percorso stesso
        # o al suo raggruppamento derivato (impact_links).
        module = identity.path.partition('/')[0] if '/' in identity.path else ''
        if identity.path and '#' not in identity.path and identity.module in ('', module):
            for tid in tasks:
                check = self._blockers.get((tid, identity.repo, location))
                if check:
                    return Criticality(identity, 'bloccante', _finding(check), check)
        if (assessment and assessment.kind == 'criticality' and assessment.quality == 'observed'
                and assessment.identity == identity and assessment.tasks == tasks
                and assessment.period == context.period and assessment.revision == self._revision
                and isinstance(assessment.value, str) and assessment.value.strip()
                and assessment.source.strip() and assessment.reason.strip()):
            return Criticality(identity, assessment.value, assessment.reason, assessment)
        return Criticality(identity, 'non valutata',
                           'Nessuna valutazione o rilievo aperto riferibile a questo elemento.', None)


def _paragraph(text):
    """Solo il primo paragrafo di una sezione obiettivo, mai titolo o piano."""
    active = False
    fence = ''
    lines = []
    for line in text.splitlines():
        line = line.strip()
        if line.startswith(('```', '~~~')):
            if active:
                break
            if not fence:
                fence = line[0]
            elif line[0] == fence:
                fence = ''
        elif not fence:
            if not active:
                active = bool(re.fullmatch(r'##\s+(?:Contesto e obiettivo|Obiettivo|'
                                           r'1\.\s+Requisito funzionale|1\.\s+Requisiti funzionali)', line, re.I))
            elif line.startswith(('#', '>', '<', '|')) or (not line and lines):
                break
            elif line:
                lines.append(line)
    value = ' '.join(lines)
    if value == 'Cosa deve poter fare il giocatore / il sistema. Comportamenti osservabili, casi limite.':
        return ''
    if value.startswith(('Descrivi brevemente il problema da risolvere',
                         "Cosa deve poter fare l'utente / il sistema.", 'TODO')):
        return ''
    return value if len(value) <= 500 else value[:499] + '…'


def _objective(sources, period):
    version = sources.version
    spec = version.spec
    paths = [spec['document']]
    if spec['engine'] == 'sdd':
        paths.insert(0, f"specs/{spec['id']}/requirements.md")
    elif spec['engine'] == 'walden':
        paths.insert(0, f".walden/specs/{spec['walden_feature']}/requirements.md")
    hub = sources.identity('hub')
    for path in paths:
        text = version.documents.get(path)
        revision = version.commit
        if text is None and period == 'current':
            text = sources.local_documents.get(path)
            revision = sources.observed_at
        goal = _paragraph(text or '')
        if goal:
            proof = src.Fact(hub, period, 'objective', goal, 'text', 'planned', path, revision)
            return Statement('Risultato atteso: ' + goal, proof)
    reason = 'Obiettivo non disponibile nei documenti della specifica.'
    proof = src.Fact(hub, period, 'objective', None, 'text', 'unavailable', paths[0], version.commit, reason)
    return Statement('n/d — ' + reason, proof)


def _finding(check):
    category = {'qualita': 'qualità', 'dead-code': 'codice inutilizzato',
                'complessita': 'complessità'}.get(check.reason, check.reason)
    return f'Rilievo bloccante per {category} in {check.location} (giro {check.round}).'


def _open_review(check, task):
    return (task.get('status') == 'changes-requested' and not task.get('approved_commit')
            and check.sha == task.get('delivered_commit') and src.SHA.fullmatch(check.sha)
            and str(check.round) == str(task.get('review_round')) and check.round > 0
            and check.source == task.get('review_report') == f"reviews/{task['id']}/round-{check.round}.json")


def _title(task):
    title = task.get('title')
    return title.strip()[:200] if isinstance(title, str) and title.strip() else task['id']


def _gap(check, task):
    if check.kind == 'task' and check.status == 'pending':
        return 'Da completare: ' + _title(task)
    if check.kind == 'review' and check.status == 'failed':
        return 'Revisione conclusa con richiesta di correzioni.'
    if check.kind == 'pr':
        return ('Modifiche in attesa di integrazione.' if check.status == 'pending'
                else 'Richiesta chiusa senza integrare le modifiche.')
    if check.kind == 'criterion':
        return f'Criterio {check.criterion}: {check.reason}.'
    if check.kind == 'quality':
        return _finding(check)
    if check.kind == 'coverage' and check.ac:
        return f'{check.ac[0]}: {check.reason}.'
    return check.reason


def _integrations(sources, diff, configurations, period, ready, missing):
    version = sources.version
    if not diff.issues.keys() <= version.tasks.keys():
        raise src.SourceError('task non riferibile alla specifica')
    for tid, reason in diff.issues.items():
        task = version.tasks[tid]
        proof = src.Fact(sources.identity('hub'), period, 'integration', None, 'status', 'unavailable',
                         task['document'], version.commit, reason, (tid,))
        missing.append(Statement(f'{tid} — Integrazione non verificabile: {reason}.', proof))
    configs = set(configurations)
    for delta in diff.deltas:
        if delta.stage != 'integrated':
            continue
        identity = delta.identity
        if identity[:2] != (sources.project, version.spec['id']) or not delta.tasks:
            raise src.SourceError('modifica non riferibile alla specifica')
        if any(tid in diff.issues for tid in delta.tasks):
            continue
        for tid in delta.tasks:
            task = version.tasks.get(tid)
            code = diff.tasks.get(tid)
            if (not task or not code or identity.repo != code.repo or code.repo != task.get('repo')
                    or code.delivered != task.get('delivered_commit') or not src.SHA.fullmatch(code.integrated)):
                raise src.SourceError('prova di integrazione incoerente')
        # Il delta netto conserva i task in ordine di integrazione.
        last = diff.tasks[delta.tasks[-1]]
        if delta.after != last.delivered:
            raise src.SourceError('estremo del delta incoerente')
        kind = 'configuration' if identity in configs else 'file'
        label = 'alla configurazione' if kind == 'configuration' else 'al file'
        proof = src.Fact(identity, period, kind, 'integrated', 'status', 'observed', delta.source,
                         last.integrated, tasks=delta.tasks)
        ready.append(Statement(f'Modifica {label} integrata: {identity.path}.', proof))


def build_summary(sources: src.Sources, evidence: Evidence, *, diff: Optional[ImpactDiff] = None,
                  configurations: Iterable[src.Identity] = (), period='current') -> Summary:
    """Sintesi alla versione di sources. Senza diff non si attesta l'integrazione."""
    version = sources.version
    hub = sources.identity('hub')
    ready, missing, blockers = [], [], {}
    if diff is not None:
        _integrations(sources, diff, configurations, period, ready, missing)
    failed = set()
    for check in evidence.facts:
        if (check.identity != hub or check.revision != version.commit or check.period != period
                or any(tid not in version.tasks for tid in check.tasks)):
            raise src.SourceError('evidenze non riferibili alla sintesi')
        if check.kind == 'review' and check.status == 'failed':
            failed.add((check.tasks, check.source, check.round, check.sha))
        elif check.kind == 'task' and check.status == 'done':
            ready.append(Statement('Attività chiusa: ' + _title(version.tasks[check.tasks[0]]), check))
        elif check.kind == 'criterion' and check.status == 'passed':
            mode = {'static': 'verifica statica', 'runtime': 'prova in esecuzione'}.get(
                check.proof, 'tipo di prova non indicato')
            ready.append(Statement(f'{check.tasks[0]} — Criterio {check.criterion} superato ({mode}).', check))
        elif check.kind == 'manual_test' and check.status == 'passed':
            ready.append(Statement(f'{check.tasks[0]} — Verifica manuale confermata.', check))
        elif check.kind == 'block_check' and check.status == 'passed':
            ready.append(Statement(f'{check.tasks[0]} — Esito positivo registrato per la verifica di blocco.', check))
    for check in evidence.obstacles:
        tid = check.tasks[0] if len(check.tasks) == 1 else ''
        task = version.tasks.get(tid, {})
        if check.kind == 'quality':
            if (check.status != 'failed' or not _open_review(check, task)
                    or (check.tasks, check.source, check.round, check.sha) not in failed):
                continue
            location = re.sub(r':\d+(?:-\d+)?$', '', check.location)
            repo = task.get('repo')
            if isinstance(repo, str) and repo in sources.repos:
                blockers[tid, repo, location] = check
        prefix = f'{tid} — ' if tid else ''
        if check.quality == 'unavailable':
            prefix += 'n/d — '
        missing.append(Statement(prefix + _gap(check, task), check))
    caution = ('La chiusura di un’attività o l’integrazione di una configurazione non dimostrano '
               'l’attivazione della funzione né il rilascio agli utenti.')
    return Summary(_objective(sources, period), tuple(ready), tuple(missing), caution, version.commit, blockers)
