#!/bin/bash
# Compiles AppIcon.icon into the two files that build.sh copies into the app.
# Run it after you change the icon. It needs the full Xcode, not only the
# Command Line Tools, so its results are kept here.
set -euo pipefail
cd "$(dirname "$0")"
out="$(mktemp -d)"
trap 'rm -rf "$out"' EXIT
xcrun actool AppIcon.icon --compile "$out" --app-icon AppIcon --platform macosx \
    --minimum-deployment-target 27.0 --output-partial-info-plist "$out/info.plist" > /dev/null
cp "$out/Assets.car" "$out/AppIcon.icns" .
echo "Compiled Assets.car and AppIcon.icns"
