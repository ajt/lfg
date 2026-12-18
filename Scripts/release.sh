#!/bin/bash
# Builds a signed disk image installer at build/LFG-<version>.dmg.
#
# Signs with CODESIGN_IDENTITY if set, otherwise the first Developer ID Application
# identity in the keychain. Set NOTARY_PROFILE to a notarytool keychain profile
# (created with `xcrun notarytool store-credentials`) to also notarize and staple.
set -euo pipefail
cd "$(dirname "$0")/.."

identity="${CODESIGN_IDENTITY:-}"
if [[ -z "$identity" ]]; then
  identity="$(security find-identity -v -p codesigning | sed -n 's/.*"\(Developer ID Application: [^"]*\)".*/\1/p' | head -1)"
fi
if [[ -z "$identity" ]]; then
  echo "error: no Developer ID Application identity found; set CODESIGN_IDENTITY" >&2
  exit 1
fi

./Scripts/bundle.sh

app="build/LFG.app"
version="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$app/Contents/Info.plist")"
dmg="build/LFG-$version.dmg"
staging="build/dmg"

# Distribution builds need the hardened runtime and a secure timestamp.
codesign --force --options runtime --timestamp --sign "$identity" "$app"
codesign --verify --strict "$app"

rm -rf "$staging" "$dmg"
mkdir -p "$staging"
cp -R "$app" "$staging/LFG.app"
ln -s /Applications "$staging/Applications"

hdiutil create -quiet -volname "LFG" -srcfolder "$staging" -format UDZO -ov "$dmg"
rm -rf "$staging"

codesign --force --timestamp --sign "$identity" "$dmg"

if [[ -n "${NOTARY_PROFILE:-}" ]]; then
  xcrun notarytool submit "$dmg" --keychain-profile "$NOTARY_PROFILE" --wait
  xcrun stapler staple "$dmg"
else
  echo "note: not notarized (set NOTARY_PROFILE to notarize)" >&2
fi

echo "Built $dmg"
