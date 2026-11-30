#!/bin/sh
# Runs every check a change must pass: lint, art up to date, build and tests.
set -e
cd "$(dirname "$0")/.."
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"

echo "Lint"
xcrun swift-format lint --strict --recursive Kitty KittyTests

echo "Art"
python3 tools/art/build.py --check

echo "Build and test"
xcodebuild test -project Kitty.xcodeproj -scheme Kitty -destination "platform=macOS,arch=$(uname -m)" \
    -derivedDataPath "${DERIVED_DATA:-build}" -quiet

echo "All checks passed"
