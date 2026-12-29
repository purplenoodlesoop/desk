#!/usr/bin/env bash
# Runs the smoke test against the deskd that stands in the folder.
# `nix run .#app-smoke` puts one there and calls this.
set -euo pipefail
folder="${1:?usage: tool/smoke/run.sh <folder>, or nix run .#app-smoke}"
cache="${XDG_CACHE_HOME:-$HOME/.cache}/desk"
flutter_root="$(ls -dt "${XDG_CACHE_HOME:-$HOME/.cache}"/core-flake/flutter/*flutter* | grep -v staging | head -1)"
export FLUTTER_ROOT="$flutter_root" PUB_CACHE="$cache/pub-cache"
export PATH="$cache/zig-bin:$flutter_root/bin:$PATH"
cd "$(dirname "$0")/../.."
# No machine of the owner's is asked, and nothing of theirs is read.
export DESK_HOME="$folder/desk" XDG_CONFIG_HOME="$folder/config" DESK_HEADLESS=1
flutter pub get --offline >/dev/null
flutter test --no-pub tool/smoke/smoke_test.dart
