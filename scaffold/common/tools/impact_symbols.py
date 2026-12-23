"""Classi dai due estremi Git; configurazione = file con suffisso .json (anche maiuscolo).

Non si leggono i valori JSON. Il modulo è il primo segmento del percorso, come
in impact_links. Nessun corpo di dichiarazione esce dal confronto locale.
"""
from __future__ import annotations

import ast
import re
from collections import Counter, defaultdict
from time import monotonic
from typing import NamedTuple, Optional, Tuple

if __package__:
    from . import impact_diff as git, impact_sources as src
else:
    import impact_diff as git
    import impact_sources as src


class Change(NamedTuple):
    fact: src.Fact
    delta: git.FileDelta
    previous: Optional[src.Identity]  # anche il vecchio percorso di una rinomina Git


class Symbols(NamedTuple):
    diff: git.ImpactDiff
    classes: Tuple[Change, ...]
    configurations: dict[src.Identity, Tuple[Change, ...]]
    unclassified: Tuple[Change, ...]

    @property
    def limits(self) -> Tuple[src.Fact, ...]:
        return tuple(c.fact for c in self.unclassified)

    def counts(self, stage: str):
        """Subtotali osservati per stadio, mai uno zero da copertura incompleta."""
        if stage not in ('delivered', 'approved', 'integrated'):
            raise src.SourceError('stadio del diff non valido')
        rows = [c.fact for c in self.classes if c.delta.stage == stage]
        counts = Counter(f.value for f in rows)
        limited = any(c.delta.stage == stage for c in self.unclassified)
        partial = self.diff.issues or limited or any(f.quality == 'partial' for f in rows)
        result = {key: counts[key] or (None if partial else 0)
                  for key in ('added', 'modified', 'unchanged', 'deleted', 'renamed')}
        files = sum(any(c.delta.stage == stage for c in items) for items in self.configurations.values())
        result['configurations'] = files or (None if self.diff.issues else 0)
        return result


def _declare(out, name, body):
    if name in out or len(name) > 512 or len(out) >= src.MAX_ROWS:
        raise src.SourceError('dichiarazioni duplicate o eccessive')
    out[name] = body


def _python(text):
    # Solo classi di modulo o annidate direttamente in altre classi. Non
    # attribuire nomi stabili a definizioni locali, condizionali o dinamiche.
    tree = ast.parse(text)
    total = 0
    for index, node in enumerate(ast.walk(tree)):
        if index >= src.MAX_ROWS:
            raise src.SourceError('albero Python eccessivo')
        total += isinstance(node, ast.ClassDef)
    out = {}

    def visit(nodes, prefix):
        for node in nodes:
            if not isinstance(node, ast.ClassDef):
                continue
            name = prefix + node.name
            # Il dump include decoratori e basi ma non posizioni, spazi o commenti.
            original = node.name
            node.name = ''
            _declare(out, name, ast.dump(node))
            node.name = original
            visit(node.body, name + '.')

    visit(tree.body, '')
    if len(out) != total:
        raise src.SourceError('classe Python locale o condizionale')
    return out


_TOKEN = re.compile(r'''\s+|//[^\r\n]*|/\*|"""|"(?:\\.|[^"\\\r\n])*"|'(?:\\.|[^'\\\r\n])*'|[\w$]+|.''')
_COMMON_NAME_END = (' ', '\t', '\n', '\r', '\f', '/*', '//', '<', '{')
_CLASS_NAME_END = {
    'java': _COMMON_NAME_END,
    'kt': _COMMON_NAME_END + ('(', ':', ';'),
    'swift': _COMMON_NAME_END + (':', '\v'),
}
_MODIFIERS = set('public private protected internal open final abstract sealed data static strictfp'.split())
_UNSUPPORTED = 'sintassi o dichiarazione non supportata'
_LOCAL = 'riconoscimento locale di classi di primo livello, non inventario compilato'


