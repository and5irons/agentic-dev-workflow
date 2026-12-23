#!/usr/bin/env python3
"""board-view.py — la postazione in una pagina del browser.

  python3 tools/board-view.py [--port N] [--every S] [--open] [cartella-progetto ...]

Mostra quello che `tools/task.sh board --json` sa di uno o più progetti: lavorabili, in corso,
in revisione, da correggere, bloccati con il motivo, decisioni che aspettano una persona, spec.
Lo stato viene dal remoto (lo legge task.sh), quindi include i colleghi su altre macchine.

Senza cartelle mostra il progetto in cui si trova questo script (tools/..). Ascolta solo su
127.0.0.1 e risponde solo a richieste indirizzate a 127.0.0.1 o localhost.
Per guardarla da un'altra macchina: un tunnel ssh. Il refresh non modifica il checkout.
Allinea develop può eseguire un pull fast-forward del singolo progetto. Avviata con
avvia.sh su macOS/Linux, la postazione può anche aggiornare e riavviare sé stessa.
Prenotare, approvare e integrare si fa con task.sh.

  /             la pagina, che si ricarica ogni --every secondi (20)
  /status.json  la stessa lettura come dati: una voce per cartella, con "data" o "error"
  POST /align-develop  richiesta esplicita dal form locale, con token anti-CSRF
  POST /action/backport  con --allow-freeze: task.sh backport T-NNN-NN --all, con token anti-CSRF
  POST /action/repo-branches  con --allow-freeze: rami permanenti di un repo fratello in .taskflow
  POST /action/spec-flow  con --allow-freeze: base_branch/merge_into dei task di un repo in una spec draft
  POST /action/graphify  con --allow-freeze: crea o aggiorna il Knowledge Graph (graphify update .), con token anti-CSRF

--every è un numero intero di secondi (1-3600). --port vale 4790; 0 prende una porta libera. La prima riga stampata è l'indirizzo.
--open apre il browser di questa macchina. Codici di uscita: 0 fermato, 1 non può ascoltare,
2 argomenti sbagliati.
"""
import argparse
import base64
import datetime
import hashlib
import html
import json
import os
import re
import secrets
import shutil
import signal
import socket
import stat
import subprocess
import sys
import tempfile
import threading
import time
import webbrowser
from concurrent.futures import ThreadPoolExecutor
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import parse_qs, quote, urlencode, urlsplit

HOST = "127.0.0.1"


def detect_factory_version(entries=None):
    """Legge la versione della factory da tools/VERSION (o VERSION in radice), con fallback sui progetti."""
    script_dir = os.path.dirname(os.path.abspath(__file__))
    for path in (os.path.join(script_dir, "VERSION"), os.path.join(script_dir, "..", "VERSION")):
        try:
            with open(path, encoding="utf-8") as fh:
                v = fh.read().strip()
                if v:
                    return v
        except OSError:
            continue
    for entry in (entries or ()):
        v = ((entry.get("data") or {}).get("factory_version") or "").strip()
        if v:
            return v
    return ""
SECTIONS = [
    ("in_corso", "In corso", "#60A5FA"),
    ("lavorabili", "Lavorabili adesso", "#4ADE80"),
    ("in_revisione", "In revisione", "#C084FC"),
    ("in_integrazione", "In integrazione (PR)", "#2DD4BF"),
    ("da_correggere", "Da correggere", "#FBBF24"),
    ("bloccati", "Bloccati", "#6B7280"),
    ("altro", "Stato non previsto", "#F87171"),
    ("fatti", "Fatti", "#9AA3B2"),
]
def backport_decision_text(decision):
    spec = decision.get("spec")
    target = decision.get("target")
    task = decision.get("task")
    return "Riallineare {}{}{}{}".format(
        spec or task or "la consegna",
        " su " + target if target else "",
        " (task.sh backport {})".format(spec or task) if spec or task else "",
        " · task " + task if spec and task else "")


DECISION_TEXT = {
    "backport": backport_decision_text,
    "freeze": lambda d: "Congelare {} — {}".format(d.get("spec", ""), d.get("title", "")),
    "promote": lambda d: "Promuovere la corsia {} — {}".format(d.get("spec", ""), d.get("title", "")),
    "escalation": lambda d: "Escalation {} — {} giri respinti".format(d.get("task", ""), d.get("review_round", "")),
    "retro": lambda d: "Rivedere retrospettiva{}".format(
        " {} (docs/retrospettive/{}.md)".format(d["spec"], d["spec"]) if str(d.get("spec") or "").strip() else ""),
    "merge_main": lambda d: "Merge su main — {} commit in attesa".format(d.get("commits", "")),
    "confirm_test": lambda d: "Conferma test manuale {} ({}) — {}".format(
        d.get("task", ""), (d.get("sha") or "")[:10], d.get("title", "")),
    "pr_closed": lambda d: "PR chiusa senza merge {} — {}: finish di nuovo o nuova consegna".format(
        d.get("task", ""), d.get("pr_url") or "PR aperta a mano"),
}

CSS = """
:root{--bg:#0B0E14;--surface:#121620;--surface-2:#181E2B;--border:rgba(148,163,184,.14);--border-strong:rgba(148,163,184,.28);--text:#EDF2F7;--muted:#8B98AD;--accent:#3B82F6;--accent-hi:#60A5FA;--accent-soft:rgba(59,130,246,.15);--accent-text:#BFDBFE;--ok:#4ADE80;--warn-bg:#1F190E;--warn-border:#664D15;--warn-text:#FBBF24;--err-bg:#291216;--err-border:#7F1D1D;--err-text:#FECACA}
body{margin:0;background:var(--bg);color:var(--text);font:14px/1.55 Inter,system-ui,-apple-system,sans-serif;-webkit-font-smoothing:antialiased}
.wrap{max-width:1440px;margin:0 auto;padding:0 32px 56px;box-sizing:border-box}
.mono{font-family:'JetBrains Mono',ui-monospace,Menlo,monospace}
.muted{color:var(--muted)}.small{font-size:12px}
header{position:sticky;top:0;z-index:40;display:flex;flex-wrap:wrap;justify-content:space-between;align-items:center;gap:10px 24px;background:rgba(11,14,20,.88);backdrop-filter:blur(12px);-webkit-backdrop-filter:blur(12px);border-bottom:1px solid var(--border);margin:0 -32px 24px;padding:14px 32px}
h1{margin:2px 0 0;font-size:21px;font-weight:700;letter-spacing:-.025em;line-height:1.2}
h2{margin:0 0 10px;font-size:15px;font-weight:600;letter-spacing:-.01em}
h3{margin:24px 0 8px;font-size:19px;font-weight:600;letter-spacing:-.015em;display:flex;flex-wrap:wrap;align-items:center;gap:8px 12px}
.refresh-bar{display:flex;flex-wrap:wrap;align-items:center;gap:6px 8px}
.meta{display:flex;flex-wrap:wrap;align-items:center;gap:6px 14px;margin-bottom:14px}
.status-badge{display:inline-flex;align-items:center;gap:5px;padding:2px 10px;border-radius:999px;font-size:12px;font-weight:500}
.status-badge.online{background:rgba(74,222,128,.12);color:var(--ok);border:1px solid rgba(74,222,128,.28)}
.status-badge.offline{background:var(--err-bg);color:#F87171;border:1px solid var(--err-border)}
.proj-toolbar{display:flex;flex-wrap:wrap;align-items:center;justify-content:space-between;gap:8px 18px;padding:10px 14px;margin-bottom:12px;background:var(--surface);border:1px solid var(--border);border-radius:10px}
.proj-toolbar .views{margin:0}
.portal{position:relative;margin-bottom:28px}
.portal-nav{display:flex;flex-wrap:wrap;align-items:center;gap:4px;padding:5px;margin-bottom:18px;background:var(--surface);border:1px solid var(--border);border-radius:12px}
.ptab-btn{display:inline-flex;align-items:center;gap:7px;padding:7px 14px;border-radius:8px;font-size:13px;font-weight:500;color:var(--muted);text-decoration:none;cursor:pointer;user-select:none;border:1px solid transparent;transition:background .14s ease,color .14s ease,border-color .14s ease,box-shadow .14s ease}
.ptab-btn:hover{color:var(--text);background:rgba(255,255,255,.04)}
.ptab-btn:focus-visible{outline:2px solid var(--accent-hi);outline-offset:1px}
.ptab-badge{display:inline-flex;align-items:center;justify-content:center;min-width:20px;height:19px;padding:0 6px;border-radius:999px;font-size:11px;font-weight:600;background:rgba(148,163,184,.14);color:#CBD5E1;font-variant-numeric:tabular-nums}
.ptab-badge.zero{opacity:.48}
.portal-active-board .ptab-btn-board,.portal-active-specs .ptab-btn-specs,.portal-active-repos .ptab-btn-repos,.portal-active-done .ptab-btn-done,.portal-active-consumi .ptab-btn-consumi,.portal-active-team .ptab-btn-team,.portal-active-all .ptab-btn-all{background:var(--accent-soft);color:#fff;border-color:rgba(96,165,250,.38);box-shadow:0 1px 2px rgba(0,0,0,.25),inset 0 -2px 0 var(--accent-hi)}
.portal-active-board .ptab-btn-board .ptab-badge,.portal-active-specs .ptab-btn-specs .ptab-badge,.portal-active-repos .ptab-btn-repos .ptab-badge,.portal-active-done .ptab-btn-done .ptab-badge,.portal-active-consumi .ptab-btn-consumi .ptab-badge,.portal-active-team .ptab-btn-team .ptab-badge,.portal-active-all .ptab-btn-all .ptab-badge{background:rgba(59,130,246,.35);color:#EFF6FF;opacity:1}
.portal-panels{display:flex;flex-direction:column;gap:18px}
.portal-panel{display:none}
.portal-panels>.portal-cols{display:none}
.board-stack{flex-direction:column;gap:16px}
.portal-active-board .portal-panels .panel-board{display:block}
.portal-active-board .portal-panels .panel-board.board-stack{display:flex}
.portal-active-board .portal-panels>.portal-cols,.portal-active-done .portal-panels>.portal-cols,.portal-active-all .portal-panels>.portal-cols{display:flex}
.portal-active-specs .portal-panels .panel-specs{display:flex}
.portal-active-repos .portal-panels .panel-repos{display:flex}
.portal-active-done .portal-panels .panel-done{display:flex}
.portal-active-done .portal-panels>.portal-cols>.side{display:none}
.portal-active-done .portal-panels>.portal-cols>.main{flex:1 1 100%}
.portal-active-consumi .portal-panels .panel-consumi{display:flex}
.portal-active-team .portal-panels .panel-team{display:flex}
.portal-active-all .portal-panels .portal-panel{display:block}
.portal-active-all .portal-panels .portal-panel.board-stack{display:flex}
.kpis{display:grid;grid-template-columns:repeat(auto-fit,minmax(145px,1fr));gap:12px;margin:0}
.card{background:var(--surface);border:1px solid var(--border);border-radius:12px;padding:16px 18px;box-shadow:0 1px 3px rgba(0,0,0,.22)}
.card:has(>.board-details>.empty-note){padding:11px 16px}
.kpi{padding:14px 16px;border-top-width:3px;border-top-style:solid;border-top-color:var(--border-strong);transition:border-color .14s ease}
.kpi b{display:block;font-size:28px;line-height:1.15;margin-top:6px;letter-spacing:-.025em;font-variant-numeric:tabular-nums}
.kpi-zero{opacity:.46}.kpi-zero b{color:var(--muted)!important;font-weight:500}
.restart-bar{display:flex;flex-wrap:wrap;align-items:center;justify-content:space-between;gap:10px 16px;padding:10px 16px;margin-bottom:16px}
.restart-bar .restart-info{display:flex;flex-wrap:wrap;align-items:center;gap:6px 10px}
.restart-bar form{margin:0}
.restart-bar button{font:inherit;font-size:12px;font-weight:600;padding:6px 12px;border-radius:8px;border:1px solid var(--border-strong);background:var(--surface-2);color:var(--text);cursor:pointer;transition:background .12s ease,border-color .12s ease}
.restart-bar button:hover{background:#242C3D;border-color:var(--accent-hi);color:#fff}
.cols{display:flex;flex-wrap:wrap;gap:20px;align-items:flex-start}
.main{flex:999 1 560px;min-width:0;display:flex;flex-direction:column;gap:16px}
.side{flex:1 1 340px;min-width:0;display:flex;flex-direction:column;gap:16px}
.row{display:flex;flex-wrap:wrap;justify-content:space-between;gap:8px 16px;padding:11px 10px;margin:0 -10px;border-top:1px solid var(--border);border-radius:8px;transition:background .12s ease}
.row:hover{background:rgba(255,255,255,.03)}
.empty-note{color:var(--muted);font-size:13px;padding:2px 0}
.pill{display:inline-flex;align-items:center;gap:4px;background:var(--surface-2);color:#CBD5E1;border:1px solid var(--border);border-radius:999px;padding:2px 10px;font-size:12px;line-height:1.45}
a.pill,a.author-toggle{text-decoration:none}
a.pill{background:var(--accent-soft);color:var(--accent-text);border-color:rgba(96,165,250,.32);cursor:pointer;transition:background .12s ease,border-color .12s ease,color .12s ease}
a.pill:hover{background:rgba(59,130,246,.28);border-color:var(--accent-hi);color:#EFF6FF}
.pill.on{background:var(--accent);border-color:var(--accent);color:#fff;font-weight:500}
a.pill.on:hover{background:#2563EB;border-color:var(--accent-hi);color:#fff}
.dot{display:inline-block;width:8px;height:8px;border-radius:4px;margin-right:8px;vertical-align:middle}
.warn{background:var(--warn-bg);border-color:var(--warn-border)}.warn h2{color:var(--warn-text)}
.card.warn:has(>.board-details>.empty-note){background:var(--surface);border-color:var(--border)}
.card.warn:has(>.board-details>.empty-note) h2{color:var(--muted)}
.err{background:var(--err-bg);border-color:var(--err-border);color:var(--err-text)}
.bar{height:7px;background:var(--surface-2);border-radius:999px;overflow:hidden}.bar i{display:block;height:7px;background:linear-gradient(90deg,#3B82F6,#60A5FA);border-radius:999px}
table{width:100%;border-collapse:collapse;font-size:13px}td,th{text-align:left;padding:7px 8px 7px 0;border-top:1px solid var(--border)}
th{color:var(--muted);font-weight:500;border-top:0}
.scroll{overflow-x:auto}
.claim{color:var(--accent-text)}.eta{color:var(--muted)}
.views{display:flex;flex-wrap:wrap;align-items:center;gap:6px 8px;margin:0 0 10px}
.board-details>summary{cursor:pointer;list-style-position:outside;user-select:none}.board-details>summary h2{display:inline;margin:0}
.board-details[open]>summary{margin-bottom:12px}
.group{margin:12px 0 0;padding-top:8px;border-top:1px solid var(--border)}
.late{background:var(--err-bg);color:var(--err-text);border:1px solid var(--err-border);border-radius:999px;padding:1px 9px}
.freeze-row{align-items:center}.freeze-actions{display:flex;flex-wrap:wrap;align-items:center;gap:6px}
.freezing{background:#1E3A8A;border-color:#3B82F6;color:#DBEAFE}
.freeze-error{flex-basis:100%;margin:6px 0 0;padding:8px 12px;border:1px solid var(--err-border);border-radius:8px;background:var(--err-bg);color:var(--err-text);white-space:pre-wrap;word-break:break-word}
.graphify-warn{flex-basis:100%;margin:6px 0 0;padding:8px 12px;border:1px solid var(--warn-border);border-radius:8px;background:var(--warn-bg);color:#FDE68A;white-space:pre-wrap;word-break:break-word}
.repo-grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(360px,1fr));gap:14px;margin-top:4px}
.repo-card{background:var(--surface-2);border:1px solid var(--border);border-radius:10px;padding:14px 16px;display:flex;flex-direction:column;gap:8px;transition:border-color .14s ease}
.repo-card:hover{border-color:var(--border-strong)}
.repo-head{display:flex;flex-wrap:wrap;justify-content:space-between;align-items:center;gap:6px 12px}
.repo-title{display:flex;flex-wrap:wrap;align-items:center;gap:6px 10px;font-weight:600}
.repo-branches{display:block;padding:6px 10px;background:rgba(11,14,20,.65);border:1px solid var(--border);border-radius:7px;color:#CBD5E1;line-height:1.5}
.repo-active-list{display:flex;flex-direction:column;gap:4px;padding-top:6px;border-top:1px solid var(--border)}
.spec-dialog{display:none;position:fixed;inset:0;background:rgba(0,0,0,.72);z-index:100;backdrop-filter:blur(4px);-webkit-backdrop-filter:blur(4px);padding:4vh 16px;box-sizing:border-box}
.spec-dialog:target{display:flex;align-items:center;justify-content:center}
.spec-dialog-panel{width:100%;max-width:900px;max-height:85vh;overflow:auto;box-sizing:border-box;padding:0 28px 26px;background:var(--surface);border:1px solid var(--border-strong);border-radius:14px;box-shadow:0 24px 64px rgba(0,0,0,.6)}
.spec-dialog-head{position:sticky;top:0;display:flex;justify-content:space-between;align-items:center;gap:12px;padding:18px 0 14px;background:var(--surface);border-bottom:1px solid var(--border);z-index:2}
.spec-dialog-head h2{margin:0;font-size:18px}.spec-dialog h3{margin:22px 0 8px;font-size:15px}
.refresh-pause-hint{margin:12px 0 0}
.spec-text{margin:16px 0 0;padding:16px 18px;background:var(--bg);border:1px solid var(--border);border-radius:8px;white-space:pre-wrap;word-break:break-word;font:13.5px/1.65 'JetBrains Mono',ui-monospace,Menlo,monospace}
.spec-dialog li{margin:4px 0}.spec-dialog form{margin-top:18px}
.spec-dialog button{font:inherit;font-weight:600;padding:8px 16px;border-radius:8px;border:1px solid var(--accent);background:var(--accent);color:#fff;cursor:pointer;transition:background .12s ease}
.spec-dialog button:hover{background:#2563EB}
.readonly-branches{margin:14px 0;padding:12px 14px;background:var(--bg);border:1px solid var(--border);border-radius:8px;display:grid;grid-template-columns:1fr auto;gap:8px 16px;align-items:baseline}
.readonly-branches dt{margin:0}.readonly-branches dd{margin:0;color:var(--accent-text);text-align:right}
.backport{background:#3A2A0F;border-color:var(--warn-border);color:#FDE68A}.backport-row form{margin:0}
.backport-row button{font:inherit;font-size:12px;font-weight:600;padding:3px 10px;border-radius:999px;border:1px solid #F59E0B;background:#B45309;color:#fff;cursor:pointer}
.backport-row button:hover{background:#D97706}
.spec-repos{margin-top:6px}.spec-repos div{margin-top:4px}
.config-form label{display:block;margin:12px 0 0}.config-form label .muted{margin-left:6px}
.config-form input[type=text]{display:block;width:100%;box-sizing:border-box;margin-top:4px;padding:8px 11px;background:var(--bg);color:var(--text);border:1px solid var(--border-strong);border-radius:7px;font:13px 'JetBrains Mono',ui-monospace,Menlo,monospace}
.config-form input[type=text]:focus{outline:none;border-color:var(--accent);box-shadow:0 0 0 2px rgba(59,130,246,.25)}
.config-form button{margin-top:16px}.flow-form{padding:4px 0 14px;border-bottom:1px solid var(--border)}
.config-done{margin:10px 0 0;color:#86EFAC}
.readonly-note{flex-basis:100%;padding:7px 12px;border:1px solid var(--warn-border);border-radius:8px;background:var(--warn-bg);color:#FDE68A;font-size:12px}
.readonly-note code{font-family:'JetBrains Mono',ui-monospace,Menlo,monospace;color:#FEF3C7}
.ext-id{background:#132A2E;color:#5EEAD4;border:1px solid #115E59}
a.ext-id:hover{background:#164E63;color:#CCFBF1;border-color:#2DD4BF}
[hidden]{display:none!important}
.live-dot{display:inline-block;width:8px;height:8px;border-radius:50%;background:var(--ok);margin-right:4px;vertical-align:middle}
.live-banner{background:var(--accent)!important;border-color:var(--accent-hi)!important;color:#fff!important;font-weight:600}
.metrics-summary{display:flex;flex-wrap:wrap;align-items:center;gap:10px 18px;padding:10px 14px;margin:10px 0 12px;background:var(--surface-2);border:1px solid var(--border);border-radius:10px}
.metrics-summary .metrics-group{display:flex;flex-wrap:wrap;align-items:center;gap:6px 8px}
.metrics-summary .metrics-val{font-weight:600;color:var(--text)}
.model-pill{background:rgba(192,132,252,.14);color:#E9D5FF;border-color:rgba(192,132,252,.32)}
.review-model-pill{background:rgba(59,130,246,.12);color:#BFDBFE;border-color:rgba(96,165,250,.28)}
.tok-pill{background:rgba(45,212,191,.12);color:#99F6E4;border-color:rgba(45,212,191,.3)}
.sdd-bar{display:flex;flex-wrap:wrap;align-items:center;gap:6px 8px;margin-top:6px}
.sdd-engine{background:rgba(59,130,246,.14);color:#93C5FD;border-color:rgba(96,165,250,.32)}
.sdd-engine-walden{background:rgba(192,132,252,.14);color:#E9D5FF;border-color:rgba(192,132,252,.32)}
.sdd-stepper{display:inline-flex;align-items:center;gap:4px;padding:2px 9px;border-radius:999px;background:var(--surface-2);border:1px solid var(--border);font-size:12px}
.sdd-step{font-weight:500}.sdd-sep{color:var(--muted);opacity:.7}
.sdd-approved{color:var(--ok)}.sdd-draft{color:#CBD5E1}.sdd-stale{color:var(--warn-text)}.sdd-missing{color:#F87171}
.sdd-trace-ok{background:rgba(74,222,128,.12);color:var(--ok);border-color:rgba(74,222,128,.28)}
.sdd-trace-holes{background:var(--warn-bg);color:var(--warn-text);border-color:var(--warn-border);font-weight:600}
.sdd-ready{background:rgba(74,222,128,.12);color:#86EFAC;border-color:rgba(74,222,128,.28)}
.sdd-doc-details{margin-top:12px;border:1px solid var(--border);border-radius:8px;padding:10px 14px;background:rgba(11,14,20,.45)}
.sdd-doc-details>summary{cursor:pointer;font-weight:600;display:flex;justify-content:space-between;align-items:center;gap:10px}
.sdd-doc-details .spec-text{margin-top:10px}
.consumption-summary>summary{cursor:pointer;display:flex;flex-wrap:wrap;align-items:center;gap:6px 12px;user-select:none}
.consumption-summary>summary:focus-visible{outline:2px solid var(--accent-hi);outline-offset:3px;border-radius:6px}
.consumption-summary[open]>summary{margin-bottom:10px}
@media (max-width:720px){.wrap{padding:0 16px 40px}header{margin:0 -16px 18px;padding:12px 16px}.repo-grid{grid-template-columns:1fr}.ptab-btn{padding:6px 10px;font-size:12px}}
"""

BOARD_JS = r"""(function () {
  var body = document.body;
  if (!body) return;
  var current = body.getAttribute("data-state-hash") || "";
  var pollMs = parseInt(body.getAttribute("data-poll-ms") || "5000", 10);
  if (!isFinite(pollMs) || pollMs < 3000) pollMs = 3000;
  var banner = document.getElementById("live-update-banner");
  function isBusy() {
    var h = window.location.hash || "";
    if (h.indexOf("#repo-dialog-") === 0 || h.indexOf("#spec-dialog-") === 0 || h.indexOf("#spec-detail-") === 0) return true;
    var el = document.activeElement;
    return !!(el && (el.tagName === "INPUT" || el.tagName === "TEXTAREA"));
  }
  function check() {
    if (document.hidden) return;
    fetch("/state-hash", { cache: "no-store" })
      .then(function (r) { return r.ok ? r.json() : null; })
      .then(function (d) {
        if (!d || !d.hash || !current || d.hash === current) return;
        if (isBusy()) {
          if (banner) banner.removeAttribute("hidden");
          return;
        }
        window.location.reload();
      })
      .catch(function () {});
  }
  window.setInterval(check, pollMs);
  document.addEventListener("visibilitychange", function () {
    if (!document.hidden) check();
  });
  // Blocchi chiudibili: la scelta dell'utente resta in localStorage e sopravvive al ricaricamento automatico.
  var persisted = document.querySelectorAll("details[data-persist-key]");
  Array.prototype.forEach.call(persisted, function (box) {
    var key = "adw-open:" + box.getAttribute("data-persist-key");
    try {
      var saved = window.localStorage.getItem(key);
      if (saved === "1") box.open = true;
      else if (saved === "0") box.open = false;
    } catch (err) {}
    box.addEventListener("toggle", function () {
      try { window.localStorage.setItem(key, box.open ? "1" : "0"); } catch (err) {}
    });
  });
  // Cambio tab istantaneo lato client (0 ms, senza ricaricare la pagina).
  document.addEventListener("click", function (ev) {
    if (ev.defaultPrevented || ev.button !== 0 || ev.metaKey || ev.ctrlKey || ev.shiftKey || ev.altKey) return;
    var link = ev.target && ev.target.closest ? ev.target.closest(".portal-nav a.ptab-btn") : null;
    if (!link) return;
    var portal = link.closest(".portal");
    if (!portal) return;
    var tab = "";
    var classes = (link.className || "").split(/\s+/);
    for (var i = 0; i < classes.length; i++) {
      if (classes[i].indexOf("ptab-btn-") === 0) {
        tab = classes[i].slice("ptab-btn-".length);
        break;
      }
    }
    if (!tab) return;
    ev.preventDefault();
    var pClasses = (portal.className || "").split(/\s+/).filter(function (c) {
      return c && c.indexOf("portal-active-") !== 0;
    });
    pClasses.push("portal-active-" + tab);
    portal.className = pClasses.join(" ");
    var navLinks = portal.querySelectorAll(".portal-nav a.ptab-btn");
    for (var j = 0; j < navLinks.length; j++) {
      if (navLinks[j] === link) navLinks[j].setAttribute("aria-current", "page");
      else navLinks[j].removeAttribute("aria-current");
    }
    var href = link.getAttribute("href");
    if (href && window.history && window.history.replaceState) {
      try { window.history.replaceState(null, "", href); } catch (e) {}
    }
  });
})();
"""


def e(value):
    """Ogni testo che viene dai task passa da qui: mai markup."""
    return html.escape("" if value is None else str(value), quote=True)


def command_output(*args):
    try:
        completed = subprocess.run(args, stdin=subprocess.DEVNULL, capture_output=True,
                                   text=True, timeout=4, check=True)
        return completed.stdout
    except (OSError, ValueError, subprocess.SubprocessError):
        return None


def command_json(*args):
    result = command_output(*args)
    if result is not None:
        try:
            return json.loads(result)
        except ValueError:
            pass
    return None


def remote_project(remote):
    if "://" not in remote:
        match = re.fullmatch(r"(?:[^/@:]+@)?([A-Za-z0-9.-]+):([^:]+)", remote)
        if not match:
            return None, None
        host, project = match.groups()
    else:
        try:
            parts = urlsplit(remote)
            host, project = parts.hostname or "", parts.path.lstrip("/")
        except ValueError:
            return None, None
    project = project.rstrip("/").removesuffix(".git")
    if not re.fullmatch(r"[A-Za-z0-9.-]+", host) or not re.fullmatch(r"[\w.-]+(?:/[\w.-]+)+", project):
        return None, None
    return host.lower(), project


def ci_status(states):
    states = {state.lower() for state in states if isinstance(state, str) and state}
    if states & {"failure", "failed", "error", "cancelled", "canceled", "timed_out",
                 "action_required", "startup_failure", "stale"}:
        return "fallita"
    if states & {"pending", "queued", "in_progress", "running", "requested", "waiting",
                 "created", "preparing", "scheduled", "manual", "waiting_for_resource"}:
        return "in attesa"
    if "success" in states and states <= {"success", "neutral", "skipped"}:
        return "passata"
    if states and states <= {"neutral", "skipped"}:
        return "saltata"
    return "non disponibile"


def github_prs(host, project):
    result = command_json("gh", "pr", "list", "--repo", f"{host}/{project}", "--state", "open",
                          "--limit", "100", "--json",
                          "number,headRefName,headRefOid,isCrossRepository,isDraft,statusCheckRollup")
    if not isinstance(result, list):
        return None
    prs = []
    for pr in result:
        if not isinstance(pr, dict) or pr.get("isCrossRepository"):
            continue
        checks = pr.get("statusCheckRollup") or []
        states = [(check.get("conclusion") or check.get("state") or check.get("status"))
                  for check in checks if isinstance(check, dict)]
        prs.append((pr.get("headRefName"), pr.get("headRefOid"), pr.get("number"),
                    "bozza" if pr.get("isDraft") else "aperta", ci_status(states)))
    return prs


def gitlab_prs(host, project):
    endpoint = f"projects/{quote(project, safe='')}/merge_requests"
    command = ("glab", "api", "--hostname", host)
    result = command_json(*command, endpoint + "?state=opened&scope=all&per_page=100")
    if not isinstance(result, list):
        return None

    def request(row):
        number = row["iid"]
        details = command_json(*command, f"{endpoint}/{number}")
        details = details if isinstance(details, dict) else {}
        pipeline = details.get("head_pipeline") or {}
        state = pipeline.get("status") if isinstance(pipeline, dict) else None
        return (row.get("source_branch"), details.get("sha") or row.get("sha"), number,
                "bozza" if row.get("draft") or row.get("work_in_progress") else "aperta",
                ci_status([state]))

    valid = [row for row in result if isinstance(row, dict) and type(row.get("iid")) is int
             and row.get("source_project_id") == row.get("target_project_id")]
    with ThreadPoolExecutor(max_workers=10) as pool:
        return list(pool.map(request, valid))


