#!/bin/zsh
# Builds build/Bloodissant.app. Set SIGN_ID to a code-signing identity so macOS keeps permissions across rebuilds.
set -euo pipefail
cd "$(dirname "$0")"
blood="${BLOOD:-blood}"
app=build/Bloodissant.app
mkdir -p build
"$blood" build app.main --release -o build/bloodissant
"$blood" build tune --release --emit cdylib -o build/libtune.dylib
strip -x build/libtune.dylib 2>/dev/null
codesign --force --sign "${SIGN_ID:--}" build/libtune.dylib
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" "$app/Contents/Frameworks"
cp build/bloodissant "$app/Contents/MacOS/"
cp build/libtune.dylib "$app/Contents/Frameworks/"
cp resources/Info.plist "$app/Contents/"
cp LICENSE NOTICE.md resources/templates/Blank.* resources/agent-prices.json "$app/Contents/Resources/"
strip -x "$app/Contents/MacOS/bloodissant"
codesign --force --sign "${SIGN_ID:--}" "$app"
codesign --verify --strict "$app"
echo "$app $(du -sk "$app" | cut -f1) KB"
