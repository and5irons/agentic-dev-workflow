#!/usr/bin/env bash
# network:<host>[:porta] — raggiungibilità, con limite di tempo. Nessun dato inviato oltre la connessione.
. "$(dirname "$0")/../_lib.sh"
target="${1:-}"; [ -n "$target" ] || manca "host non indicato" "usa network:<host>, es. network:maven.google.com"
host="${target%%:*}"; port="${target#*:}"; [ "$port" != "$target" ] || port=443
case "$port" in ''|*[!0-9]*) manca "porta non valida in $target" "usa network:<host>:<porta>" ;; esac
if has curl; then
  rc=0; curl -s -o /dev/null --connect-timeout 5 --max-time 8 "https://$host:$port/" 2>/dev/null || rc=$?
  # 6 = nome non risolto, 7 = connessione rifiutata, 28 = tempo scaduto; ogni altro esito vuol dire che si è collegato.
  case "$rc" in 6|7|28) manca "$host:$port non raggiungibile" "controlla rete, proxy o VPN (HTTPS_PROXY) e la lista di accesso" ;; esac
  ok "$host:$port raggiungibile"
fi
if has nc; then nc -z -w 5 "$host" "$port" >/dev/null 2>&1 && ok "$host:$port raggiungibile"
  manca "$host:$port non raggiungibile" "controlla rete, proxy o VPN"; fi
manca "né curl né nc" "installa curl per verificare la rete"
