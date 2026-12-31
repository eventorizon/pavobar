#!/bin/bash
# Build locally into this user's Applications folder. Never launch, replace or grant permissions.
set -euo pipefail
cd "$(dirname "$0")"
fail() { printf '%s\n' "$1" >&2; exit 1; }
[[ "$#" == 0 ]] || fail 'Usage: bash install.sh'
[[ "$(uname -s)" == Darwin ]] || fail 'PavoBar requires macOS.'
[[ "$EUID" != 0 ]] || fail 'Run as your user, without sudo.'
[[ -n "${HOME:-}" && "$HOME" == /* && "$HOME" != / ]] || fail 'An absolute user home is required.'
out="$HOME/Applications/PavoBar.app"
[[ ! -e "$out" && ! -L "$out" ]] || fail "Already exists: $out. See the update instructions in README.md."
if [[ -z "${DEVELOPER_DIR:-}" && -x /Applications/Xcode.app/Contents/Developer/Toolchains/XcodeDefault.xctoolchain/usr/bin/swiftc ]]; then
    export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
fi
if ! /usr/bin/xcode-select -p >/dev/null 2>&1 ||
   ! /usr/bin/xcrun --find swiftc >/dev/null 2>&1; then
    fail 'Install Xcode or matching Command Line Tools for Xcode, then try again.'
fi
if ! /usr/bin/xcrun swiftc -typecheck - <<< 'import AppKit' ; then
    fail 'Swift could not load AppKit. Check your Xcode and macOS SDK versions. See README.md.'
fi
mkdir -p "$HOME/Applications"
bash compila.sh "$out"
printf 'Built %s\nOpen it with Finder or run\n  open "$HOME/Applications/PavoBar.app"\n' "$out"
