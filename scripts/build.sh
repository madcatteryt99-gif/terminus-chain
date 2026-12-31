#!/usr/bin/env bash
# Build the unsigned TerminusChain.app for device.
# Usage: scripts/build.sh [output-dir]   (default: ./build)
set -euo pipefail
cd "$(dirname "$0")/.."

OUT="${1:-build}"

xcodebuild \
  -project TerminusChain.xcodeproj \
  -scheme TerminusChain \
  -configuration Release \
  -sdk iphoneos \
  -destination 'generic/platform=iOS' \
  -derivedDataPath "$OUT" \
  CODE_SIGNING_ALLOWED=NO \
  clean build

echo "Built: $OUT/Build/Products/Release-iphoneos/TerminusChain.app"