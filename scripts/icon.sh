#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

source identity.env
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
binary="${1:-dist/$APP_NAME.app/Contents/MacOS/$APP_NAME}"
"$binary" --identity docs/identity
"$binary" --icon "$work/AppIcon.iconset"
iconutil --convert icns --output Resources/AppIcon.icns "$work/AppIcon.iconset"
echo Resources/AppIcon.icns
