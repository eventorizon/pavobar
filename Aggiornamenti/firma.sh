#!/bin/bash
# Firma dal componente più interno verso l'esterno. Nessun servizio di firma remoto.
set -euo pipefail
bundle="${1:?Indica PavoBar.app}"
identity="${VENTAGLIO_SIGN_IDENTITY:--}"
f="$bundle/Contents/Frameworks/Sparkle.framework/Versions/B"
args=(--force --sign "$identity" --options runtime)
if [[ "${PAVO_DEVELOPER_ID:-0}" == 1 ]];then args+=(--timestamp);else args+=(--timestamp=none);fi
if [[ -d "$f" ]];then
    for target in "$f/XPCServices/Downloader.xpc" "$f/XPCServices/Installer.xpc" "$f/Autoupdate" "$f/Updater.app" "$bundle/Contents/Frameworks/Sparkle.framework"; do
        codesign "${args[@]}" --preserve-metadata=entitlements "$target"
    done
fi
codesign "${args[@]}" "$bundle"
codesign --verify --deep --strict --verbose=1 "$bundle"
