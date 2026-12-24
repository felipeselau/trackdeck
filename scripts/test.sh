#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

developer=/Library/Developer/CommandLineTools/Library/Developer
flags=()
if [[ "$(xcode-select -p 2>/dev/null)" == /Library/Developer/CommandLineTools* && -d "$developer/Frameworks/Testing.framework" ]]; then
    flags=(
        -Xswiftc -F -Xswiftc "$developer/Frameworks"
        -Xswiftc -Xfrontend -Xswiftc -disable-cross-import-overlays
        -Xlinker -F -Xlinker "$developer/Frameworks"
        -Xlinker -rpath -Xlinker "$developer/Frameworks"
        -Xlinker -rpath -Xlinker "$developer/usr/lib"
    )
fi
exec swift test ${flags[@]+"${flags[@]}"} "$@"
