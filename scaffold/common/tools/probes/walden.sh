#!/usr/bin/env bash
. "$(dirname "$0")/_lib.sh"
bin="$(find_bin walden "$HOME/.local/bin/walden")" || manca "walden" "installa manualmente walden >= v0.10.4 (PATH o \$HOME/.local/bin/walden)"
raw="$("$bin" version --json 2>&1)" || manca "walden" "'walden version --json' fallito (richiesto >= v0.10.4)"

parse_ver() {
  if has python3; then
    WALDEN_RAW="$raw" python3 - <<'PY'
import json
import os
import re
import sys

raw = os.environ.get("WALDEN_RAW", "")
candidates = []
try:
    data = json.loads(raw)
    if isinstance(data, dict):
        if data.get("ok") is False:
            sys.exit(2)
        res = data.get("result") if isinstance(data.get("result"), dict) else {}
        for val in (
            data.get("version"),
            data.get("cli_version"),
            res.get("version"),
            res.get("cli_version"),
            res.get("summary"),
        ):
            if isinstance(val, str) and val.strip():
                candidates.append(val)
except Exception:
    pass
candidates.append(raw)

ver = None
for text in candidates:
    m = re.search(r"v?(\d+)\.(\d+)\.(\d+)", text)
    if m:
        ver = (int(m.group(1)), int(m.group(2)), int(m.group(3)))
        break

if ver is None:
    sys.exit(2)

print(f"{ver[0]}.{ver[1]}.{ver[2]}")
sys.exit(0 if ver >= (0, 10, 4) else 1)
PY
  else
    printf '%s\n' "$raw" | awk '
      { buf = buf "\n" $0 }
      END {
        if (buf ~ /"ok"[[:space:]]*:[[:space:]]*false/) exit 2
        if (match(buf, /[0-9]+\.[0-9]+\.[0-9]+/)) {
          v = substr(buf, RSTART, RLENGTH)
          split(v, a, ".")
          maj = a[1] + 0; min = a[2] + 0; pat = a[3] + 0
          print maj "." min "." pat
          if (maj > 0 || (maj == 0 && (min > 10 || (min == 10 && pat >= 4)))) exit 0
          exit 1
        }
        exit 2
      }
    '
  fi
}

rc=0
ver="$(parse_ver)" || rc=$?
case "$rc" in
  0) ok "walden v$ver ($bin)" ;;
  1) manca "walden v$ver (< v0.10.4)" "aggiorna manualmente walden a >= v0.10.4" ;;
  *) manca "walden" "versione non rilevabile da 'walden version --json' (richiesto >= v0.10.4)" ;;
esac
