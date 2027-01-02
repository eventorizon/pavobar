#!/bin/bash
# Crea i soli file da distribuire, senza caricarli su alcun servizio.
# Argomenti 1 app, 2 cartella nuova, 3 app precedente del canale (oppure primo).
set -euo pipefail
umask 077
app="${1:?Indica il percorso assoluto di PavoBar.app}"
output="${2:?Indica una nuova directory assoluta}"
previous="${3:?Indica la copia precedente, oppure primo per iniziare un canale}"
account="${PAVO_ACCOUNT:?Indica la voce dedicata nel Portachiavi}"
[[ "$app" == /*/PavoBar.app && "$output" == /* && ! -e "$output" && ! -L "$output" ]] || exit 2
cd "$(dirname "$0")/.."
sdk=$(bash Aggiornamenti/sdk.sh)
temp=$(mktemp -d /tmp/PavoRelease.XXXXXXXX)
trap 'rm -rf "$temp" "$sdk"' EXIT
readkey(){ plutil -extract "$2" raw -o - "$1/Contents/Info.plist"; }
validate(){
    codesign --verify --deep --strict "$1"
    codesign -dv "$1" 2>&1 | grep -E '^TeamIdentifier=[A-Z0-9]{10}$' >/dev/null
    [[ $(readkey "$1" CFBundleIdentifier) == it.lucademarini.ventaglio ]]
    [[ -d "$1/Contents/Frameworks/Sparkle.framework" ]]
}
validate "$app"
for key in SUVerifyUpdateBeforeExtraction SURequireSignedFeed SUEnableAutomaticChecks SUAutomaticallyUpdate; do
    [[ $(readkey "$app" "$key") == true ]] || exit 3
done
[[ $(readkey "$app" SUAllowsPackageUpdates) == false ]] || exit 3
feed=$(readkey "$app" SUFeedURL)
version=$(readkey "$app" CFBundleVersion)
[[ "$feed" == https://*/appcast.xml && "$version" =~ ^[1-9][0-9]*$ ]] || exit 4
[[ $("$sdk/bin/generate_keys" --account "$account" -p) == "$(readkey "$app" SUPublicEDKey)" ]] || { echo "Chiave del canale diversa."; exit 5; }
if [[ "$previous" != primo ]];then
    validate "$previous"
    old=$(readkey "$previous" CFBundleVersion)
    [[ "$old" =~ ^[1-9][0-9]*$ && "$version" -gt "$old" ]] || exit 6
    for key in SUFeedURL SUPublicEDKey;do [[ $(readkey "$previous" "$key") == "$(readkey "$app" "$key")" ]] || exit 7;done
    req=$(codesign -dr - "$previous" 2>&1|sed -n 's/^designated => //p')
    [[ -n "$req" ]] || exit 8
    codesign --verify --strict -R="$req" "$app"
fi
mkdir "$temp/out"
zip="$temp/out/PavoBar-$version.zip"
ditto -c -k --norsrc --keepParent "$app" "$zip"
"$sdk/bin/generate_appcast" --account "$account" --maximum-deltas 0 --download-url-prefix "${feed%appcast.xml}" "$temp/out"
xml="$temp/out/appcast.xml"
"$sdk/bin/sign_update" --account "$account" --verify "$xml"
sig=$(xmllint --xpath 'string(/rss/channel/item/enclosure/@*[local-name()="edSignature"])' "$xml")
[[ -n "$sig" && "$(xmllint --xpath 'string(/rss/channel/item/enclosure/@url)' "$xml")" == "${feed%appcast.xml}PavoBar-$version.zip" ]] || exit 9
"$sdk/bin/sign_update" --account "$account" --verify "$zip" "$sig"
mkdir "$output"
cp "$zip" "$output/"
cp "$xml" "$output/"
echo "Verificati pacchetto e indice della build $version. Nessun caricamento effettuato."
