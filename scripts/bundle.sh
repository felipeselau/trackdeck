#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

source identity.env
app="dist/$APP_NAME.app"
build=.build-release

swift build -c release --scratch-path "$build" --product Trackdeck
binary="$(swift build -c release --scratch-path "$build" --show-bin-path)/Trackdeck"

rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$binary" "$app/Contents/MacOS/$APP_NAME"
plist="$app/Contents/Info.plist"
cp Resources/Info.plist "$plist"
for key in CFBundleName CFBundleDisplayName CFBundleExecutable; do
    plutil -replace "$key" -string "$APP_NAME" "$plist"
done
plutil -replace CFBundleIdentifier -string "$APP_BUNDLE_ID" "$plist"
plutil -replace AppSettingsFolder -string "$APP_SETTINGS_FOLDER" "$plist"
printf 'APPL????' > "$app/Contents/PkgInfo"

for strings in Resources/*.lproj; do
    [[ -d "$strings" ]] && cp -R "$strings" "$app/Contents/Resources/"
done
if [[ -f Resources/AppIcon.icns ]]; then
    cp Resources/AppIcon.icns "$app/Contents/Resources/AppIcon.icns"
else
    echo "warning: Resources/AppIcon.icns is missing, so the app has no icon" >&2
fi

plutil -lint "$plist" > /dev/null
find "$app/Contents/Resources" -name '*.strings' -exec plutil -lint -s {} +
xattr -cr "$app"

identity="${APP_SIGN_IDENTITY:-}"
if [[ -z "$identity" ]]; then
    identity="$(security find-identity -v -p codesigning | awk '/"Apple Development/ { print $2; exit }')"
fi
options=(--force --options runtime)
if [[ -z "$identity" ]]; then
    echo "warning: no signing identity found, signing ad hoc; macOS will ask for Accessibility again after every build" >&2
    identity=-
elif [[ -n "${APP_SIGN_TIMESTAMP:-}" ]]; then
    options+=(--timestamp)
else
    options+=(--timestamp=none)
fi

codesign "${options[@]}" --sign "$identity" "$app"
codesign --verify --strict "$app"
echo "$app"
