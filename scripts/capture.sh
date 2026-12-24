#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
app="${1:-/Applications/Trackdeck.app}"
binary="$app/Contents/MacOS/$(/usr/libexec/PlistBuddy -c 'Print CFBundleExecutable' "$app/Contents/Info.plist")"
fresh="$(mktemp -d)"
"$binary" --snapshot "$fresh" >/dev/null
count="$(find "$fresh" -name '*.png' | wc -l | tr -d ' ')"
[ "$count" -gt 0 ] || { echo "The app wrote no pictures." >&2; exit 1; }
rm -rf captures/screens
mkdir -p captures
mv "$fresh" captures/screens
python3 scripts/manifest.py "$app"
echo "$count captures"