def _top_level(text, language):
    """Token esterni con intervalli; gruppi bilanciati opachi, mai parentesi nelle stringhe."""
    if '\x00' in text or (language == 'java' and '\\u' in text):
        raise src.SourceError(_UNSUPPORTED)
    tokens, stack = [], []
    pos = 0
    while pos < len(text):
        match = _TOKEN.match(text, pos)
        word, start, pos = match[0], pos, match.end()
        if word.isspace() or word.startswith('//'):
            continue
        if word == '/*':
            end = text.find('*/', pos)
            if end < 0 or '/*' in text[pos:end]:
                raise src.SourceError('commento non chiuso o annidato')
            pos = end + 2
            continue
        if (word in ('"', "'", '"""', '`', '#', '\\') or
                (language == 'swift' and word == '/') or (stack and word == 'class')):
            raise src.SourceError(_UNSUPPORTED)
        if word in ('(', '{', '['):
            stack.append((word, start))
            if len(stack) > src.MAX_ROWS:
                raise src.SourceError('annidamento eccessivo')
            continue
        if word in (')', '}', ']'):
            if not stack or stack[-1][0] != {')': '(', '}': '{', ']': '['}[word]:
                raise src.SourceError('delimitatori non bilanciati')
            opening, start = stack.pop()
            word = opening + word
        if not stack:
            tokens.append((word, start, pos))
        if len(tokens) > src.MAX_ROWS:
            raise src.SourceError('struttura del sorgente eccessiva')
    if stack:
        raise src.SourceError('delimitatori non bilanciati')
    return tokens


def _identifier(word, language):
    # Il dollaro è valido anche all'inizio di un identificatore Java.
    return (word.replace('$', '_') if language == 'java' else word).isidentifier()


def _braces(text, language):
    tokens = _top_level(text, language)
    words = [token[0] for token in tokens]
    out, package = {}, ''
    i = 0
    while i < len(words):
        if words[i] == ';':
            i += 1
            continue
        if words[i] in ('package', 'import') and not out:
            kind = words[i]
            i += 1
            start = i
            while i < len(words) and words[i] != ';' and '\n' not in text[tokens[i-1][2]:tokens[i][1]]:
                i += 1
            if kind == 'package':
                parts = words[start:i]
                if len(parts) % 2 == 0 or not all(_identifier(p, language) if k % 2 == 0 else p == '.'
                                                 for k, p in enumerate(parts)):
                    raise src.SourceError(_UNSUPPORTED)
                package = ''.join(parts) + '.'
            continue
        start = tokens[i][1]
        while i < len(words) and words[i] in _MODIFIERS:
            i += 1
        if i + 1 >= len(words) or words[i] != 'class' or not _identifier(words[i+1], language):
            raise src.SourceError(_UNSUPPORTED)
        name, left, right = tokens[i+1]
        # Il token può essere un prefisso (es. segni combinanti esclusi da \w).
        # Verificare il sorgente prima di annettere il resto al corpo della classe.
        if right < len(text) and not text.startswith(_CLASS_NAME_END[language], right):
            raise src.SourceError('confine del nome di classe non riconosciuto')
        i += 2
        while i < len(words) and words[i] not in ('{}', ';', 'class') and words[i] not in _MODIFIERS:
            # Senza blocco Kotlin, non annettere alla classe una dichiarazione
            # successiva (es. typealias) o il suo modificatore non riconosciuto.
            if (language == 'kt' and words[i] not in ('()', ':', '<', 'where')
                    and words[i-1] not in (':', ',', '<')
                    and re.search(r'[\r\n]', text[tokens[i-1][2]:tokens[i][1]])):
                break
            if words[i] in ('object', 'interface', 'enum', 'struct', 'extension', 'fun', 'val', 'var', '@'):
                raise src.SourceError(_UNSUPPORTED)
            i += 1
        if i < len(words) and words[i] == '{}':
            i += 1
        elif language != 'kt':  # Kotlin ammette anche classi senza blocco
            raise src.SourceError('corpo di classe non riconosciuto')
        _declare(out, package + name, (text[start:left], text[right:tokens[i-1][2]]))
    # Un blob vuoto o di soli spazi/commenti dimostra l'assenza di classi.
    if tokens and not out:
        raise src.SourceError('nessuna dichiarazione riconoscibile con il parser locale')
    return out


