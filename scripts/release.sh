#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
source identity.env

if [[ "${1:-}" == "--help" || "${1:-}" == "-h" ]]; then
    cat <<'HELP'
Builds a copy of the app that other people can install: Developer ID signature, DMG, notarisation.

You need:
  1. A paid Apple Developer Program membership.
  2. A "Developer ID Application" certificate in the login keychain
     (developer.apple.com > Certificates, or Xcode > Settings > Accounts > Manage Certificates).
  3. Notarisation credentials saved once under a profile name. Run it yourself, it asks for the password:
       xcrun notarytool store-credentials app-notary --apple-id YOU --team-id TEAM

Then run: scripts/release.sh
Another profile name: APP_NOTARY_PROFILE=name scripts/release.sh
HELP
    exit 0
fi

profile="${APP_NOTARY_PROFILE:-app-notary}"
identity="$(security find-identity -v -p codesigning | awk '/"Developer ID Application/ { print $2; exit }')"
if [[ -z "$identity" ]]; then
    echo "error: no \"Developer ID Application\" certificate in the keychain. See scripts/release.sh --help" >&2
    exit 1
fi
for tool in notarytool stapler; do
    if ! xcrun --find "$tool" > /dev/null 2>&1; then
        echo "error: $tool is not installed. Install Xcode, then run: sudo xcode-select -s /Applications/Xcode.app" >&2
        exit 1
    fi
done
if ! xcrun notarytool history --keychain-profile "$profile" > /dev/null 2>&1; then
    echo "error: notarisation profile \"$profile\" does not work. See scripts/release.sh --help" >&2
    exit 1
fi

APP_SIGN_IDENTITY="$identity" APP_SIGN_TIMESTAMP=1 scripts/bundle.sh

version="$(plutil -extract CFBundleShortVersionString raw Resources/Info.plist)"
dmg="dist/$APP_NAME-$version.dmg"
staging="$(mktemp -d)"
trap 'rm -rf "$staging"' EXIT
cp -R "dist/$APP_NAME.app" "$staging/"
ln -s /Applications "$staging/Applications"

hdiutil create -volname "$APP_NAME" -srcfolder "$staging" -ov -format UDZO "$dmg"
codesign --force --timestamp --sign "$identity" "$dmg"
xcrun notarytool submit "$dmg" --keychain-profile "$profile" --wait
xcrun stapler staple "$dmg"
spctl --assess --type open --context context:primary-signature "$dmg"
echo "$dmg"
