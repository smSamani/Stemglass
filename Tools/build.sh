#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
out=build
flags=(-O)
if [[ "${1:-}" == "--test" ]]; then
    out=build/test
    flags=(-D QA Tests/Interface.swift)
fi
app="$out/Stemglass.app"
contents="$app/Contents"
resources="$contents/Resources"
mkdir -p "$contents/MacOS" "$resources" "$out/Stemglass.iconset"
cp Sources/Info.plist "$contents/"
cp Engine/{runtime.json,models.sha256,start.sh,setup.py,split.py} "$resources/"
(cd "$out"; xcrun swift "$OLDPWD/Tools/Icon.swift"; iconutil -c icns Stemglass.iconset -o Stemglass.app/Contents/Resources/Stemglass.icns)
xcrun swiftc -target arm64-apple-macosx26.0 -swift-version 5 "${flags[@]}" Sources/*.swift -o "$contents/MacOS/Stemglass"
plutil -lint "$contents/Info.plist"
codesign --force --sign - --timestamp=none "$app"
codesign --verify --deep --strict --verbose=2 "$app"
