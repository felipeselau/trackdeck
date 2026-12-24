#!/bin/bash
set -euo pipefail

if [[ -z "${SIGNING_CERTIFICATE:-}" || -z "${SIGNING_PASSWORD:-}" ]]; then
    echo "error: the SIGNING_CERTIFICATE and SIGNING_PASSWORD secrets are missing. See docs/RELEASING.md" >&2
    exit 1
fi

umask 077
folder="${RUNNER_TEMP:?}"
keychain="$folder/signing.keychain-db"
keychain_password="$(openssl rand -hex 24)"
printf '%s' "$SIGNING_CERTIFICATE" | base64 --decode > "$folder/signing.p12"
security create-keychain -p "$keychain_password" "$keychain"
security set-keychain-settings -lut 3600 "$keychain"
security unlock-keychain -p "$keychain_password" "$keychain"
security import "$folder/signing.p12" -k "$keychain" -P "$SIGNING_PASSWORD" -T /usr/bin/codesign > /dev/null
security set-key-partition-list -S apple-tool:,apple: -s -k "$keychain_password" "$keychain" > /dev/null
rm -f "$folder/signing.p12"
security list-keychains -d user -s "$keychain" $(security list-keychains -d user | tr -d '"')
identity="$(security find-identity -p codesigning "$keychain" | awk '/^ *1\)/ { print $2; exit }')"
[[ -n "$identity" ]] || { echo "error: the certificate has no signing identity" >&2; exit 1; }
echo "ORLA_SIGN_IDENTITY=$identity" >> "${GITHUB_ENV:?}"
