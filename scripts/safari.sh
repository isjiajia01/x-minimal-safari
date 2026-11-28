#!/bin/sh
# Build x–minimal for Safari on macOS.
#
#   scripts/safari.sh            build the Safari bundle (no signing)
#   scripts/safari.sh --xcode    also generate the Xcode project from the bundle
#   scripts/safari.sh --sign     build and sign the extension for local use
#
# Needs Xcode (with command line tools) and Bun. The Xcode project is generated
# from .output/safari-mv3 by Apple's packager, so edit the sources, not the Xcode
# project: this script regenerates it every time.
set -eu

cd "$(dirname "$0")/.."

APP_NAME="${APP_NAME:-XMinimal}"
BUNDLE_ID="${BUNDLE_ID:-com.zhangjiajia.xminimal}"
TEAM="${TEAM:-}"
XCODE_DIR="${XCODE_DIR:-safari-xcode}"
BUILD_DIR="${BUILD_DIR:-build}"

bun run build -b safari

if [ "${1:-}" = "--xcode" ] || [ "${1:-}" = "--sign" ]; then
  rm -rf "$XCODE_DIR"
  mkdir -p "$XCODE_DIR"
  xcrun safari-web-extension-packager .output/safari-mv3 \
    --project-location "$XCODE_DIR" \
    --app-name "$APP_NAME" \
    --bundle-identifier "$BUNDLE_ID" \
    --macos-only --swift --copy-resources \
    --no-open --no-prompt --force
fi

if [ "${1:-}" = "--sign" ]; then
  # The packager names the parent app after --app-name and the extension after a
  # lowercased bundle id. With a mixed-case app name those disagree, and Xcode
  # refuses the build ("embedded binary's bundle identifier is not prefixed").
  # Keep the parent id lowercase so both agree.
  PROJ="$XCODE_DIR/$APP_NAME/$APP_NAME.xcodeproj/project.xcproj"
  sed -i '' "s/\"PRODUCT_BUNDLE_IDENTIFIER\": \".*$APP_NAME\"/\"PRODUCT_BUNDLE_IDENTIFIER\": \"$BUNDLE_ID\"/" "$PROJ"
  if [ -z "$TEAM" ]; then
    TEAM="$(security find-certificate -a -c 'Apple Development' -p 2>/dev/null \
      | openssl x509 -noout -subject 2>/dev/null | sed -n 's/.*OU=\([A-Z0-9]*\).*/\1/p' | head -1)"
  fi
  xcodebuild -project "$XCODE_DIR/$APP_NAME/$APP_NAME.xcodeproj" -scheme "$APP_NAME" \
    -configuration Release -derivedDataPath "$BUILD_DIR" \
    ${TEAM:+DEVELOPMENT_TEAM=$TEAM} -allowProvisioningUpdates build
  echo
  echo "built: $BUILD_DIR/Build/Products/Release/$APP_NAME.app"
  echo "install: ditto \"$BUILD_DIR/Build/Products/Release/$APP_NAME.app\" /Applications/$APP_NAME.app && open /Applications/$APP_NAME.app"
fi
