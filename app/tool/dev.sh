#!/usr/bin/env bash
# Runs desk.app in debug with hot reload, headless: no Dock icon, no focus,
# its window far off-screen at 1680x940.
# Usage: tool/dev.sh <DESK_HOME> [entry.dart]
# The entry defaults to lib/main.dart; tool/scroll/dev_scene.dart runs a long
# seeded transcript without deskd. Leaves .dev/ with the run's log, the file
# of commands piped to the flutter daemon, the app id and the VM service URI;
# tool/snap.sh reloads and snapshots through them. Stop it with tool/snap.sh --stop. Needs `nix run .#macos-app`
# once before, for the SDK copy, the pub cache and the Zig wrapper.
set -euo pipefail
home="${1:?usage: tool/dev.sh <DESK_HOME> [entry.dart]}"
target="${2:-lib/main.dart}"
app="$(cd "$(dirname "$0")/.." && pwd)"
cache="${XDG_CACHE_HOME:-$HOME/.cache}/desk"
flutter_root="$(ls -dt "${XDG_CACHE_HOME:-$HOME/.cache}"/core-flake/flutter/*flutter* | grep -v staging | head -1)"
export FLUTTER_ROOT="$flutter_root" PUB_CACHE="$cache/pub-cache"
export PATH="$cache/zig-bin:$flutter_root/bin:$PATH"
dev="$app/.dev"
rm -rf "$dev"
mkdir -p "$dev"
touch "$dev/commands"
cd "$app"
(tail -n +1 -f "$dev/commands" |
  DESK_HEADLESS=1 DESK_HOME="$home" flutter run --machine -d macos --debug -t "$target" \
    >"$dev/log" 2>&1) &
echo $! >"$dev/pid"
for _ in $(seq 1 600); do
  ws="$(grep -oE '"wsUri":"ws://127\.0\.0\.1:[0-9]+/[^"]+/ws"' "$dev/log" | head -1 || true)"
  app_id="$(grep -oE '"event":"app.started","params":\{"appId":"[^"]+"' "$dev/log" | head -1 | sed -E 's/.*"appId":"([^"]+)"/\1/' || true)"
  if [ -n "$ws" ] && [ -n "$app_id" ]; then
    uri="$(echo "$ws" | sed -E 's/"wsUri":"ws:(.*)ws"/http:\1/')"
    echo "$uri" >"$dev/uri"
    echo "$app_id" >"$dev/app"
    echo "$uri"
    exit 0
  fi
  if ! kill -0 "$(cat "$dev/pid")" 2>/dev/null; then
    pkill -f "tail -n [+]1 -f $dev/commands" || true
    cat "$dev/log" >&2
    exit 1
  fi
  sleep 0.5
done
echo "flutter run did not print a VM service URI; see $dev/log" >&2
exit 1
