#!/bin/bash
#
# Assembles Kota.app from the SwiftPM release build.
#
#   ./Scripts/bundle.sh            → build.noindex/Kota.app
#   ./Scripts/bundle.sh --native   → host-arch build only (faster local builds)
#   ./Scripts/bundle.sh --zip      → and build.noindex/Kota-<version>.zip
#   ./Scripts/bundle.sh --open     → and reveal it in Finder

set -euo pipefail

cd "$(dirname "$0")/.."

VERSION="$(tr -d '[:space:]' < VERSION)"
APP="build.noindex/Kota.app"
BUNDLE_ID="dev.kota.meter"

SDK_VERSION="$(xcrun --sdk macosx --show-sdk-version)"
if [ "${SDK_VERSION%%.*}" -lt 26 ]; then
    echo "Need the macOS 26 SDK or newer to build a release; found $SDK_VERSION." >&2
    exit 1
fi

ARCH_FLAGS=()
CHECK_ARCHES=()
if [ "${1:-}" = "--native" ]; then
    HOST_ARCH="$(uname -m)"
    echo "Building Kota $VERSION ($HOST_ARCH, SDK $SDK_VERSION)…"
    ARCH_FLAGS=(--arch "$HOST_ARCH")
    CHECK_ARCHES=("$HOST_ARCH")
else
    echo "Building Kota $VERSION (universal, SDK $SDK_VERSION)…"
    ARCH_FLAGS=(--arch arm64 --arch x86_64)
    CHECK_ARCHES=(arm64 x86_64)
fi

swift build -c release --product Kota "${ARCH_FLAGS[@]}"
BUILT="$(swift build -c release --product Kota "${ARCH_FLAGS[@]}" --show-bin-path)"

for arch in "${CHECK_ARCHES[@]}"; do
    stamped="$(otool -arch "$arch" -l "$BUILT/Kota" \
        | awk '/LC_BUILD_VERSION/{f=1} f&&/^ *sdk /{print $2; exit}')"
    if [ -z "$stamped" ] || [ "${stamped%%.*}" -lt 26 ]; then
        echo "The $arch slice records sdk ${stamped:-none}." >&2
        exit 1
    fi
done

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
touch "build.noindex/.metadata_never_index"

cp "$BUILT/Kota" "$APP/Contents/MacOS/Kota"
cp -R "$BUILT/Kota_Kota.bundle" "$APP/Contents/Resources/"

xcrun actool AppIcon/AppIcon.icon \
    --compile "$APP/Contents/Resources" \
    --platform macosx --target-device mac \
    --minimum-deployment-target 14.0 \
    --app-icon AppIcon \
    --output-partial-info-plist "$(mktemp -t kota-icon)" \
    --errors --warnings >/dev/null

if [ -f "THIRD_PARTY_NOTICES.md" ]; then
    cp "THIRD_PARTY_NOTICES.md" "$APP/Contents/Resources/THIRD_PARTY_NOTICES.md"
fi

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key><string>Kota</string>
    <key>CFBundleDisplayName</key><string>Kota</string>
    <key>CFBundleExecutable</key><string>Kota</string>
    <key>CFBundleIdentifier</key><string>$BUNDLE_ID</string>
    <key>CFBundleIconFile</key><string>AppIcon</string>
    <key>CFBundleIconName</key><string>AppIcon</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleInfoDictionaryVersion</key><string>6.0</string>
    <key>CFBundleDevelopmentRegion</key><string>en</string>
    <key>CFBundleLocalizations</key>
    <array>
        <string>en</string>
        <string>zh-Hans</string>
    </array>
    <key>CFBundleShortVersionString</key><string>$VERSION</string>
    <key>CFBundleVersion</key><string>$VERSION</string>
    <key>LSMinimumSystemVersion</key><string>14.0</string>
    <key>LSUIElement</key><true/>
    <key>NSHighResolutionCapable</key><true/>
    <key>NSHumanReadableCopyright</key><string>github.com/rosettasunn/kota</string>
</dict>
</plist>
PLIST

codesign --force --deep --sign - "$APP"
./Scripts/check-bundle.sh "$APP"

echo "→ $APP"

if [ "${1:-}" = "--zip" ]; then
    ZIP="build.noindex/Kota-$VERSION.zip"
    rm -f "$ZIP"
    ditto -c -k --keepParent "$APP" "$ZIP"
    echo "→ $ZIP"
fi

[ "${1:-}" = "--open" ] && open -R "$APP"
exit 0