def herdr_agents():
    result = command_json("herdr", "agent", "list")
    agents = result.get("result") if isinstance(result, dict) else None
    agents = agents.get("agents") if isinstance(agents, dict) else None
    if not isinstance(agents, list):
        return None
    worktrees = command_output("git", "worktree", "list", "--porcelain")
    if worktrees is None:
        return None
    by_path = {}
    for block in worktrees.strip().split("\n\n"):
        data = dict(line.split(" ", 1) for line in block.splitlines() if " " in line)
        if data.get("worktree") and data.get("branch", "").startswith("refs/heads/"):
            by_path[os.path.realpath(data["worktree"])] = data["branch"][len("refs/heads/"):]

    statuses = {"working": "lavora", "blocked": "bloccato", "idle": "fermo", "done": "fermo", "unknown": "sconosciuto"}
    rows = []
    for agent in agents:
        if not isinstance(agent, dict):
            continue
        location = agent.get("foreground_cwd") or agent.get("cwd")
        state = agent.get("agent_status")
        label = agent.get("agent")
        if not isinstance(location, str) or not os.path.isabs(location) or not isinstance(state, str):
            continue
        path = os.path.realpath(location)
        while path not in by_path:
            parent = os.path.dirname(path)
            if parent == path:
                break
            path = parent
        if path in by_path:
            rows.append((by_path[path], label, statuses.get(state, "sconosciuto")))
    return rows


def layer_row(*fields):
    # Le righe di trasporto non possono generare nuovi record nella board.
    if all(isinstance(field, (str, int)) and not re.search(r"[\x00-\x1f\x7f]", str(field))
           for field in fields):
        print("\t".join(map(str, fields)))


def layer_rows(remote, repo=""):
    """Righe X/P (PR e CI) del remoto; con repo, un repo fratello dell'hub: righe con il suo nome in coda, senza Herdr."""
    host, project = remote_project(remote)
    tag = (repo,) if repo else ()
    provider = None
    if host == "github.com" or (host and host.startswith("github.")):
        provider, collect_prs = "github", github_prs
    elif host == "gitlab.com" or (host and host.startswith("gitlab.")):
        provider, collect_prs = "gitlab", gitlab_prs
    if provider:
        prs = collect_prs(host, project)
        if prs is not None:
            layer_row("X", "prs", provider, *tag)
            for branch, sha, number, state, ci in prs:
                if type(number) is int and number > 0 and isinstance(sha, str) and re.fullmatch(r"[a-f0-9]{40,64}", sha):
                    layer_row("P", branch, sha, number, state, ci, *tag)
    if repo:
        return
    agents = herdr_agents()
    if agents is not None:
        layer_row("X", "herdr", "locale")
        for branch, label, state in sorted(set(row for row in agents if isinstance(row[1], str))):
            layer_row("H", branch, label, state)


def git_develop(folder, *args, timeout=5):
    try:
        return subprocess.run(["git", *args], cwd=folder, capture_output=True, text=True,
                              errors="replace", timeout=timeout,
                              env=dict(os.environ, GIT_TERMINAL_PROMPT="0", GIT_OPTIONAL_LOCKS="0"))
    except (OSError, subprocess.TimeoutExpired):
        return None


def develop_state(folder, data):
    source = data.get("source", {})
    remote = source.get("base_ref") or source.get("ref") or ""
    if data.get("offline"):
        reason = "fetch non riuscito: remoto non verificabile"
    elif source.get("kind") != "remote" or not remote.startswith("origin/"):
        reason = "origin non aggiornato dalla postazione (modalità locale o remoto diverso)"
    else:
        reason = ""
    if reason:
        return {"label": "develop: stato remoto non verificabile", "reason": reason}
    counts = git_develop(folder, "rev-list", "--left-right", "--count",
                         "refs/heads/develop...refs/remotes/origin/develop")
    if counts is None or counts.returncode != 0:
        return {"label": "develop: stato remoto non verificabile",
                "reason": "manca develop o origin/develop, oppure il confronto Git non è riuscito"}
    try:
        ahead, behind = map(int, counts.stdout.split())
    except ValueError:
        return {"label": "develop: stato remoto non verificabile", "reason": "conteggio Git non disponibile"}
    if ahead and behind:
        label, reason = ("develop divergente: {} commit avanti, {} indietro".format(ahead, behind),
                         "non è possibile un fast-forward")
    elif ahead:
        label, reason = "develop: {} commit avanti".format(ahead), "ci sono commit solo locali"
    elif not behind:
        label, reason = "develop allineato", "nessun aggiornamento necessario"
    else:
        label, reason = "develop: {} commit indietro".format(behind), checkout_blocker(folder)
    return {"label": label, "ahead": ahead, "behind": behind, "reason": reason}


def checkout_blocker(folder):
    head = git_develop(folder, "symbolic-ref", "--quiet", "HEAD")
    if head is None or head.returncode != 0 or head.stdout.strip() != "refs/heads/develop":
        return "il checkout mostrato non è su develop"
    names = ("MERGE_HEAD", "CHERRY_PICK_HEAD", "REVERT_HEAD", "rebase-merge", "rebase-apply", "sequencer")
    markers = git_develop(folder, "rev-parse", *(arg for name in names for arg in ("--git-path", name)))
    if markers is None or markers.returncode != 0 or len(markers.stdout.splitlines()) != len(names):
        return "impossibile verificare le operazioni Git in corso"
    if any(os.path.exists(os.path.join(folder, marker)) for marker in markers.stdout.splitlines()):
        return "c'è un'operazione Git già in corso"
    status = git_develop(folder, "status", "--porcelain=v1", "--untracked-files=all", "--ignore-submodules=none")
    if status is None or status.returncode != 0:
        return "impossibile verificare la pulizia del checkout"
    return "il checkout contiene modifiche locali" if status.stdout else ""


def freeze_documents(folder, data):
    """Mostra lo stesso snapshot Git da cui provengono le decisioni, non il checkout."""
    commit = data.get("source", {}).get("commit", "")
    ids = {d.get("spec", "") for d in data.get("decisions", []) if d.get("kind") == "freeze"}
    if not ids or not re.fullmatch(r"[0-9a-f]{40}|[0-9a-f]{64}", commit):
        return {}
    tree = git_develop(folder, "ls-tree", "-r", "--name-only", "-z", commit, "--", "specs")
    if tree is None or tree.returncode != 0:
        return {}
    matches = {}
    for path in tree.stdout.split("\0"):
        match = re.fullmatch(r"specs/(SPEC-[0-9]+)(?:-[^/]+)?\.md", path)
        if match and match[1] in ids:
            matches.setdefault(match[1], []).append(path)
    documents = {}
    for spec, paths in matches.items():
        if len(paths) == 1:
            content = git_develop(folder, "show", commit + ":" + paths[0])
            if content is not None and content.returncode == 0:
                documents[spec] = content.stdout
    return documents


SDD_DOC_NAMES = {
    "sdd": ("requirements.md", "design.md"),
    "walden": ("requirements.md", "design.md", "tasks.md"),
}
SDD_SPEC_ID_RE = re.compile(r"^SPEC-[0-9]{1,8}$")
WALDEN_FEATURE_RE = re.compile(r"^[a-z0-9][a-z0-9_-]{0,63}$")
SDD_DOC_MAX_BYTES = 524288


def safe_resolve_spec_doc(folder, engine, spec_id, doc_name, feature=None):
    """Risolve in modo sicuro il percorso di un documento canonico SDD/Walden.

    Restituisce (path_risolto, codice_errore) con codice_errore in (None, 'invalid', 'unsafe', 'missing').
    Rifiuta qualsiasi path traversal ('..', separatori, nomi fuori allowlist) e symlink esterni alla root
    o alla cartella della spec.
    """
    if not isinstance(folder, str) or not folder:
        return None, "invalid"
    if engine not in SDD_DOC_NAMES:
        return None, "invalid"
    if not isinstance(doc_name, str) or doc_name not in SDD_DOC_NAMES[engine]:
        return None, "invalid"
    if not isinstance(spec_id, str) or not SDD_SPEC_ID_RE.fullmatch(spec_id):
        return None, "invalid"
    if engine == "walden":
        if not isinstance(feature, str) or not WALDEN_FEATURE_RE.fullmatch(feature):
            return None, "invalid"
        rel_parts = (".walden", "specs", feature, doc_name)
    else:
        rel_parts = ("specs", spec_id, doc_name)
    root_real = os.path.realpath(folder)
    if not os.path.isdir(root_real):
        return None, "missing"
    cur = root_real
    for part in rel_parts[:-1]:
        cur = os.path.join(cur, part)
        if os.path.lexists(cur):
            cur_real = os.path.realpath(cur)
            try:
                if os.path.commonpath([root_real, cur_real]) != root_real:
                    return None, "unsafe"
            except ValueError:
                return None, "unsafe"
    expected_dir = os.path.join(root_real, *rel_parts[:-1])
    candidate = os.path.join(expected_dir, doc_name)
    if not os.path.lexists(candidate):
        return None, "missing"
    expected_dir_real = os.path.realpath(expected_dir)
    resolved = os.path.realpath(candidate)
    try:
        if (os.path.commonpath([root_real, expected_dir_real]) != root_real
                or os.path.commonpath([root_real, resolved]) != root_real
                or os.path.commonpath([expected_dir_real, resolved]) != expected_dir_real
                or resolved == root_real):
            return None, "unsafe"
    except ValueError:
        return None, "unsafe"
    try:
        st = os.stat(resolved)
    except OSError:
        return None, "missing"
    if not stat.S_ISREG(st.st_mode):
        return None, "unsafe"
    return resolved, None


def safe_read_spec_doc(folder, engine, spec_id, doc_name, feature=None, commit=""):
    """Legge in sola lettura un documento canonico SDD/Walden con validazione rigorosa del percorso."""
    resolved, err = safe_resolve_spec_doc(folder, engine, spec_id, doc_name, feature)
    if err is None:
        try:
            with open(resolved, "r", encoding="utf-8", errors="replace") as fh:
                return fh.read(SDD_DOC_MAX_BYTES), None
        except OSError:
            return None, "missing"
    if err in ("invalid", "unsafe"):
        return None, err
    if commit and re.fullmatch(r"[0-9a-f]{40}|[0-9a-f]{64}", commit):
        rel = ("/".join((".walden", "specs", feature, doc_name))
               if engine == "walden" else "/".join(("specs", spec_id, doc_name)))
        entry = git_develop(folder, "ls-tree", commit, "--", rel)
        if entry is not None and entry.returncode == 0 and entry.stdout.strip():
            mode = entry.stdout.strip().split()[0]
            if mode == "120000":
                return None, "unsafe"
            if mode in ("100644", "100755"):
                content = git_develop(folder, "show", commit + ":" + rel)
                if content is not None and content.returncode == 0:
                    return content.stdout[:SDD_DOC_MAX_BYTES], None
    return None, "missing"


def sdd_documents(folder, data):
    """Carica in sola lettura i documenti canonici SDD/Walden per le spec del progetto."""
    commit = (data.get("source") or {}).get("commit", "")
    docs_by_spec = {}
    for spec in (data.get("specs") or []):
        if not isinstance(spec, dict):
            continue
        sdd = spec.get("sdd")
        if not isinstance(sdd, dict):
            continue
        engine = sdd.get("engine")
        if engine not in SDD_DOC_NAMES:
            continue
        sid = spec.get("id", "")
        feature = sdd.get("feature")
        spec_docs = {}
        for doc_name in SDD_DOC_NAMES[engine]:
            text, err = safe_read_spec_doc(folder, engine, sid, doc_name, feature, commit)
            if err is None and text is not None:
                spec_docs[doc_name] = text
        docs_by_spec[sid] = spec_docs
    return docs_by_spec


BRANCH_CONFIG_SCRIPT = (
    'BASE_BRANCH=develop; BRANCH_DEV=""; BRANCH_RELEASE=""; BRANCH_STORE=""; HOTFIX_MERGE_INTO=""; '
    '[ ! -f .taskflow ] || . ./.taskflow >/dev/null 2>&1 || exit 1; '
    'for v in BASE_BRANCH BRANCH_DEV BRANCH_RELEASE BRANCH_STORE HOTFIX_MERGE_INTO '
    '$(compgen -v BASE_BRANCH_; compgen -v BRANCH_DEV_; compgen -v BRANCH_RELEASE_; '
    'compgen -v BRANCH_STORE_; compgen -v HOTFIX_MERGE_INTO_); do printf "%s=%s\\0" "$v" "${!v}"; done')


def branch_config(folder):
    """Chiavi dei rami di .taskflow (globali e _<repo>), lette sorgendo il file come fa task.sh."""
    try:
        out = subprocess.run(["bash", "-c", BRANCH_CONFIG_SCRIPT], cwd=folder, stdin=subprocess.DEVNULL,
                             capture_output=True, text=True, errors="replace", timeout=5)
    except (OSError, subprocess.TimeoutExpired):
        return None
    if out.returncode:
        return None
    return dict(item.partition("=")[::2] for item in out.stdout.split("\0") if "=" in item)


TASKFLOW_SETTINGS_SCRIPT = (
    'BASE_BRANCH=develop; REMOTE=origin; PUSH=1; PUSH_META=""; STATE_BRANCH=""; REPOS=""; '
    '[ ! -f .taskflow ] || . ./.taskflow >/dev/null 2>&1 || exit 1; '
    'for v in BASE_BRANCH REMOTE PUSH PUSH_META STATE_BRANCH REPOS; do printf "%s=%s\\0" "$v" "${!v}"; done')
# Chiavi _<repo> di .taskflow modificabili dal dialog Configura rami: (chiave, campo del form, descrizione).
REPO_BRANCH_FIELDS = [("BRANCH_STORE", "branch_store", "ramo master/store"),
                      ("BRANCH_RELEASE", "branch_release", "ramo release/test"),
                      ("BRANCH_DEV", "branch_dev", "ramo develop"),
                      ("HOTFIX_MERGE_INTO", "hotfix_merge_into", "rami separati da virgola")]
REPO_NAME_RE = r"[A-Za-z][A-Za-z0-9_]{0,63}"


def taskflow_settings(folder):
    """Repo dichiarati in REPOS e politica di pubblicazione dei metadati, con i default di task.sh; None se illeggibile."""
    try:
        out = subprocess.run(["bash", "-c", TASKFLOW_SETTINGS_SCRIPT], cwd=folder, stdin=subprocess.DEVNULL,
                             capture_output=True, text=True, errors="replace", timeout=5)
    except (OSError, subprocess.TimeoutExpired):
        return None
    if out.returncode:
        return None
    values = dict(item.partition("=")[::2] for item in out.stdout.split("\0") if "=" in item)
    repos = []
    repo_sources = {}
    for word in values.get("REPOS", "").split():
        name, sep, src = word.partition("=")
        if sep and src and re.fullmatch(REPO_NAME_RE, name):
            repos.append(name)
            repo_sources[name] = src
    return {"repos": repos, "repo_sources": repo_sources, "remote": values.get("REMOTE") or "origin",
            "push_meta": values.get("PUSH_META") or values.get("PUSH") or "1",
            "state_branch": values.get("STATE_BRANCH") or values.get("BASE_BRANCH") or "develop"}


def _is_remote_repo_url(src):
    return bool(re.match(r"^(?:https?|ssh|git|file)://", src) or re.match(r"^[^/\s]+@[^:\s]+:", src))


def resolve_subrepo_dir(hub_folder, name, src):
    """Risolve la cartella locale di un sottorepository in REPOS: (path_o_None, is_remote_url)."""
    if _is_remote_repo_url(src):
        cloned = os.path.join(hub_folder + ".worktrees", ".repos", name)
        return (cloned if os.path.isdir(cloned) else None), True
    target = src if os.path.isabs(src) else os.path.normpath(os.path.join(hub_folder, src))
    return (target if os.path.isdir(target) else None), False


def valid_branch_name(value):
    """Nome di ramo accettato dai form della postazione: niente spazi, metacaratteri della shell o `..`.

    Il giudizio finale resta a task.sh check (git check-ref-format), che la postazione esegue dopo la scrittura.
    """
    return bool(re.fullmatch(r"[A-Za-z0-9._/-]{1,200}", value)) and ".." not in value and "//" not in value \
        and not value.startswith(("-", "/", ".")) and not value.endswith(("/", ".", ".lock"))


def branch_list(value):
    """Lista di rami separati da virgola come `a,b` (spazi attorno alle virgole ammessi); None se non valida."""
    if not value.strip(" "):
        return ""
    names = [name.strip(" ") for name in value.split(",")]
    if not all(valid_branch_name(name) for name in names) or len(set(names)) != len(names):
        return None
    return ",".join(names)


def read_text(path):
    with open(path, encoding="utf-8", newline="") as source:
        return source.read()


def replace_file(path, text):
    """Sostituzione atomica (file temporaneo nella stessa cartella + os.replace), con i permessi dell'originale."""
    fd, temporary = tempfile.mkstemp(dir=os.path.dirname(path), prefix="." + os.path.basename(path) + ".")
    try:
        with os.fdopen(fd, "w", encoding="utf-8", newline="") as target:
            target.write(text)
        os.chmod(temporary, stat.S_IMODE(os.stat(path).st_mode))
        os.replace(temporary, path)
    except BaseException:
        try:
            os.unlink(temporary)
        except OSError:
            pass
        raise


def taskflow_with_keys(text, values):
    """Testo di .taskflow con ogni chiave impostata (prima assegnazione sostituita, le successive tolte perché
    l'ultima vincerebbe) o rimossa se il valore è vuoto. Le altre righe restano identiche."""
    lines = text.splitlines(keepends=True)
    for key, value in values.items():
        assignment = re.compile(r"[ \t]*(?:export[ \t]+)?{}=".format(re.escape(key)))
        out, placed = [], not value
        for line in lines:
            if not assignment.match(line):
                out.append(line)
            elif not placed:
                out.append("{}={}{}".format(key, value, line[len(line.rstrip("\r\n")):] or "\n"))
                placed = True
        if not placed:
            if out and not out[-1].endswith("\n"):
                out[-1] += "\n"
            out.append("{}={}\n".format(key, value))
        lines = out
    return "".join(lines)


def front_matter_with(text, values):
    """Come fm_set di task.sh: ogni riga `chiave:` del front matter prende il nuovo valore; una chiave assente
    (e non vuota) si aggiunge prima della chiusura. None se il file non ha un front matter completo."""
    out, fences, missing = [], 0, dict(values)
    for line in text.splitlines(keepends=True):
        bare = line.rstrip("\r\n")
        ending = line[len(bare):] or "\n"
        if re.fullmatch(r"---\s*", bare):
            fences += 1
            if fences == 2:
                out.extend("{}: {}{}".format(key, value, ending) for key, value in missing.items() if value)
        elif fences == 1 and bare.partition(":")[1] and bare.partition(":")[0] in values:
            key = bare.partition(":")[0]
            out.append("{}: {}{}".format(key, values[key], ending) if values[key] else key + ":" + ending)
            missing.pop(key, None)
            continue
        out.append(line)
    return "".join(out) if fences >= 2 else None


def state_checkout_error(folder, src, expected):
    """Le azioni che scrivono metadati partono da un checkout pulito, sul ramo di stato e allo snapshot mostrato."""
    ref = src.get("ref", "")
    if src.get("kind") == "remote":
        ref = ref.partition("/")[2]
    head = git_develop(folder, "symbolic-ref", "--quiet", "HEAD")
    commit = git_develop(folder, "rev-parse", "HEAD")
    status = git_develop(folder, "status", "--porcelain=v1", "--untracked-files=all")
    if (not head or head.returncode or head.stdout.strip() != "refs/heads/" + ref
            or not commit or commit.returncode or commit.stdout.strip() != expected
            or not status or status.returncode or status.stdout):
        return "Serve un checkout pulito e allineato sul ramo di stato."
    return ""


def publish_state_files(folder, paths, message, settings):
    """Commit dei soli file indicati e, salvo PUSH_META=0, push sul ramo di stato, come transact di task.sh.

    Su errore il commit non resta: si toglie dall'indice o si annulla con reset --keep. Ritorna "" o il motivo.
    """
    added = git_develop(folder, "add", "--", *paths)
    commit = git_develop(folder, "commit", "-q", "-m", message, "--", *paths, timeout=90) \
        if added is not None and not added.returncode else None
    if commit is None or commit.returncode:
        git_develop(folder, "reset", "-q", "--", *paths)
        detail = (commit.stderr or commit.stdout).strip()[:4000] if commit is not None else ""
        return "Commit non riuscito. " + detail
    if settings["push_meta"] != "0":
        push = git_develop(folder, "push", "-q", settings["remote"], "HEAD:" + settings["state_branch"], timeout=60)
        if push is None or push.returncode:
            reset = git_develop(folder, "reset", "-q", "--keep", "HEAD~1")
            undone = reset is not None and not reset.returncode
            return "Push sul ramo di stato non riuscito: {}. {}".format(
                "commit annullato" if undone else "commit locale NON annullato, verifica il checkout",
                (push.stderr if push is not None else "").strip()[:4000])
    return ""


def apply_state_change(folder, changes, message, settings, verify=None):
    """Scrive i file ({percorso relativo: (testo originale, testo nuovo)}), esegue task.sh check e pubblica.

    Ritorna (errore, esito). Con un errore (scrittura, verify, check, commit o push) i file tornano originali.
    """
    changed = {path: texts for path, texts in changes.items() if texts[0] != texts[1]}
    if not changed:
        return "", "Nessuna modifica da salvare."
    written, problem = [], ""
    try:
        for path, (_old, new) in changed.items():
            replace_file(os.path.join(folder, path), new)
            written.append(path)
        problem = verify() if verify is not None else ""
        if not problem:
            check = subprocess.run(["bash", os.path.join(folder, "tools", "task.sh"), "check"], cwd=folder,
                                   stdin=subprocess.DEVNULL, env=dict(os.environ, GIT_TERMINAL_PROMPT="0"),
                                   capture_output=True, text=True, errors="replace", timeout=60)
            if check.returncode:
                problem = "Controlli non superati (task.sh check): " + (check.stderr or check.stdout).strip()[:4000]
        if not problem:
            problem = publish_state_files(folder, sorted(changed), message, settings)
    except (OSError, subprocess.SubprocessError) as exc:
        problem = "Scrittura o verifica non riuscita ({}).".format(exc)
    if not problem:
        head = git_develop(folder, "rev-parse", "--short=12", "HEAD")
        return "", "Salvato e verificato con task.sh check: commit {}.".format(
            head.stdout.strip() if head is not None and not head.returncode else "registrato")
    try:
        for path in written:
            replace_file(os.path.join(folder, path), changed[path][0])
    except OSError:
        return problem + " Ripristino NON riuscito: controlla " + ", ".join(written) + ".", ""
    return problem + " Nessuna modifica è rimasta: " + ", ".join(sorted(changed)) + " ripristinati.", ""


def front_matter(text):
    """Campi del front matter come li legge fm_get di task.sh: prima occorrenza di ogni chiave."""
    fields, fences = {}, 0
    for line in text.splitlines():
        if re.fullmatch(r"---\s*", line):
            fences += 1
            if fences == 2:
                break
            continue
        key, sep, value = line.partition(":")
        if fences == 1 and sep and key not in fields:
            fields[key] = value.lstrip(" ").rstrip(" \r")
    return fields


def snapshot_front_matter(folder, commit):
    """Front matter di spec e task nello snapshot della board: ({SPEC-NNN: campi}, {T-NNN-NN: campi})."""
    tree = git_develop(folder, "ls-tree", "-r", "--name-only", "-z", commit, "--", "specs", "tasks")
    if tree is None or tree.returncode != 0:
        return {}, {}
    paths = [path for path in tree.stdout.split("\0") if re.fullmatch(
        r"specs/SPEC-[0-9]+[^/\n]*\.md|tasks/SPEC-[0-9]+/T-[0-9]+-[0-9]+[^/\n]*\.md", path)]
    if not paths:
        return {}, {}
    try:
        batch = subprocess.run(["git", "cat-file", "--batch"], cwd=folder, capture_output=True, timeout=10,
                               input="".join(commit + ":" + path + "\n" for path in paths).encode(),
                               env=dict(os.environ, GIT_TERMINAL_PROMPT="0", GIT_OPTIONAL_LOCKS="0"))
    except (OSError, subprocess.TimeoutExpired):
        return {}, {}
    if batch.returncode != 0:
        return {}, {}
    specs, tasks, out, pos = {}, {}, batch.stdout, 0
    for path in paths:
        end = out.find(b"\n", pos)
        if end < 0:
            break
        header, pos = out[pos:end].split(), end + 1
        if len(header) != 3 or header[1] != b"blob" or not header[2].isdigit():
            continue
        size = int(header[2])
        fields = front_matter(out[pos:pos + size].decode("utf-8", "replace"))
        pos += size + 1
        if path.startswith("specs/") and re.fullmatch(r"SPEC-[0-9]+", fields.get("id", "")):
            specs.setdefault(fields["id"], fields)
        elif path.startswith("tasks/") and re.fullmatch(r"T-[0-9]+-[0-9]+", fields.get("id", "")):
            tasks.setdefault(fields["id"], fields)
    return specs, tasks


def resolved_branches(task, spec, config):
    """(base_branch, [merge_into]) del task come task_effective_base_branch e task_effective_merge_targets di task.sh.

    Campi vuoti dopo la risoluzione valgono il ramo base del repo fratello o, per l'hub, la corsia della spec
    o BASE_BRANCH: sono i rami in cui task.sh stacca e integra in quel caso.
    """
    def setting(key, repo, default):
        return config.get(key + "_" + repo) or default

    def nospace(value):
        return re.sub(r"[ \t]", "", value or "")

    def repo_base(repo):
        return setting("BASE_BRANCH", repo, config.get("BASE_BRANCH", ""))

    def repo_dev(repo):
        default = config.get("BASE_BRANCH_" + repo) or config.get("BRANCH_DEV") or config.get("BASE_BRANCH", "")
        return setting("BRANCH_DEV", repo, default)

    def repo_release(repo):
        return setting("BRANCH_RELEASE", repo, config.get("BRANCH_RELEASE", ""))

    def release_and_dev(release, repo):
        dev = repo_dev(repo)
        return release + "," + dev if dev and dev != release else release

    repo, kind = task.get("repo", ""), spec.get("spec_type", "")
    spec_base, spec_merge = spec.get("base_branch", ""), nospace(spec.get("merge_into"))
    base = task.get("base_branch", "")
    if not base and not repo:
        base = spec_base
    elif not base and kind == "hotfix":
        base = repo_release(repo) or spec_base or repo_base(repo)
    elif not base and kind == "standard":
        base = spec_base or repo_dev(repo) or repo_base(repo)
    elif not base:
        base = spec_base or repo_base(repo)
    merge = nospace(task.get("merge_into"))
    if not merge and not repo:
        merge = spec_merge
    elif not merge and kind == "hotfix":
        merge = nospace(config.get("HOTFIX_MERGE_INTO_" + repo))
        if not merge and config.get("BRANCH_RELEASE_" + repo):
            merge = release_and_dev(config["BRANCH_RELEASE_" + repo], repo)
        if not merge:
            merge = nospace(setting("HOTFIX_MERGE_INTO", repo, config.get("HOTFIX_MERGE_INTO", "")))
        if not merge and repo_release(repo):
            merge = release_and_dev(repo_release(repo), repo)
        merge = merge or spec_merge
    elif not merge and kind == "standard":
        merge = spec_merge or repo_dev(repo) or repo_base(repo)
    elif not merge:
        merge = spec_merge
    if repo:
        default = repo_base(repo)
    elif spec.get("target", "") not in ("", "corrente") and spec.get("lane_branch"):
        default = spec["lane_branch"]
    else:
        default = config.get("BASE_BRANCH", "")
    return base or default, [branch for branch in merge.split(",") if branch] or [default]


def spec_repo_branches(spec_id, tasks):
    """Riepilogo per repo dei task di una spec: rami base/merge risolti, task e backport pendenti; l'hub per primo."""
    groups = {}
    for t in tasks:
        if t.get("spec") != spec_id or "base_branch" not in t:
            continue
        name = t.get("repo") or HUB_REPO
        group = groups.setdefault(name, {"repo": name, "flows": [], "tasks": [], "backport_pending": []})
        flow = {"base_branch": t.get("base_branch"), "merge_into": t.get("merge_into") or []}
        if flow not in group["flows"]:
            group["flows"].append(flow)
        group["tasks"].append(t.get("id"))
        for branch in pending_backports(t):
            if branch not in group["backport_pending"]:
                group["backport_pending"].append(branch)
    return [groups[name] for name in sorted(groups, key=lambda name: (name != HUB_REPO, name))]


