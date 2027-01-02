#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
out="${1:-$HOME/Desktop/PavoBar.app}"
if [[ -e "$out" || -L "$out" || "$out" != /*.app ]]; then echo "Indica il percorso assoluto di una nuova .app." >&2; exit 1; fi
build=$(mktemp -d "${TMPDIR:-/tmp}/ventaglio-build.XXXXXXXX")
sdk=""
trap 'rm -rf "$build";if [[ -n "${sdk:-}" && "$sdk" == */sdk.???????? ]];then rm -rf "$sdk";fi' EXIT
bundle="$build/PavoBar.app"
mkdir -p "$bundle/Contents/"{MacOS,Resources} "$build/PavoBar.iconset"
cp Info.plist "$bundle/Contents/"
cp -R Crediti "$bundle/Contents/Resources/"
flags=(-Osize)
if [[ -n "${PAVO_FEED:-}" || -n "${PAVO_ED_KEY:-}" ]];then
    source Aggiornamenti/configura.sh
fi
plutil -lint "$bundle/Contents/Info.plist"
swift Strumenti/Icona.swift "$build/PavoBar.iconset"
iconutil -c icns "$build/PavoBar.iconset" -o "$bundle/Contents/Resources/PavoBar.icns"
for cpu in arm64 x86_64; do
    xcrun swiftc -swift-version 5 -target "$cpu-apple-macosx13.0" "${flags[@]}" -whole-module-optimization -warnings-as-errors Sorgenti/*.swift -o "$build/$cpu"
done
lipo -create "$build/arm64" "$build/x86_64" -output "$bundle/Contents/MacOS/PavoBar"
chmod -R u+rwX,go+rX "$bundle"
if [[ -n "$sdk" ]];then
    bash Aggiornamenti/firma.sh "$bundle"
else
    codesign --force --sign "${VENTAGLIO_SIGN_IDENTITY:--}" --timestamp=none --options runtime "$bundle"
fi
codesign --verify --strict --verbose=2 "$bundle"
if [[ -n "$sdk" && "${PAVO_PREPARE:-}" == 1 ]]; then
    echo "Copia intermedia per la firma su un secondo Mac. Non avviare o distribuire." >&2
elif [[ -n "$sdk" ]];then
    codesign -dv "$bundle" 2>&1 | grep -E '^TeamIdentifier=[A-Z0-9]{10}$' >/dev/null
fi
ditto "$bundle" "$out"
codesign --verify --strict "$out"
