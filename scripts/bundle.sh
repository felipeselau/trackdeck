#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

app=dist/Orla.app
build=.build-release

swift build -c release --scratch-path "$build" --product Orla
binary="$(swift build -c release --scratch-path "$build" --show-bin-path)/Orla"

rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$binary" "$app/Contents/MacOS/Orla"
cp Resources/Info.plist "$app/Contents/Info.plist"
printf 'APPL????' > "$app/Contents/PkgInfo"

for strings in Resources/*.lproj; do
    [[ -d "$strings" ]] && cp -R "$strings" "$app/Contents/Resources/"
done
if [[ -f Resources/Orla.icns ]]; then
    cp Resources/Orla.icns "$app/Contents/Resources/Orla.icns"
else
    echo "warning: Resources/Orla.icns is missing, so the app has no icon" >&2
fi

plutil -lint "$app/Contents/Info.plist" > /dev/null
find "$app/Contents/Resources" -name '*.strings' -exec plutil -lint -s {} +
xattr -cr "$app"

identity="${ORLA_SIGN_IDENTITY:-}"
if [[ -z "$identity" ]]; then
    identity="$(security find-identity -v -p codesigning | awk '/"Apple Development/ { print $2; exit }')"
fi
options=(--force --options runtime)
if [[ -z "$identity" ]]; then
    echo "warning: no signing identity found, signing ad hoc; macOS will ask for Accessibility again after every build" >&2
    identity=-
elif [[ -n "${ORLA_SIGN_TIMESTAMP:-}" ]]; then
    options+=(--timestamp)
else
    options+=(--timestamp=none)
fi

codesign "${options[@]}" --sign "$identity" "$app"
codesign --verify --strict "$app"
echo "$app"
