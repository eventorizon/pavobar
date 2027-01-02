#!/bin/bash
# Usa solo app sintetiche, un server con indirizzo di loopback e una chiave effimera.
set -euo pipefail
umask 077
cd "$(dirname "$0")/.."
project="$PWD"
sdk=$(bash Aggiornamenti/sdk.sh)
dir=$(mktemp -d /tmp/PavoTrial.XXXXXXXX)
trap 'rm -rf "$dir" "$sdk"' EXIT
cd "$dir"
ln -s "$sdk" sdk
cp "$project"/Aggiornamenti/{Probe.swift,trial.py,testkey.swift,selectors.swift} .
swift testkey.swift > test.pub
sources=()
for f in "$project"/Sorgenti/*.swift;do [[ "$f" == */main.swift ]] || sources+=("$f");done
swiftc -D PAVOBAR_SPARKLE -F sdk -framework Sparkle -Xlinker -rpath -Xlinker "$sdk" "${sources[@]}" selectors.swift -o checkUI
./checkUI
app=local/Probe.app
mkdir -p "$app/Contents/MacOS"
ditto "$sdk/Sparkle.framework" "$app/Contents/Frameworks/Sparkle.framework"
swiftc -F sdk -framework Sparkle -Xlinker -rpath -Xlinker @executable_path/../Frameworks Probe.swift -o "$app/Contents/MacOS/Probe"
plist="$app/Contents/Info.plist"
cp "$project/Info.plist" "$plist"
PAVO_ED_KEY=$(cat test.pub)
PAVO_FEED=https://example.invalid/appcast.xml
source "$project/Aggiornamenti/preferenze.sh"
python3 trial.py
for condition in badfeed badzip old empty; do python3 trial.py "$condition"; done
