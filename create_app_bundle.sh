#!/bin/bash

set -e

BINARY_DIR="./build"
BINARY_NAME="ClaudeTextEditor"
APP_NAME="ClaudeTextEditor.app"
APP_BUNDLE="$BINARY_DIR/$APP_NAME"
CONTENTS_DIR="$APP_BUNDLE/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"

echo "📦 Creating macOS App Bundle..."

# Clean old bundle
rm -rf "$APP_BUNDLE"

# Create directory structure
mkdir -p "$MACOS_DIR"
mkdir -p "$RESOURCES_DIR"

# Copy binary
cp "$BINARY_DIR/$BINARY_NAME" "$MACOS_DIR/$BINARY_NAME"
chmod +x "$MACOS_DIR/$BINARY_NAME"

# Copy Info.plist
cp Info.plist "$CONTENTS_DIR/Info.plist"

# Create PkgInfo
echo -n "APPL????" > "$CONTENTS_DIR/PkgInfo"

echo "✅ App Bundle created!"
echo "📍 Location: $APP_BUNDLE"
echo ""
echo "🚀 To run:"
echo "   open $APP_BUNDLE"
