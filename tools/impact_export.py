"""Export HTML autonomo e interno dell'Explorer: un solo documento, senza rete né azioni sul progetto.

render_export(model, project_name=..., filters=...) restituisce la pagina interattiva di impact_controls
(tabelle, scena SVG, filtri, pannello) con un avviso di riservatezza in testa: progetto, spec, ramo, periodo,
revisione, filtri all'apertura e fonti. Gli stili e lo script sono incorporati e il documento non contiene
URL, namespace, moduli, form, risorse o connessioni: riaperto offline funziona come l'originale. Senza JavaScript
restano le tabelle complete.

Minimizzazione: il modello non contiene sorgenti né valori di configurazione grezzi; qui si omettono inoltre i
testi che sembrano credenziali, percorsi assoluti o indirizzi di rete (anche se citati da una spec o da un
messaggio di errore). L'omissione agisce sul documento finale e lascia intatti markup, JSON e script. Solo lettura:
nessun file viene scritto; il download o la stampa restano azioni esplicite dell'utente (T-048-13/14).
"""
from __future__ import annotations

import re
from typing import Optional

if __package__:
    from . import impact_controls as controls, impact_page as page, impact_scene as scene
    from .impact_snapshot import Snapshot
else:
    import impact_controls as controls
    import impact_page as page
    import impact_scene as scene
    from impact_snapshot import Snapshot

# Un valore finisce a spazio, virgolette, markup o separatore; nel JSON incorporato la barra rovesciata apre un
# escape (\" \u003c), quindi non fa parte del valore e un'eventuale barra finale viene restituita intatta.
# Fanno eccezione '&amp;' (HTML) e '\u0026' (JSON), che separano i parametri di un URL ma non chiudono il valore.
_VALUE = r'(?:[^\s"\'<>&,;\\]|&amp;|\\u0026)'
_ESCAPED = r'|(?<=\\u003c)|(?<=\\u003e)|(?<=\\u0026)|(?<=\\[nrt])'  # anche subito dopo un escape nel JSON
_START = rf'(?:(?<![A-Za-z0-9]){_ESCAPED})'  # a differenza di \b scatta anche dopo '_' (GITHUB_TOKEN=...)
# Virgolette come compaiono nel documento: letterali (JSON incorporato), escapate nel JSON (\") o entità HTML
# (html.escape le rende &quot; e &#x27;): la stessa regola copre testo HTML, JSON e script in un solo passaggio.
_QUOTE = r'(?:&quot;|&#x27;|&#0?39;|&#34;|\\?["\'])'
_QUOTED_VALUE = r'(?:[^\s<>&"\'\\]|\s(?=[^"\']*["\'&\\])|&amp;|\\u0026)+'  # tra virgolette ammette gli spazi
_LEFT = rf'(?:(?<![A-Za-z0-9_.~:/-]){_ESCAPED})'
_OMISSIONS = (
    ('[percorso omesso]', re.compile(
        rf'{_LEFT}/(?:Users|home|root|var|tmp|private|opt|etc|mnt|srv|usr|Volumes)\b{_VALUE}*'
        r'|(?<![A-Za-z0-9])[A-Za-z]:[\\/][^\s"\'<>&,;]*')),
    # (?<!\\): lo schema non inizia dentro un escape JSON (\u003e, \n), dove la lettera seguente la barra non è parte dell'URL
    ('[indirizzo omesso]', re.compile(rf'(?<!\\){_START}[A-Za-z][A-Za-z0-9+.-]*://{_VALUE}*')),
    ('[credenziale omessa]', re.compile(
        rf'{_START}'
        r'(?:gh[pousr]_[A-Za-z0-9]{20,}|github_pat_\w{20,}|glpat-[\w-]{16,}|sk-[\w-]{16,}|AKIA[0-9A-Z]{16}'
        r'|xox[abprs]-[A-Za-z0-9-]{10,}|eyJ[\w-]{8,}\.[\w-]{8,}\.[\w-]{8,})'
        rf'|{_START}Bearer\s+[\w.~+/=-]{{8,}}|-----BEGIN [A-Z ]*PRIVATE KEY-----'
        rf'|{_START}(?:token|secret_?(?:access_)?key|secret|password|passwd|api[_-]?key|authorization|credential)s?\b'
        rf'{_QUOTE}?\s*[:=]\s*'
        rf'(?:{_QUOTE}{_QUOTED_VALUE}|(?:(?:Bearer|Basic|Token)\s+)?{_VALUE}+)',
        re.I)),
)
_NOTICE = ("Documento per uso interno: non pubblicarlo né inoltrarlo fuori dall'organizzazione. È una copia statica "
           "di un'analisi in sola lettura: non contiene credenziali, percorsi assoluti, codice sorgente né valori "
           "di configurazione e non permette azioni sul progetto. Un piano o una configurazione non dimostrano "
           "che la funzione sia attiva.")


def _omit(html: str) -> str:
    for replacement, pattern in _OMISSIONS:
        html = pattern.sub(lambda m: replacement + re.search(r'\\*$', m.group()).group(), html)
    return html


def _sources(model: Snapshot) -> str:
    facts = [fact for _, fact, _ in page._comparison_rows(model)]
    return ', '.join(sorted({fact.source for fact in facts})) or 'nessuna'


def _notice(model: Snapshot, project_name: str, filters: list) -> str:
    spec = model.current.version.spec
    compared = page._compared_period(model)
    freeze = (f'{page._e(model.freeze.at)} (revisione di stato {page._e(model.freeze.version.commit)})'
              if model.freeze else f'n/d: {page._e(model.issues.get("freeze") or "non disponibile")}')
    rows = (('Progetto', page._e(project_name)), ('Specifica', page._e(spec['id'])), ('Ramo', page._e(model.ref)),
            ('Piano (Freeze)', freeze),
            ('Confronto con', f'{page._PERIODS[model.comparison.period]} al {page._e(compared.at)} '
                              f'(revisione di stato {page._e(model.comparison.revision)})'),
            ('Filtri all\'apertura', page._e('; '.join(filters) or 'nessuno: tutte le righe del confronto')),
            ('Fonti', page._e(_sources(model))))
    items = ''.join(f'<dt>{name}</dt><dd>{value}</dd>' for name, value in rows)
    return ('<aside id="uso-interno" class="notice" role="note" aria-labelledby="uso-interno-h">'
            f'<h2 id="uso-interno-h">Uso interno · riservato</h2><p>{page._e(_NOTICE)}</p><dl>{items}</dl>'
            '<p>I filtri si applicano con JavaScript; senza, le tabelle riportano tutte le righe.</p></aside>')


def render_export(model: Snapshot, *, project_name: str, filters: Optional[dict] = None) -> str:
    """filters: filtri iniziali di impact_controls (view, repo, status, criticality, layer); ValueError se non validi."""
    html = controls.render_explorer(model, project_name=project_name, filters=filters,
                                    notice=lambda active: _notice(model, project_name, active))
    return _omit(html.replace(scene.SVG_NAMESPACE, '', 1))  # l'SVG incorporato in HTML non ne ha bisogno
