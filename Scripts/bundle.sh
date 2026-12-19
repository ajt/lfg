#!/bin/bash
# Builds LFG and wraps it in build/LFG.app.
# Signs with CODESIGN_IDENTITY if set, otherwise the first Apple Development identity in
# the keychain, otherwise ad-hoc. A stable identity keeps macOS permissions across rebuilds.
# CODESIGN_OPTIONS adds codesign flags, such as the hardened runtime for a release.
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
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" "$app/Contents/Frameworks"

cp "$binary" "$app/Contents/MacOS/LFG"
# SwiftPM links Sparkle but doesn't know about app bundles: embed the framework and tell
# the binary where to find it.
sparkle="$app/Contents/Frameworks/Sparkle.framework"
ditto .build/artifacts/sparkle/Sparkle/Sparkle.xcframework/macos-arm64_x86_64/Sparkle.framework "$sparkle"
# Sparkle's licence asks for its notices to travel with every copy.
cp .build/artifacts/sparkle/Sparkle/LICENSE "$app/Contents/Resources/Sparkle-LICENSE.txt"
install_name_tool -add_rpath @executable_path/../Frameworks "$app/Contents/MacOS/LFG"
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
read -r -a options <<< "${CODESIGN_OPTIONS:-}"
sign=(codesign --force --sign "$identity" ${options[@]+"${options[@]}"})

# Sparkle's helpers have to be signed one by one, innermost first, before the app itself.
"${sign[@]}" "$sparkle/Versions/B/XPCServices/Installer.xpc"
"${sign[@]}" --preserve-metadata=entitlements "$sparkle/Versions/B/XPCServices/Downloader.xpc"
"${sign[@]}" "$sparkle/Versions/B/Autoupdate"
"${sign[@]}" "$sparkle/Versions/B/Updater.app"
"${sign[@]}" "$sparkle"
"${sign[@]}" "$app"
codesign --verify --deep --strict "$app"
echo "Built $app"
