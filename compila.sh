#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
out="${1:-$HOME/Desktop/PavoBar.app}"
if [[ -e "$out" || -L "$out" || "$out" != /*.app ]]; then echo "Indica il percorso assoluto di una nuova .app." >&2; exit 1; fi
build=$(mktemp -d "${TMPDIR:-/tmp}/ventaglio-build.XXXXXXXX")
trap 'rm -rf "$build"' EXIT
bundle="$build/PavoBar.app"
mkdir -p "$bundle/Contents/"{MacOS,Resources} "$build/PavoBar.iconset"
cp Info.plist "$bundle/Contents/"
cp -R Crediti "$bundle/Contents/Resources/"
plutil -lint "$bundle/Contents/Info.plist"
swift Strumenti/Icona.swift "$build/PavoBar.iconset"
iconutil -c icns "$build/PavoBar.iconset" -o "$bundle/Contents/Resources/PavoBar.icns"
for cpu in arm64 x86_64; do
    xcrun swiftc -swift-version 5 -target "$cpu-apple-macosx13.0" -Osize -whole-module-optimization -warnings-as-errors Sorgenti/*.swift -o "$build/$cpu"
done
lipo -create "$build/arm64" "$build/x86_64" -output "$bundle/Contents/MacOS/PavoBar"
chmod -R u+rwX,go+rX "$bundle"
codesign --force --sign "${VENTAGLIO_SIGN_IDENTITY:--}" --timestamp=none --options runtime "$bundle"
codesign --verify --strict --verbose=2 "$bundle"
ditto "$bundle" "$out"
codesign --verify --strict "$out"
