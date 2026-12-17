#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
Tools/build.sh
cd build
version=$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' Stemglass.app/Contents/Info.plist)
file="Stemglass-$version-macOS-arm64.zip"
ditto -c -k --norsrc --keepParent Stemglass.app "$file"
shasum -a 256 "$file" > SHA256SUMS
unzip -tq "$file"
