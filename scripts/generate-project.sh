#!/usr/bin/env bash
# Generate Quire.xcodeproj from project.yml with XcodeGen. The project is not committed; run this after cloning and
# after any change to project.yml. Needs XcodeGen (brew install xcodegen; CI pins the version in ci.yml).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

command -v xcodegen >/dev/null || { echo "xcodegen not found: brew install xcodegen" >&2; exit 2; }
xcodegen generate --spec project.yml --quiet

# SwiftPM pins for Xcode builds live in Quire.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved,
# written by the CI Xcode (.xcode-version) and committed. XcodeGen leaves that file alone. A newer local Xcode may
# rewrite it while resolving; do not commit such a rewrite (CI checks the pins, see docs/CI-SPEC.md).
echo "Generated Quire.xcodeproj"
