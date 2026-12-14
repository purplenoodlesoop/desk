#!/usr/bin/env bash
# Hot-reloads the headless desk.app started by tool/dev.sh and writes a PNG
# of its window. Usage: tool/snap.sh <out.png> [--no-reload] | tool/snap.sh --stop
set -euo pipefail
app="$(cd "$(dirname "$0")/.." && pwd)"
dev="$app/.dev"
app_id="$(cat "$dev/app")"
send() {
  printf '[{"id":%s,"method":"%s","params":%s}]\n' "$1" "$2" "$3" >>"$dev/commands"
}
if [ "${1:-}" = "--stop" ]; then
  send 1 app.stop "{\"appId\":\"$app_id\"}"
  sleep 3
  pkill -f "tail -n [+]1 -f $dev/commands" || true
  exit 0
fi
out="${1:?usage: tool/snap.sh <out.png> [--no-reload] | tool/snap.sh --stop}"
uri="$(cat "$dev/uri")"
if [ "${2:-}" != "--no-reload" ]; then
  id="$RANDOM$RANDOM"
  send "$id" app.restart "{\"appId\":\"$app_id\",\"fullRestart\":false,\"pause\":false}"
  for _ in $(seq 1 600); do
    reply="$(grep -F "\"id\":$id," "$dev/log" || true)"
    [ -n "$reply" ] && break
    sleep 0.05
  done
  case "$reply" in
    *'"code":0'*) ;;
    *) echo "hot reload failed: ${reply:-no reply}" >&2; exit 1 ;;
  esac
fi
isolate="$(curl -fsS "${uri}getVM" | python3 -c '
import json, sys
vm = json.load(sys.stdin)["result"]
print(next(i["id"] for i in vm["isolates"] if i["name"] == "main"))')"
curl -fsS --get "${uri}ext.desk.snapshot" \
  --data-urlencode "isolateId=$isolate" \
  --data-urlencode "path=$(cd "$(dirname "$out")" && pwd)/$(basename "$out")" |
  python3 -c 'import json, sys; print(json.load(sys.stdin)["result"])'
