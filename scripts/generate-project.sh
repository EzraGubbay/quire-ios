#!/usr/bin/env bash
# Generate Quire.xcodeproj from project.yml with XcodeGen. The project is not committed; run this after cloning and
# after any change to project.yml. Needs XcodeGen (brew install xcodegen; CI pins the version in ci.yml).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

command -v xcodegen >/dev/null || { echo "xcodegen not found: brew install xcodegen" >&2; exit 2; }
xcodegen generate --spec project.yml --quiet

# SwiftPM pins: once QuireKit has dependencies, its Package.resolved is the committed source of truth. Copy it into
# the generated workspace so Xcode builds resolve exactly the same versions as `swift test`.
resolved="Packages/QuireKit/Package.resolved"
if [ -f "$resolved" ]; then
  dest="Quire.xcodeproj/project.xcworkspace/xcshareddata/swiftpm"
  mkdir -p "$dest"
  cp "$resolved" "$dest/Package.resolved"
fi
echo "Generated Quire.xcodeproj"
