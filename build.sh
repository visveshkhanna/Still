#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
swift build -c release
app="$PWD/dist/Still.app"
mkdir -p "$app/Contents/MacOS"
cp "$(swift build -c release --show-bin-path)/Still" "$app/Contents/MacOS/Still"
mkdir -p "$app/Contents/Resources"
cp Sources/Still/Artwork/* "$app/Contents/Resources/"
mkdir -p "$app/Contents/Resources/OpenBot"
cp ThirdParty/OpenBot/{LICENSE,NOTICE} "$app/Contents/Resources/OpenBot/"
cp Info.plist "$app/Contents/Info.plist"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
echo "$app"