def add_branches(folder, data):
    """Aggiunge a data (se task.sh non li dà già) i rami risolti: base_branch e merge_into per task,
    le chiavi permanenti per repo fratello e il riepilogo per repo di ogni spec (repo_branches)."""
    commit = data.get("source", {}).get("commit", "")
    if not re.fullmatch(r"[0-9a-f]{40}|[0-9a-f]{64}", commit or ""):
        return
    config = branch_config(folder)
    if config is None:
        return
    spec_fields, task_fields = snapshot_front_matter(folder, commit)
    for t in data.get("tasks") or []:
        if not isinstance(t, dict) or t.get("id") not in task_fields:
            continue
        fields = dict(task_fields[t["id"]], repo=t.get("repo") or "")
        base, merge = resolved_branches(fields, spec_fields.get(t.get("spec"), {}), config)
        t.setdefault("base_branch", base)
        t.setdefault("merge_into", merge)
    for r in data.get("repos") or []:
        name = r.get("name") if isinstance(r, dict) else None
        if not isinstance(name, str) or not name:
            continue
        for key, field in (("BRANCH_DEV", "branch_dev"), ("BRANCH_RELEASE", "branch_release"),
                           ("BRANCH_STORE", "branch_store")):
            r.setdefault(field, config.get(key + "_" + name) or config.get(key, ""))
        merge = config.get("HOTFIX_MERGE_INTO_" + name) or config.get("HOTFIX_MERGE_INTO", "")
        r.setdefault("hotfix_merge_into", [branch for branch in re.sub(r"[ \t]", "", merge).split(",") if branch])
        # Solo le chiavi _<repo> scritte in .taskflow: è ciò che il dialog Configura rami modifica.
        r.setdefault("branch_keys", {key: config[key + "_" + name] for key, _field, _hint in REPO_BRANCH_FIELDS
                                     if key + "_" + name in config})
    for s in data.get("specs") or []:
        if isinstance(s, dict):
            s.setdefault("repo_branches", spec_repo_branches(s.get("id"), data.get("tasks") or []))


GRAPHIFY_OUT = "graphify-out"
GRAPHIFY_URL = "https://github.com/Graphify-Labs/graphify"
GRAPHIFY_MAX_BYTES = 64 * 1024 * 1024


def git_toplevel(folder):
    """Cartella radice del repository Git di `folder`, oppure None se non è un repository Git."""
    res = git_develop(folder, "rev-parse", "--show-toplevel")
    if res is None or res.returncode != 0:
        return None
    return res.stdout.strip() or folder


def graphify_is_ignored(folder):
    """True se graphify-out/ è ignorato da Git, False se non è ignorato, None se non verificabile."""
    root = git_toplevel(folder)
    if not root:
        return None
    saw_not_ignored = False
    for target in (GRAPHIFY_OUT, GRAPHIFY_OUT + "/"):
        res = git_develop(root, "check-ignore", "-q", target)
        if res is not None and res.returncode == 0:
            return True
        if res is not None and res.returncode == 1:
            saw_not_ignored = True
    return False if saw_not_ignored else None


def ensure_graphify_local_exclude(folder):
    """Aggiunge graphify-out/ a .git/info/exclude senza sporcare il checkout (per auto-graphify)."""
    root = git_toplevel(folder)
    if not root or graphify_is_ignored(root) is not False:
        return ""
    res = git_develop(root, "rev-parse", "--git-common-dir")
    if res is None or res.returncode != 0 or not res.stdout.strip():
        return ""
    common = res.stdout.strip()
    if not os.path.isabs(common):
        common = os.path.join(root, common)
    exclude = os.path.join(common, "info", "exclude")
    entry = GRAPHIFY_OUT + "/"
    try:
        os.makedirs(os.path.dirname(exclude), exist_ok=True)
        existing = read_text(exclude) if os.path.exists(exclude) else ""
        lines = [line.strip() for line in existing.splitlines()]
        if entry not in lines and GRAPHIFY_OUT not in lines and "/" + entry not in lines:
            prefix = "\n" if existing and not existing.endswith(("\n", "\r")) else ""
            with open(exclude, "a", encoding="utf-8") as target:
                target.write(prefix + entry + "\n")
    except OSError:
        return ""
    return ""


def ensure_graphify_gitignore(folder):
    """Assicura in modo idempotente che graphify-out/ sia ignorato da Git; restituisce un avviso se non può."""
    root = git_toplevel(folder)
    if not root:
        return ""
    ignored = graphify_is_ignored(root)
    if ignored is True or ignored is None:
        return ""
    gitignore = os.path.join(root, ".gitignore")
    entry = GRAPHIFY_OUT + "/"
    existing = ""
    if os.path.exists(gitignore):
        try:
            with open(gitignore, "r", encoding="utf-8", errors="replace") as source:
                existing = source.read()
        except OSError as exc:
            return ("{}/ non è ignorato da Git e .gitignore non è leggibile ({}). "
                    "Aggiungi '{}' a .gitignore per evitare che blocchi freeze o claim.").format(
                        GRAPHIFY_OUT, exc, entry)
    lines = [line.strip() for line in existing.splitlines()]
    if entry not in lines and GRAPHIFY_OUT not in lines and "/" + entry not in lines:
        prefix = "\n" if existing and not existing.endswith(("\n", "\r")) else ""
        try:
            with open(gitignore, "a", encoding="utf-8") as target:
                target.write(prefix + entry + "\n")
        except OSError as exc:
            return ("{}/ non è ignorato da Git e .gitignore non è scrivibile ({}). "
                    "Aggiungi manualmente '{}' a .gitignore per evitare che blocchi freeze o claim.").format(
                        GRAPHIFY_OUT, exc, entry)
    if graphify_is_ignored(root) is False:
        return ("{}/ non risulta ignorato da Git nonostante .gitignore. "
                "Verifica le regole di .gitignore per evitare che blocchi freeze o claim.").format(GRAPHIFY_OUT)
    return ""


def graph_counts(path):
    """Nodi, archi e comunità di graph.json (formati nodes/links o nodes/edges); None per ciò che manca o è illeggibile."""
    counts = {"nodes": None, "edges": None, "communities": None}
    try:
        if os.path.getsize(path) > GRAPHIFY_MAX_BYTES:
            return counts
        with open(path, encoding="utf-8") as source:
            graph = json.load(source)
    except (OSError, ValueError, RecursionError, MemoryError):
        return counts
    if not isinstance(graph, dict):
        return counts
    nodes = graph.get("nodes")
    if isinstance(nodes, list):
        counts["nodes"] = len(nodes)
        found = {json.dumps(n["community"], sort_keys=True, default=str) for n in nodes
                 if isinstance(n, dict) and n.get("community") is not None}
        counts["communities"] = len(found) or None
    for key in ("links", "edges"):
        if isinstance(graph.get(key), list):
            counts["edges"] = len(graph[key])
            break
    return counts


