#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
if [ "${TRACKDECK_CAPTURE:-}" != "1" ]; then
  echo "Capture runs the app on the person's Mac. Set TRACKDECK_CAPTURE=1 only with their agreement, and use version 0.1.0 or later: older builds draw over the screen." >&2
  exit 1
fi
app="${1:-/Applications/Trackdeck.app}"
binary="$app/Contents/MacOS/$(/usr/libexec/PlistBuddy -c 'Print CFBundleExecutable' "$app/Contents/Info.plist")"
fresh="$(mktemp -d)"
reels="$(mktemp -d)"
trap 'rm -rf "$fresh" "$reels"' EXIT
"$binary" --snapshot "$fresh" >/dev/null
"$binary" --snapshot "$fresh" -snapshotOnly pad- -snapshotScale 6 >/dev/null
"$binary" --film "$reels" -snapshotScale 4 >/dev/null
python3 scripts/blank.py "$fresh" "$reels"
python3 scripts/film.py "$reels" "$fresh"
chmod 755 "$fresh"
mkdir -p captures
rm -rf captures/screens
mv "$fresh" captures/screens
python3 scripts/manifest.py "$app"
echo "$(find captures/screens -type f | wc -l | tr -d ' ') captures"
