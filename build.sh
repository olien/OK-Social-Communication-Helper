#!/bin/bash
# Baut "OK Social Communication Helper.app" – gleiches Schema wie OK Farbeimer / OK Dateiverschiebesoftware.
#
#   ./build.sh            -> baut build/OK Social Communication Helper.app (Apple Silicon + Intel)
#   ./build.sh install    -> baut, kopiert nach /Applications und startet die App

set -euo pipefail
export PATH="/usr/bin:/bin:/usr/sbin:/sbin:${PATH:-}"
cd "$(dirname "$0")"

BUILD_DIR="build"
APP_BASE_NAME="OK Social Communication Helper"
APP_NAME="$APP_BASE_NAME.app"
FINAL_APP="$BUILD_DIR/$APP_NAME"
mkdir -p "$BUILD_DIR"
WORK_DIR="$(mktemp -d "$BUILD_DIR/.OK-SCH-build.XXXXXX")"
trap 'rm -rf "$WORK_DIR"' EXIT

APP="$WORK_DIR/$APP_NAME"
BIN="$APP/Contents/MacOS/OKSocialCommunicationHelper"
FLAGS=(-O -swift-version 5 -parse-as-library -framework AppKit -framework SwiftUI)
mkdir -p "$(dirname "$BIN")" "$APP/Contents/Resources"

echo "▸ Kompiliere arm64"
swiftc "${FLAGS[@]}" -target arm64-apple-macos13.0  -o "$WORK_DIR/bin-arm64"  Sources/*.swift
echo "▸ Kompiliere x86_64"
swiftc "${FLAGS[@]}" -target x86_64-apple-macos13.0 -o "$WORK_DIR/bin-x86_64" Sources/*.swift
lipo -create "$WORK_DIR/bin-arm64" "$WORK_DIR/bin-x86_64" -output "$BIN"

cp Info.plist "$APP/Contents/Info.plist"
# Anleitung und Changelog für den Tab „Hilfe“
cp README.md CHANGELOG.md "$APP/Contents/Resources/"

if [ -f make_icon.swift ]; then
    echo "▸ Erzeuge App-Icon"
    swift make_icon.swift "$WORK_DIR/AppIcon.iconset" >/dev/null 2>&1 \
        && iconutil -c icns "$WORK_DIR/AppIcon.iconset" -o "$APP/Contents/Resources/AppIcon.icns" \
        || echo "  (Icon übersprungen)"
fi

echo "▸ Signiere (ad-hoc)"
codesign --force --deep --sign - -r='designated => identifier "de.oksoftware.socialcommunicationhelper"' "$APP"

PREVIOUS_APP=""
if [ -e "$FINAL_APP" ]; then
    PREVIOUS_APP="$WORK_DIR/previous.app"
    mv "$FINAL_APP" "$PREVIOUS_APP"
fi
if ! mv "$APP" "$FINAL_APP"; then
    [ -n "$PREVIOUS_APP" ] && [ -e "$PREVIOUS_APP" ] && mv "$PREVIOUS_APP" "$FINAL_APP"
    echo "Fehler: Das neue App-Bundle konnte nicht übernommen werden." >&2
    exit 1
fi

echo "✔ Fertig: $FINAL_APP"
if [ "${1:-}" = "install" ]; then
    pkill -x OKSocialCommunicationHelper 2>/dev/null || true
    # alte Version unter dem früheren Namen entfernen
    pkill -x ClaudeTextEditor 2>/dev/null || true
    rm -rf "/Applications/Claude Text Editor.app" "$BUILD_DIR/Claude Text Editor.app" "$BUILD_DIR/ClaudeTextEditor.app" "$BUILD_DIR/ClaudeTextEditor"
    rm -rf "/Applications/$APP_NAME"
    ditto "$FINAL_APP" "/Applications/$APP_NAME"
    open "/Applications/$APP_NAME"
    echo "✔ Installiert und gestartet: /Applications/$APP_NAME"
fi
