# File incluso da compila.sh, solo per le distribuzioni con aggiornamenti.
: "${PAVO_ED_KEY:?Serve la chiave pubblica di Sparkle}"
: "${PAVO_FEED:?Serve un feed HTTPS}"
: "${VENTAGLIO_SIGN_IDENTITY:?Serve una firma}"
if [[ "$VENTAGLIO_SIGN_IDENTITY" == "-" && "${PAVO_PREPARE:-}" != 1 ]]; then echo "Usare una firma stabile." >&2; exit 4; fi
if [[ ! "$PAVO_FEED" =~ ^https://[a-zA-Z0-9.-]+(:[0-9]+)?/[a-zA-Z0-9._/-]*appcast\.xml$ ||
      ! "$PAVO_ED_KEY" =~ ^[A-Za-z0-9+/]{43}=$ ]]; then echo "Feed o chiave non validi" >&2;exit 4; fi
sdk=$(bash Aggiornamenti/sdk.sh)
plist="$bundle/Contents/Info.plist"
source Aggiornamenti/preferenze.sh
mkdir -p "$bundle/Contents/Frameworks"
ditto "$sdk/LICENSE" "$bundle/Contents/Resources/Crediti/Sparkle.txt"
ditto "$sdk/Sparkle.framework" "$bundle/Contents/Frameworks/Sparkle.framework"
flags=(-Osize -D PAVOBAR_SPARKLE -F "$sdk" -framework Sparkle -Xlinker -rpath -Xlinker @executable_path/../Frameworks)
plutil -replace CFBundleShortVersionString -string "${PAVO_VERSION:-1.3}" "$plist"
plutil -replace CFBundleVersion -string "${PAVO_BUILD:-7}" "$plist"
