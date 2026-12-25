#!/usr/bin/env bash
# Generate Quire.xcodeproj from project.yml with XcodeGen. The generated project IS committed: run this after any change
# to project.yml and commit both. Needs the XcodeGen version pinned in ci.yml (XCODEGEN_VERSION): another version can
# write a different project.pbxproj, which fails CI's "matches project.yml" check.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

command -v xcodegen >/dev/null || { echo "xcodegen not found: brew install xcodegen" >&2; exit 2; }
want="$(sed -nE 's/^[[:space:]]*XCODEGEN_VERSION:[[:space:]]*([0-9.]+).*/\1/p' .github/workflows/ci.yml | head -1)"
have="$(xcodegen --version | sed -nE 's/.*Version:[[:space:]]*([0-9.]+).*/\1/p')"
[ "$have" = "$want" ] || { echo "XcodeGen $have is installed, but ci.yml pins $want (XCODEGEN_VERSION)" >&2; exit 2; }
xcodegen generate --spec project.yml --quiet

# SwiftPM pins for Xcode builds live in Quire.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved,
# written by the CI Xcode (.xcode-version) and committed. XcodeGen leaves that file alone. A newer local Xcode may
# rewrite it while resolving; do not commit such a rewrite (CI checks the pins, see docs/CI-SPEC.md).
echo "Generated Quire.xcodeproj"