def _compare(old, new):
    removed, added = old.keys() - new.keys(), new.keys() - old.keys()
    # Un corpo identico e univoco è un indizio, non una prova Git del cambio nome.
    prior = defaultdict(list)
    for name in removed:
        prior[old[name]].append(name)
    copies = Counter(new[name] for name in added)
    for name, body in new.items():
        if name in old:
            yield name, name, 'unchanged' if body == old[name] else 'modified', ''
        elif body in prior:
            if len(prior[body]) != 1 or copies[body] != 1:
                raise src.SourceError('rinomina di classe ambigua')
            previous = prior[body][0]
            removed.remove(previous)
            yield previous, name, 'renamed', 'possibile rinomina: stessa dichiarazione salvo il nome'
        else:
            yield None, name, 'added', ''
    for name in old:
        if name in removed:
            yield name, None, 'deleted', ''


def _identity(delta, version, symbol=''):
    path = version.path
    return delta.identity._replace(module=path.partition('/')[0] if '/' in path else '',
                                   path=path, symbol=symbol)


def _suffix(version):
    if version is None:
        return None
    _, dot, suffix = version.path.rpartition('/')[2].rpartition('.')
    return suffix.lower() if dot else ''


def _configuration(delta, period):
    old = delta.old if _suffix(delta.old) == 'json' else None
    new = delta.new if _suffix(delta.new) == 'json' else None
    if not old or not new:
        status = 'added' if new else 'deleted'
    else:
        status = 'renamed' if old.path != new.path else 'modified'
    fact = src.Fact(_identity(delta, new or old), period, 'configuration', status, 'file',
                    'observed', delta.source, delta.after, tasks=delta.tasks)
    return Change(fact, delta, _identity(delta, old) if old else None)


def collect_symbols(sources: src.Sources, diff: Optional[git.ImpactDiff] = None, *,
                    period='current', deadline=None) -> Symbols:
    """Riusa il diff del periodo, conservando stage, SHA, task e lacune per il chiamante."""
    if deadline is None:
        deadline = monotonic() + src.DEFAULT_TIMEOUT
    if diff is None:
        diff = git.read_diff(sources, deadline=deadline)
    classes, configs, unclassified = [], defaultdict(list), []
    remaining = src.MAX_TOTAL
    for delta in diff.deltas:
        if delta.identity != sources.identity(delta.identity.repo, path=(delta.new or delta.old).path):
            raise src.SourceError('identità del diff discordante')
        identity = _identity(delta, delta.new or delta.old)
        kinds = {_suffix(v) for v in (delta.old, delta.new) if v}
        if 'json' in kinds:
            config = _configuration(delta, period)
            configs[config.fact.identity].append(config)
            if len(kinds) == 1:
                continue
        try:
            if len(kinds) != 1 or not kinds <= {'py', 'java', 'kt', 'swift'}:
                raise src.SourceError('tipo cambiato o file non classificabile')
            language, = kinds
            versions = []
            for side in ('old', 'new'):
                if remaining <= 0 or monotonic() >= deadline:
                    raise src.SourceError('budget di lettura esaurito')
                text = git.read_blob(sources, delta, side, deadline=deadline)
                if text is None:
                    versions.append({})
                    continue
                remaining -= len(text.encode('utf-8'))
                if remaining < 0:
                    raise src.SourceError('budget di lettura esaurito')
                versions.append(_python(text) if language == 'py' else _braces(text, language))
            changes = list(_compare(*versions))
            if len(classes) + len(changes) > src.MAX_ROWS or monotonic() >= deadline:
                raise src.SourceError('budget di analisi esaurito')
        except (ValueError, SyntaxError, RecursionError, OverflowError) as exc:
            reason = str(exc) if isinstance(exc, src.SourceError) else 'sintassi non analizzabile'
            fact = src.Fact(identity, period, 'unclassified', None, 'class', 'unavailable',
                            delta.source, delta.after, reason, delta.tasks)
            unclassified.append(Change(fact, delta, _identity(delta, delta.old) if delta.old else None))
            continue
        for old_name, new_name, status, reason in changes:
            previous = _identity(delta, delta.old, old_name) if old_name else None
            key = _identity(delta, delta.new, new_name) if new_name else previous
            if language != 'py':
                reason = reason or _LOCAL
            fact = src.Fact(key, period, 'class', status, 'class', 'partial' if reason else 'observed',
                            'ast' if language == 'py' else language, delta.after, reason, delta.tasks)
            classes.append(Change(fact, delta, previous))
    return Symbols(diff, tuple(classes), {k: tuple(v) for k, v in configs.items()}, tuple(unclassified))
