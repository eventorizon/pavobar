#!/bin/bash
# Pacchetto ufficiale Sparkle. Non installare nella cartella dei sorgenti.
set -euo pipefail
umask 077
cache="${PAVO_SDK_CACHE:-$HOME/Library/Caches/PavoBar/Sparkle-2.11.2}"
sha=5bf1bedbee125ed4de7fa2499969976ba5bd8e2a5bd0c2e3a6ad8757178ac528
mkdir -p "$cache"
cd "$cache"
if [[ ! -s sdk.txz ]];then
    tmp=$(mktemp "$cache/download.XXXXXXXX")
    curl -fsSL --proto '=https' --proto-redir '=https' --max-time 150 'https://github.com/sparkle-project/Sparkle/releases/download/2.11.2/Sparkle-2.11.2.tar.xz' -o "$tmp"
    [[ $(shasum -a 256 "$tmp"|awk '{print $1}') == "$sha" ]] || exit 3
    mv "$tmp" sdk.txz
fi
[[ $(shasum -a 256 sdk.txz|awk '{print $1}') == "$sha" ]] || exit 4
dir=$(mktemp -d "$cache/sdk.XXXXXXXX")
tar -xJf sdk.txz -C "$dir" Sparkle.framework bin LICENSE
codesign --verify --deep --strict "$dir/Sparkle.framework"
echo "$dir"
