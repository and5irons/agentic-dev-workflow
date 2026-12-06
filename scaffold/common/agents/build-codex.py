#!/usr/bin/env python3
"""Genera gli agenti per Codex (TOML) dagli agenti Claude Code (Markdown con front matter).

Uso: python3 agents/build-codex.py   →  agents/codex/<nome>.toml
Campi: name, description, developer_instructions (il corpo del Markdown).
model e skills restano di Claude Code: in Codex valgono la configurazione e le skill installate.
"""
import glob, io, os, re, sys

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "codex")


def toml_str(s):
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"') + '"'


def main():
    os.makedirs(OUT, exist_ok=True)
    n = 0
    for path in sorted(glob.glob(os.path.join(HERE, "*.md"))):
        if os.path.basename(path).upper() == "README.MD":
            continue
        t = io.open(path, encoding="utf-8").read()
        m = re.match(r"^---\n(.*?)\n---\n(.*)$", t, re.S)
        if not m:
            sys.exit("%s: manca il front matter" % path)
        fm, body = m.group(1), m.group(2).strip("\n")
        get = lambda k: (re.search(r"^%s:\s*(.+)$" % k, fm, re.M) or sys.exit("%s: manca %s" % (path, k))).group(1).strip()
        name, desc = get("name"), get("description")
        if "'''" in body:
            sys.exit("%s: il corpo non può contenere '''" % path)
        toml = (
            "# Generato da agents/%s con agents/build-codex.py: non modificare a mano.\n"
            "name = %s\ndescription = %s\ndeveloper_instructions = '''\n%s\n'''\n"
        ) % (os.path.basename(path), toml_str(name), toml_str(desc), body)
        io.open(os.path.join(OUT, name + ".toml"), "w", encoding="utf-8").write(toml)
        n += 1
    print("agents/codex: %d agenti" % n)


if __name__ == "__main__":
    main()
