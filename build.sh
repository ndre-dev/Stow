#!/bin/bash
# Builds build/Stow.app for Apple Silicon.
# Needs Xcode or the Command Line Tools with the macOS 27 SDK.
#
# Options (environment variables):
#   VERSION=1.0.0   version string written into Info.plist (default 1.0.0)
set -euo pipefail
cd "$(dirname "$0")"

VERSION="${VERSION:-1.0.0}"
MIN_MACOS="27.0"
APP="build/Stow.app"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Helpers" "$APP/Contents/Resources"

xcrun --sdk macosx swiftc -O -swift-version 6 -target "arm64-apple-macos$MIN_MACOS" \
    Sources/*.swift -o "$APP/Contents/MacOS/Stow"
xcrun --sdk macosx swiftc -O -swift-version 6 -target "arm64-apple-macos$MIN_MACOS" \
    Sources/Wire.swift Command/main.swift -o "$APP/Contents/Helpers/stowctl"
cp agents/stow/SKILL.md "$APP/Contents/Resources/agents.md"
cp Icon/Assets.car Icon/AppIcon.icns "$APP/Contents/Resources/"   # made by Icon/compile.sh

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key><string>Stow</string>
    <key>CFBundleDisplayName</key><string>Stow</string>
    <key>CFBundleIdentifier</key><string>dev.ndre.stow</string>
    <key>CFBundleExecutable</key><string>Stow</string>
    <key>CFBundleIconName</key><string>AppIcon</string>
    <key>CFBundleIconFile</key><string>AppIcon</string>
    <key>UTExportedTypeDeclarations</key><array><dict>
        <key>UTTypeIdentifier</key><string>dev.ndre.stow.files</string>
        <key>UTTypeDescription</key><string>Files in the Stow window</string>
        <key>UTTypeConformsTo</key><array><string>public.data</string></array>
    </dict></array>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>$VERSION</string>
    <key>CFBundleVersion</key><string>$VERSION</string>
    <key>LSMinimumSystemVersion</key><string>$MIN_MACOS</string>
    <key>LSUIElement</key><true/>
    <key>NSDesktopFolderUsageDescription</key><string>Stow sorts the loose files on your Desktop.</string>
    <key>NSDownloadsFolderUsageDescription</key><string>Stow sorts the loose files in the folders you choose.</string>
    <key>NSDocumentsFolderUsageDescription</key><string>Stow sorts the loose files in the folders you choose.</string>
    <key>NSRemovableVolumesUsageDescription</key><string>Stow sorts the loose files in the folders you choose.</string>
    <key>NSNetworkVolumesUsageDescription</key><string>Stow sorts the loose files in the folders you choose.</string>
    <key>NSHumanReadableCopyright</key><string>Copyright © 2026 Andre Guglielmi. MIT License.</string>
</dict>
</plist>
PLIST

codesign --force --options runtime --sign - "$APP/Contents/Helpers/stowctl"
codesign --force --options runtime --sign - "$APP"
echo "Built $APP ($VERSION)"
