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

UNIVERSAL=1 ./Scripts/bundle.sh

app="build/LFG.app"
version="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$app/Contents/Info.plist")"
dmg="build/LFG-$version.dmg"
staging="build/dmg"
# Work on a scratch image so a failed run never replaces a good installer.
scratch="build/LFG-$version.partial.dmg"

# Distribution builds need the hardened runtime and a secure timestamp.
codesign --force --options runtime --timestamp --sign "$identity" "$app"
codesign --verify --strict "$app"
signature="$(codesign -dvv "$app" 2>&1)"
if [[ "$signature" != *"Authority=Developer ID Application"* ]]; then
  echo "error: '$identity' is not a Developer ID Application identity" >&2
  exit 1
fi
for arch in arm64 x86_64; do
  if ! lipo "$app/Contents/MacOS/LFG" -verify_arch "$arch"; then
    echo "error: the app is missing the $arch slice" >&2
    exit 1
  fi
done

rm -rf "$staging" "$scratch"
mkdir -p "$staging"
cp -R "$app" "$staging/LFG.app"
ln -s /Applications "$staging/Applications"

hdiutil create -quiet -volname "LFG" -srcfolder "$staging" -format UDZO -ov "$scratch"
rm -rf "$staging"

codesign --force --timestamp --sign "$identity" "$scratch"

if [[ -n "${NOTARY_PROFILE:-}" ]]; then
  xcrun notarytool submit "$scratch" --keychain-profile "$NOTARY_PROFILE" --wait
  xcrun stapler staple "$scratch"
else
  echo "note: not notarized (set NOTARY_PROFILE to notarize)" >&2
fi

mv -f "$scratch" "$dmg"
echo "Built $dmg"
