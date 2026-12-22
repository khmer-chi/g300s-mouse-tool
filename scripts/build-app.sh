#!/bin/bash
# Build "G300s Config.app" (localized display name: en "G300s Config", zh-Hant "G300s 設定") with SwiftPM and zip it
# for GitHub Releases. Output: build/G300s Config.app, build/G300s-Config-<ver>.zip
#
# Usage: scripts/build-app.sh [version]     (default version: 1.0.0)
# On machines with heavy-run, wrap it: heavy-run -q scripts/build-app.sh
set -euo pipefail

cd "$(dirname "$0")/.."
VERSION="${1:-1.0.0}"
APP_NAME="G300s Config"
DISPLAY_NAME="G300s Config"      # English / development region
DISPLAY_NAME_ZH="G300s 設定"     # zh-Hant.lproj
BUNDLE_ID="io.github.khmer-chi.g300s"
EXE="G300sApp"
BUILD_DIR="build"
APP="$BUILD_DIR/$APP_NAME.app"
ART="Assets/art"

# Universal (arm64 + x86_64) needs full Xcode; fall back to the native arch.
ARCHS=(--arch arm64 --arch x86_64)
echo "==> swift build -c release ${ARCHS[*]}"
if ! swift build -c release --product "$EXE" "${ARCHS[@]}"; then
  echo "    universal build failed (Command Line Tools only?), building native arch"
  ARCHS=()
  swift build -c release --product "$EXE"
fi
BIN="$(swift build -c release ${ARCHS[@]+"${ARCHS[@]}"} --show-bin-path)/$EXE"

echo "==> assembling $APP"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources/en.lproj" "$APP/Contents/Resources/zh-Hant.lproj"
cp "$BIN" "$APP/Contents/MacOS/$EXE"

ICON_KEYS=""
if [[ -f "$ART/AppIcon.icns" ]]; then
  cp "$ART/AppIcon.icns" "$APP/Contents/Resources/AppIcon.icns"
  ICON_KEYS="  <key>CFBundleIconFile</key><string>AppIcon</string>"
else
  echo "    (no $ART/AppIcon.icns, using generic icon)"
fi
for f in mouse-top.webp mouse-top-hotspots.json; do
  if [[ -f "$ART/$f" ]]; then cp "$ART/$f" "$APP/Contents/Resources/$f"
  else echo "    (no $ART/$f, app will show the button list only)"; fi
done

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleDevelopmentRegion</key><string>en</string>
  <key>CFBundleLocalizations</key><array><string>en</string><string>zh-Hant</string></array>
  <key>CFBundleExecutable</key><string>$EXE</string>
  <key>CFBundleIdentifier</key><string>$BUNDLE_ID</string>
  <key>CFBundleInfoDictionaryVersion</key><string>6.0</string>
  <key>CFBundleName</key><string>$DISPLAY_NAME</string>
  <key>CFBundleDisplayName</key><string>$DISPLAY_NAME</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$VERSION</string>
  <key>CFBundleVersion</key><string>$VERSION</string>
$ICON_KEYS
  <key>LSApplicationCategoryType</key><string>public.app-category.utilities</string>
  <key>LSMinimumSystemVersion</key><string>13.0</string>
  <key>LSHasLocalizedDisplayName</key><true/>
  <key>NSHighResolutionCapable</key><true/>
  <key>NSPrincipalClass</key><string>NSApplication</string>
  <key>NSHumanReadableCopyright</key><string>MIT License. Not affiliated with Logitech.</string>
</dict>
</plist>
PLIST
plutil -lint "$APP/Contents/Info.plist" >/dev/null
# UI strings are compiled into the binary (Sources/G300sCore/Strings.swift); the .lproj
# folders localize the app name and tell macOS which languages the app supports.
printf '"CFBundleDisplayName" = "%s";\n"CFBundleName" = "%s";\n' "$DISPLAY_NAME" "$DISPLAY_NAME" \
  > "$APP/Contents/Resources/en.lproj/InfoPlist.strings"
printf '"CFBundleDisplayName" = "%s";\n"CFBundleName" = "%s";\n' "$DISPLAY_NAME_ZH" "$DISPLAY_NAME_ZH" \
  > "$APP/Contents/Resources/zh-Hant.lproj/InfoPlist.strings"

# Signing identity: a stable identity keeps the Input Monitoring permission across rebuilds
# (ad-hoc signatures change every build, so macOS treats each build as a new app).
#   SIGN_IDENTITY="Developer ID Application: ..." scripts/build-app.sh   use a specific identity
#   SIGN_IDENTITY=- scripts/build-app.sh                                force ad-hoc
# Default: the first "Developer ID Application" identity in the keychain, else ad-hoc.
if [ -z "${SIGN_IDENTITY:-}" ]; then
  SIGN_IDENTITY=$(security find-identity -v -p codesigning 2>/dev/null \
    | sed -n 's/.*"\(Developer ID Application: [^"]*\)".*/\1/p' | head -n1)
  SIGN_IDENTITY=${SIGN_IDENTITY:--}
fi
if [ "$SIGN_IDENTITY" = "-" ]; then
  echo "==> ad-hoc codesign (no Developer ID found; permission resets on every rebuild)"
  codesign -s - --force --deep "$APP"
else
  echo "==> codesign with: $SIGN_IDENTITY"
  # Hardened runtime + secure timestamp so the same build can be notarized for release.
  codesign -s "$SIGN_IDENTITY" --force --deep --options runtime --timestamp "$APP"
fi
codesign --verify --deep --strict "$APP"

ZIP="$BUILD_DIR/G300s-Config-$VERSION.zip"
rm -f "$ZIP"
ditto -c -k --keepParent "$APP" "$ZIP"
echo "==> done"
echo "    app: $APP"
echo "    zip: $ZIP"
