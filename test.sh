#!/bin/bash
# Runs the tests in a temporary folder. They do not touch the real Desktop and
# do not need the model.
set -euo pipefail
cd "$(dirname "$0")"
python3 design-system/build.py --check   # the app's colours and sizes match the design system

# PRIVACY.md promises that Stow never goes online and never uses Apple's cloud model.
if grep -rnE "URLSession|URLRequest|NWConnection|import Network|CFNetwork|CFStream|PrivateCloudCompute|WKWebView" Sources Command; then
    echo "Stow must not have network code. See PRIVACY.md." >&2
    exit 1
fi

mkdir -p build
xcrun --sdk macosx swiftc -swift-version 6 -target arm64-apple-macos27.0 \
    $(ls Sources/*.swift | grep -v main.swift) Tests/*.swift -o build/tests
trap 'rm -f "$HOME"/Library/Preferences/stow-tests*.plist' EXIT   # the settings of made-up places
build/tests
