#!/usr/bin/env bash
# Sends synthetic mouse input to the headless desk.app started by tool/dev.sh,
# in logical pixels of its 1680x940 window. A single point is a click; more
# points press at the first, move through the rest and release at the last.
# --hold keeps the button down at the end (to snapshot a drag in flight) and
# --move continues a held drag from the first point, --release lets it go; --hover moves without pressing.
# Usage: tool/pointer.sh "x,y;x,y;…" [--secondary | --hover | --hold | --move | --release]
set -euo pipefail
app="$(cd "$(dirname "$0")/.." && pwd)"
uri="$(cat "$app/.dev/uri")"
path="${1:?usage: tool/pointer.sh \"x,y;x,y;…\" [--secondary | --hover | --hold | --move | --release]}"
mode="${2:-}"
isolate="$(curl -fsS "${uri}getVM" | python3 -c '
import json, sys
vm = json.load(sys.stdin)["result"]
print(next(i["id"] for i in vm["isolates"] if i["name"] == "main"))')"
curl -fsS --get "${uri}ext.desk.pointer" \
  --data-urlencode "isolateId=$isolate" \
  --data-urlencode "path=$path" \
  --data-urlencode "button=$([ "$mode" = --secondary ] && echo secondary || echo primary)" \
  --data-urlencode "hover=$([ "$mode" = --hover ] && echo 1 || echo 0)" \
  --data-urlencode "phase=$(case "$mode" in --hold) echo hold ;; --move) echo move ;; --release) echo up ;; *) echo full ;; esac)" |
  python3 -c 'import json, sys; print(json.load(sys.stdin)["result"])'
