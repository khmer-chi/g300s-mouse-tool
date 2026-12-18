#!/bin/bash
# Build "G300s Config.app" (display name 「G300s 設定」) with SwiftPM and zip it
# for GitHub Releases. Output: build/G300s Config.app, build/G300s-Config-<ver>.zip
#
# Usage: scripts/build-app.sh [version]     (default version: 1.0.0)
# On machines with heavy-run, wrap it: heavy-run -q scripts/build-app.sh
set -euo pipefail

cd "$(dirname "$0")/.."
VERSION="${1:-1.0.0}"
APP_NAME="G300s Config"
DISPLAY_NAME="G300s 設定"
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
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources/zh-Hant.lproj"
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
  <key>CFBundleDevelopmentRegion</key><string>zh_TW</string>
  <key>CFBundleLocalizations</key><array><string>zh-Hant</string></array>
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
printf '"CFBundleDisplayName" = "%s";\n"CFBundleName" = "%s";\n' "$DISPLAY_NAME" "$DISPLAY_NAME" \
  > "$APP/Contents/Resources/zh-Hant.lproj/InfoPlist.strings"

echo "==> ad-hoc codesign"
codesign -s - --force --deep "$APP"
codesign --verify --deep --strict "$APP"

ZIP="$BUILD_DIR/G300s-Config-$VERSION.zip"
rm -f "$ZIP"
ditto -c -k --keepParent "$APP" "$ZIP"
echo "==> done"
echo "    app: $APP"
echo "    zip: $ZIP"
