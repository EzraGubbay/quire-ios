#!/usr/bin/env bash
# Select the Xcode pinned in .xcode-version on a GitHub macOS runner. Fails (listing what is installed) when the
# runner image does not have it: bump the image or the pin deliberately, never silently use another Xcode.
set -euo pipefail
want="$(tr -d '[:space:]' < "$(dirname "$0")/../../.xcode-version")"
app="/Applications/Xcode_${want}.app"
if [ ! -d "$app" ]; then
  echo "::error::Xcode $want (from .xcode-version) is not installed on this runner. Installed:"
  ls -d /Applications/Xcode*.app
  exit 1
fi
sudo xcode-select -s "$app/Contents/Developer"
xcodebuild -version
xcrun simctl list runtimes | grep -i ios || true