def _graphify_dir_state(folder, installed):
    """Stato graphify-out di una singola cartella git (hub o sottorepo)."""
    out_dir = os.path.join(folder, GRAPHIFY_OUT)
    graph = os.path.join(out_dir, "graph.json")
    st = {"installed": installed, "exists": os.path.isfile(graph),
          "nodes": None, "edges": None, "communities": None, "updated_at": "",
          "html": os.path.isfile(os.path.join(out_dir, "graph.html")),
          "ignored": graphify_is_ignored(folder)}
    if st["exists"]:
        st.update(graph_counts(graph))
        try:
            st["updated_at"] = datetime.datetime.fromtimestamp(
                os.stat(graph).st_mtime, datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
        except (OSError, OverflowError, ValueError):
            pass
    return st


def graphify_state(folder, data):
    """Stato del Knowledge Graph del progetto (hub + eventuali sottorepository in REPOS)."""
    installed = shutil.which("graphify") is not None
    state = _graphify_dir_state(folder, installed)
    state["latest_done"] = ""
    done = [m for m in (parse_utc(t.get("completed_at")) for t in (data.get("tasks") or [])
                        if isinstance(t, dict) and t.get("section") == "fatti") if m]
    if done:
        state["latest_done"] = max(done).strftime("%Y-%m-%dT%H:%M:%SZ")
    subrepos = []
    settings = taskflow_settings(folder)
    if settings and settings.get("repos"):
        sources = settings.get("repo_sources") or {}
        for name in settings["repos"]:
            src = sources.get(name, "")
            sub_dir, is_remote = resolve_subrepo_dir(folder, name, src)
            if sub_dir:
                item = _graphify_dir_state(sub_dir, installed)
                item.update({"name": name, "available": True, "remote_uncloned": False, "folder": sub_dir})
            else:
                item = {"name": name, "available": False, "remote_uncloned": is_remote,
                        "source": src, "exists": False, "html": False, "installed": installed}
            subrepos.append(item)
    state["subrepos"] = subrepos
    return state


def read_board(folder):
    script = os.path.join(folder, "tools", "task.sh")
    if not os.path.isfile(script):
        return {"folder": folder, "error": "tools/task.sh non trovato: il flusso non è installato qui"}
    try:
        out = subprocess.run(["bash", script, "board", "--json"], cwd=folder, capture_output=True,
                             text=True, timeout=60)
    except subprocess.TimeoutExpired:
        return {"folder": folder, "error": "task.sh board non ha risposto entro 60 secondi"}
    if out.returncode != 0:
        msg = (out.stderr or out.stdout).strip().splitlines()
        return {"folder": folder, "error": msg[-1] if msg else "task.sh board è fallito"}
    try:
        data = json.loads(out.stdout)
    except ValueError:
        return {"folder": folder, "error": "task.sh board non ha restituito JSON (versione del flusso senza board?)"}
    add_branches(folder, data)
    return {"folder": folder, "data": data, "develop": develop_state(folder, data),
            "freeze_documents": freeze_documents(folder, data),
            "sdd_documents": sdd_documents(folder, data),
            "graphify": graphify_state(folder, data)}


def compute_state_hash(entries):
    """Digest SHA-256 (primi 16 hex) stabile sullo stato dei progetti e delle azioni."""
    payload = []
    for entry in entries:
        if not isinstance(entry, dict):
            continue
        item = {"folder": entry.get("folder"), "error": entry.get("error")}
        data = entry.get("data")
        if isinstance(data, dict):
            src = data.get("source") or {}
            item["commit"] = src.get("commit")
            item["offline"] = bool(data.get("offline"))
            item["spec_engine"] = data.get("spec_engine")
            item["sections"] = data.get("sections") or {}
            item["decisions"] = data.get("decisions") or []
            sdd_specs = [
                {"id": s.get("id"), "status": s.get("status"), "sdd": s.get("sdd")}
                for s in (data.get("specs") or []) if isinstance(s, dict) and isinstance(s.get("sdd"), dict)
            ]
            if sdd_specs:
                item["sdd_specs"] = sdd_specs
            item["tasks"] = [
                {
                    "id": t.get("id"),
                    "section": t.get("section"),
                    "owner": t.get("owner"),
                    "model": t.get("model"),
                    "review_model": t.get("review_model"),
                    "tokens": t.get("tokens"),
                }
                for t in (data.get("tasks") or []) if isinstance(t, dict)
            ]
        g = entry.get("graphify")
        if isinstance(g, dict):
            item["graphify"] = {
                "exists": bool(g.get("exists")),
                "nodes": g.get("nodes"),
                "edges": g.get("edges"),
                "updated_at": g.get("updated_at") or "",
                "subrepos": [
                    {
                        "name": sr.get("name"),
                        "exists": bool(sr.get("exists")),
                        "nodes": sr.get("nodes"),
                        "edges": sr.get("edges"),
                        "updated_at": sr.get("updated_at") or "",
                    }
                    for sr in (g.get("subrepos") or []) if isinstance(sr, dict)
                ],
            }
        item["actions"] = {
            "sync_result": entry.get("sync_result"),
            "freeze": entry.get("freeze_actions") or {},
            "backport": entry.get("backport_actions") or {},
            "confirm_test": entry.get("confirm_test_actions") or {},
            "graphify": entry.get("graphify_action") or {},
            "graphify_subrepos": entry.get("graphify_subrepo_actions") or {},
            "repo_branches": entry.get("repo_branch_results") or {},
            "spec_flows": entry.get("spec_flow_results") or {},
        }
        payload.append(item)
    raw = json.dumps(payload, sort_keys=True, separators=(",", ":"), ensure_ascii=False, default=str)
    return hashlib.sha256(raw.encode("utf-8")).hexdigest()[:16]


class Cache:
    """Una lettura per volta, al massimo una ogni `every` secondi: board fa un git fetch."""

    def __init__(self, folders, every, auto_graphify=True):
        self.folders, self.every, self.auto_graphify = folders, every, auto_graphify
        self.lock, self.when, self.value = threading.Lock(), 0.0, None
        self._refresh_lock, self._refreshing = threading.Lock(), False
        self.results = {}
        # Azioni avviate dalla postazione, per (cartella, SPEC-NNN) o (cartella, T-NNN-NN): running, done o error.
        self.action_lock, self.freeze_actions, self.backport_actions = threading.Lock(), {}, {}
        self.graphify_actions, self.confirm_test_actions = {}, {}
        self._auto_graphify_seen = set()
        # Esiti delle modifiche sincrone ai rami, per (cartella, repo) e (cartella, SPEC-NNN): done o error.
        self.repo_branch_results, self.spec_flow_results = {}, {}

    def _decorate(self, value):
        with self.action_lock:
            freezes, backports = dict(self.freeze_actions), dict(self.backport_actions)
            graphify, confirms = dict(self.graphify_actions), dict(self.confirm_test_actions)
            repo_branches, spec_flows = dict(self.repo_branch_results), dict(self.spec_flow_results)

        def of(actions, folder):
            return {name: dict(state) for (where, name), state in actions.items() if where == folder}

        return [dict(entry, sync_result=self.results.get(i), freeze_actions=of(freezes, self.folders[i]),
                     backport_actions=of(backports, self.folders[i]),
                     confirm_test_actions=of(confirms, self.folders[i]),
                     graphify_action=of(graphify, self.folders[i]).get("graphify") or {},
                     graphify_subrepo_actions={
                         k[len("subrepo:"):]: v for k, v in of(graphify, self.folders[i]).items()
                         if k.startswith("subrepo:")
                     },
                     repo_branch_results=of(repo_branches, self.folders[i]),
                     spec_flow_results=of(spec_flows, self.folders[i]))
                for i, entry in enumerate(value)]

    def _maybe_auto_graphify(self, value):
        if not self.auto_graphify:
            return
        for i, entry in enumerate(value):
            if not isinstance(entry, dict) or "error" in entry:
                continue
            g = entry.get("graphify")
            if not isinstance(g, dict) or not g.get("installed"):
                continue
            folder = self.folders[i]
            latest_done = g.get("latest_done") or ""
            mode = ""
            if not g.get("exists"):
                mode = "create"
            else:
                gt, dt = parse_utc(g.get("updated_at")), parse_utc(latest_done)
                if gt and dt and gt < dt:
                    mode = "update"
            if not mode:
                continue
            dedup_key = (folder, latest_done or "init")
            trigger = False
            with self.action_lock:
                running = self.graphify_actions.get((folder, "graphify"), {}).get("state") == "running"
                if not running and dedup_key not in self._auto_graphify_seen:
                    self._auto_graphify_seen.add(dedup_key)
                    trigger = True
            if trigger:
                self.start_graphify(i, mode, auto=True)

    def _entries(self):
        if self.value is None or time.monotonic() - self.when >= self.every:
            self.value = [read_board(f) for f in self.folders]
            self.when = time.monotonic()
            self._maybe_auto_graphify(self.value)
        return self._decorate(self.value)

    def state_hash(self):
        return compute_state_hash(self.get())

    def acting(self):
        with self.action_lock:
            return any(state["state"] == "running"
                       for actions in (self.freeze_actions, self.backport_actions, self.graphify_actions)
                       for state in actions.values())

    def _refresh_bg(self):
        try:
            with self.lock:
                if self.value is None or time.monotonic() - self.when >= self.every:
                    fresh = [read_board(f) for f in self.folders]
                    self.value = fresh
                    self.when = time.monotonic()
                    self._maybe_auto_graphify(fresh)
        finally:
            with self._refresh_lock:
                self._refreshing = False

    def _trigger_bg_refresh(self):
        with self._refresh_lock:
            if self._refreshing:
                return
            self._refreshing = True
        try:
            threading.Thread(target=self._refresh_bg, daemon=True).start()
        except RuntimeError:
            with self._refresh_lock:
                self._refreshing = False

    def get(self):
        # Stale-while-revalidate: se esiste gia uno snapshot in memoria, risponde subito
        # senza bloccare il browser e avvia un solo refresh in background se il TTL e scaduto.
        stale = self.value
        if stale is not None:
            if time.monotonic() - self.when >= self.every and not self.acting():
                self._trigger_bg_refresh()
            return self._decorate(stale)
        with self.lock:
            return self._entries()

    def start_freeze(self, index, spec, expected, guard=None):
        """Segna il freeze come running e lo esegue in un thread: la richiesta HTTP non aspetta task.sh.

        Un secondo invio sulla stessa spec mentre il primo è running non avvia un altro processo.
        """
        self._start_action(self.freeze_actions, index, spec, guard, "freeze",
                           lambda: self._run_freeze(index, spec, expected))

    def start_backport(self, index, task, guard=None):
        """Come start_freeze, per task.sh backport T-NNN-NN --all."""
        self._start_action(self.backport_actions, index, task, guard, "backport",
                           lambda: self._run_backport(index, task))

    def start_confirm_test(self, index, task, guard=None):
        """Come start_freeze, per task.sh confirm-test T-NNN-NN."""
        self._start_action(self.confirm_test_actions, index, task, guard, "confirm-test",
                           lambda: self._run_confirm_test(index, task))

    def start_graphify(self, index, mode, guard=None, subrepo="", auto=False):
        """Come start_freeze, per graphify update . nella cartella dell'hub o di un sottorepository."""
        action_key = ("subrepo:" + subrepo) if subrepo else "graphify"
        self._start_action(self.graphify_actions, index, action_key, guard, "graphify",
                           lambda: self._run_graphify(index, mode, subrepo, auto=auto), mode, use_lock=False)

    def _start_action(self, actions, index, name, guard, label, work, mode="", use_lock=True):
        key = (self.folders[index], name)
        with self.action_lock:
            if actions.get(key, {}).get("state") == "running":
                return
            actions[key] = dict({"state": "running", "message": ""}, **({"mode": mode} if mode else {}))
        thread = threading.Thread(target=self._action_in_background, args=(actions, key, label, work, guard, use_lock),
                                  daemon=True)
        try:
            thread.start()
        except RuntimeError:
            with self.action_lock:
                actions[key] = {"state": "error", "message": "Impossibile avviare il {} in background.".format(label)}

    def _action_in_background(self, actions, key, label, work, guard, use_lock=True):
        # Il guard del riavvio evita di sostituire il worker a metà azione; un riavvio già in corso lo tiene.
        if guard is not None:
            guard.acquire()
        try:
            if use_lock:
                self.lock.acquire()
            try:
                try:
                    outcome = work()
                except Exception as exc:  # Lo stato non deve restare running per sempre.
                    outcome = "{} non riuscito: errore inatteso ({}).".format(label.capitalize(), exc)
                finally:
                    self.value = None
                with self.action_lock:
                    if isinstance(outcome, dict):
                        actions[key] = outcome
                    else:
                        actions[key] = {"state": "error" if outcome else "done", "message": outcome}
            finally:
                if use_lock:
                    self.lock.release()
        finally:
            if guard is not None:
                guard.release()

    def _run_confirm_test(self, index, task):
        """Rilegge la board e lancia task.sh confirm-test sul task in attesa di verifica manuale."""
        folder = self.folders[index]
        data = read_board(folder).get("data", {})
        pending = [d for d in data.get("decisions", []) if d.get("kind") == "confirm_test" and d.get("task") == task]
        if data.get("offline") or not pending:
            return "La conferma test manuale di {} non è più pendente o lo stato non è verificabile.".format(task)
        script = os.path.join(folder, "tools", "task.sh")
        try:
            result = subprocess.run(["bash", script, "confirm-test", task, "Confermato da dashboard"],
                                    cwd=folder, stdin=subprocess.DEVNULL,
                                    env=dict(os.environ, GIT_TERMINAL_PROMPT="0"),
                                    capture_output=True, text=True, errors="replace", timeout=90)
        except (OSError, subprocess.TimeoutExpired):
            return "Conferma test manuale non riuscita: timeout o errore avvio."
        if result.returncode:
            return "Conferma test manuale non riuscita: " + (result.stderr or result.stdout).strip()[:4000]
        return ""

    def _run_backport(self, index, task):
        """Rilegge la board e lancia task.sh backport sul task ancora pendente. Da chiamare con self.lock acquisito."""
        folder = self.folders[index]
        data = read_board(folder).get("data", {})
        pending = [d for d in data.get("decisions", []) if d.get("kind") == "backport" and d.get("task") == task]
        if data.get("offline") or not pending:
            return "Il backport di {} non è più pendente o lo stato non è verificabile. Riapri la postazione.".format(task)
        script = os.path.join(folder, "tools", "task.sh")
        try:
            result = subprocess.run(["bash", script, "backport", task, "--all"], cwd=folder, stdin=subprocess.DEVNULL,
                                    env=dict(os.environ, GIT_TERMINAL_PROMPT="0"), capture_output=True, text=True,
                                    errors="replace", timeout=180)
        except (OSError, subprocess.TimeoutExpired):
            return "Backport non confermato. Verifica lo stato del repository prima di riprovare."
        if result.returncode:
            return "Backport non riuscito: " + (result.stderr or result.stdout).strip()[:4000]
        return ""

    def _run_graphify(self, index, mode, subrepo="", auto=False):
        """Assicura graphify-out/ ignorato da Git e lancia graphify update . nell'hub o in un sottorepo."""
        hub_folder = self.folders[index]
        if subrepo:
            settings = taskflow_settings(hub_folder)
            if not settings or subrepo not in settings.get("repos", []):
                return "Sottorepository {} non dichiarato in REPOS.".format(subrepo)
            folder, is_remote = resolve_subrepo_dir(hub_folder, subrepo, (settings.get("repo_sources") or {}).get(subrepo, ""))
            if not folder:
                return ("Sottorepository {} non raggiungibile localmente ({}).".format(
                    subrepo, "URL remoto non clonato" if is_remote else "percorso assente"))
        else:
            folder = hub_folder
        label = ("Aggiornamento del grafo" if mode == "update" else "Creazione del grafo") + (
            " ({})".format(subrepo) if subrepo else "")
        exe = shutil.which("graphify")
        if not exe:
            return "{} non riuscita: graphify non è nel PATH ({}).".format(label, GRAPHIFY_URL)
        gitignore_warning = ensure_graphify_local_exclude(folder) if auto else ensure_graphify_gitignore(folder)
        try:
            result = subprocess.run([exe, "update", "."], cwd=folder,
                                    stdin=subprocess.DEVNULL, env=dict(os.environ, GIT_TERMINAL_PROMPT="0"),
                                    capture_output=True, text=True, errors="replace", timeout=3600)
        except (OSError, subprocess.TimeoutExpired):
            return "{} non confermata: graphify non è terminato correttamente.".format(label)
        if result.returncode:
            return "{} non riuscita: {}".format(label, (result.stderr or result.stdout).strip()[-4000:]
                                                or "graphify è terminato con codice {}".format(result.returncode))
        if not os.path.isfile(os.path.join(folder, GRAPHIFY_OUT, "graph.json")):
            return "{} non riuscita: graphify non ha prodotto {}/graph.json.".format(label, GRAPHIFY_OUT)
        if not auto and not gitignore_warning:
            gitignore_warning = ensure_graphify_gitignore(folder)
        if gitignore_warning:
            return {"state": "done", "message": gitignore_warning, "warning": gitignore_warning}
        return ""

    def _run_freeze(self, index, spec, expected):
        """Verifica snapshot e checkout, poi task.sh check e freeze. Da chiamare con self.lock acquisito."""
        folder = self.folders[index]
        entry = read_board(folder)
        data = entry.get("data", {})
        src = data.get("source", {})
        if data.get("offline") or src.get("commit") != expected or spec not in entry.get("freeze_documents", {}):
            return "La bozza o lo stato Git sono cambiati o non sono verificabili. Riapri la postazione."
        problem = state_checkout_error(folder, src, expected)
        if problem:
            return problem
        script = os.path.join(folder, "tools", "task.sh")
        env = dict(os.environ, GIT_TERMINAL_PROMPT="0")
        try:
            check = subprocess.run(["bash", script, "check"], cwd=folder, env=env, capture_output=True,
                                   text=True, errors="replace", timeout=60)
            if check.returncode:
                return "Controlli non superati: " + check.stderr.strip()[:4000]
            result = subprocess.run(["bash", script, "freeze", spec], cwd=folder, env=env, capture_output=True,
                                    text=True, errors="replace", timeout=90)
        except (OSError, subprocess.TimeoutExpired):
            return "Freeze non confermato. Verifica lo stato del repository prima di riprovare."
        if result.returncode:
            return "Freeze non riuscito: " + (result.stderr or result.stdout).strip()[:4000]
        return ""

    def align(self, index):
        # Condiviso con le letture: il fetch di un refresh non corre con il pull.
        with self.lock:
            folder = self.folders[index]
            entry = read_board(folder)  # Nuovo fetch, non fidarsi del conteggio o del form già servito.
            state = entry.get("develop", {})
            reason = state.get("reason") or entry.get("error")
            if not reason and not state.get("behind"):
                reason = "stato remoto non verificabile"
            if not reason:
                reason = checkout_blocker(folder)
            if reason:
                result = "Pull non eseguito: " + reason + "."
            else:
                pull = git_develop(folder, "-c", "merge.autostash=false", "-c", "submodule.recurse=false",
                                   "-c", "credential.interactive=false", "pull", "--ff-only", "--no-rebase",
                                   "origin", "develop", timeout=60)
                entry = read_board(folder)
                now = entry.get("develop", {})
                if pull is None:
                    result = "Pull non confermato: Git non ha risposto in tempo o non è disponibile."
                elif pull.returncode != 0:
                    if now.get("reason") and now.get("label") != "develop allineato":
                        result = "Pull non riuscito: " + now["reason"] + "."
                    else:
                        result = "Pull non riuscito: fast-forward o accesso al remoto non riuscito."
                else:
                    result = "Pull completato: " + now.get("label", "stato non verificabile") + "."
            if self.value is not None:
                self.value[index] = entry
            self.results[index] = result

    def _record(self, results, key, error, done):
        with self.action_lock:
            results[key] = {"state": "error" if error else "done", "message": error or done}

    def _snapshot_error(self, folder, expected):
        """Rilegge la board: lo snapshot deve essere quello del form e il checkout pronto per un commit."""
        data = read_board(folder).get("data", {})
        if data.get("offline") or data.get("source", {}).get("commit") != expected:
            return "Lo stato Git è cambiato o non è verificabile. Riapri la postazione."
        return state_checkout_error(folder, data["source"], expected)

    def configure_repo_branches(self, index, expected, name, values):
        """Scrive in .taskflow le chiavi BRANCH_*_<repo> e HOTFIX_MERGE_INTO_<repo> ({chiave: valore}, vuoto = rimossa).

        Ritorna un motivo di rifiuto della richiesta (400) oppure "" quando l'esito è registrato per la postazione.
        """
        folder = self.folders[index]
        with self.lock:
            settings = taskflow_settings(folder)
            if settings is None or name not in settings["repos"]:
                return "Repo non dichiarato in REPOS."
            try:
                error = self._snapshot_error(folder, expected)
                done = ""
                if not error:
                    path = os.path.join(folder, ".taskflow")
                    original = read_text(path)
                    keys = {key + "_" + name: value for key, value in values.items()}

                    def verify():
                        config = branch_config(folder) or {}
                        if any(config.get(key, "") != value for key, value in keys.items()):
                            return ".taskflow non riporta i valori scritti (assegnazioni non standard?)."
                        return ""

                    error, done = apply_state_change(
                        folder, {".taskflow": (original, taskflow_with_keys(original, keys))},
                        "config({}): rami permanenti dalla postazione [skip ci]".format(name), settings, verify)
            except (OSError, UnicodeDecodeError) as exc:
                error = ".taskflow non leggibile ({}).".format(exc)
            finally:
                self.value = None
            self._record(self.repo_branch_results, (folder, name), error,
                         "Rami di {}: {}".format(name, done))
        return ""

    def update_spec_flow(self, index, expected, spec, name, base, merge):
        """Imposta base_branch e merge_into (vuoto = regola della spec o del repo) sui task della spec draft che
        appartengono al repo `name` (`hub`: i task senza repo). Ritorna come configure_repo_branches."""
        folder = self.folders[index]
        with self.lock:
            settings = taskflow_settings(folder)
            if settings is None or name not in settings["repos"] + ([HUB_REPO] if settings["repos"] else []):
                return "Repo non dichiarato in REPOS."
            try:
                specs = [entry for entry in os.listdir(os.path.join(folder, "specs"))
                         if re.fullmatch(re.escape(spec) + r"(?:-[^/]*)?\.md", entry)]
                if len(specs) != 1 or front_matter(read_text(os.path.join(folder, "specs", specs[0]))).get(
                        "status") != "draft":
                    return "La spec non esiste o non è in draft."
                changes = {}
                tasks_dir = os.path.join(folder, "tasks", spec)
                for entry in sorted(os.listdir(tasks_dir)) if os.path.isdir(tasks_dir) else []:
                    path = os.path.join("tasks", spec, entry)
                    if not re.fullmatch(r"T-[0-9]+-[0-9]+[^/]*\.md", entry):
                        continue
                    original = read_text(os.path.join(folder, path))
                    fields = front_matter(original)
                    if fields.get("spec") == spec and (fields.get("repo") or HUB_REPO) == name:
                        changes[path] = (original, front_matter_with(original, {"base_branch": base,
                                                                                "merge_into": merge}))
            except (OSError, UnicodeDecodeError):
                return "Spec o task non leggibili."
            if not changes or any(new is None for _old, new in changes.values()):
                return "Nessun task della spec per questo repo."
            try:
                error = self._snapshot_error(folder, expected)
                done = ""
                if not error:
                    error, done = apply_state_change(
                        folder, changes, "spec({}): flussi rami {} dalla postazione [skip ci]".format(spec, name),
                        settings)
            finally:
                self.value = None
            self._record(self.spec_flow_results, (folder, spec), error and "Repo {}: {}".format(name, error),
                         "Rami di {}: {}".format(name, done))
        return ""


def parse_utc(value):
    """Istante di un campo data del task (ISO, di norma UTC con Z) come datetime con fuso; None se vuoto o illeggibile."""
    if not isinstance(value, str) or not value.strip():
        return None
    text = value.strip()
    if text.endswith(("Z", "z")):
        text = text[:-1] + "+00:00"
    try:
        moment = datetime.datetime.fromisoformat(text)
    except ValueError:
        return None
    if moment.tzinfo is None:
        moment = moment.replace(tzinfo=datetime.timezone.utc)
    return moment


def local_text(moment, with_date):
    """`DD/MM HH:MM` (o solo `HH:MM`) in ora locale di questa macchina: la pagina non ha script, quindi niente ora del browser."""
    return moment.astimezone().strftime("%d/%m %H:%M" if with_date else "%H:%M")


def elapsed_text(claimed, now):
    """`da Xm` / `da Xh Ym` / `da <1m` dalla presa in carico; None se l'istante è nel futuro."""
    seconds = (now - claimed).total_seconds()
    if seconds < 0:
        return None
    minutes = int(seconds // 60)
    if minutes < 1:
        return "da <1m"
    hours, minutes = divmod(minutes, 60)
    return "da {}h {}m".format(hours, minutes) if hours else "da {}m".format(minutes)


def timing_bits(t, now=None, with_time_tag=True):
    """Frammenti HTML per un task in corso: presa in carico, tempo trascorso, stima e fine stimata (evidenziata se superata). Mai segnaposto sporchi."""
    now = now or datetime.datetime.now(datetime.timezone.utc)
    bits = []
    claimed_raw = t.get("claimed_at")
    claimed = parse_utc(claimed_raw)
    if claimed:
        if with_time_tag:
            bits.append('<span class="claim mono">preso <time datetime="{}">{}</time></span>'.format(
                e(claimed.isoformat()), e(local_text(claimed, True))))
        else:
            bits.append('<span class="claim mono">preso {}</span>'.format(e(local_text(claimed, True))))
        elapsed = elapsed_text(claimed, now)
        if elapsed:
            bits.append('<span class="claim mono">{}</span>'.format(e(elapsed)))
    elif isinstance(claimed_raw, str) and claimed_raw.strip():
        bits.append('<span class="claim mono">preso {}</span>'.format(e(claimed_raw.strip())))
    estimate = t.get("estimate")
    estimate = estimate.strip() if isinstance(estimate, str) else ""
    if estimate:
        bits.append('<span class="eta mono">stima {}</span>'.format(e(estimate)))
        end = parse_utc(t.get("estimated_end"))
        if end:
            late = end < now
            bits.append('<span class="{} mono">fine ~{}{}</span>'.format(
                "late" if late else "eta", e(local_text(end, end.astimezone().date() != now.astimezone().date())),
                " · superata" if late else ""))
    return bits


def done_order(ids, by_id):
    """Id dei task fatti dal più recente al più remoto: completed_at (poi claimed_at) decrescente, poi id decrescente; senza data in fondo."""
    def key(tid):
        t = by_id.get(tid) or {}
        moment = parse_utc(t.get("completed_at")) or parse_utc(t.get("claimed_at"))
        number = tuple(int(part) for part in re.findall(r"\d+", str(tid)))
        return (moment is not None, moment.timestamp() if moment else 0, number, str(tid))
    return sorted(ids, key=key, reverse=True)


DONE_VIEWS = [
    ("recent", "Più recenti"),
    ("alpha", "Alfabetica (ID)"),
    ("author", "Per autore"),
    ("duration", "Per tempistiche"),
]
NO_AUTHOR = "(senza autore)"


def query_value(query, name):
    """Primo valore del parametro nella query string (dict di parse_qs); stringa vuota se assente."""
    values = (query or {}).get(name) or [""]
    return values[0] if isinstance(values[0], str) else ""


def estimate_minutes(value):
    """Minuti di una stima come 20m, 1h, 1h30m o minuti interi; None se vuota o non valida."""
    if not isinstance(value, str):
        return None
    match = re.fullmatch(r"(?:(\d+)h)?(?:(\d+)m?)?", value.strip().lower())
    if not match or not (match.group(1) or match.group(2)):
        return None
    minutes = int(match.group(1) or 0) * 60 + int(match.group(2) or 0)
    return minutes if minutes > 0 else None


def minutes_text(minutes):
    """`12m` sotto l'ora, `1h 05m` da un'ora in su."""
    return "{}m".format(minutes) if minutes < 60 else "{}h {:02d}m".format(minutes // 60, minutes % 60)


def done_duration(t):
    """(minuti, effettiva?) di un task fatto: completed_at - claimed_at, altrimenti la stima; None se nessuna è disponibile."""
    start, end = parse_utc(t.get("claimed_at")), parse_utc(t.get("completed_at"))
    if start and end and end >= start:
        return int((end - start).total_seconds() // 60), True
    minutes = estimate_minutes(t.get("estimate"))
    return (minutes, False) if minutes else None


def done_author(t):
    owner = t.get("owner")
    return owner.strip() if isinstance(owner, str) and owner.strip() else NO_AUTHOR


def done_view_order(ids, by_id, view):
    """Ordine dei fatti per la vista scelta; ogni vista parte da done_order (più recenti prima) per gli spareggi."""
    recent = done_order(ids, by_id)
    if view == "alpha":
        return sorted(ids, key=lambda tid: (tuple(int(p) for p in re.findall(r"\d+", str(tid))), str(tid)))
    if view == "author":
        return sorted(recent, key=lambda tid: done_author(by_id.get(tid) or {}).lower())
    if view == "duration":
        def key(tid):
            found = done_duration(by_id.get(tid) or {})
            return (found is None, -found[0] if found else 0)
        return sorted(recent, key=key)
    return recent


ACTIVE_SECTIONS = ("in_corso", "in_revisione", "da_correggere")
HUB_REPO = "hub"
PORTAL_TABS = ("board", "specs", "repos", "done", "consumi", "team", "all")
REPO_COUNTS = [("in_corso", "in corso"), ("in_revisione", "in revisione"),
               ("lavorabili", "lavorabili"), ("bloccati", "bloccati")]


def parse_refresh(query, default_every):
    """Restituisce (secondi_o_None, valore_query_normalizzato) dal parametro ?refresh=."""
    raw = query_value(query, "refresh").strip().lower()
    if raw in ("off", "pause") or re.fullmatch(r"0+", raw):
        return None, "off"
    if re.fullmatch(r"[0-9]{1,4}", raw):
        seconds = int(raw)
        if 1 <= seconds <= 3600:
            return seconds, str(seconds)
    return int(default_every), ""


def build_query_url(query, refresh=None, known_repos=(), known_authors=(), has_done=False,
                    tab=None, valid_tabs=PORTAL_TABS):
    """URL relativo preservando solo i filtri validati (repo, done_sort, done_author, tab) e aggiornando refresh/tab."""
    q = query or {}
    params = []
    repo = query_value(q, "repo")
    if repo and (repo == HUB_REPO or repo in known_repos):
        params.append(("repo", repo))
    view = query_value(q, "done_sort")
    if has_done and view in dict(DONE_VIEWS) and view != "recent":
        params.append(("done_sort", view))
    for author in selected_authors(q, known_authors):
        params.append(("done_author", author))
    eff_refresh = parse_refresh(q, 1)[1] if refresh is None else refresh
    if eff_refresh:
        params.append(("refresh", eff_refresh))
    if tab is None:
        raw_tab = query_value(q, "tab")
        eff_tab = raw_tab if raw_tab in valid_tabs else ""
    else:
        eff_tab = tab if tab in valid_tabs else ""
    if eff_tab:
        params.append(("tab", eff_tab))
    return ("?" + urlencode(params)) if params else "/"


def done_url(view, authors, repo="", refresh="", tab=""):
    params = [(k, v) for k, v in (("repo", repo), ("done_sort", view if view != "recent" else ""),
                                  ("refresh", refresh), ("tab", tab)) if v]
    params.extend(("done_author", author) for author in authors)
    return "?" + urlencode(params) if params else "?"


def selected_authors(query, known_authors):
    """Una chiave GET ripetuta per autore; ignora i valori sconosciuti e i duplicati."""
    return tuple(dict.fromkeys(author for author in (query or {}).get("done_author", ())
                               if isinstance(author, str) and author in known_authors))


def repo_names(repos):
    """Nomi dei repo fratelli, nell'ordine dell'hub; ignora voci senza nome valido."""
    return [r["name"] for r in repos if isinstance(r, dict) and isinstance(r.get("name"), str) and r["name"]]


def selected_repo(query, names):
    """Valore di ?repo= se è `hub` o un repo fratello noto di questo progetto; altrimenti stringa vuota (Tutti)."""
    value = query_value(query, "repo")
    return value if value == HUB_REPO or value in names else ""


def repo_matches(t, repo):
    """Il task appartiene alla selezione? Senza selezione sì; `hub` sono i task senza campo repo."""
    if not repo:
        return True
    return not t.get("repo") if repo == HUB_REPO else t.get("repo") == repo


def repo_controls(repo, names, view, authors, refresh="", tab=""):
    """Barra di filtro per repo (link GET, nessuno script): conserva done_sort, done_author, refresh e tab nei link."""
    def pill(label, value):
        if value == repo:
            return '<span class="pill on" aria-current="true">{}</span>'.format(e(label))
        return '<a class="pill" href="{}">{}</a>'.format(e(done_url(view, authors, value, refresh, tab)), e(label))
    out = ['<div class="views small"><span class="muted">Repo</span>', pill("Tutti", ""), pill(HUB_REPO, HUB_REPO)]
    out.extend(pill(name, name) for name in names)
    out.append("</div>")
    return "".join(out)


def done_controls(view, selected, authors, repo="", refresh="", tab=""):
    """Le viste mantengono la selezione; i link degli autori aggiungono o tolgono un solo nome."""
    def active(label):
        return '<span class="pill on" aria-current="true">{}</span>'.format(e(label))

    def link(label, view_, authors_):
        return '<a class="pill" href="{}">{}</a>'.format(e(done_url(view_, authors_, repo, refresh, tab)), e(label))

    out = ['<div class="views small"><span class="muted">Vista</span>']
    out.extend(active(label) if key == view else link(label, key, selected) for key, label in DONE_VIEWS)
    out.append('</div><div class="views small"><span class="muted">Autore</span>')
    out.append(link("Tutti", view, ()) if selected else active("Tutti"))
    for author in authors:
        if author in selected:
            remaining = tuple(a for a in selected if a != author)
            out.append('<a class="author-toggle" href="{}" aria-label="{}">{}</a>'.format(
                e(done_url(view, remaining, repo, refresh, tab)), e("Deseleziona " + author), active(author)))
        else:
            out.append(link(author, view, selected + (author,)))
    out.append("</div>")
    return "".join(out)


_PROVIDER_PREFIXES = (
    "github-copilot-", "anthropic-", "openai-", "google-", "vertex-", "bedrock-",
    "openrouter-", "azure-", "copilot-",
)
_GENERIC_AGENT_SLUGS = {"worker", "reviewer", "orchestrator", "agent", "human", "dev"}


def task_tokens(t):
    """Restituisce i token consumati come intero >= 0, oppure None se assenti o non validi."""
    if not isinstance(t, dict):
        return None
    val = t.get("tokens")
    if isinstance(val, bool) or val is None:
        return None
    if isinstance(val, int):
        return val if val >= 0 else None
    if isinstance(val, str) and re.fullmatch(r"[0-9]+", val.strip()):
        return int(val.strip())
    return None


def format_tokens(n):
    """Formatta un conteggio di token in forma compatta (es. 124500 -> 124.5k tok, 1420000 -> 1.42M tok)."""
    if isinstance(n, bool) or n is None:
        return ""
    if isinstance(n, str) and re.fullmatch(r"[0-9]+", n.strip()):
        n = int(n.strip())
    if not isinstance(n, int) or n < 0:
        return ""
    if n >= 1_000_000:
        txt = "{:.2f}".format(n / 1_000_000).rstrip("0").rstrip(".")
        return "{}M tok".format(txt)
    if n >= 1_000:
        txt = "{:.1f}".format(n / 1_000).rstrip("0").rstrip(".")
        return "{}k tok".format(txt)
    return "{} tok".format(n)


def task_model_info(t):
    """Restituisce (nome_modello, stimato_da_owner). Esplicito da t['model'] o estratto da owner (<user>/<slug>@host)."""
    if not isinstance(t, dict):
        return "", False
    explicit = t.get("model")
    if isinstance(explicit, str) and explicit.strip():
        return explicit.strip(), False
    owner = t.get("owner")
    if isinstance(owner, str) and "/" in owner:
        slug = owner.split("/", 1)[1].split("@", 1)[0].strip()
        if slug:
            lower = slug.lower()
            for pref in _PROVIDER_PREFIXES:
                if lower.startswith(pref) and len(slug) > len(pref):
                    slug = slug[len(pref):]
                    break
            if slug and slug.lower() not in _GENERIC_AGENT_SLUGS:
                return slug, True
    return "", False


def task_model_name(t):
    """Nome del modello usato per il task (esplicito o estratto dallo slug in owner)."""
    return task_model_info(t)[0]


def format_tokens_exact(n):
    """Formatta i token con separatore migliaia (es. 4.000) oppure 'n/d' se assenti."""
    if n is None:
        return "n/d"
    return "{:,}".format(int(n)).replace(",", ".")


def format_credits(v):
    """Formatta gli AI credits in stile italiano (es. 1.821,50) oppure 'n/d'."""
    if v is None:
        return "n/d"
    return "{:,.2f}".format(float(v)).replace(",", "_").replace(".", ",").replace("_", ".")


def format_cost_usd(v):
    """Formatta il costo stimato in USD (es. $18,22) oppure 'n/d'."""
    if v is None:
        return "n/d"
    return "${:,.2f}".format(float(v)).replace(",", "_").replace(".", ",").replace("_", ".")


def _normalize_person(owner):
    """Estrae la persona normalizzata (case-insensitive) da owner (<persona>[/<agente>][@<macchina>])."""
    raw = (owner or "").strip()
    if not raw:
        return "n/d", "n/d"
    base = raw.split("/", 1)[0].split("@", 1)[0].strip()
    if not base:
        return "n/d", "n/d"
    key = base.lower()
    disp = base[0].upper() + base[1:] if base.islower() else base
    return key, disp


def _normalize_agent_key(owner):
    """Chiave normalizzata (case-insensitive, macOS/macos -> mac) per aggregare identità agente/macchina."""
    raw = (owner or "").strip()
    if not raw:
        return "n/d", "n/d"
    if "@" in raw:
        left, host = raw.rsplit("@", 1)
        host_norm = host.strip().lower()
        if host_norm == "macos":
            host_norm = "mac"
        key = "{}@{}".format(left.strip().lower(), host_norm)
        disp = "{}@{}".format(left.strip(), host_norm if host.strip().lower() == "macos" else host.strip())
        return key, disp
    return raw.lower(), raw


def render_consumption_panel(tasks, specs_list, repo_filter="", credit_usd_rate=None):
    """Tab Consumi: riepilogo per modello, persona e agente/macchina + vista gerarchica Spec -> singoli Task."""
    filtered = [
        t for t in tasks
        if (not repo_filter or repo_matches(t, repo_filter))
        and (t.get("section") == "fatti"
             or (isinstance(t.get("tokens"), int) and t.get("tokens") > 0)
             or (isinstance(t.get("credits"), (int, float)) and t.get("credits") > 0))
    ]
    if not filtered:
        return '<div class="card"><div class="empty-note">Nessun consumo registrato sui task.</div></div>'

    spec_titles = {s.get("id"): s.get("title") or "" for s in (specs_list or [])}
    rate = float(credit_usd_rate) if isinstance(credit_usd_rate, (int, float)) and credit_usd_rate > 0 else 0.01
    total_tok = 0
    total_cache = 0
    total_credits = 0.0
    total_cost = 0.0
    total_failed_runs = 0
    measured_tasks = 0
    credits_measured_tasks = 0
    credit_sources = set()
    by_model = {}
    by_person = {}
    by_agent = {}
    by_spec = {}

    for t in filtered:
        sid = t.get("spec") or "Senza spec"
        by_spec.setdefault(sid, []).append(t)
        tok = t.get("tokens")
        tok_int = tok if isinstance(tok, int) and tok > 0 else None
        ctok = t.get("cache_tokens")
        ctok_int = ctok if isinstance(ctok, int) and ctok > 0 else 0
        cred = t.get("credits")
        cred_f = float(cred) if isinstance(cred, (int, float)) and cred > 0 else 0.0
        cost = t.get("cost_usd")
        cost_f = float(cost) if isinstance(cost, (int, float)) and cost > 0 else 0.0
        if tok_int is not None or cred_f > 0:
            if tok_int is not None:
                total_tok += tok_int
            measured_tasks += 1
        if cred_f > 0 or cost_f > 0:
            credits_measured_tasks += 1
            credit_sources.add((t.get("credit_source") or "estimated").strip() or "estimated")
        total_cache += ctok_int
        total_credits += cred_f
        total_cost += cost_f

        ubd = t.get("usage_breakdown") if isinstance(t.get("usage_breakdown"), list) else []
        task_models_seen = set()
        if ubd:
            for item in ubd:
                if not isinstance(item, dict):
                    continue
                m_key = (item.get("model") or "").strip() or "n/d"
                m_acc = by_model.setdefault(m_key, [0, set(), 0.0, 0.0, 0])
                m_tok = item.get("tokens") if isinstance(item.get("tokens"), int) and item.get("tokens") > 0 else 0
                m_cred = float(item.get("credits")) if isinstance(item.get("credits"), (int, float)) and item.get("credits") > 0 else 0.0
                m_cost = float(item.get("cost_usd")) if isinstance(item.get("cost_usd"), (int, float)) and item.get("cost_usd") > 0 else 0.0
                m_fail = item.get("failed_runs") if isinstance(item.get("failed_runs"), int) and item.get("failed_runs") > 0 else 0
                m_acc[0] += m_tok
                m_acc[1].add(t.get("id") or "")
                m_acc[2] += m_cred
                m_acc[3] += m_cost
                m_acc[4] += m_fail
                total_failed_runs += m_fail
                if m_key != "n/d":
                    task_models_seen.add(m_key)
        else:
            model_name, _inferred = task_model_info(t)
            m_key = model_name or "n/d"
            m_acc = by_model.setdefault(m_key, [0, set(), 0.0, 0.0, 0])
            if tok_int is not None:
                m_acc[0] += tok_int
            m_acc[1].add(t.get("id") or "")
            m_acc[2] += cred_f
            m_acc[3] += cost_f
            if model_name:
                task_models_seen.add(model_name)

        p_key, p_disp = _normalize_person(t.get("owner"))
        p_acc = by_person.setdefault(p_key, [p_disp, 0, 0, set(), 0.0, 0.0])
        if tok_int is not None:
            p_acc[1] += tok_int
        p_acc[2] += 1
        p_acc[3].update(task_models_seen)
        p_acc[4] += cred_f
        p_acc[5] += cost_f

        a_key, a_disp = _normalize_agent_key(t.get("owner"))
        a_acc = by_agent.setdefault(a_key, [a_disp, 0, 0, set(), 0.0, 0.0])
        if tok_int is not None:
            a_acc[1] += tok_int
        a_acc[2] += 1
        a_acc[3].update(task_models_seen)
        a_acc[4] += cred_f
        a_acc[5] += cost_f

    missing_credits_tasks = len(filtered) - credits_measured_tasks
    is_provider_source = (credit_sources == {"provider"})
    cred_label = "AI credits (provider)" if is_provider_source else "AI credits (stima)"
    cred_title = (
        "AI credits misurati direttamente dal provider"
        if is_provider_source else
        "Stima derivata dal costo API (1 cr = {}, configurabile con CREDIT_USD in .taskflow) — può differire dal saldo Pi/Copilot".format(
            format_cost_usd(rate))
    )

    out = ['<div class="card"><details class="consumption-summary" data-persist-key="consumption-summary">']
    out.append('<summary><span class="small muted" style="text-transform:uppercase;letter-spacing:.06em">'
               'Riepilogo consumi</span>'
               '<span class="pill mono" title="Token netti (input + output + cacheWrite)">Token netti: <b>{}</b></span>'
               '<span class="pill mono" title="Agenti / macchine con consumi">Agenti: <b>{}</b></span></summary>'.format(
                   e(format_tokens_exact(total_tok) if measured_tasks else "n/d"), len(by_agent)))
    credits_pill = ('<span class="pill mono" title="{}">{}: <b>{}</b></span>'.format(
        e(cred_title), e(cred_label), e(format_credits(total_credits))) if total_credits > 0 else "")
    cost_pill = ('<span class="pill mono" title="Costo equivalente stimato a listino API">Costo API stimato: <b>{}</b></span>'.format(
        e(format_cost_usd(total_cost))) if total_cost > 0 else "")
    cache_pill = ('<span class="pill mono muted" title="Token riletti dalla prompt cache (cacheRead)">Cache letta: <b>{}</b></span>'.format(
        e(format_tokens_exact(total_cache))) if total_cache > 0 else "")
    missing_pill = ('<span class="pill mono muted" title="Task senza dati di costo/crediti (es. storici pre-0.7.5 o senza log sessione): non sommati come 0">'
                    'Senza stima crediti: <b>{}</b></span>'.format(missing_credits_tasks) if missing_credits_tasks > 0 else "")
    retry_pill = ('<span class="pill mono" style="border-color:rgba(245,158,11,.45);color:#FCD34D" '
                  'title="Run subagenti falliti o in timeout comunque inclusi nei totali">Retry/timeout: <b>{}</b></span>'.format(
                      total_failed_runs) if total_failed_runs > 0 else "")
    out.append('<div style="display:flex;flex-wrap:wrap;gap:12px;align-items:center;margin-bottom:10px">'
               '{}{}'
               '<span class="pill mono" title="Token netti (input + output + cacheWrite)">Token netti totali: <b>{}</b></span>{}{}{}'
               '<span class="pill mono">Task misurati: <b>{}</b> / {}</span>'
               '<span class="pill mono">Spec: <b>{}</b></span></div>'.format(
                   credits_pill, cost_pill,
                   e(format_tokens_exact(total_tok) if measured_tasks else "n/d"),
                   cache_pill, retry_pill, missing_pill, measured_tasks, len(filtered), len(by_spec)))

    model_pills = []
    for m_key, (m_tok, m_tids, m_cred, m_cost, m_fail) in sorted(
            by_model.items(), key=lambda kv: (-kv[1][2], -kv[1][0], -len(kv[1][1]), kv[0])):
        tok_txt = format_tokens_exact(m_tok) if m_tok > 0 else "n/d"
        extra_c = (" · {} cr ({})".format(format_credits(m_cred), format_cost_usd(m_cost)) if m_cred > 0 else "")
        fail_h = (" · {} retry".format(m_fail) if m_fail > 0 else "")
        model_pills.append('<span class="pill mono">{} · <b>{}</b>{}{} ({} task)</span>'.format(
            e(m_key), e(tok_txt), e(extra_c), e(fail_h), len(m_tids)))
    out.append('<div class="small" style="margin-bottom:8px"><span class="muted">Per modello:</span> {}</div>'.format(
        " ".join(model_pills)))

    person_pills = []
    for _pk, (p_disp, p_tok, p_cnt, p_models, p_cred, p_cost) in sorted(
            by_person.items(), key=lambda kv: (-kv[1][4], -kv[1][1], -kv[1][2], kv[0])):
        tok_txt = format_tokens_exact(p_tok) if p_tok > 0 else "n/d"
        extra_c = (" · {} cr ({})".format(format_credits(p_cred), format_cost_usd(p_cost)) if p_cred > 0 else "")
        person_pills.append('<span class="pill mono" title="Totale persona aggregato case-insensitive">{} · <b>{}</b>{} ({} task)</span>'.format(
            e(p_disp), e(tok_txt), e(extra_c), p_cnt))
    out.append('<div class="small" style="margin-bottom:8px"><span class="muted">Per persona:</span> {}</div>'.format(
        " ".join(person_pills)))

    agent_pills = []
    for _ak, (a_disp, a_tok, a_cnt, a_models, a_cred, a_cost) in sorted(
            by_agent.items(), key=lambda kv: (-kv[1][4], -kv[1][1], -kv[1][2], kv[0])):
        tok_txt = format_tokens_exact(a_tok) if a_tok > 0 else "n/d"
        extra_c = (" · {} cr ({})".format(format_credits(a_cred), format_cost_usd(a_cost)) if a_cred > 0 else "")
        m_hint = (" · " + ", ".join(sorted(a_models))) if a_models else ""
        agent_pills.append('<span class="pill mono" title="Agente / macchina">{} · <b>{}</b>{} ({} task{})</span>'.format(
            e(a_disp), e(tok_txt), e(extra_c), a_cnt, e(m_hint)))
    out.append('<div class="small"><span class="muted">Per agente / macchina:</span> {}</div>'.format(
        " ".join(agent_pills)))
    out.append('</details></div>')

    def spec_sort_key(item):
        sid, tlist = item
        s_cred = sum(float(t["credits"]) for t in tlist if isinstance(t.get("credits"), (int, float)) and t["credits"] > 0)
        s_tok = sum(t["tokens"] for t in tlist if isinstance(t.get("tokens"), int) and t["tokens"] > 0)
        m = re.search(r"(\d+)", sid)
        s_num = int(m.group(1)) if m else -1
        return (0 if (s_cred > 0 or s_tok > 0) else 1, -s_cred, -s_tok, -s_num, sid)

    for sid, tlist in sorted(by_spec.items(), key=spec_sort_key):
        s_tok = sum(t["tokens"] for t in tlist if isinstance(t.get("tokens"), int) and t["tokens"] > 0)
        s_cache = sum(t["cache_tokens"] for t in tlist if isinstance(t.get("cache_tokens"), int) and t["cache_tokens"] > 0)
        s_cred = sum(float(t["credits"]) for t in tlist if isinstance(t.get("credits"), (int, float)) and t["credits"] > 0)
        s_cost = sum(float(t["cost_usd"]) for t in tlist if isinstance(t.get("cost_usd"), (int, float)) and t["cost_usd"] > 0)
        s_measured = sum(1 for t in tlist if (isinstance(t.get("tokens"), int) and t["tokens"] > 0)
                         or (isinstance(t.get("credits"), (int, float)) and t["credits"] > 0))
        s_title = spec_titles.get(sid, "")
        s_models = {}
        for t in tlist:
            ubd = t.get("usage_breakdown") if isinstance(t.get("usage_breakdown"), list) else []
            if ubd:
                for item in ubd:
                    if not isinstance(item, dict):
                        continue
                    mn = (item.get("model") or "").strip()
                    if mn and mn != "n/d":
                        s_models[mn] = s_models.get(mn, 0) + (
                            item["tokens"] if isinstance(item.get("tokens"), int) and item["tokens"] > 0 else 0)
            else:
                mn, _ = task_model_info(t)
                if mn:
                    s_models[mn] = s_models.get(mn, 0) + (
                        t["tokens"] if isinstance(t.get("tokens"), int) and t["tokens"] > 0 else 0)
        open_attr = " open" if (s_cred > 0 or s_tok > 0) else ""
        cred_badge = ('<span class="pill mono" title="{}"><b>{}</b> AI credits ({})</span>'.format(
            e(cred_title), e(format_credits(s_cred)), e(format_cost_usd(s_cost))) if s_cred > 0 else "")
        tok_badge = '<span class="pill mono"><b>{}</b> token netti</span>'.format(
            e(format_tokens_exact(s_tok))) if s_tok > 0 else ('' if s_cred > 0 else '<span class="pill mono muted">n/d</span>')
        cache_badge = ('<span class="pill mono muted" title="Prompt cache letta (cacheRead)">cache {}</span>'.format(
            e(format_tokens_exact(s_cache))) if s_cache > 0 else "")
        out.append('<section class="card"><details{}>'.format(open_attr))
        out.append('<summary style="display:flex;justify-content:space-between;align-items:center;gap:10px;cursor:pointer">'
                   '<span><b class="mono">{}</b> {}</span>'
                   '<span class="small" style="display:flex;gap:6px;align-items:center;flex-wrap:wrap">{}{}{}'
                   '<span class="pill mono muted">{}/{} misurati</span></span></summary>'.format(
                       e(sid), e(s_title), cred_badge, tok_badge, cache_badge, s_measured, len(tlist)))
        if s_models:
            sm_pills = " ".join(
                '<span class="pill mono">{} ({})</span>'.format(
                    e(m), e(format_tokens_exact(v) if v > 0 else "n/d"))
                for m, v in sorted(s_models.items(), key=lambda kv: (-kv[1], kv[0]))
            )
            out.append('<div class="small muted" style="margin:8px 0 6px">Modelli nella spec: {}</div>'.format(sm_pills))

        for t in sorted(tlist, key=lambda x: (-(float(x["credits"]) if isinstance(x.get("credits"), (int, float)) else -1.0),
                                              -(x["tokens"] if isinstance(x.get("tokens"), int) else -1), x.get("id") or "")):
            tok = t.get("tokens") if isinstance(t.get("tokens"), int) and t["tokens"] > 0 else None
            ctok = t.get("cache_tokens") if isinstance(t.get("cache_tokens"), int) and t["cache_tokens"] > 0 else None
            tcred = float(t["credits"]) if isinstance(t.get("credits"), (int, float)) and t["credits"] > 0 else None
            tcost = float(t["cost_usd"]) if isinstance(t.get("cost_usd"), (int, float)) and t["cost_usd"] > 0 else None
            if tcred is not None and s_cred > 0:
                pct = int(round((tcred / s_cred) * 100))
            elif tok is not None and s_tok > 0:
                pct = int(round((tok / s_tok) * 100))
            else:
                pct = 0
            mn, _ = task_model_info(t)
            rm = (t.get("review_model") or "").strip()
            owner = (t.get("owner") or "").strip() or "n/d"
            reviewer = (t.get("reviewer") or "").strip()
            meta_bits = ['<span class="pill mono" title="Agente / macchina">{}</span>'.format(e(owner))]
            ubd = t.get("usage_breakdown") if isinstance(t.get("usage_breakdown"), list) else []
            if ubd:
                t_failed = 0
                for item in ubd:
                    if not isinstance(item, dict):
                        continue
                    irole = (item.get("role") or "worker").strip()
                    imod = (item.get("model") or "n/d").strip()
                    itok = item.get("tokens") if isinstance(item.get("tokens"), int) else 0
                    icost = float(item.get("cost_usd")) if isinstance(item.get("cost_usd"), (int, float)) else 0.0
                    ifail = item.get("failed_runs") if isinstance(item.get("failed_runs"), int) else 0
                    t_failed += ifail
                    role_lbl = "rev" if irole == "review" else irole
                    cost_h = (" · {}".format(format_cost_usd(icost)) if icost > 0 else "")
                    meta_bits.append('<span class="pill mono" title="Dettaglio ruolo e modello">{} {} · {}{}</span>'.format(
                        e(role_lbl), e(imod), e(format_tokens_exact(itok)), e(cost_h)))
                if t_failed > 0:
                    meta_bits.append('<span class="pill mono" style="border-color:rgba(245,158,11,.45);color:#FCD34D" '
                                     'title="Tentativi falliti o in timeout inclusi nel totale">{} retry/timeout</span>'.format(t_failed))
            else:
                if mn:
                    meta_bits.append('<span class="pill mono" title="Modello worker">modello {}</span>'.format(e(mn)))
                if rm and rm != mn:
                    meta_bits.append('<span class="pill mono" title="Modello revisore">rev {}</span>'.format(e(rm)))
            if reviewer:
                meta_bits.append('<span class="pill mono muted" title="Revisore">revisore {}</span>'.format(e(reviewer)))
            if t.get("repo"):
                meta_bits.append('<span class="pill mono">repo {}</span>'.format(e(t["repo"])))
            bar = ""
            if pct > 0:
                bar = ('<span style="display:inline-block;width:64px;height:6px;background:rgba(255,255,255,.08);'
                       'border-radius:3px;overflow:hidden;vertical-align:middle;margin-right:6px">'
                       '<span style="display:block;width:{}%;height:100%;background:var(--accent-hi)"></span></span>'
                       '<span class="small muted mono" style="margin-right:6px">{}%</span>').format(pct, pct)
            if tcred is not None:
                cred_part = '<b>{} cr</b> <span class="small muted">({})</span> · '.format(
                    e(format_credits(tcred)), e(format_cost_usd(tcost)))
            elif tok is not None:
                cred_part = '<span class="small muted" title="Stima crediti/costo non disponibile per questo task">crediti n/d</span> · '
            else:
                cred_part = ""
            cache_hint = (' <span class="small muted" title="Prompt cache letta">(cache {})</span>'.format(
                e(format_tokens_exact(ctok))) if ctok else "")
            out.append('<div class="row" style="align-items:center">'
                       '<div><span class="mono">{}</span> {}'
                       '<div class="small muted" style="margin-top:4px;display:flex;gap:6px;flex-wrap:wrap">{}</div></div>'
                       '<div class="mono" style="white-space:nowrap">{}{}<b>{}</b>{}</div></div>'.format(
                           e(t.get("id")), e(t.get("title")), "".join(meta_bits),
                           bar, cred_part, e(format_tokens_exact(tok)), cache_hint))
        out.append('</details></section>')
    return "".join(out)


def render_done_metrics(done_tasks):
    """Barra riepilogativa compatta di token totali e modelli usati sui task completati visibili."""
    total_tok = 0
    has_any_tok = False
    by_model = {}
    for t in done_tasks:
        tok = task_tokens(t)
        if tok is not None:
            total_tok += tok
            has_any_tok = True
        mname, inferred = task_model_info(t)
        if mname:
            info = by_model.setdefault(mname, {"count": 0, "tokens": 0, "has_tok": False, "all_inferred": True})
            info["count"] += 1
            if not inferred:
                info["all_inferred"] = False
            if tok is not None:
                info["tokens"] += tok
                info["has_tok"] = True
    tok_text = format_tokens(total_tok) if has_any_tok else "n/d"
    out = ['<div class="metrics-summary small" aria-label="Riepilogo modelli e token">'
           '<div class="metrics-group"><span class="muted">Token totali</span>'
           '<span class="pill mono tok-pill metrics-val">{}</span></div>'.format(e(tok_text))]
    out.append('<div class="metrics-group"><span class="muted">Modelli usati</span>')
    if by_model:
        ordered = sorted(by_model.items(), key=lambda kv: (-kv[1]["count"], -kv[1]["tokens"], kv[0].lower(), kv[0]))
        for mname, info in ordered:
            label_parts = ["~{}".format(mname) if info["all_inferred"] else mname,
                           "{} task".format(info["count"])]
            if info["has_tok"]:
                label_parts.append(format_tokens(info["tokens"]))
            title = "Modello stimato da owner" if info["all_inferred"] else "Modello registrato"
            out.append('<span class="pill mono model-pill" title="{}">{}</span>'.format(
                e(title), e(" · ".join(label_parts))))
    else:
        out.append('<span class="muted">n/d</span>')
    out.append('</div></div>')
    return "".join(out)


def done_task_line(t, view, external_id_url=""):
    line = task_line(t, external_id_url=external_id_url)
    suffix = []
    mname, inferred = task_model_info(t)
    if mname:
        mtitle = "Modello (stimato da owner)" if inferred else "Modello"
        mlabel = ("~" + mname) if inferred else mname
        suffix.append('<span class="pill mono model-pill" title="{}">{}</span>'.format(e(mtitle), e(mlabel)))
    rev = t.get("review_model")
    if isinstance(rev, str) and rev.strip() and rev.strip() != mname:
        suffix.append('<span class="pill mono review-model-pill" title="Modello revisione">review: {}</span>'.format(
            e(rev.strip())))
    tok = task_tokens(t)
    if tok is not None:
        suffix.append('<span class="pill mono tok-pill" title="Token consumati">{}</span>'.format(
            e(format_tokens(tok))))
    found = done_duration(t)
    if view == "duration" and found:
        minutes, actual = found
        suffix.append('<span class="eta mono">{} {}</span>'.format(
            "durata" if actual else "stima", e(minutes_text(minutes))))
    if suffix:
        line = line[:-len("</div></div>")] + ' · ' + ' '.join(suffix) + '</div></div>'
    return line


def external_id_href(ext_id, url_template):
    """Restituisce un URL http(s) sicuro da url_template ed ext_id, o stringa vuota se non valido."""
    if not isinstance(ext_id, str) or not isinstance(url_template, str):
        return ""
    ext_id = ext_id.strip()
    tpl = url_template.strip()
    if not ext_id or not tpl or re.search(r"[\x00-\x1f\x7f\s]", tpl):
        return ""
    if not tpl.lower().startswith(("http://", "https://")):
        return ""
    try:
        tpl_parsed = urlsplit(tpl)
    except ValueError:
        return ""
    if tpl_parsed.scheme.lower() not in ("http", "https") or not tpl_parsed.netloc or "{id}" in tpl_parsed.netloc:
        return ""
    encoded = quote(ext_id, safe="")
    candidate = tpl.replace("{id}", encoded) if "{id}" in tpl else tpl + encoded
    try:
        parsed = urlsplit(candidate)
    except ValueError:
        return ""
    if parsed.scheme.lower() not in ("http", "https") or not parsed.netloc:
        return ""
    return candidate


def external_id_pill(ext_id, url_template=""):
    """Pillola/badge per external_id: link sicuro se external_id_url è http(s), altrimenti span."""
    if not isinstance(ext_id, str) or not ext_id.strip():
        return ""
    label = ext_id.strip()
    href = external_id_href(label, url_template)
    if href:
        return ('<a href="{}" target="_blank" rel="noopener noreferrer" class="pill ext-id mono" '
                'title="Ticket esterno {}">{}</a>').format(e(href), e(label), e(label))
    return '<span class="pill ext-id mono" title="Ticket esterno {}">{}</span>'.format(e(label), e(label))


def skill_pills(skills):
    return ["<span class=\"pill mono\">skill {}</span>".format(e(s)) for s in (skills or []) if s]


def render_team(team):
    team = team if isinstance(team, dict) else {}
    members = team.get("members") or []
    if not team.get("present"):
        return ('<details open class="card"><summary><strong>Agenti e squadra</strong> '
                '<span class="muted small">· nessun team.tsv</span></summary>'
                '<div class="muted">Nessun team.tsv configurato.</div></details>')
    if team.get("confirmed"):
        state = "confermata" + (" da {}".format(team["confirmed_by"]) if team.get("confirmed_by") else "")
    else:
        state = "in bozza"
    head = "preset {} · {}".format(team["preset"], state) if team.get("preset") else state
    out = ['<details open class="card"><summary><strong>Agenti e squadra</strong> '
           '<span class="muted small">· {} · {} membri</span></summary>'.format(e(head), len(members))]
    if not members:
        out.append('<div class="muted">Nessun membro.</div>')
    for m in members:
        who = " · ".join(e(x) for x in (m.get("role"), m.get("person_machine")) if x and x != "-")
        out.append('<div class="row" style="display:block"><div style="display:flex;flex-wrap:wrap;'
                   'justify-content:space-between;gap:4px 16px"><span class="mono">{}</span>'
                   '<span class="muted small">{}</span></div>'.format(e(m.get("member")), who))
        bits = []
        if m.get("profile") and m["profile"] != "-":
            bits.append('<span class="pill mono">profilo {}</span>'.format(e(m["profile"])))
        bits.append('<span class="pill mono">{}/{}</span>'.format(e(m.get("client") or "-"), e(m.get("model") or "-")))
        for lvl in m.get("levels") or []:
            bits.append('<span class="pill mono">livello {}</span>'.format(e(lvl)))
        for cap in m.get("capabilities") or []:
            bits.append('<span class="pill mono">cap {}</span>'.format(e(cap)))
        bits.extend(skill_pills(m.get("skills")))
        out.append('<div class="views small" style="margin:6px 0 0">{}</div></div>'.format("".join(bits)))
    out.append("</details>")
    return "".join(out)


def branch_flow(t):
    """`base → merge1, merge2` dai rami risolti di un task o di un gruppo; vuoto se non noti."""
    base, merge = t.get("base_branch") or "", [b for b in t.get("merge_into") or [] if isinstance(b, str)]
    if not base and not merge:
        return ""
    return "{} → {}".format(base or "?", ", ".join(merge) or "?")


def backport_pill(branches):
    return '<span class="pill backport mono">backport mancante {}</span>'.format(e(", ".join(branches)))


def pending_backports(t):
    value = t.get("backport_pending")
    return [b for b in value if isinstance(b, str) and b] if isinstance(value, list) else []


def task_line(t, now=None, external_id_url=""):
    ext_pill = external_id_pill(t.get("external_id"), external_id_url)
    bits = ['<div class="row"><div><span class="mono">{}</span> {}{}</div><div class="small muted">'.format(
        e(t.get("id")), e(t.get("title")), (" " + ext_pill) if ext_pill else "")]
    extra = []
    if t.get("repo"):
        extra.append('<span class="pill mono">repo {}</span>'.format(e(t["repo"])))
    if t.get("owner"):
        extra.append('<span class="pill mono">{}</span>'.format(e(t["owner"])))
    # Il flusso dei rami si vede per i task dei repo fratelli e quando integra altrove che nella sua base.
    if branch_flow(t) and (t.get("repo") or t.get("merge_into") != [t.get("base_branch")]):
        extra.append('<span class="pill mono" title="Rami base → merge">{}</span>'.format(e(branch_flow(t))))
    if pending_backports(t):
        extra.append(backport_pill(pending_backports(t)))
    extra.extend(skill_pills(t.get("skills")))
    if t.get("branch") and t.get("section") in ("in_corso", "in_revisione", "da_correggere"):
        head = t.get("branch_head") or {}
        state = "pubblicato" if head.get("published") else "non pubblicato"
        extra.append('<span class="mono">{}</span> · {}{}'.format(
            e(t["branch"]), state, (" · " + e(head.get("time"))) if head.get("time") else ""))
    if t.get("section") == "in_corso":
        extra.extend(timing_bits(t, now))
    for pr in t.get("prs", []):
        extra.append("{} #{} {} · CI {}".format(
            e("MR" if pr.get("provider") == "gitlab" else "PR"),
            e(pr.get("number")), e(pr.get("state")), e(pr.get("ci"))))
    integration = t.get("integration") or {}
    if t.get("section") == "in_integrazione" and integration:
        extra.append("PR {}{}".format(e(integration.get("pr_url") or "da aprire a mano"),
                                      " · unita, manca task.sh sync" if integration.get("merged") else ""))
    for agent in t.get("herdr_agents", []):
        extra.append("Herdr locale · {} {}".format(e(agent.get("agent")), e(agent.get("state"))))
    if t.get("review_round"):
        extra.append("giro {}".format(e(t["review_round"])))
    reason = t.get("review_changes_reason")
    q_blocking = int(t.get("quality_blocking") or 0)
    q_advisory = int(t.get("quality_advisory") or 0)
    if reason == "qualita":
        extra.append('<span class="pill" style="border-color:rgba(251,191,36,.45);color:#FDE68A" '
                     'title="Modifiche richieste dal gate di qualità del codice">changes · qualità ({})</span>'.format(
                         q_blocking or 1))
    elif reason == "funzionale":
        extra.append('<span class="pill" style="border-color:rgba(248,113,113,.45);color:#FCA5A5" '
                     'title="Modifiche richieste per criterio funzionale fallito o non verificabile">changes · funzionale</span>')
    elif reason == "funzionale+qualita":
        extra.append('<span class="pill" style="border-color:rgba(248,113,113,.45);color:#FCA5A5" '
                     'title="Modifiche richieste per criterio funzionale e gate di qualità">changes · funzionale + qualità ({})</span>'.format(
                         q_blocking or 1))
    if q_advisory > 0:
        extra.append('<span class="pill" title="Rilievi qualità non bloccanti">advisory ({})</span>'.format(q_advisory))
    if t.get("blocked_by"):
        extra.append("aspetta {}".format(e(", ".join(t["blocked_by"]))))
    bits.append(" · ".join(extra) if extra else e(t.get("spec")))
    bits.append("</div></div>")
    return "".join(bits)


GRAPH_STATES = [
    ("fatti", "done", "#4ADE80"),
    ("in_corso", "in corso", "#60A5FA"),
    ("in_revisione", "in revisione", "#C084FC"),
    ("lavorabili", "lavorabili", "#22D3EE"),
    ("bloccati", "bloccati", "#6B7280"),
    ("in_integrazione", "in integrazione", "#A78BFA"),
    ("da_correggere", "da correggere", "#FBBF24"),
    ("parcheggiati", "parcheggiati", "#4B5563"),
]
GRAPH_CORE_STATES = 5  # i primi cinque stati sono sempre in legenda, gli altri solo se presenti
GRAPH_OTHER_STATE = ("altro", "stato non previsto", "#F87171")
GRAPH_EDGE_COLOR, GRAPH_CROSS_COLOR = "#9AA3B2", "#F59E0B"
GRAPH_OPEN_MAX = 40
GRAPH_NODE_W, GRAPH_NODE_H, GRAPH_COL_GAP, GRAPH_ROW_GAP, GRAPH_PAD = 156, 44, 64, 14, 16
GRAPH_FONT = "JetBrains Mono, ui-monospace, Menlo, monospace"


def graph_id_key(tid):
    """Ordine naturale degli id (T-2-10 dopo T-2-9) per un layout deterministico."""
    return tuple(int(part) for part in re.findall(r"\d+", tid)), tid


def graph_state(t):
    section = t.get("section")
    return next((s for s in GRAPH_STATES if s[0] == section), GRAPH_OTHER_STATE)


def graph_clip(text, size):
    return text if len(text) <= size else text[:size - 1] + "…"


def task_deps(t, tid):
    """Dipendenze dichiarate (depends_on) del task, senza vuoti, duplicati o il task stesso."""
    raw = t.get("depends_on") or []
    if isinstance(raw, str):
        raw = re.split(r"[\s,]+", raw)
    deps = []
    for dep in raw if isinstance(raw, list) else []:
        dep = dep.strip() if isinstance(dep, str) else ""
        if dep and dep != tid and dep not in deps:
            deps.append(dep)
    return deps


def graph_selection(tasks, specs, multi_repo, repo=""):
    """(task per id, nodi, archi dipendenza->task, dipendenze verso id mancanti) del grafo.

    Nodi: i task con un arco depends_on e, nei progetti multi-repo, i task con un repo; esclusi i task
    delle spec done/parked, salvo che siano dipendenza diretta di un task incluso. Con ?repo= restano
    i task del repo scelto più dipendenze e dipendenti diretti degli altri repo (i collegamenti cross-repo).
    """
    by_id = {t["id"]: t for t in tasks if isinstance(t, dict) and isinstance(t.get("id"), str) and t["id"]}
    closed = {s.get("id") for s in specs if isinstance(s, dict) and s.get("id")
              and s.get("status") in ("done", "parked")}
    deps = {tid: task_deps(t, tid) for tid, t in by_id.items()}
    edges = {(dep, tid) for tid in by_id for dep in deps[tid] if dep in by_id}
    linked = {tid for edge in edges for tid in edge}
    nodes = {tid for tid, t in by_id.items()
             if (tid in linked or (multi_repo and t.get("repo"))) and t.get("spec") not in closed}
    nodes |= {dep for tid in nodes for dep in deps[tid] if dep in by_id}
    if repo:
        chosen = {tid for tid in nodes if repo_matches(by_id[tid], repo)}
        nodes = (chosen | {dep for tid in chosen for dep in deps[tid] if dep in by_id}
                 | {tid for tid in nodes if any(dep in chosen for dep in deps[tid])})
    edges = sorted(((a, b) for a, b in edges if a in nodes and b in nodes),
                   key=lambda edge: (graph_id_key(edge[0]), graph_id_key(edge[1])))
    missing = sorted(((tid, dep) for tid in nodes for dep in deps[tid] if dep not in by_id),
                     key=lambda pair: (graph_id_key(pair[0]), pair[1]))
    return by_id, nodes, edges, missing


def graph_levels(nodes, edges):
    """(colonna di ogni nodo, nodi in un ciclo o a valle di un ciclo): Kahn con il cammino più lungo.

    Ogni nodo è visitato una volta sola, quindi un ciclo accidentale non fa girare all'infinito:
    i nodi rimasti fuori prendono la colonna dopo i predecessori già piazzati.
    """
    preds = {tid: [] for tid in nodes}
    succs = {tid: [] for tid in nodes}
    for a, b in edges:
        preds[b].append(a)
        succs[a].append(b)
    waiting = {tid: len(preds[tid]) for tid in nodes}
    ready = sorted((tid for tid in nodes if not waiting[tid]), key=graph_id_key)
    level = {}
    while ready:
        tid = ready.pop(0)
        level[tid] = 1 + max((level[p] for p in preds[tid]), default=-1)
        for succ in succs[tid]:
            waiting[succ] -= 1
            if not waiting[succ]:
                ready.append(succ)
        ready.sort(key=graph_id_key)
    cyclic = sorted((tid for tid in nodes if tid not in level), key=graph_id_key)
    for tid in cyclic:
        level[tid] = 1 + max((level[p] for p in preds[tid] if p in level), default=-1)
    return level, cyclic


def render_dep_graph(tasks, specs, multi_repo, repo="", index=0):
    """Sezione Grafo dipendenze: SVG inline (niente script) con colonne per livello topologico,
    righe per (repo, id), colore per stato e frecce dipendenza -> task; tratteggiate se cross-repo."""
    by_id, nodes, edges, missing = graph_selection(tasks, specs, multi_repo, repo)
    if not nodes or not (edges or multi_repo):
        return ""
    level, cyclic = graph_levels(nodes, edges)

    def repo_of(tid):
        value = by_id[tid].get("repo")
        return value if isinstance(value, str) else ""

    columns = {}
    for tid in sorted(nodes, key=lambda n: (repo_of(n), graph_id_key(n))):
        columns.setdefault(level[tid], []).append(tid)
    pos = {}
    for col, ids in columns.items():
        for row, tid in enumerate(ids):
            pos[tid] = (GRAPH_PAD + col * (GRAPH_NODE_W + GRAPH_COL_GAP),
                        GRAPH_PAD + row * (GRAPH_NODE_H + GRAPH_ROW_GAP))
    ncols, nrows = max(columns) + 1, max(len(ids) for ids in columns.values())
    width = 2 * GRAPH_PAD + ncols * GRAPH_NODE_W + (ncols - 1) * GRAPH_COL_GAP
    height = 2 * GRAPH_PAD + nrows * GRAPH_NODE_H + (nrows - 1) * GRAPH_ROW_GAP
    arrow, cross_arrow = "dg-arrow-{}".format(index), "dg-cross-{}".format(index)

    svg = ['<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="Grafo dipendenze" '
           'width="{w}" height="{h}" viewBox="0 0 {w} {h}"><defs>'.format(w=width, h=height)]
    for marker, color in ((arrow, GRAPH_EDGE_COLOR), (cross_arrow, GRAPH_CROSS_COLOR)):
        svg.append('<marker id="{}" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="8" markerHeight="8" '
                   'orient="auto"><path d="M0,0 L10,5 L0,10 z" fill="{}"/></marker>'.format(marker, color))
    svg.append("</defs>")
    crossing = 0
    for a, b in edges:
        (ax, ay), (bx, by) = pos[a], pos[b]
        x1, y1 = ax + GRAPH_NODE_W, ay + GRAPH_NODE_H // 2
        x2, y2 = bx - 2, by + GRAPH_NODE_H // 2
        if level[b] - level[a] == 1:
            bend = max(30, (x2 - x1) // 2)
            route = "M{} {} C{} {} {} {} {} {}".format(x1, y1, x1 + bend, y1, x2 - bend, y2, x2, y2)
        else:
            # Archi lunghi o all'indietro (cicli): corrono nello spazio fra le righe, non sopra i nodi.
            lane = y1 + (GRAPH_NODE_H + GRAPH_ROW_GAP) // 2
            route = "M{} {} C{} {} {} {} {} {} L{} {} C{} {} {} {} {} {}".format(
                x1, y1, x1 + 20, y1, x1 + 20, lane, x1 + 40, lane, x2 - 40, lane,
                x2 - 20, lane, x2 - 20, y2, x2, y2)
        cross = repo_of(a) != repo_of(b)
        crossing += cross
        what = "cross-repo {} → {}".format(repo_of(a) or HUB_REPO, repo_of(b) or HUB_REPO) if cross else "dipendenza"
        svg.append('<path class="edge{}" data-from="{}" data-to="{}" d="{}" fill="none" '
                   'stroke="{}" stroke-width="1.6"{} marker-end="url(#{})"><title>{} → {} · {}</title></path>'.format(
                       " cross" if cross else "", e(a), e(b), route,
                       GRAPH_CROSS_COLOR if cross else GRAPH_EDGE_COLOR,
                       ' stroke-dasharray="6 4"' if cross else "", cross_arrow if cross else arrow,
                       e(a), e(b), e(what)))
    present = set()
    for tid in sorted(nodes, key=graph_id_key):
        t = by_id[tid]
        key, label, color = graph_state(t)
        present.add(key)
        x, y = pos[tid]
        tag = repo_of(tid) or (HUB_REPO if multi_repo else label)
        svg.append('<g class="node" data-id="{id}" data-state="{key}"><title>{id} · {title} · {label}{repo}</title>'
                   '<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="8" ry="8" fill="#171A21"/>'
                   '<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="8" ry="8" fill="{c}" fill-opacity="0.16" '
                   'stroke="{c}" stroke-width="1.5"/><circle cx="{cx}" cy="{cy}" r="4" fill="{c}"/>'
                   '<text x="{tx}" y="{ty1}" fill="#E6E8EC" font-family="{f}" font-size="12" font-weight="600">{sid}</text>'
                   '<text x="{tx}" y="{ty2}" fill="#9AA3B2" font-family="{f}" font-size="11">{tag}</text></g>'.format(
                       id=e(tid), key=e(key), title=e(t.get("title")), label=e(label),
                       repo=" · repo " + e(repo_of(tid)) if repo_of(tid) else "",
                       x=x, y=y, w=GRAPH_NODE_W, h=GRAPH_NODE_H, c=color, cx=x + GRAPH_NODE_W - 12, cy=y + 12,
                       tx=x + 10, ty1=y + 18, ty2=y + 35, f=GRAPH_FONT,
                       sid=e(graph_clip(tid, 18)), tag=e(graph_clip(tag, 20))))
    svg.append("</svg>")

    legend = ['<div class="views small" style="margin:10px 0 8px">']
    for i, (key, label, color) in enumerate(GRAPH_STATES + [GRAPH_OTHER_STATE]):
        if i < GRAPH_CORE_STATES or key in present:
            legend.append('<span><span class="dot" style="background:{}"></span>{}</span>'.format(color, e(label)))
    legend.append('<span><span style="display:inline-block;width:22px;border-top:2px solid {};vertical-align:middle;'
                  'margin:0 6px"></span>dipendenza → task</span>'.format(GRAPH_EDGE_COLOR))
    legend.append('<span><span style="display:inline-block;width:22px;border-top:2px dashed {};vertical-align:middle;'
                  'margin:0 6px"></span>cross-repo</span></div>'.format(GRAPH_CROSS_COLOR))

    out = ['<details{} class="card"><summary><strong>Grafo dipendenze</strong> '
           '<span class="muted small">· {} task · {} collegamenti · {} cross-repo</span></summary>'.format(
               " open" if len(nodes) <= GRAPH_OPEN_MAX else "", len(nodes), len(edges), crossing)]
    out.extend(legend)
    if repo:
        out.append('<div class="small muted">Filtro repo {}: con dipendenze e dipendenti diretti degli altri repo.</div>'.format(
            e(repo)))
    out.append('<div class="scroll">{}</div>'.format("".join(svg)))
    if missing:
        out.append('<div class="small muted" style="margin-top:6px">Dipendenze verso ID non trovati: {}</div>'.format(
            e(", ".join("{} → {}".format(dep, tid) for tid, dep in missing))))
    if cyclic:
        out.append('<div class="small" style="margin-top:6px;color:#FBBF24">Dipendenze circolari '
                   '(o a valle di un ciclo): {}</div>'.format(e(", ".join(cyclic))))
    out.append("</details>")
    return "".join(out)


def render_develop(entry, index, token):
    state = entry.get("develop")
    result = entry.get("sync_result")
    if not state and "error" in entry:
        state = {"label": "develop: stato remoto non verificabile", "reason": "postazione non disponibile"}
    if not state and not result:
        return ""
    parts = ['<section class="card" aria-label="Allineamento develop">']
    if state:
        parts.append('<strong>{}</strong>'.format(e(state.get("label"))))
        if token:
            parts.append('<form method="post" action="/align-develop">'
                         '<input type="hidden" name="repo" value="{}">'
                         '<input type="hidden" name="token" value="{}">'
                         '<button type="submit"{}>Allinea develop</button></form>'.format(
                             index, e(token), ' disabled' if state.get("reason") else ''))
        if state.get("reason"):
            parts.append('<p class="small muted">{}</p>'.format(e(state["reason"])))
    if result:
        parts.append('<p role="status">{}</p>'.format(e(result)))
    return "".join(parts) + '</section>'


def spec_branch_label(spec, default_base):
    base = (spec.get("base_branch") or "").strip()
    targets = [branch.strip() for branch in (spec.get("merge_into") or "").split(",") if branch.strip()]
    if targets == ["none"]:
        return "standalone"
    if not base and not targets:
        return ""
    if (spec.get("spec_type") or "standard") == "standard" and default_base and (
            not base or base == default_base) and (not targets or targets == [default_base]):
        return ""
    if base and targets:
        return "{} → {}".format(base, ", ".join(targets))
    if base:
        return "Base: " + base
    return "Destinazione: " + ", ".join(targets)


def spec_repo_lines(groups, by_id):
    """Macro-spec raggruppata per repo: rami base/merge risolti, task con owner e backport mancanti."""
    if not groups:
        return ""
    out = ['<div class="spec-repos small">']
    for group in groups:
        members = ["{} {}".format(tid, (by_id.get(tid) or {}).get("owner") or "senza owner") for tid in group["tasks"]]
        out.append('<div><span class="pill mono">repo {}</span> <span class="mono" title="Rami base → merge">{}</span>'
                   ' <span class="muted mono">· {}</span>{}</div>'.format(
                       e(group["repo"]), e("; ".join(branch_flow(flow) for flow in group["flows"])),
                       e(", ".join(members)),
                       " " + backport_pill(group["backport_pending"]) if group["backport_pending"] else ""))
    out.append("</div>")
    return "".join(out)


def open_board_section(title_html, style=""):
    return '<section class="card{}"><details class="board-details" open><summary><h2>{}</h2></summary>'.format(
        style, title_html)


FREEZE_RUNNING = "In congelamento…"


def config_result(result):
    """Esito dell'ultima modifica ai rami: errore leggibile (nulla è cambiato) o conferma con il commit."""
    if result.get("state") == "error":
        return ('<div class="freeze-error small" role="alert"><strong>Rami non salvati.</strong> {}</div>'
                ).format(e(result.get("message")))
    if result.get("state") == "done":
        return '<p class="config-done small" role="status">{}</p>'.format(e(result.get("message")))
    return ""


def render_repo_branches(r, entry, index, token, refresh_pause_href=""):
    """(link Configura rami, esito salvataggio, dialog CSS :target) di un repo. Visibile anche in sola lettura."""
    name = r.get("name")
    commit = entry["data"].get("source", {}).get("commit") or ""
    if not isinstance(name, str) or not re.fullmatch(REPO_NAME_RE, name) or name == HUB_REPO:
        return "", "", ""
    dialog_id = "repo-dialog-{}-{}".format(index, name)
    result = config_result((entry.get("repo_branch_results") or {}).get(name) or {}) if token else ""
    link = '<a class="pill" href="#{}">Configura rami</a>'.format(dialog_id)
    out = ['<div class="spec-dialog" id="{id}" role="dialog" aria-modal="true" aria-labelledby="{id}-title">'
           '<div class="spec-dialog-panel"><div class="spec-dialog-head"><h2 id="{id}-title">Configura rami · repo {name}</h2>'
           '<a class="pill" href="#">Chiudi</a></div>'.format(id=dialog_id, name=e(name))]
    if refresh_pause_href:
        out.append('<p class="small refresh-pause-hint"><a class="pill" href="{}#{}">'
                   '⏸ Metti in pausa il refresh per compilare</a></p>'.format(e(refresh_pause_href), dialog_id))
    out.append(result)
    keys = r.get("branch_keys") or {}
    if not token:
        out.append('<p class="small muted">Chiavi di .taskflow per il repo {} (valori correnti).</p>'.format(e(name)))
        out.append('<dl class="readonly-branches">')
        for key, _field, hint in REPO_BRANCH_FIELDS:
            val = keys.get(key, "")
            out.append('<dt><span class="mono">{key}_{name}</span> <span class="muted small">{hint}</span></dt>'
                       '<dd class="mono{cls}">{value}</dd>'.format(
                           key=key, name=e(name), hint=e(hint),
                           cls="" if val else " muted", value=e(val) if val else "(default globale)"))
        out.append('</dl>')
        out.append('<p class="readonly-note">Modalità sola lettura: per modificare e salvare i rami avvia la '
                   'dashboard con <code>tools/avvia.sh --allow-freeze</code>.</p></div></div>')
        return link, result, "".join(out)
    out.append('<p class="small muted">Chiavi di .taskflow per il repo {}. Vuoto = chiave rimossa (vale il default globale). '
               'La postazione verifica con task.sh check e committa .taskflow; se il controllo fallisce .taskflow resta '
               'com\'era.</p>'.format(e(name)))
    if entry["data"].get("offline") or not re.fullmatch(r"[0-9a-f]{40}|[0-9a-f]{64}", commit):
        out.append('<p>Stato remoto non verificabile: configurazione non disponibile.</p></div></div>')
        return link, result, "".join(out)
    out.append('<form method="POST" action="/action/repo-branches" class="config-form">'
               '<input type="hidden" name="csrf" value="{}"><input type="hidden" name="repo" value="{}">'
               '<input type="hidden" name="repo_name" value="{}"><input type="hidden" name="commit" value="{}">'.format(
                   e(token), index, e(name), e(commit)))
    for key, field, hint in REPO_BRANCH_FIELDS:
        out.append('<label><span class="mono">{key}_{name}</span><span class="muted small">{hint}</span>'
                   '<input type="text" name="{field}" value="{value}" maxlength="{size}"></label>'.format(
                       key=key, name=e(name), hint=e(hint), field=field, value=e(keys.get(key, "")),
                       size=600 if field == "hotfix_merge_into" else 200))
    out.append('<button type="submit">Salva rami {}</button></form></div></div>'.format(e(name)))
    return link, result, "".join(out)


def render_freeze(decision, entry, tasks, index, token, refresh_pause_href=""):
    """(riga compatta per Decisioni tue, dialog CSS :target con spec, task in bozza e pulsante di freeze)."""
    spec = decision.get("spec", "")
    if not re.fullmatch(r"SPEC-[0-9]+", spec):
        return "", ""
    dialog_id = "spec-dialog-{}-{}".format(index, spec)
    action = (entry.get("freeze_actions") or {}).get(spec) or {}
    running = action.get("state") == "running"
    badge = '<span class="pill freezing" role="status">{}</span>'.format(FREEZE_RUNNING) if running else ""
    error = ""
    if action.get("state") == "error":
        error = ('<div class="freeze-error small" role="alert"><strong>Freeze non completato.</strong> {} '
                 'Puoi riprovare da Leggi spec.</div>').format(e(action.get("message")))
    row = ('<div class="row freeze-row"><span>{}</span><span class="freeze-actions">'
           '<a class="pill" href="#{}">Leggi spec</a>{}</span>{}</div>').format(
               e(DECISION_TEXT["freeze"](decision)), dialog_id, badge, error)
    out = ['<div class="spec-dialog" id="{id}" role="dialog" aria-modal="true" aria-labelledby="{id}-title">'
           '<div class="spec-dialog-panel"><div class="spec-dialog-head"><h2 id="{id}-title">{title}</h2>'
           '<a class="pill" href="#">Chiudi</a></div>'.format(
               id=dialog_id, title=e("{} — {}".format(spec, decision.get("title", ""))))]
    if refresh_pause_href:
        out.append('<p class="small refresh-pause-hint"><a class="pill" href="{}#{}">'
                   '⏸ Metti in pausa il refresh per compilare</a></p>'.format(e(refresh_pause_href), dialog_id))
    if badge:
        out.append('<p>{}</p>'.format(badge))
    out.append(error)
    document = entry.get("freeze_documents", {}).get(spec)
    if document is None:
        out.append('<p>Contenuto della spec non disponibile nello snapshot.</p>')
    else:
        out.append('<pre class="spec-text">{}</pre>'.format(e(document)))
    spec_obj = next((s for s in (entry.get("data", {}).get("specs") or [])
                     if isinstance(s, dict) and s.get("id") == spec), None)
    if isinstance(spec_obj, dict) and isinstance(spec_obj.get("sdd"), dict):
        out.append(render_sdd_summary(spec_obj, index, include_doc_link=False))
        out.append(render_sdd_doc_sections(spec_obj, entry, index, open_first=False))
    out.append('<h3>Task in bozza</h3><ul>')
    for task in tasks:
        if task.get("spec") == spec:
            where = "".join(" · {} {}".format(label, e(value)) for label, value in (
                ("repo", task.get("repo")), ("owner", task.get("owner")), ("rami", branch_flow(task))) if value)
            out.append('<li><span class="mono">{}</span> — {} · livello: {} · stima: {} · dipendenze: {}{}</li>'.format(
                e(task.get("id")), e(task.get("title")), e(task.get("level") or "forte"),
                e(task.get("estimate") or "non indicata"), e(", ".join(task.get("depends_on") or []) or "nessuna"),
                where))
    out.append('</ul>')
    groups = spec_repo_branches(spec, tasks)
    if groups:
        out.append('<h3>Rami per repo</h3><ul class="spec-repo-branches">')
        for group in groups:
            out.append('<li><span class="pill mono">repo {}</span> <span class="mono">{}</span> · task {}</li>'.format(
                e(group["repo"]), e("; ".join(branch_flow(flow) for flow in group["flows"])),
                e(", ".join(group["tasks"]))))
        out.append('</ul>')
    can_act = token and document is not None and not running and not entry["data"].get("offline")
    flow_result = (entry.get("spec_flow_results") or {}).get(spec) or {}
    if groups and (can_act or flow_result) and entry["data"].get("repos"):
        out.append('<h3>Correggi rami per repo</h3>{}'.format(config_result(flow_result)))
    if groups and can_act and entry["data"].get("repos"):
        out.append('<p class="small muted">Imposta base_branch e merge_into (rami separati da virgola, oppure none) '
                   'sui task di un repo. Vuoto = regola della spec o del repo. La postazione verifica con '
                   'task.sh check e committa i task; se il controllo fallisce i file restano com\'erano.</p>')
        for group in groups:
            flow = group["flows"][0] if group["flows"] else {}
            out.append('<form method="POST" action="/action/spec-flow" class="config-form flow-form">'
                       '<input type="hidden" name="csrf" value="{token}">'
                       '<input type="hidden" name="repo" value="{index}">'
                       '<input type="hidden" name="spec_id" value="{spec}">'
                       '<input type="hidden" name="commit" value="{commit}">'
                       '<input type="hidden" name="repo_name" value="{name}">'
                       '<span class="pill mono">repo {name}</span>'
                       '<label>base_branch<input type="text" name="base_branch" value="{base}" maxlength="200"></label>'
                       '<label>merge_into<input type="text" name="merge_into" value="{merge}" maxlength="600"></label>'
                       '<button type="submit">Salva rami {name}</button></form>'.format(
                           token=e(token), index=index, spec=e(spec), commit=e(entry["data"]["source"]["commit"]),
                           name=e(group["repo"]), base=e(flow.get("base_branch") or ""),
                           merge=e(",".join(flow.get("merge_into") or []))))
    if can_act:
        out.append('<form method="POST" action="/action/freeze">'
                   '<input type="hidden" name="csrf" value="{}">'
                   '<input type="hidden" name="repo" value="{}">'
                   '<input type="hidden" name="spec_id" value="{}">'
                   '<input type="hidden" name="commit" value="{}">'
                   '<button type="submit">Congela {}</button></form>'.format(
                       e(token), index, e(spec), e(entry["data"]["source"]["commit"]), e(spec)))
    return row, "".join(out) + '</div></div>'


BACKPORT_RUNNING = "Backport in corso…"


CONFIRM_TEST_RUNNING = "Conferma test in corso…"


def render_confirm_test(dec, entry, index, token):
    """Riga di Decisioni tue per confirm_test con pulsante CSRF-safe 'Conferma test manuale'."""
    task_id = dec.get("task") or ""
    action = (entry.get("confirm_test_actions") or {}).get(task_id) or {}
    running = action.get("state") == "running"
    text = DECISION_TEXT["confirm_test"](dec)
    pills = []
    if dec.get("sha"):
        pills.append('<span class="pill mono">{}</span>'.format(e(dec["sha"][:10])))
    if running:
        pills.append('<span class="pill freezing" role="status">{}</span>'.format(CONFIRM_TEST_RUNNING))
    elif token and re.fullmatch(r"T-[0-9]+-[0-9]+", task_id) and not entry.get("data", {}).get("offline"):
        pills.append('<form method="POST" action="/action/confirm-test">'
                     '<input type="hidden" name="csrf" value="{}">'
                     '<input type="hidden" name="repo" value="{}">'
                     '<input type="hidden" name="task_id" value="{}">'
                     '<button type="submit">Conferma test manuale</button></form>'.format(
                         e(token), index, e(task_id)))
    error = ""
    if action.get("state") == "error":
        error = ('<div class="freeze-error small" role="alert"><strong>Conferma test non completata.</strong> {}</div>'
                 ).format(e(action.get("message")))
    return ('<div class="row freeze-row backport-row"><span>{}</span><span class="freeze-actions">{}</span>{}</div>'
            ).format(e(text), "".join(pills), error)


def render_backport(decisions, entry, task, index, token):
    """Riga di Backport e conferme su Hub: decisioni del task, repo, rami mancanti e pulsante opt-in."""
    task_id = decisions[0].get("task") or ""
    targets = [d.get("target") for d in decisions if d.get("target")]
    action = (entry.get("backport_actions") or {}).get(task_id) or {}
    running = action.get("state") == "running"
    texts = "".join("<div>{}</div>".format(e(DECISION_TEXT["backport"](d))) for d in decisions)
    pills = []
    if task_id:
        pills.append('<span class="pill mono">repo {}</span>'.format(e((task or {}).get("repo") or HUB_REPO)))
    if task and branch_flow(task):
        pills.append('<span class="pill mono" title="Rami base → merge">{}</span>'.format(e(branch_flow(task))))
    if targets:
        pills.append(backport_pill(targets))
    if running:
        pills.append('<span class="pill freezing" role="status">{}</span>'.format(BACKPORT_RUNNING))
    elif (token and re.fullmatch(r"T-[0-9]+-[0-9]+", task_id) and not entry.get("data", {}).get("offline")):
        pills.append('<form method="POST" action="/action/backport">'
                     '<input type="hidden" name="csrf" value="{}">'
                     '<input type="hidden" name="repo" value="{}">'
                     '<input type="hidden" name="task_id" value="{}">'
                     '<button type="submit">Esegui backport {}</button></form>'.format(
                         e(token), index, e(task_id), e(task_id)))
    error = ""
    if action.get("state") == "error":
        error = ('<div class="freeze-error small" role="alert"><strong>Backport non completato.</strong> {}</div>'
                 ).format(e(action.get("message")))
    return ('<div class="row freeze-row backport-row"><span>{}</span><span class="freeze-actions">{}</span>{}</div>'
            ).format(texts, "".join(pills), error)


GRAPHIFY_RUNNING = {"create": "In generazione…", "update": "In aggiornamento…"}


def graphify_form(index, mode, token, label, subrepo=""):
    sub = '<input type="hidden" name="subrepo" value="{}">'.format(e(subrepo)) if subrepo else ""
    return ('<form method="POST" action="/action/graphify">'
            '<input type="hidden" name="csrf" value="{}"><input type="hidden" name="repo" value="{}">'
            '<input type="hidden" name="mode" value="{}">{}<button type="submit">{}</button></form>').format(
                e(token), index, mode, sub, e(label))


def graphify_open_link(index, subrepo=""):
    href = "/graphify/html?project={}{}".format(index, ("&repo=" + quote(subrepo, safe="")) if subrepo else "")
    return '<a class="pill" href="{}" target="_blank" rel="noopener noreferrer">Apri grafo</a>'.format(e(href))


def render_graphify(entry, index, token):
    """Sezione Knowledge Graph (Graphify): stato hub + sottorepository, apertura HTML nel browser e azioni opt-in."""
    state = entry.get("graphify")
    if not isinstance(state, dict):
        return ""
    action = entry.get("graphify_action") or {}
    running = action.get("state") == "running"
    can_run = bool(token) and bool(state.get("installed")) and not running
    out = [open_board_section("Knowledge Graph (Graphify)")]
    if token:
        out.append('<p class="small muted" style="margin:0 0 8px">Grafo locale (non versionato su Git): '
                   'ogni postazione lo genera con «Crea grafo»</p>')
    else:
        out.append('<p class="small muted" style="margin:0 0 8px">Grafo locale (non versionato su Git): '
                   'aggiornato automaticamente in background</p>')
    if state.get("exists"):
        bits = []
        for key, label in (("nodes", "nodi"), ("edges", "archi"), ("communities", "comunità")):
            if isinstance(state.get(key), int):
                bits.append('<span class="pill mono">{} {}</span>'.format(state[key], label))
        if not bits:
            bits.append('<span class="muted small">Conteggi non leggibili: graph.json incompleto o non valido.</span>')
        updated = state.get("updated_at") or ""
        if updated:
            bits.append('<span class="pill mono">aggiornato <time datetime="{0}">{0}</time></span>'.format(e(updated)))
        out.append('<div class="views small" style="margin:0 0 6px">{}</div>'.format("".join(bits)))
        if state.get("html"):
            out.append('<div class="small muted" style="display:flex;flex-wrap:wrap;align-items:center;gap:8px">'
                       '{} <span>Visualizzazione: <code>{}</code></span></div>'.format(
                           graphify_open_link(index),
                           e(os.path.join(entry.get("folder", ""), GRAPHIFY_OUT, "graph.html"))))
        graph_time, done_time = parse_utc(updated), parse_utc(state.get("latest_done"))
        if graph_time and done_time and graph_time < done_time:
            out.append('<div class="small" style="margin-top:6px"><span class="pill backport mono" role="status">'
                       'Da aggiornare: graphify update .</span> <span class="muted">ultimo task fatto {}</span></div>'.format(
                           e(state["latest_done"])))
        mode, label = "update", "Aggiorna grafo"
    else:
        out.append('<div class="muted">Nessun grafo presente</div>')
        mode, label = "create", "Crea grafo (graphify)"
        if not state.get("installed"):
            out.append('<p class="small muted">graphify non è nel PATH: installalo ({}) e poi esegui '
                       '<code>graphify</code> nella cartella del progetto.</p>'.format(e(GRAPHIFY_URL)))
    if running:
        run_label = (GRAPHIFY_RUNNING.get(action.get("mode"), GRAPHIFY_RUNNING["create"])
                     if token else "Aggiornamento automatico in corso…")
        out.append('<div style="margin-top:6px"><span class="pill freezing" role="status">{}</span></div>'.format(
            e(run_label)))
    elif can_run:
        out.append('<div style="margin-top:6px">{}</div>'.format(graphify_form(index, mode, token, label)))
    if action.get("state") == "error":
        out.append('<div class="freeze-error small" role="alert"><strong>Grafo non completato.</strong> {}</div>'.format(
            e(action.get("message"))))
    elif action.get("warning"):
        out.append('<div class="graphify-warn small" role="alert"><strong>Avviso .gitignore.</strong> {}</div>'.format(
            e(action.get("warning"))))
    elif state.get("exists") and state.get("ignored") is False:
        out.append('<div class="graphify-warn small" role="alert"><strong>Avviso .gitignore.</strong> '
                   '{0}/ non è ignorato da Git: aggiungi <code>{0}/</code> a <code>.gitignore</code> '
                   'per evitare che blocchi freeze o claim.</div>'.format(e(GRAPHIFY_OUT)))

    subrepos = state.get("subrepos") or []
    sub_actions = entry.get("graphify_subrepo_actions") or {}
    if subrepos:
        out.append('<div class="group small muted">Grafi sottorepository (opt-in)</div>')
        for sr in subrepos:
            rname = sr.get("name") or ""
            sact = sub_actions.get(rname) or {}
            srun = sact.get("state") == "running"
            out.append('<div class="row freeze-row" style="align-items:center"><div><span class="pill mono">repo {}</span> '.format(e(rname)))
            if not sr.get("available"):
                why = "URL remoto non clonato" if sr.get("remote_uncloned") else "percorso locale assente"
                out.append('<span class="small muted">{}</span></div></div>'.format(e(why)))
                continue
            if sr.get("exists"):
                sbits = []
                for key, lbl in (("nodes", "nodi"), ("edges", "archi")):
                    if isinstance(sr.get(key), int):
                        sbits.append("{} {}".format(sr[key], lbl))
                if sr.get("updated_at"):
                    sbits.append(sr["updated_at"])
                out.append('<span class="small muted mono">{}</span>'.format(e(" · ".join(sbits) or "presente")))
                smode, slabel = "update", "Aggiorna"
            else:
                out.append('<span class="small muted">non generato</span>')
                smode, slabel = "create", "Crea grafo"
            out.append('</div><span class="freeze-actions">')
            if sr.get("html"):
                out.append(graphify_open_link(index, rname))
            if srun:
                out.append('<span class="pill freezing" role="status">{}</span>'.format(
                    e(GRAPHIFY_RUNNING.get(sact.get("mode"), GRAPHIFY_RUNNING["create"]))))
            elif token and sr.get("installed"):
                out.append(graphify_form(index, smode, token, slabel, rname))
            out.append('</span>')
            if sact.get("state") == "error":
                out.append('<div class="freeze-error small" role="alert"><strong>Grafo {} non completato.</strong> {}</div>'.format(
                    e(rname), e(sact.get("message"))))
            elif sact.get("warning"):
                out.append('<div class="graphify-warn small" role="alert"><strong>Avviso .gitignore ({}).</strong> {}</div>'.format(
                    e(rname), e(sact.get("warning"))))
            out.append('</div>')
    out.append("</details></section>")
    return "".join(out)


def _spec_by_repo_fallback(spec, tasks):
    """Ricostruisce by_repo dai task se il JSON legacy non include il campo."""
    groups = {}
    sid = spec.get("id")
    for t in tasks:
        if t.get("spec") != sid:
            continue
        rname = t.get("repo") or HUB_REPO
        row = groups.setdefault(rname, {
            "repo": rname, "total": 0, "done": 0, "in_progress": 0,
            "in_review": 0, "changes_requested": 0, "integrating": 0,
            "todo": 0, "suspended": 0, "backport_pending": 0,
        })
        row["total"] += 1
        st = t.get("status") or ""
        if st == "done":
            row["done"] += 1
        elif st == "in-progress":
            row["in_progress"] += 1
        elif st == "in-review":
            row["in_review"] += 1
        elif st == "changes-requested":
            row["changes_requested"] += 1
        elif st == "integrating":
            row["integrating"] += 1
        elif st == "suspended":
            row["suspended"] += 1
        else:
            row["todo"] += 1
        bp = t.get("backport_pending") or []
        row["backport_pending"] += len(bp) if isinstance(bp, list) else (1 if bp else 0)
    return [groups[k] for k in sorted(groups)]


def _spec_missing_fallback(spec, tasks):
    """Ricostruisce missing_to_close dai task se il JSON legacy non include il campo."""
    out = []
    sid = spec.get("id")
    for t in tasks:
        if t.get("spec") != sid:
            continue
        tid = t.get("id") or ""
        rname = t.get("repo") or HUB_REPO
        st = t.get("status") or ""
        if st in ("in-review", "changes-requested"):
            out.append({"kind": "review", "task": tid, "repo": rname, "status": st,
                        "label": "{} ({}): review {}".format(tid, rname, st)})
        elif st == "integrating":
            out.append({"kind": "integration", "task": tid, "repo": rname, "status": st,
                        "label": "{} ({}): integrazione in attesa".format(tid, rname)})
        elif st != "done":
            out.append({"kind": "task", "task": tid, "repo": rname, "status": st,
                        "label": "{} ({}): {}".format(tid, rname, st or "todo")})
        for bp in (t.get("backport_pending") or []):
            out.append({"kind": "backport", "task": tid, "repo": rname, "target": bp,
                        "label": "{} ({}): backport su {}".format(tid, rname, bp)})
    return out


def _format_repo_progress(row):
    """Sintesi leggibile per singolo repo, es. 'android: 2/2 done + backport OK'."""
    name = row.get("repo") or HUB_REPO
    total = int(row.get("total") or 0)
    done = int(row.get("done") or 0)
    bp = int(row.get("backport_pending") or 0)
    if total > 0 and done == total:
        suffix = " + {} backport pendent{}".format(bp, "e" if bp == 1 else "i") if bp else " + backport OK"
        return "{}: {}/{} done{}".format(name, done, total, suffix)
    bits = []
    if done:
        bits.append("{}/{} done".format(done, total))
    for key, label in (("in_progress", "in-progress"), ("in_review", "in-review"),
                       ("changes_requested", "changes-requested"), ("integrating", "integrating"),
                       ("suspended", "suspended"), ("todo", "todo")):
        n = int(row.get(key) or 0)
        if n:
            bits.append("{} {}".format(n, label))
    if bp:
        bits.append("{} backport pendent{}".format(bp, "e" if bp == 1 else "i"))
    return "{}: {}".format(name, ", ".join(bits) if bits else "0 task")


SDD_PHASE_UI = {
    "approved": ("✓", "sdd-approved", "approvato"),
    "draft": ("○", "sdd-draft", "bozza"),
    "stale": ("⚠", "sdd-stale", "stale"),
    "missing": ("✕", "sdd-missing", "mancante"),
}


def render_sdd_stepper(phases):
    """Stepper compatto Req · Des · Tasks con stato visivo approvato/bozza/stale/mancante."""
    if not isinstance(phases, dict):
        return ""
    steps = []
    for key, label in (("requirements", "Req"), ("design", "Des"), ("tasks", "Tasks")):
        state = str(phases.get(key) or "missing").strip().lower()
        icon, cls, it_label = SDD_PHASE_UI.get(state, SDD_PHASE_UI["missing"])
        steps.append('<span class="sdd-step {cls}" title="{key}: {st} ({it})">{icon} {label}</span>'.format(
            cls=cls, key=e(key), st=e(state), it=e(it_label), icon=icon, label=label))
    return '<span class="sdd-stepper" aria-label="Fasi SDD">{}</span>'.format(
        '<span class="sdd-sep" aria-hidden="true">·</span>'.join(steps))


def render_sdd_trace_badge(trace):
    """Badge compatto di copertura AC (covered/total) con evidenza buchi se holes > 0."""
    if not isinstance(trace, dict):
        return ""
    total = int(trace.get("total_ac") or 0)
    covered = int(trace.get("covered_ac") or 0)
    verified = int(trace.get("verified_ac") or 0)
    holes = int(trace.get("holes") or 0)
    title = "Copertura AC: {}/{}, verificati: {}/{}, buchi: {}".format(covered, total, verified, total, holes)
    if holes > 0:
        cls = "sdd-trace-holes"
        hole_txt = "1 buco" if holes == 1 else "{} buchi".format(holes)
        text = "AC {}/{} · {}".format(covered, total, hole_txt)
    elif total > 0 and verified >= total:
        cls = "sdd-trace-ok"
        text = "AC {}/{} · ✓ {}/{} ver.".format(covered, total, verified, total)
    else:
        cls = "sdd-trace-ok" if (total > 0 and covered >= total) else ""
        text = "AC {}/{}".format(covered, total) + (" · {} ver.".format(verified) if verified > 0 else "")
    return '<span class="pill mono sdd-trace{cls}" title="{title}">{text}</span>'.format(
        cls=(" " + cls) if cls else "", title=e(title), text=e(text))


IMPACT_DIR = os.path.dirname(os.path.abspath(__file__))
IMPACT_FILES = ("impact_snapshot.py", "impact_export.py")
IMPACT_TIMEOUT = 8
IMPACT_SLOTS = 2
IMPACT_MAX_BYTES = 16 * 1024 * 1024
_impact_import_lock = threading.Lock()


def impact_available():
    """True se i moduli dell'Impact Explorer sono presenti accanto alla dashboard (non li importa)."""
    return all(os.path.isfile(os.path.join(IMPACT_DIR, name)) for name in IMPACT_FILES)


def render_impact_link(index, spec_id, tab="specs"):
    """Link in una nuova scheda alla pagina su richiesta dell'Explorer; vuoto se manca l'ID o il modulo."""
    if not isinstance(spec_id, str) or not SDD_SPEC_ID_RE.fullmatch(spec_id) or tab not in PORTAL_TABS \
            or not impact_available():
        return ""
    href = "/impact?" + urlencode({"project": str(index), "spec": spec_id, "tab": tab})
    return ('<a class="pill" href="{}" target="_blank" rel="noopener noreferrer" '
            'title="Apre in una nuova scheda, sola lettura">Impact Explorer 3D</a>'.format(e(href)))


def impact_link_row(index, spec_id):
    link = render_impact_link(index, spec_id)
    return '<div class="views small" style="margin:6px 0 0">{}</div>'.format(link) if link else ""


def load_impact_modules():
    """Importa i moduli dell'Explorer solo alla prima richiesta valida, senza scrivere bytecode."""
    with _impact_import_lock:
        added = IMPACT_DIR not in sys.path
        if added:
            sys.path.insert(0, IMPACT_DIR)
        previous = sys.dont_write_bytecode
        sys.dont_write_bytecode = True
        try:
            import impact_export
            import impact_snapshot
        finally:
            sys.dont_write_bytecode = previous
            if added and IMPACT_DIR in sys.path:
                sys.path.remove(IMPACT_DIR)
    return impact_snapshot, impact_export


def render_impact_error(message):
    return ('<!doctype html><html lang="it"><head><meta charset="utf-8">'
            '<meta name="viewport" content="width=device-width,initial-scale=1">'
            '<title>Impact Explorer non disponibile</title>'
            '<style>body{{margin:0;padding:2rem;background:#0b1530;color:#e8eefc;font:1rem/1.5 system-ui,sans-serif}}'
            'a{{color:#9cc2ff}}</style></head><body><main><h1>Impact Explorer non disponibile</h1>'
            '<p>{}</p><p><a href="/">Torna alla dashboard</a></p></main></body></html>').format(e(message))


def impact_page_html(model, impact_export, project_name, tab):
    """Pagina su richiesta: l'HTML interno dell'Explorer con il ritorno esplicito alla dashboard.

    Il ritorno lo crea uno script solo se la pagina arriva da http o https: il documento salvato e riaperto
    da file resta autonomo, senza link alla postazione."""
    html = impact_export.render_export(model, project_name=project_name)
    return impact_export.with_dashboard_return(html, "/?" + urlencode({"tab": tab}))


def impact_script_csp(html):
    """CSP della pagina: solo gli script inline dell'Explorer, identificati per hash; nessuna rete."""
    bodies = [m[1] for m in re.findall(r"<(script)>(.*?)</\1>", html, re.S)]
    hashes = ["'sha256-{}'".format(base64.b64encode(hashlib.sha256(b.encode("utf-8")).digest()).decode("ascii"))
              for b in bodies]
    return ("default-src 'none'; script-src {}; style-src 'unsafe-inline'; img-src data:; connect-src 'none'; "
            "form-action 'none'; frame-ancestors 'none'; base-uri 'none'".format(" ".join(hashes) or "'none'"))


def render_sdd_summary(spec, index=0, include_doc_link=True):
    """Riga compatta per spec SDD/Walden: motore, stepper fasi, copertura AC e link documenti."""
    sdd = spec.get("sdd") if isinstance(spec, dict) else None
    if not isinstance(sdd, dict):
        return ""
    engine = sdd.get("engine") or ""
    if engine not in SDD_DOC_NAMES:
        return ""
    feature = sdd.get("feature") or ""
    eng_cls = "sdd-engine-walden" if engine == "walden" else "sdd-engine"
    eng_label = "Walden · {}".format(feature) if (engine == "walden" and feature) else ("Walden" if engine == "walden" else "SDD")
    bits = ['<span class="pill mono {}">{}</span>'.format(eng_cls, e(eng_label))]
    stepper = render_sdd_stepper(sdd.get("phases"))
    if stepper:
        bits.append(stepper)
    badge = render_sdd_trace_badge(sdd.get("trace"))
    if badge:
        bits.append(badge)
    if spec.get("status") == "draft" and sdd.get("ready_to_freeze"):
        bits.append('<span class="pill sdd-ready">Pronta al freeze</span>')
    sid = spec.get("id") or ""
    if include_doc_link and SDD_SPEC_ID_RE.fullmatch(sid):
        bits.append('<a class="pill" href="#spec-detail-{}-{}">Documenti</a>'.format(index, e(sid)))
    return '<div class="sdd-bar small">{}</div>'.format("".join(bits))


def render_sdd_doc_sections(spec, entry, index=0, open_first=True):
    """Sezioni <details> in sola lettura per requirements.md, design.md (e tasks.md per Walden)."""
    sdd = spec.get("sdd") if isinstance(spec, dict) else None
    if not isinstance(sdd, dict):
        return ""
    engine = sdd.get("engine") or ""
    if engine not in SDD_DOC_NAMES:
        return ""
    sid = spec.get("id") or ""
    feature = sdd.get("feature") or ""
    preloaded = (entry.get("sdd_documents") or {}).get(sid)
    folder = entry.get("folder") or ""
    commit = (entry.get("data", {}).get("source") or {}).get("commit", "")
    out = []
    for pos, doc_name in enumerate(SDD_DOC_NAMES[engine]):
        if isinstance(preloaded, dict) and doc_name in preloaded:
            content, err = preloaded[doc_name], None
        elif isinstance(preloaded, dict) and not folder:
            content, err = None, "missing"
        elif folder:
            content, err = safe_read_spec_doc(folder, engine, sid, doc_name, feature, commit)
        else:
            content, err = None, "missing"
        rel_display = (".walden/specs/{}/{}".format(feature, doc_name)
                       if engine == "walden" and feature else "specs/{}/{}".format(sid, doc_name))
        open_attr = " open" if (open_first and pos == 0 and content is not None) else ""
        raw_href = "/spec-doc?{}".format(urlencode({"project": str(index), "spec": sid, "doc": doc_name}))
        out.append('<details class="sdd-doc-details"{}><summary><span class="mono">{}</span>'
                   '<span class="small muted">{}</span></summary>'.format(open_attr, e(doc_name), e(rel_display)))
        if content is not None:
            out.append('<p class="small muted" style="margin:8px 0 0"><a class="pill" href="{}">Apri testo grezzo</a></p>'
                       '<pre class="spec-text">{}</pre>'.format(e(raw_href), e(content)))
        elif err == "unsafe":
            out.append('<p class="small muted" style="margin:8px 0 0">Documento bloccato dalla validazione di sicurezza del percorso.</p>')
        else:
            out.append('<p class="small muted" style="margin:8px 0 0">Documento non disponibile.</p>')
        out.append('</details>')
    return "".join(out)


def render_spec_detail_dialog(spec, entry, tasks, index=0):
    """Dialog CSS :target di dettaglio in sola lettura per una spec SDD o Walden."""
    sdd = spec.get("sdd") if isinstance(spec, dict) else None
    sid = spec.get("id") or ""
    if not isinstance(sdd, dict) or sdd.get("engine") not in SDD_DOC_NAMES or not SDD_SPEC_ID_RE.fullmatch(sid):
        return ""
    dialog_id = "spec-detail-{}-{}".format(index, sid)
    trace = sdd.get("trace") or {}
    out = ['<div class="spec-dialog" id="{id}" role="dialog" aria-modal="true" aria-labelledby="{id}-title">'
           '<div class="spec-dialog-panel"><div class="spec-dialog-head"><h2 id="{id}-title">{title}</h2>'
           '<a class="pill" href="#">Chiudi</a></div>'.format(
               id=dialog_id, title=e("{} — {}".format(sid, spec.get("title", ""))))]
    out.append(render_sdd_summary(spec, index, include_doc_link=False))
    out.append('<p class="small muted" style="margin:10px 0 0">Copertura AC: <b class="mono">{}/{}</b> · '
               'verificati: <b class="mono">{}/{}</b> · buchi: <b class="mono">{}</b> · '
               'ready_to_freeze: <b class="mono">{}</b></p>'.format(
                   int(trace.get("covered_ac") or 0), int(trace.get("total_ac") or 0),
                   int(trace.get("verified_ac") or 0), int(trace.get("total_ac") or 0),
                   int(trace.get("holes") or 0), "sì" if sdd.get("ready_to_freeze") else "no"))
    out.append('<h3>Documenti canonici (sola lettura)</h3>')
    out.append(render_sdd_doc_sections(spec, entry, index, open_first=True))
    spec_tasks = [t for t in tasks if isinstance(t, dict) and t.get("spec") == sid]
    if spec_tasks:
        out.append('<h3>Task ({})</h3><ul>'.format(len(spec_tasks)))
        for t in spec_tasks:
            out.append('<li><span class="mono">{}</span> — {} <span class="small muted">({})</span></li>'.format(
                e(t.get("id")), e(t.get("title")), e(t.get("status") or t.get("section") or "")))
        out.append('</ul>')
    out.append('</div></div>')
    return "".join(out)


def render_in_progress_specs(specs, tasks, external_id_url="", index=0):
    """Card dedicata alle specifiche in corso (frozen/attive o con backport/task residui)."""
    active = []
    for s in specs:
        status = s.get("status") or ""
        if status in ("draft", "parked"):
            continue
        by_repo = s.get("by_repo") if isinstance(s.get("by_repo"), list) else _spec_by_repo_fallback(s, tasks)
        missing = s.get("missing_to_close") if isinstance(s.get("missing_to_close"), list) else _spec_missing_fallback(s, tasks)
        total = int(s.get("tasks_total") or 0)
        done = int(s.get("tasks_done") or 0)
        if status == "done" and not missing:
            continue
        if status in ("frozen", "ready") or (total > done) or missing:
            active.append((s, by_repo, missing))
    if not active:
        return ""
    out = [open_board_section('Specifiche in corso <span class="muted small">· {}</span>'.format(len(active)))]
    for s, by_repo, missing in active:
        total = int(s.get("tasks_total") or 0)
        done = int(s.get("tasks_done") or 0)
        pct = int(100 * done / total) if total else 0
        ext_pill = external_id_pill(s.get("external_id"), external_id_url)
        flow = spec_branch_label(s, "")
        flow_pill = ' <span class="pill mono">{}</span>'.format(e(flow)) if flow else ""
        sdd_html = render_sdd_summary(s, index) + impact_link_row(index, s.get("id"))
        out.append(
            '<div class="row" style="display:block"><div style="display:flex;justify-content:space-between;gap:12px">'
            '<span><span class="mono muted">{}</span> {}{}{}</span>'
            '<span class="mono muted" style="white-space:nowrap">{} / {}</span></div>{}'
            '<div class="bar" style="margin-top:6px"><i style="width:{}%"></i></div>'.format(
                e(s.get("id")), e(s.get("title")), (" " + ext_pill) if ext_pill else "", flow_pill,
                done, total, sdd_html, pct))
        if by_repo:
            pills = "".join('<span class="pill mono">{}</span>'.format(e(_format_repo_progress(r))) for r in by_repo)
            out.append('<div class="views small" style="margin-top:6px">{}</div>'.format(pills))
        if missing:
            items = []
            for m in missing:
                label = m.get("label") if isinstance(m, dict) else str(m)
                if not label and isinstance(m, dict):
                    label = "{} ({})".format(m.get("task") or m.get("kind") or "elemento", m.get("status") or m.get("target") or "")
                items.append('<li>{}</li>'.format(e(label)))
            out.append('<div class="small" style="margin-top:6px"><strong>Cosa manca alla chiusura:</strong>'
                       '<ul style="margin:4px 0 0 18px;padding:0">{}</ul></div>'.format("".join(items)))
        else:
            out.append('<div class="small muted" style="margin-top:6px">Pronta alla chiusura.</div>')
        out.append('</div>')
    out.append("</details></section>")
    return "".join(out)


def render_project(entry, query=None, index=0, token=None, known_authors=None, freeze_token=None,
                   refresh_param="", refresh_pause_href=""):
    folder = entry["folder"]
    name = os.path.basename(os.path.abspath(folder)) or folder
    if "error" in entry:
        return '<h3>{}</h3><div class="card err">{}</div>{}'.format(
            e(name), e(entry["error"]), render_develop(entry, index, token))
    d = entry["data"]
    src = d.get("source", {})
    external_id_url = d.get("external_id_url") or ""
    workers = d.get("workers") or {}
    tasks = d.get("tasks", [])
    by_id = {t.get("id"): t for t in tasks}
    repos = d.get("repos") or []
    names = repo_names(repos)
    repo = selected_repo(query, names) if repos else ""
    view = query_value(query, "done_sort")
    view = view if view in dict(DONE_VIEWS) else "recent"
    if known_authors is None:
        known_authors = {done_author(t) for t in tasks if t.get("section") == "fatti"}
    authors_selected = selected_authors(query, known_authors)

    def visible(ids):
        return [tid for tid in ids if repo_matches(by_id.get(tid) or {}, repo)] if repo else ids

    sections = d.get("sections", {})
    status_badge = (' <span class="status-badge offline">● offline, ultima ref nota</span>' if d.get("offline") else "")
    out = ['<h3><span>{}</span> <span class="small muted mono">{}</span>{}</h3>'.format(
        e(name), e(folder), status_badge)]
    meta = ['ramo <b class="mono">{}</b> ({})'.format(e(src.get("ref")), e(src.get("kind"))),
            "aggiornato {}".format(e(d.get("fetched_at") or "mai"))]
    # Ramo di stato separato (STATE_BRANCH): lo stato viene da source.ref, il codice si integra in base_ref.
    if src.get("base_ref") and src.get("base_ref") != src.get("ref"):
        meta[0] = 'stato da <b class="mono">{}</b> ({}), codice su <b class="mono">{}</b>'.format(
            e(src.get("ref")), e(src.get("kind")), e(src.get("base_ref")))
    layers = d.get("layers") or {}
    for kind, label in (("prs", "PR/CI"), ("herdr", "Herdr locale")):
        if kind in layers:
            meta.append("{} {}".format(label, "disponibile" if layers[kind].get("available") else "non disponibile"))
    if workers.get("agentic"):
        meta.append("worker {} su {}{}".format(e(workers.get("active")), e(workers.get("max")),
                                               " — nessuno slot libero" if workers.get("full") else ""))
    out.append('<div class="meta small muted">{}</div>'.format(" · ".join(meta)))

    develop_html = render_develop(entry, index, token)
    has_repos_tab = bool(repos) or bool(develop_html)

    active_count = sum(len(visible(sections.get(k, []))) for k, _label, _color in SECTIONS if k != "fatti")
    done_ids_all = visible(sections.get("fatti", []))
    specs_list = d.get("specs") or []
    tabs = [
        ("board", "Board", active_count),
        ("specs", "Spec & Grafo", len(specs_list)),
    ]
    if has_repos_tab:
        tabs.append(("repos", "Repo & Rami", len(repos) if repos else None))
    consumi_count = sum(1 for t in tasks
                        if (not repo or repo_matches(t, repo))
                        and isinstance(t.get("tokens"), int) and t.get("tokens") > 0)
    tabs.extend([
        ("done", "Completati", len(done_ids_all)),
        ("consumi", "Consumi", consumi_count if consumi_count else None),
        ("team", "Team & Strumenti", None),
        ("all", "Vista completa", None),
    ])
    valid_tabs = tuple(key for key, _label, _count in tabs)
    raw_tab = query_value(query, "tab")
    query_tab = raw_tab if raw_tab in valid_tabs else ""
    if query_tab:
        active_tab = query_tab
    elif query_value(query, "done_sort") in dict(DONE_VIEWS) or authors_selected:
        active_tab = "done"
    else:
        active_tab = "board"

    if repos:
        toolbar = ['<div class="proj-toolbar">']
        toolbar.append(repo_controls(repo, names, view, authors_selected, refresh_param, query_tab))
        cfg_links = [
            '<a class="pill" href="#repo-dialog-{index}-{rname}">Configura rami · {rname}</a>'.format(
                index=index, rname=e(rname))
            for rname in names if re.fullmatch(REPO_NAME_RE, rname) and rname != HUB_REPO
        ]
        if cfg_links:
            toolbar.append('<div class="views small"><span class="muted">Rami</span>{}</div>'.format(
                "".join(cfg_links)))
        toolbar.append('</div>')
        out.append("".join(toolbar))

    has_done_filter = (view != "recent") or bool(authors_selected)
    out.append('<div class="portal portal-active-{}">'.format(e(active_tab)))
    out.append('<nav class="portal-nav" aria-label="Viste del progetto">')
    for key, label, count in tabs:
        badge = ""
        if count is not None:
            badge = ' <span class="ptab-badge{}">{}</span>'.format(" zero" if count == 0 else "", count)
        tab_param = "" if (key == "board" and not has_done_filter) else key
        href = build_query_url(query, refresh=refresh_param, known_repos=names,
                               known_authors=known_authors, has_done=bool(known_authors),
                               tab=tab_param, valid_tabs=valid_tabs)
        aria = ' aria-current="page"' if key == active_tab else ""
        out.append('<a class="ptab-btn ptab-btn-{k}" href="{href}"{aria}>{label}{badge}</a>'.format(
            k=key, href=e(href), aria=aria, label=e(label), badge=badge))
    out.append('</nav><div class="portal-panels">')

    # --- Panel Board: KPIs ---
    out.append('<div class="portal-panel panel-board"><div class="kpis">')
    for key, label, color in SECTIONS[:6]:
        if key == "in_integrazione" and not sections.get(key):
            continue
        cnt = len(visible(sections.get(key, [])))
        out.append('<div class="card kpi{zero}" style="border-top-color:{color}"><span class="small muted">{label}</span>'
                   '<b style="color:{color}">{count}</b></div>'.format(
                       zero=" kpi-zero" if cnt == 0 else "", label=e(label), color=color, count=cnt))
    dec_cnt = len(d.get("decisions", []))
    out.append('<div class="card kpi{zero}" style="border-top-color:#FBBF24"><span class="small muted">Decisioni tue</span>'
               '<b style="color:#FBBF24">{count}</b></div></div></div>'.format(
                   zero=" kpi-zero" if dec_cnt == 0 else "", count=dec_cnt))

    # --- Main (active tasks in Board + Fatti in Done) & Side (Decisioni + Chi lavora in Board) ---
    out.append('<div class="cols portal-cols"><div class="main">')
    out.append('<div class="portal-panel panel-board board-stack">')
    for key, label, color in SECTIONS:
        if key == "fatti":
            continue
        ids = visible(sections.get(key, []))
        if not ids and key in ("altro", "in_integrazione"):
            continue
        out.append(open_board_section('<span class="dot" style="background:{}"></span>{} '
                                      '<span class="muted small">· {}</span>'.format(color, e(label), len(ids))))
        if not ids:
            out.append('<div class="empty-note">Nessuno.</div>')
        for tid in ids:
            if tid in by_id:
                out.append(task_line(by_id[tid], external_id_url=external_id_url))
        out.append("</details></section>")
    out.append('</div>')

    # --- Panel Done (Fatti a tutta larghezza) ---
    out.append('<div class="portal-panel panel-done board-stack">')
    fatti_meta = next((s for s in SECTIONS if s[0] == "fatti"), ("fatti", "Fatti", "#22C55E"))
    if done_ids_all:
        out.append(open_board_section('<span class="dot" style="background:{}"></span>{} '
                                      '<span class="muted small">· {}</span>'.format(
                                          fatti_meta[2], e(fatti_meta[1]), len(done_ids_all))))
        authors = {done_author(by_id[tid]) for tid in done_ids_all if tid in by_id}
        # Tieni visibili (e deselezionabili) anche gli autori senza risultati nel repo corrente.
        authors.update(authors_selected)
        out.append(done_controls(view, authors_selected, sorted(authors, key=lambda a: (a.lower(), a)), repo,
                                 refresh_param, query_tab))
        ids = [tid for tid in done_view_order(done_ids_all, by_id, view)
               if not authors_selected or done_author(by_id.get(tid) or {}) in authors_selected]
        if ids:
            out.append(render_done_metrics([by_id[tid] for tid in ids if tid in by_id]))
        if not ids:
            out.append('<div class="muted">Nessun task per gli autori selezionati.</div>')
        group = None
        for tid in ids:
            if tid not in by_id:
                continue
            if view == "author" and done_author(by_id[tid]) != group:
                group = done_author(by_id[tid])
                out.append('<div class="group mono small muted">{}</div>'.format(e(group)))
            out.append(done_task_line(by_id[tid], view, external_id_url))
        out.append("</details></section>")
    else:
        out.append('<div class="card"><div class="empty-note">Nessun task completato.</div></div>')
    out.append('</div>')

    out.append('</div><div class="side"><div class="portal-panel panel-board board-stack">')

    decisions = d.get("decisions", [])
    dialogs = []
    backports = {}
    out.append(open_board_section("Decisioni tue", " warn"))
    if not decisions:
        out.append('<div class="empty-note">Nessuna in attesa.</div>')
    for dec in decisions:
        if dec.get("kind") == "backport":
            backports.setdefault((dec.get("task") or "", dec.get("spec") or ""), []).append(dec)
            continue
        if dec.get("kind") == "confirm_test":
            out.append(render_confirm_test(dec, entry, index, freeze_token))
            continue
        if dec.get("kind") == "freeze" and entry.get("freeze_documents") is not None:
            row, dialog = render_freeze(dec, entry, tasks, index, freeze_token, refresh_pause_href)
            out.append(row)
            dialogs.append(dialog)
            continue
        text = DECISION_TEXT.get(dec.get("kind"), lambda x: json.dumps(x, ensure_ascii=False))(dec)
        out.append('<div class="row">{}</div>'.format(e(text)))
    if backports:
        out.append('<div class="group small muted">Backport e conferme su Hub</div>')
        for (task_id, _spec), group in backports.items():
            out.append(render_backport(group, entry, by_id.get(task_id) if task_id else None, index, freeze_token))
    out.append("</details></section>")

    out.append(open_board_section("Chi lavora"))
    owners = {}
    for t in tasks:
        if t.get("section") in ("in_corso", "in_revisione", "da_correggere") and t.get("owner"):
            owners.setdefault(t["owner"], []).append(t)
    if not owners:
        out.append('<div class="empty-note">Nessuno al lavoro.</div>')
    now = datetime.datetime.now(datetime.timezone.utc)
    for owner in sorted(owners):
        out.append('<div class="row" style="display:block"><div class="mono">{}</div>'.format(e(owner)))
        for t in owners[owner]:
            where = []
            if t.get("repo"):
                where.append('<span class="pill mono">repo {}</span>'.format(e(t["repo"])))
            if t.get("branch"):
                where.append('<span class="mono">{}</span>'.format(e(t["branch"])))
            where.extend(skill_pills(t.get("skills")))
            out.append('<div class="small" style="margin-top:4px"><span class="muted mono">{}</span> {}</div>'.format(
                e(t.get("id")), " ".join(where + timing_bits(by_id.get(t.get("id")) or t, now, False))))
        out.append("</div>")
    out.append("</details></section>")
    out.append('</div></div></div>')

    # --- Panel Specs & Grafo (Grafo dipendenze subito in cima!) ---
    out.append('<div class="portal-panel panel-specs board-stack">')
    dep_graph_html = render_dep_graph(tasks, specs_list, bool(repos), repo, index)
    if dep_graph_html:
        out.append(dep_graph_html)
    in_progress_html = render_in_progress_specs(specs_list, tasks, external_id_url, index)
    if in_progress_html:
        out.append(in_progress_html)

    out.append(open_board_section("Spec"))
    hub_base = src.get("base_ref") or src.get("ref") or ""
    if src.get("kind") == "remote" or hub_base.startswith("origin/"):
        hub_base = hub_base.partition("/")[2]
    bases_by_repo = {r.get("name"): r.get("base_branch") for r in repos}
    bases_by_repo[HUB_REPO] = hub_base
    parked_specs = []
    active_spec_rows = 0
    for s in specs_list:
        if s.get("status") == "parked":
            parked_specs.append(s)
            continue
        active_spec_rows += 1
        total, done = s.get("tasks_total", 0) or 0, s.get("tasks_done", 0) or 0
        pct = int(100 * done / total) if total else 0
        spec_repos = sorted({t["repo"] for t in tasks if t.get("spec") == s.get("id") and t.get("repo")})
        if repos and any(t.get("spec") == s.get("id") and not t.get("repo") for t in tasks):
            spec_repos.insert(0, HUB_REPO)
        spec_defaults = {bases_by_repo.get(name) for name in spec_repos or [HUB_REPO]}
        default_base = next(iter(spec_defaults)) if len(spec_defaults) == 1 else ""
        branch_label = spec_branch_label(s, default_base)
        pills = ['<span class="pill mono">repo {}</span>'.format(e(name)) for name in spec_repos]
        if branch_label:
            pills.append('<span class="pill mono" title="Flusso rami">{}</span>'.format(e(branch_label)))
        impacted = ('<div class="views small" style="margin:6px 0 0">{}</div>'.format("".join(pills))) if pills else ""
        if repos and s.get("status") != "done":
            impacted += spec_repo_lines(s.get("repo_branches") or [], by_id)
        impacted += impact_link_row(index, s.get("id"))
        sdd_html = render_sdd_summary(s, index)
        if sdd_html:
            impacted = sdd_html + impacted
            detail_dialog = render_spec_detail_dialog(s, entry, tasks, index)
            if detail_dialog:
                dialogs.append(detail_dialog)
        ext_pill = external_id_pill(s.get("external_id"), external_id_url)
        out.append('<div class="row" style="display:block"><div style="display:flex;justify-content:space-between;gap:12px">'
                   '<span><span class="mono muted">{}</span> {}{} <span class="small muted">({}, {})</span></span>'
                   '<span class="mono muted" style="white-space:nowrap">{} / {}</span></div>{}<div class="bar" style="margin-top:6px">'
                   '<i style="width:{}%"></i></div></div>'.format(
                       e(s.get("id")), e(s.get("title")), (" " + ext_pill) if ext_pill else "",
                       e(s.get("status")), e(s.get("lane")), done, total, impacted, pct))
    if not active_spec_rows:
        out.append('<div class="empty-note">Nessuna specifica attiva.</div>')
    out.append("</details></section>")

    parked_tasks = visible(sections.get("parcheggiati", []))
    if parked_specs or parked_tasks:
        out.append('<details class="card">'
                   '<summary>Sviluppi futuri / Nice to have <span class="muted small">· {} task</span></summary>'.format(
                       len(parked_tasks)))
        for spec in parked_specs:
            ext_pill = external_id_pill(spec.get("external_id"), external_id_url)
            out.append('<div class="row"><span><span class="mono muted">{}</span> {}{}</span>{}</div>'.format(
                e(spec.get("id")), e(spec.get("title")), (" " + ext_pill) if ext_pill else "",
                render_impact_link(index, spec.get("id"))))
        for tid in parked_tasks:
            if tid in by_id:
                out.append(task_line(by_id[tid], external_id_url=external_id_url))
        out.append('</details>')
    out.append('</div>')

    # --- Panel Repos & Rami ---
    if has_repos_tab:
        out.append('<div class="portal-panel panel-repos board-stack">')
        if develop_html:
            out.append(develop_html)
        if repos:
            out.append(open_board_section("Repo fratelli"))
            out.append('<div class="repo-grid">')
            for r in repos:
                prs = r.get("prs") or {}
                own = [t for t in tasks if t.get("repo") and t.get("repo") == r.get("name")]
                config_link, config_res, config_dialog = render_repo_branches(
                    r, entry, index, freeze_token, refresh_pause_href)
                out.append('<div class="repo-card"><div class="repo-head">'
                           '<div class="repo-title"><span class="mono">{}</span>{}</div>'
                           '<span class="muted small">{} · {} · PR/CI {}</span></div>'.format(
                               e(r.get("name")), (" " + config_link) if config_link else "",
                               e(r.get("base_branch")), e(r.get("finish_mode")),
                               e(prs.get("provider")) if prs.get("available") else "non disponibile"))
                if config_res:
                    out.append(config_res)
                if config_dialog:
                    dialogs.append(config_dialog)
                permanent = [(label, r.get(key)) for key, label in (("branch_dev", "dev"), ("branch_release", "release"),
                                                                    ("branch_store", "store")) if r.get(key)]
                if r.get("hotfix_merge_into"):
                    permanent.append(("hotfix →", ", ".join(r["hotfix_merge_into"])))
                if permanent:
                    out.append('<div class="repo-branches small mono">{}</div>'.format(
                        " · ".join("{} {}".format(e(label), e(value)) for label, value in permanent)))
                out.append('<div class="views small" style="margin:0">{}</div>'.format("".join(
                    '<span class="pill mono">{} {}</span>'.format(
                        e(label), sum(1 for t in own if t.get("section") == key)) for key, label in REPO_COUNTS)))
                active = [t for t in own if t.get("section") in ACTIVE_SECTIONS and t.get("branch")]
                out.append('<div class="repo-active-list">')
                if not active:
                    out.append('<div class="small muted">Nessun branch attivo.</div>')
                for t in active:
                    out.append('<div class="small"><span class="mono">{}</span> · {} · '
                               '<span class="muted mono">{}</span> · {}</div>'.format(
                                   e(t["branch"]), e(t.get("owner") or "senza owner"), e(t.get("id")),
                                   e(t.get("section"))))
                out.append('</div></div>')
            out.append('</div></details></section>')
        out.append('</div>')

    # --- Panel Consumi (report gerarchico Spec -> Task, modello e agente/macchina) ---
    out.append('<div class="portal-panel panel-consumi board-stack">')
    out.append(render_consumption_panel(tasks, specs_list, repo, d.get("credit_usd_rate")))
    out.append('</div>')

    # --- Panel Team & Strumenti ---
    out.append('<div class="portal-panel panel-team board-stack">')
    out.append(render_team(d.get("team")))
    out.append(render_graphify(entry, index, freeze_token))
    out.append('</div>')

    out.append('</div></div>')
    # Fuori dalle colonne e dai tab: i dialog restano visibili da qualsiasi tab.
    out.extend(dialogs)
    return "".join(out)


def render_restart(restart, token):
    if restart is None or not token:
        return ""
    commit = restart.commit or "non disponibile"
    return ('<div class="card restart-bar" aria-label="Versione della dashboard">'
            '<div class="restart-info small">'
            '<span role="status">{}Commit caricato: <code class="mono" data-loaded-commit="{}">{}</code></span>'
            '<span class="muted">· Aggiorna solo il clone che esegue la dashboard.</span></div>'
            '<form method="post" action="/restart-dashboard">'
            '<input type="hidden" name="token" value="{}">'
            '<button type="submit">Aggiorna e riavvia dashboard</button></form></div>').format(
                "Dashboard aggiornata e riavviata. " if restart.restarted else "",
                e(commit), e(commit[:12]) if restart.commit else e(commit), e(token))


def render_page(entries, every, query=None, token=None, restart=None, freeze_token=None):
    known_repos = {name for entry in entries for name in repo_names(entry.get("data", {}).get("repos") or [])}
    known_authors = {done_author(t) for entry in entries for t in entry.get("data", {}).get("tasks", [])
                     if t.get("section") == "fatti"}
    has_done = bool(known_authors)
    has_any_repos_tab = any(
        bool(entry.get("data", {}).get("repos")) or bool(entry.get("develop"))
        or bool(entry.get("sync_result")) or "error" in entry
        for entry in entries
    )
    valid_tabs = tuple(k for k in PORTAL_TABS if k != "repos" or has_any_repos_tab)
    reload_href = build_query_url(query, refresh="", known_repos=known_repos,
                                  known_authors=known_authors, has_done=has_done,
                                  valid_tabs=valid_tabs)
    body = "".join(render_project(x, query, i, token, known_authors, freeze_token,
                                  "", "") for i, x in enumerate(entries))
    state_hash = compute_state_hash(entries)
    poll_ms = max(3000, min(int(every) * 1000, 15000))
    refresh_bar = ('<div class="refresh-bar small">'
                   '<span class="muted"><span class="live-dot" aria-hidden="true"></span>'
                   'Live (aggiorna su modifiche) · {now}</span>'
                   '<a class="pill" href="{reload}">↻ Aggiorna</a>'
                   '<a id="live-update-banner" class="pill live-banner" href="{reload}" hidden role="status">'
                   'Nuovi dati disponibili · Aggiorna</a></div>').format(
                       now=e(time.strftime("%d/%m %H:%M:%S")), reload=e(reload_href))
    factory_ver = detect_factory_version(entries)
    header_ver_pill = (' <span class="pill mono factory-version" title="Versione della factory">v{}</span>'.format(
        e(factory_ver)) if factory_ver else "")
    return ('<!doctype html><html lang="it"><head><meta charset="utf-8">'
            '<meta name="viewport" content="width=device-width,initial-scale=1">'
            '<title>Postazione{title_ver}</title><style>{css}</style>'
            '<script src="/board.js" defer></script></head>'
            '<body data-state-hash="{state_hash}" data-poll-ms="{poll_ms}"><div class="wrap">'
            '<header><div><div class="small muted" style="text-transform:uppercase;letter-spacing:.08em">Postazione{header_ver}</div>'
            '<h1>Stato dei progetti</h1></div>{refresh_bar}</header>{restart}{body}'
            '<p class="small muted" style="margin-top:28px">Prenotare, approvare e integrare si fa con '
            '<span class="mono">tools/task.sh</span>.</p></div></body></html>').format(
                title_ver=(" v" + e(factory_ver) if factory_ver else ""),
                header_ver=header_ver_pill,
                css=CSS, state_hash=e(state_hash), poll_ms=poll_ms, refresh_bar=refresh_bar,
                body=body, restart=render_restart(restart, token))


def make_handler(cache, every, restart=None, allow_freeze=False, readonly=False):
    token = secrets.token_urlsafe(32)
    token_bytes = token.encode('ascii')
    impact_slots = threading.BoundedSemaphore(IMPACT_SLOTS)

    class Handler(BaseHTTPRequestHandler):
        server_version = "board-view"

        def log_message(self, fmt, *args):
            pass

        def _host_ok(self):
            host = (self.headers.get("Host") or "").rsplit(":", 1)[0].strip("[]")
            return host in (HOST, "localhost")

        def _send(self, code, ctype, body, location=None, csp=None):
            data = body.encode("utf-8")
            try:
                self.send_response(code)
                self.send_header("Content-Type", ctype)
                self.send_header("Content-Length", str(len(data)))
                self.send_header("Cache-Control", "no-store")
                self.send_header("X-Content-Type-Options", "nosniff")
                self.send_header("Content-Security-Policy", csp or
                                 "default-src 'none'; script-src 'self'; style-src 'unsafe-inline'; "
                                 "connect-src 'self'; form-action 'self'; frame-ancestors 'none'; base-uri 'none'")
                if location is not None:
                    self.send_header("Location", location)
                self.end_headers()
                self.wfile.write(data)
            except (BrokenPipeError, ConnectionResetError):
                # Il browser ha chiuso il socket (refresh, navigazione): niente traceback nel log.
                self.close_connection = True

        def do_GET(self):
            if not self._host_ok():
                return self._send(403, "text/plain; charset=utf-8", "Solo richieste a 127.0.0.1 o localhost.\n")
            path = self.path.split("?", 1)[0]
            if path == "/":
                return self._send(200, "text/html; charset=utf-8", render_page(
                    cache.get(), every, parse_qs(self.path.partition("?")[2]),
                    None if readonly else token, restart, token if allow_freeze and not readonly else None))
            if path == "/status.json":
                return self._send(200, "application/json; charset=utf-8", json.dumps(cache.get(), ensure_ascii=False))
            if path == "/state-hash":
                return self._send(200, "application/json; charset=utf-8", json.dumps({"hash": cache.state_hash()}))
            if path == "/board.js":
                return self._send(200, "application/javascript; charset=utf-8", BOARD_JS)
            if path == "/graphify/html":
                return self._serve_graphify_html(parse_qs(self.path.partition("?")[2]))
            if path == "/spec-doc":
                return self._serve_spec_doc(parse_qs(self.path.partition("?")[2]))
            if path == "/impact":
                return self._serve_impact(parse_qs(self.path.partition("?")[2], keep_blank_values=True))
            return self._send(404, "text/plain; charset=utf-8", "Non trovato.\n")

        def _impact_error(self, code, message):
            return self._send(code, "text/html; charset=utf-8", render_impact_error(message))

        def _serve_impact(self, q):
            """GET /impact?project=<indice>&spec=<ID>[&tab=<tab>]: analisi su richiesta, in sola lettura.

            Nessuna scrittura né token; le analisi girano solo nel thread della richiesta, mai con il lock
            della cache, e in numero limitato. Ogni errore resta confinato in questa pagina."""
            if set(q) - {"project", "spec", "tab"} or any(len(v) != 1 for v in q.values()):
                return self._impact_error(400, "Parametri non validi o ripetuti.")
            proj = (q.get("project") or [""])[0]
            spec_id = (q.get("spec") or [""])[0]
            tab = (q.get("tab") or ["specs"])[0]
            if not re.fullmatch(r"[0-9]{1,8}", proj) or not SDD_SPEC_ID_RE.fullmatch(spec_id) or tab not in PORTAL_TABS:
                return self._impact_error(400, "Progetto, specifica o scheda non validi.")
            index = int(proj)
            if not 0 <= index < len(cache.folders):
                return self._impact_error(404, "Progetto non configurato.")
            if cache.value is None:
                return self._impact_error(503, "Lo stato dei progetti non è ancora disponibile: "
                                               "apri la dashboard, poi riprova.")
            entries = cache.get()
            entry = entries[index] if 0 <= index < len(entries) else None
            data = entry.get("data") if isinstance(entry, dict) else None
            if not isinstance(data, dict):
                return self._impact_error(404, "Stato del progetto non disponibile.")
            specs = [s for s in (data.get("specs") or []) if isinstance(s, dict) and s.get("id") == spec_id]
            if len(specs) != 1:
                return self._impact_error(404, "Specifica non trovata in questo progetto.")
            if not impact_slots.acquire(blocking=False):
                return self._impact_error(503, "Altre analisi sono in corso: riprova tra poco.")
            try:
                folder = cache.folders[index]
                try:
                    snapshot, export = load_impact_modules()
                except Exception:
                    return self._impact_error(503, "Impact Explorer non è disponibile in questa installazione. "
                                                   "La dashboard non è interessata.")
                deadline = time.monotonic() + IMPACT_TIMEOUT
                try:
                    model = snapshot.build_snapshot(folder, data, spec_id, deadline=deadline)
                    html = impact_page_html(model, export, os.path.basename(os.path.abspath(folder)) or folder, tab)
                except Exception as exc:
                    if time.monotonic() >= deadline:
                        return self._impact_error(504, "Analisi interrotta: tempo massimo superato.")
                    if isinstance(exc, snapshot.src.SourceError):
                        return self._impact_error(503, "Le fonti locali non permettono l'analisi di questa specifica.")
                    return self._impact_error(500, "Analisi non riuscita.")
            finally:
                impact_slots.release()
            if len(html) > IMPACT_MAX_BYTES:
                return self._impact_error(500, "Risultato troppo grande.")
            return self._send(200, "text/html; charset=utf-8", html, csp=impact_script_csp(html))

        def _serve_spec_doc(self, q):
            plain = "text/plain; charset=utf-8"
            proj = (q.get("project") or ["0"])[0]
            spec_id = (q.get("spec") or [""])[0]
            doc_name = (q.get("doc") or [""])[0]
            if not re.fullmatch(r"[0-9]{1,8}", proj):
                return self._send(400, plain, "Progetto non valido.\n")
            if not SDD_SPEC_ID_RE.fullmatch(spec_id):
                return self._send(400, plain, "Spec non valida.\n")
            index = int(proj)
            if not 0 <= index < len(cache.folders):
                return self._send(404, plain, "Progetto non configurato.\n")
            entries = cache.get()
            if not 0 <= index < len(entries):
                return self._send(404, plain, "Progetto non disponibile.\n")
            entry = entries[index]
            data = entry.get("data") if isinstance(entry, dict) else None
            if not isinstance(data, dict):
                return self._send(404, plain, "Stato progetto non disponibile.\n")
            spec_obj = next((s for s in (data.get("specs") or [])
                             if isinstance(s, dict) and s.get("id") == spec_id), None)
            if not isinstance(spec_obj, dict) or not isinstance(spec_obj.get("sdd"), dict):
                return self._send(404, plain, "Spec SDD/Walden non trovata.\n")
            sdd = spec_obj["sdd"]
            engine = sdd.get("engine")
            feature = sdd.get("feature")
            if engine not in SDD_DOC_NAMES or doc_name not in SDD_DOC_NAMES[engine]:
                return self._send(400, plain, "Documento non valido.\n")
            commit = (data.get("source") or {}).get("commit", "")
            text, err = safe_read_spec_doc(cache.folders[index], engine, spec_id, doc_name, feature, commit)
            if err == "invalid":
                return self._send(400, plain, "Percorso non valido.\n")
            if err == "unsafe":
                return self._send(403, plain, "Percorso non consentito.\n")
            if err is not None or text is None:
                return self._send(404, plain, "Documento non trovato.\n")
            return self._send(200, plain, text)

        def _serve_graphify_html(self, q):
            plain = "text/plain; charset=utf-8"
            proj = (q.get("project") or ["0"])[0]
            sub = (q.get("repo") or [""])[0]
            if not re.fullmatch(r"[0-9]{1,8}", proj):
                return self._send(400, plain, "Progetto non valido.\n")
            index = int(proj)
            if not 0 <= index < len(cache.folders):
                return self._send(404, plain, "Progetto non configurato.\n")
            hub_folder = cache.folders[index]
            if sub:
                if not re.fullmatch(REPO_NAME_RE, sub):
                    return self._send(400, plain, "Sottorepository non valido.\n")
                settings = taskflow_settings(hub_folder)
                if not settings or sub not in settings.get("repos", []):
                    return self._send(404, plain, "Sottorepository non configurato.\n")
                target, _ = resolve_subrepo_dir(hub_folder, sub, (settings.get("repo_sources") or {}).get(sub, ""))
                if not target:
                    return self._send(404, plain, "Sottorepository non disponibile localmente.\n")
            else:
                target = hub_folder
            html_path = os.path.join(target, GRAPHIFY_OUT, "graph.html")
            if not os.path.isfile(html_path):
                return self._send(404, plain, "Grafo HTML non trovato.\n")
            try:
                content = read_text(html_path)
            except OSError:
                return self._send(500, plain, "Impossibile leggere graph.html.\n")
            data = content.encode("utf-8")
            try:
                self.send_response(200)
                self.send_header("Content-Type", "text/html; charset=utf-8")
                self.send_header("Content-Length", str(len(data)))
                self.send_header("Cache-Control", "no-store")
                self.send_header("X-Content-Type-Options", "nosniff")
                self.end_headers()
                self.wfile.write(data)
            except (BrokenPipeError, ConnectionResetError):
                self.close_connection = True

        def do_POST(self):
            updating = self.path == "/restart-dashboard" and restart is not None
            freezing = self.path == "/action/freeze" and allow_freeze
            backporting = self.path == "/action/backport" and allow_freeze
            confirming = self.path == "/action/confirm-test" and allow_freeze
            configuring = self.path == "/action/repo-branches" and allow_freeze
            flowing = self.path == "/action/spec-flow" and allow_freeze
            graphifying = self.path == "/action/graphify" and allow_freeze
            acting = freezing or backporting or confirming or configuring or flowing or graphifying
            if readonly or (self.path != "/align-develop" and not updating and not acting):
                return self._refuse()
            plain = "text/plain; charset=utf-8"
            host = self.headers.get("Host", "")
            if (not re.fullmatch(r"(?:localhost|127\.0\.0\.1)(?::[0-9]{1,5})?", host)
                    or self.headers.get("Origin") != "http://" + host or not self._referer_ok(host)):
                return self._send(403, plain, "Origine non ammessa.\n")
            length = self.headers.get("Content-Length", "")
            if (self.headers.get("Transfer-Encoding") or not re.fullmatch(r"[0-9]{1,4}", length)
                    or not 0 < int(length) <= (4096 if configuring or flowing else 512)
                    or self.headers.get_content_type() != "application/x-www-form-urlencoded"):
                return self._send(400, plain, "Richiesta non valida.\n")
            self.connection.settimeout(5)
            try:
                fields = parse_qs(self.rfile.read(int(length)).decode('ascii'), keep_blank_values=True,
                                  strict_parsing=True, max_num_fields=8 if configuring else 7 if flowing
                                  else 4 if freezing or graphifying else 3 if backporting or confirming else 2)
            except (OSError, ValueError):
                return self._send(400, plain, "Modulo non valido.\n")
            key = "csrf" if acting else "token"
            if len(fields.get(key, [])) != 1 or not secrets.compare_digest(fields[key][0].encode(), token_bytes):
                return self._send(403, plain, "Token non valido.\n")
            if freezing:
                return self._freeze(fields)
            if backporting:
                return self._backport(fields)
            if confirming:
                return self._confirm_test(fields)
            if graphifying:
                return self._graphify(fields)
            if configuring:
                return self._repo_branches(fields)
            if flowing:
                return self._spec_flow(fields)
            if updating:
                if set(fields) != {"token"}:
                    return self._send(400, plain, "Modulo di riavvio non valido.\n")
                return self._restart_dashboard()
            repo = fields.get("repo", [])
            if set(fields) != {"repo", "token"} or len(repo) != 1 or not re.fullmatch(r"[0-9]{1,8}", repo[0]):
                return self._send(400, plain, "Repository non valido.\n")
            index = int(repo[0])
            if not 0 <= index < len(cache.folders):
                return self._send(404, plain, "Repository non configurato.\n")
            if restart is not None:
                if not restart.guard.acquire(blocking=False):
                    return self._send(409, plain, "Un aggiornamento della postazione è già in corso.\n")
                try:
                    cache.align(index)
                finally:
                    restart.guard.release()
            else:
                cache.align(index)
            return self._send(303, plain, "Verifica l'esito nella postazione.\n", location="/")

        def _freeze(self, fields):
            plain = "text/plain; charset=utf-8"
            if set(fields) != {"csrf", "repo", "spec_id", "commit"} or any(len(v) != 1 for v in fields.values()):
                return self._send(400, plain, "Modulo di freeze non valido.\n")
            repo, spec, commit = (fields[k][0] for k in ("repo", "spec_id", "commit"))
            if not (re.fullmatch(r"[0-9]{1,8}", repo) and re.fullmatch(r"SPEC-[0-9]+", spec)
                    and re.fullmatch(r"[0-9a-f]{40}|[0-9a-f]{64}", commit)):
                return self._send(400, plain, "Repository, spec o commit non valido.\n")
            index = int(repo)
            if index >= len(cache.folders):
                return self._send(404, plain, "Repository non configurato.\n")
            cache.start_freeze(index, spec, commit, restart.guard if restart is not None else None)
            return self._send(303, plain, "Freeze avviato: lo stato è nella postazione.\n", location="/")

        def _confirm_test(self, fields):
            plain = "text/plain; charset=utf-8"
            if set(fields) != {"csrf", "repo", "task_id"} or any(len(v) != 1 for v in fields.values()):
                return self._send(400, plain, "Modulo di conferma test non valido.\n")
            repo, task = fields["repo"][0], fields["task_id"][0]
            if not (re.fullmatch(r"[0-9]{1,8}", repo) and re.fullmatch(r"T-[0-9]+-[0-9]+", task)):
                return self._send(400, plain, "Repository o task non valido.\n")
            index = int(repo)
            if index >= len(cache.folders):
                return self._send(404, plain, "Repository non configurato.\n")
            cache.start_confirm_test(index, task, restart.guard if restart is not None else None)
            return self._send(303, plain, "Conferma test avviata: lo stato è nella postazione.\n", location="/")

        def _backport(self, fields):
            plain = "text/plain; charset=utf-8"
            if set(fields) != {"csrf", "repo", "task_id"} or any(len(v) != 1 for v in fields.values()):
                return self._send(400, plain, "Modulo di backport non valido.\n")
            repo, task = fields["repo"][0], fields["task_id"][0]
            if not (re.fullmatch(r"[0-9]{1,8}", repo) and re.fullmatch(r"T-[0-9]+-[0-9]+", task)):
                return self._send(400, plain, "Repository o task non valido.\n")
            index = int(repo)
            if index >= len(cache.folders):
                return self._send(404, plain, "Repository non configurato.\n")
            cache.start_backport(index, task, restart.guard if restart is not None else None)
            return self._send(303, plain, "Backport avviato: lo stato è nella postazione.\n", location="/")

        def _graphify(self, fields):
            plain = "text/plain; charset=utf-8"
            allowed = {"csrf", "repo", "mode", "subrepo"}
            required = {"csrf", "repo", "mode"}
            if not (required <= set(fields) <= allowed) or any(len(v) != 1 for v in fields.values()):
                return self._send(400, plain, "Modulo del grafo non valido.\n")
            repo, mode = fields["repo"][0], fields["mode"][0]
            subrepo = fields.get("subrepo", [""])[0]
            if not (re.fullmatch(r"[0-9]{1,8}", repo) and mode in ("create", "update")):
                return self._send(400, plain, "Repository o modalità non valida.\n")
            if subrepo and not re.fullmatch(REPO_NAME_RE, subrepo):
                return self._send(400, plain, "Sottorepository non valido.\n")
            index = int(repo)
            if index >= len(cache.folders):
                return self._send(404, plain, "Repository non configurato.\n")
            if subrepo:
                settings = taskflow_settings(cache.folders[index])
                if not settings or subrepo not in settings.get("repos", []):
                    return self._send(404, plain, "Sottorepository non configurato.\n")
            cache.start_graphify(index, mode, restart.guard if restart is not None else None, subrepo)
            return self._send(303, plain, "Grafo avviato: lo stato è nella postazione.\n", location="/")

        def _guarded(self, work):
            """Esegue una modifica sincrona fuori da un riavvio della postazione; None se il riavvio è in corso."""
            if restart is None:
                return work()
            if not restart.guard.acquire(blocking=False):
                return None
            try:
                return work()
            finally:
                restart.guard.release()

        def _config_reply(self, rejected, location):
            plain = "text/plain; charset=utf-8"
            if rejected is None:
                return self._send(409, plain, "Un aggiornamento della postazione è già in corso.\n")
            if rejected:
                return self._send(400, plain, rejected + "\n")
            return self._send(303, plain, "Esito nella postazione.\n", location=location)

        def _form_target(self, fields, expected):
            """(indice del progetto, commit, nome del repo) se il modulo ha esattamente i campi attesi, validi."""
            if set(fields) != expected or any(len(v) != 1 for v in fields.values()):
                return None
            repo, commit, name = (fields[k][0] for k in ("repo", "commit", "repo_name"))
            if not (re.fullmatch(r"[0-9]{1,8}", repo) and re.fullmatch(r"[0-9a-f]{40}|[0-9a-f]{64}", commit)
                    and re.fullmatch(REPO_NAME_RE, name)):
                return None
            return int(repo), commit, name

        def _repo_branches(self, fields):
            plain = "text/plain; charset=utf-8"
            target = self._form_target(fields, {"csrf", "repo", "commit", "repo_name"}
                                       | {field for _key, field, _hint in REPO_BRANCH_FIELDS})
            if target is None:
                return self._send(400, plain, "Modulo dei rami non valido.\n")
            index, commit, name = target
            values = {}
            for key, field, _hint in REPO_BRANCH_FIELDS:
                value = fields[field][0]
                value = branch_list(value) if key == "HOTFIX_MERGE_INTO" else value.strip(" ")
                if value is None or (value and key != "HOTFIX_MERGE_INTO" and not valid_branch_name(value)):
                    return self._send(400, plain, "Nome di ramo non valido per {}_{}.\n".format(key, name))
                values[key] = value
            if index >= len(cache.folders):
                return self._send(404, plain, "Repository non configurato.\n")
            return self._config_reply(self._guarded(
                lambda: cache.configure_repo_branches(index, commit, name, values)), "/")

        def _spec_flow(self, fields):
            plain = "text/plain; charset=utf-8"
            target = self._form_target(fields, {"csrf", "repo", "commit", "repo_name", "spec_id",
                                                "base_branch", "merge_into"})
            if target is None or not re.fullmatch(r"SPEC-[0-9]{1,8}", fields["spec_id"][0]):
                return self._send(400, plain, "Modulo dei rami della spec non valido.\n")
            index, commit, name = target
            spec, base = fields["spec_id"][0], fields["base_branch"][0].strip(" ")
            merge = fields["merge_into"][0].strip(" ")
            merge = merge if merge == "none" else branch_list(merge)
            if (base and not valid_branch_name(base)) or merge is None:
                return self._send(400, plain, "Nome di ramo non valido in base_branch o merge_into.\n")
            if index >= len(cache.folders):
                return self._send(404, plain, "Repository non configurato.\n")
            return self._config_reply(self._guarded(
                lambda: cache.update_spec_flow(index, commit, spec, name, base, merge)),
                "/#spec-dialog-{}-{}".format(index, spec))

        def _referer_ok(self, host):
            # Referer facoltativo (alcuni browser lo omettono), ma se c'è deve essere questa postazione.
            referer = self.headers.get("Referer")
            if referer is None:
                return True
            try:
                parts = urlsplit(referer)
            except ValueError:
                return False
            return parts.scheme == "http" and parts.netloc == host

        def _restart_dashboard(self):
            plain = "text/plain; charset=utf-8"
            if not restart.guard.acquire(blocking=False):
                return self._send(409, plain, "Un aggiornamento della postazione è già in corso.\n")
            replaced = False
            try:
                # Niente fetch del refresh mentre il clone di origine è in pull.
                with cache.lock:
                    problem = restart.update()
                if problem:
                    return self._send(409, "text/html; charset=utf-8",
                                      '<!doctype html><html lang="it"><meta charset="utf-8">'
                                      '<h1>Dashboard non riavviata</h1><p>{}</p>'
                                      '<a href="/">Torna alla dashboard</a>'.format(e(problem)))
                replaced = True
                # Prima del redirect smetti di accettare richieste su questo worker.
                self.server.shutdown()
                return self._send(303, plain, "Dashboard aggiornata.\n", location="/")
            finally:
                if not replaced:
                    restart.guard.release()

        def _refuse(self):
            self._send(405, "text/plain; charset=utf-8", "Metodo non ammesso.\n")

        do_PUT = do_DELETE = do_PATCH = _refuse

    return Handler


class DashboardRestart:
    """La richiesta HTTP può usare soltanto il clone del renderer e il suo supervisore."""

    def __init__(self, control, restarted):
        self.control, self.restarted = control, restarted
        self.root = os.path.dirname(os.path.dirname(os.path.realpath(__file__)))
        self.guard = threading.Lock()
        commit = git_develop(self.root, "rev-parse", "--verify", "HEAD")
        self.commit = commit.stdout.strip() if commit is not None and commit.returncode == 0 else ""

    def update(self):
        repo = git_develop(self.root, "rev-parse", "--show-toplevel")
        if repo is None or repo.returncode != 0 or os.path.realpath(repo.stdout.strip()) != self.root:
            return "Il clone che esegue la dashboard non è un checkout Git verificabile."
        problem = checkout_blocker(self.root)
        if problem:
            return problem
        fetched = git_develop(self.root, "fetch", "--no-tags", "origin",
                              "refs/heads/develop:refs/remotes/origin/develop", timeout=35)
        if fetched is None or fetched.returncode != 0:
            return "origin/develop non raggiungibile o non disponibile."
        ahead = git_develop(self.root, "rev-list", "--count", "refs/remotes/origin/develop..refs/heads/develop")
        if ahead is None or ahead.returncode != 0:
            return "Impossibile confrontare develop con origin/develop."
        if ahead.stdout.strip() != "0":
            return "develop è avanti o divergente: conserva prima i commit locali."
        problem = checkout_blocker(self.root)
        if problem:
            return problem
        pull = git_develop(self.root, "-c", "merge.autostash=false", "-c", "submodule.recurse=false",
                           "-c", "credential.interactive=false", "pull", "--ff-only", "--no-rebase",
                           "origin", "develop", timeout=60)
        if pull is None or pull.returncode != 0:
            return "Pull fast-forward non riuscito: verifica origin/develop e lo stato del checkout."
        problem = checkout_blocker(self.root)
        if problem:
            return problem
        counts = git_develop(self.root, "rev-list", "--left-right", "--count",
                             "refs/heads/develop...refs/remotes/origin/develop")
        if counts is None or counts.returncode != 0 or counts.stdout.split() != ["0", "0"]:
            return "develop non risulta allineato dopo il pull: il processo non è stato sostituito."
        try:
            self.control.sendall(b"U")
            if self.control.recv(1) == b"S":
                return ""
        except OSError:
            pass
        return "La nuova versione non è partita. La dashboard precedente resta attiva; controlla il log di avvia.sh."


def stop_worker(worker, grace=0):
    process, control = worker
    try:
        if grace:
            try:
                process.wait(timeout=grace)
            except subprocess.TimeoutExpired:
                pass
        if process.poll() is None:
            process.terminate()
            try:
                process.wait(timeout=2)
            except subprocess.TimeoutExpired:
                process.kill()
                process.wait()
    finally:
        control.close()


def start_worker(listener, folders, every, restarted=False, allow_freeze=False, auto_graphify=True):
    # Il listener resta aperto nel supervisore e passa al nuovo worker senza bind.
    control, child = socket.socketpair()
    process = None
    started = False
    try:
        fds = listener.fileno(), child.fileno()
        cmd = [sys.executable, os.path.realpath(__file__), "--restart-worker", *map(str, fds),
               "--every", str(every)]
        if restarted:
            cmd.append("--restarted")
        if allow_freeze:
            cmd.append("--allow-freeze")
        if not auto_graphify:
            cmd.append("--no-auto-graphify")
        process = subprocess.Popen(cmd + ["--", *folders], pass_fds=fds)
        child.close()
        control.settimeout(8)
        if control.recv(1) != b"R":
            raise OSError("Worker non pronto")
        control.sendall(b"G")
        if control.recv(1) != b"A":
            raise OSError("Worker non avviato")
        control.settimeout(None)
        started = True
        return process, control
    finally:
        child.close()
        if not started:
            if process is not None:
                stop_worker((process, control))
            else:
                control.close()


def supervise_dashboard(port, folders, every, open_browser=False, allow_freeze=False, auto_graphify=True):
    """Mantiene PID e listener di avvia.sh; sostituisce il worker solo dopo il suo handshake."""
    def terminate(_signal, _frame):
        raise SystemExit(0)

    signal.signal(signal.SIGTERM, terminate)
    active = replacement = None
    with socket.create_server((HOST, port)) as listener:
        try:
            active = start_worker(listener, folders, every, allow_freeze=allow_freeze, auto_graphify=auto_graphify)
            url = "http://{}:{}/".format(HOST, listener.getsockname()[1])
            print(url, flush=True)
            if open_browser:
                webbrowser.open(url)
            while active[1].recv(1) == b"U":
                try:
                    replacement = start_worker(listener, folders, every, restarted=True,
                                               allow_freeze=allow_freeze, auto_graphify=auto_graphify)
                except OSError as error:
                    print("Riavvio dashboard non riuscito: {}".format(error), file=sys.stderr, flush=True)
                    active[1].sendall(b"F")
                    continue
                try:
                    active[1].sendall(b"S")
                except OSError:
                    pass  # Il worker in uscita può aver già perso la connessione.
                stop_worker(active, grace=5)
                active, replacement = replacement, None
        finally:
            for worker in (active, replacement):
                if worker is not None:
                    stop_worker(worker)
    return 0


def run_worker(fds, folders, every, restarted, allow_freeze=False, auto_graphify=True):
    listen_fd, control_fd = fds
    with socket.socket(fileno=control_fd) as control:
        restart = DashboardRestart(control, restarted)
        handler = make_handler(Cache(folders, every, auto_graphify=auto_graphify), every, restart,
                               allow_freeze=allow_freeze)
        with ThreadingHTTPServer((HOST, 0), handler, bind_and_activate=False) as server:
            server.socket.close()
            server.socket = socket.socket(fileno=listen_fd)
            server.server_address = server.socket.getsockname()
            server.server_name, server.server_port = server.server_address[:2]
            # Il POST in uscita deve poter inviare il redirect dopo lo shutdown.
            server.daemon_threads = False
            render_page([{"folder": folders[0], "data": {}}], every, restart=restart)
            control.sendall(b"R")
            if control.recv(1) != b"G":
                return 1
            control.sendall(b"A")
            server.serve_forever()
    return 0


def main(argv=None):
    parser = argparse.ArgumentParser(description="La postazione in una pagina del browser locale.")
    parser.add_argument("--port", type=int, default=4790)
    parser.add_argument("--every", type=int, default=20, help="secondi interi tra un controllo cache e l'altro, da 1 a 3600 (20)")
    parser.add_argument("--open", action="store_true", help="apre il browser di questa macchina")
    parser.add_argument("--managed-restart", action="store_true", help="abilita aggiornamento e riavvio (macOS/Linux)")
    parser.add_argument("--no-auto-graphify", action="store_true", help="disabilita l'auto-aggiornamento in background di Graphify")
    parser.add_argument("--restart-worker", nargs=2, type=int, help=argparse.SUPPRESS)
    parser.add_argument("--restarted", action="store_true", help=argparse.SUPPRESS)
    policy = parser.add_mutually_exclusive_group()
    policy.add_argument("--allow-freeze", action="store_true", help="consente il freeze esplicito dalla postazione")
    policy.add_argument("--readonly", action="store_true", help="disabilita tutte le azioni POST")
    parser.add_argument("folders", nargs="*")
    args = parser.parse_args(argv)
    if not (1 <= args.every <= 3600) or not (0 <= args.port <= 65535):
        parser.error("--every deve essere un intero fra 1 e 3600 e --port fra 0 e 65535")
    folders = args.folders or [os.path.dirname(os.path.dirname(os.path.abspath(__file__)))]
    folders = [os.path.abspath(f) for f in folders]
    auto_graphify = not args.no_auto_graphify
    try:
        if args.restart_worker:
            return run_worker(args.restart_worker, folders, args.every, args.restarted, args.allow_freeze, auto_graphify)
        if args.managed_restart and not args.readonly and os.name == "posix":
            return supervise_dashboard(args.port, folders, args.every, args.open, args.allow_freeze, auto_graphify)
        server = ThreadingHTTPServer((HOST, args.port), make_handler(
            Cache(folders, args.every, auto_graphify=auto_graphify), args.every,
            allow_freeze=args.allow_freeze, readonly=args.readonly))
    except OSError as exc:
        print("Non posso ascoltare su {}:{}: {}".format(HOST, args.port, exc), file=sys.stderr)
        return 1
    url = "http://{}:{}/".format(HOST, server.server_address[1])
    print(url, flush=True)
    if args.open:
        webbrowser.open(url)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        server.server_close()
    return 0


if __name__ == "__main__":
    if len(sys.argv) in (3, 4) and sys.argv[1] == "--layer-rows":
        layer_rows(*sys.argv[2:])
    else:
        sys.exit(main())
