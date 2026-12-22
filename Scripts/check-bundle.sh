#!/bin/bash
#
# Verifies a finished Kota.app bundle.

set -euo pipefail

cd "$(dirname "$0")/.."
ROOT="$PWD"

VERSION="$(tr -d '[:space:]' < VERSION)"
APP="${1:-build.noindex/Kota.app}"
case "$APP" in
    /*) ;;
    *) APP="$ROOT/$APP" ;;
esac

PLIST="$APP/Contents/Info.plist"
EXE="$APP/Contents/MacOS/Kota"
RESOURCES="$APP/Contents/Resources"

fail() {
    echo "check-bundle: $*" >&2
    exit 1
}

plist_value() {
    plutil -extract "$1" raw -o - "$PLIST" 2>/dev/null || true
}

expect_plist() {
    local key="$1" expected="$2" actual
    actual="$(plist_value "$key")"
    if [ "$actual" != "$expected" ]; then
        fail "Info.plist $key is '${actual:-<missing>}', expected '$expected'"
    fi
}

[ -n "$VERSION" ] || fail "VERSION is empty"
[ -d "$APP" ] || fail "no bundle at $APP"
[ -x "$EXE" ] || fail "missing executable $EXE"
[ -f "$PLIST" ] || fail "missing Info.plist in $APP"

expect_plist CFBundleName "Kota"
expect_plist CFBundleDisplayName "Kota"
expect_plist CFBundleShortVersionString "$VERSION"
expect_plist CFBundleVersion "$VERSION"
expect_plist CFBundleIdentifier "dev.kota.meter"
expect_plist CFBundleIconName "AppIcon"
expect_plist LSUIElement "true"

[ -d "$RESOURCES/Kota_Kota.bundle" ] || fail "missing resource bundle Kota_Kota.bundle"
[ -f "$RESOURCES/AppIcon.icns" ] || fail "missing AppIcon.icns"
[ -f "$RESOURCES/Assets.car" ] || fail "missing Assets.car"

LOCALIZATIONS="$(plutil -extract CFBundleLocalizations json -o - "$PLIST" 2>/dev/null || true)"
for language in en zh-Hans; do
    case "$LOCALIZATIONS" in
        *"\"$language\""*) ;;
        *) fail "Info.plist CFBundleLocalizations has no $language" ;;
    esac
    if [ -z "$(find "$RESOURCES/Kota_Kota.bundle" -maxdepth 3 -iname "$language.lproj" -print -quit)" ]; then
        fail "Kota_Kota.bundle has no $language.lproj"
    fi
done

ARCHES="$(lipo -archs "$EXE" 2>/dev/null || true)"

if ! codesign --verify --deep --strict "$APP"; then
    fail "codesign --verify --deep --strict failed for $APP"
fi

echo "Bundle OK: Kota $VERSION (architectures: $ARCHES)"
