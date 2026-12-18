#!/bin/bash
# Builds LFG and wraps it in build/LFG.app.
# Signs with CODESIGN_IDENTITY if set, otherwise the first Apple Development identity in
# the keychain, otherwise ad-hoc. A stable identity keeps macOS permissions across rebuilds.
set -euo pipefail
cd "$(dirname "$0")/.."

# UNIVERSAL=1 builds for both Apple silicon and Intel; the default is this Mac's architecture.
build=(swift build -c release)
if [[ -n "${UNIVERSAL:-}" ]]; then
  build+=(--arch arm64 --arch x86_64)
fi
"${build[@]}"
binary="$("${build[@]}" --show-bin-path)/LFG"

app="build/LFG.app"
rm -rf "$app" build/AppIcon.iconset
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"

cp "$binary" "$app/Contents/MacOS/LFG"
cp Support/Info.plist "$app/Contents/Info.plist"

swift Scripts/make-icon.swift build/AppIcon.iconset
iconutil -c icns build/AppIcon.iconset -o "$app/Contents/Resources/AppIcon.icns"

identity="${CODESIGN_IDENTITY:-}"
if [[ -z "$identity" ]]; then
  identity="$(security find-identity -v -p codesigning | sed -n 's/.*"\(Apple Development: [^"]*\)".*/\1/p' | head -1)"
fi
if [[ -z "$identity" ]]; then
  identity="-"
fi
codesign --force --sign "$identity" "$app"
echo "Built $app"
