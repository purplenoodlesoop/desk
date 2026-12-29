# Signs the newest APK of the CI and the Mac app that `macos-release` made here as updates of desk, and puts
# them with their signed documents into the release `updates`. Then the push service gets the documents, and
# tells every open desk at once. What is already as it should be is left alone, so it may be run again at any
# time, also after it broke off.
#
#   publish-update            on GitHub: from the release `android` to the release `updates`
#   publish-update <folder>   to see what would be there: from the APK in the folder to `updates` in it;
#                             nobody is told
#
# MOLT_KEYS names the folder with the keys, which stays on this Mac. PUSH is the push service, and FILES the
# address that desk downloads from.
set -euo pipefail

app=org.purplenoodlesoop.desk
mac=app/build/macos/desk-macos.zip
keys=${MOLT_KEYS:-$HOME/.config/molt/keys}

fail() {
  printf 'publish-update: %s\n' "$1" >&2
  exit 1
}

folder=
if [ $# != 0 ]; then
  folder=$(cd "$OLDPWD" && cd "$1" && pwd)
  mkdir -p "$folder/updates"
elif ! gh release view updates >/dev/null 2>&1; then
  gh release create updates --latest=false --title updates \
    --notes "What desk updates itself from, signed: \`nix run .#publish-update\` puts it here."
fi

# names RELEASE
names() {
  if [ -z "$folder" ]; then
    gh release view "$1" --json assets --jq '.assets[].name'
  elif [ "$1" = updates ]; then
    ls "$folder/updates"
  else
    ls "$folder"
  fi
}

has() { grep -Fxq "$1" <<<"$(names updates)"; }

# take RELEASE NAME FOLDER
take() {
  if [ -z "$folder" ]; then
    gh release download "$1" --pattern "$2" --dir "$3" --clobber
  elif [ "$1" = updates ]; then
    cp "$folder/updates/$2" "$3/"
  else
    cp "$folder/$2" "$3/"
  fi
}

put() {
  if [ -z "$folder" ]; then
    gh release upload updates "$1" --clobber
  else
    cp "$1" "$folder/updates/"
  fi
}

# The build that is out for a system, or 0.
out() {
  if has "update-$1.txt"; then
    take updates "update-$1.txt" "$work"
    sed -n 's/^build //p' "$work/update-$1.txt"
  else
    echo 0
  fi
}

# tell SYSTEM DOCUMENT: once desk can download what it names. The service takes the same document twice.
tell() {
  [ -z "$folder" ] || return 0
  cmp -s <(curl -fsSL "$FILES/update-$1.txt") "$2" ||
    fail "$1: $FILES does not have this update-$1.txt yet, so no desk is told: run this again"
  molt publish "$2" "$PUSH"
}

# needed SYSTEM BUILD FILE: tells of what is there already, in case that this broke off before it did.
needed() {
  local before
  before=$(out "$1")
  if [ "$before" = "$2" ] && has "$3"; then
    tell "$1" "$work/update-$1.txt"
    printf '%s: build %s is there already\n' "$1" "$2"
    return 1
  fi
  [ "$before" -le "$2" ] || fail "$1: build $before is there, and this one is only $2"
}

# publish SYSTEM BUILD VERSION FILE: the file comes before the document that names it. The document stays
# beside it, because a desk from before the push service looks for it there.
publish() {
  local document
  document=$(molt sign "$keys" "$app" "$1" "$2" "$3" "$4")
  put "$4"
  put "$document"
  tell "$1" "$document"
  printf '%s: build %s (%s) is out\n' "$1" "$2" "$3"
}

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

build=$(names android | sed -n 's/^desk-\([0-9]*\)\.apk$/\1/p' | sort -n | tail -n 1)
[ -n "$build" ] || fail "there is no APK yet: the CI puts it into the release android"
if needed android "$build" desk-android.apk; then
  mkdir "$work/android"
  take android "desk-$build.apk" "$work/android"
  mv "$work/android/desk-$build.apk" "$work/android/desk-android.apk"
  badging=$(aapt2 dump badging "$work/android/desk-android.apk")
  of() { sed -n "1s/.* $1='\([^']*\)'.*/\1/p" <<<"$badging"; }
  manifest=$(aapt2 dump xmltree --file AndroidManifest.xml "$work/android/desk-android.apk")
  grep -Fq '"molt.key"' <<<"$manifest" ||
    fail "the APK of build $build pins no key: it is from before desk updated itself this way"
  [ "$(of versionCode)" = "$build" ] || fail "desk-$build.apk is build $(of versionCode)"
  publish android "$build" "$(of versionName)" "$work/android/desk-android.apk"
fi

if [ ! -e "$mac" ]; then
  echo "macos: there is no $mac; nix run .#macos-release makes it, and then this can be run again" >&2
  exit
fi
/usr/bin/ditto -x -k "$mac" "$work/unpacked"
bundle=$work/unpacked/desk.app
info() { /usr/bin/plutil -extract "$1" raw "$bundle/Contents/Info.plist"; }
/usr/bin/codesign --verify --deep --strict "$bundle"
/usr/bin/xcrun stapler validate -q "$bundle" || fail "Apple has not notarized $mac: nix run .#macos-release"
[[ "$(info MoltKey)" =~ ^[0-9a-f]{64}$ ]] || fail "the Mac app pins no key, and would never take another update"
build=$(info CFBundleVersion)
if needed macos "$build" desk-macos.zip; then
  mkdir "$work/macos"
  cp "$mac" "$work/macos/"
  publish macos "$build" "$(info CFBundleShortVersionString)" "$work/macos/desk-macos.zip"
fi
