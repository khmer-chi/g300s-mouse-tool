#!/bin/bash
# Build, notarize, staple and publish a GitHub release.
#
#   scripts/release.sh 1.0.0
#
# Needs: a "Developer ID Application" identity in the keychain, and notarytool
# credentials stored once with:
#   xcrun notarytool store-credentials g300s-notary --apple-id <id> --team-id <team>
# Override the profile name with NOTARY_PROFILE=...
set -euo pipefail

VERSION="${1:?usage: scripts/release.sh <version, e.g. 1.0.0>}"
PROFILE="${NOTARY_PROFILE:-g300s-notary}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

if [ -n "$(git status --porcelain --untracked-files=no)" ]; then
  echo "工作目錄有未 commit 的變更，先 commit 再發版。" >&2; exit 1
fi

scripts/build-app.sh "$VERSION"
APP="build/G300s Config.app"
ZIP="build/G300s-Config-$VERSION.zip"

SIGN_INFO=$(codesign -dv --verbose=2 "$APP" 2>&1)
if [[ "$SIGN_INFO" != *"Authority=Developer ID Application"* ]]; then
  echo "App 沒有用 Developer ID 簽章，無法公證。" >&2; exit 1
fi

echo "==> notarize ($PROFILE)"
xcrun notarytool submit "$ZIP" --keychain-profile "$PROFILE" --wait
xcrun stapler staple "$APP"
xcrun stapler validate "$APP"
spctl -a -vv -t exec "$APP"

# Re-zip so the download contains the stapled ticket.
rm -f "$ZIP"
ditto -c -k --keepParent "$APP" "$ZIP"

TAG="v$VERSION"
echo "==> GitHub release $TAG"
git tag -a "$TAG" -m "G300s Config $VERSION" 2>/dev/null || echo "tag $TAG 已存在，沿用"
git push origin "$TAG"
gh release create "$TAG" "$ZIP" --title "G300s Config $VERSION" --notes-file docs/release-notes.md
