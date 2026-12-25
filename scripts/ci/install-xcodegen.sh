#!/usr/bin/env bash
# Install a pinned XcodeGen release (checksum-verified) into ~/.local/bin and put it on PATH for later CI steps.
# Usage: scripts/ci/install-xcodegen.sh <version> <sha256 of xcodegen.zip>
set -euo pipefail
version="${1:?version}"; want="${2:?sha256}"
tmp="$(mktemp -d)"
curl -fsSL --retry 3 -o "$tmp/xcodegen.zip" "https://github.com/yonaskolb/XcodeGen/releases/download/$version/xcodegen.zip"
got="$(shasum -a 256 "$tmp/xcodegen.zip" | cut -d' ' -f1)"
[ "$got" = "$want" ] || { echo "::error::xcodegen.zip checksum mismatch: $got"; exit 1; }
unzip -q "$tmp/xcodegen.zip" -d "$tmp"
mkdir -p "$HOME/.local/bin" "$HOME/.local/share"
cp "$tmp/xcodegen/bin/xcodegen" "$HOME/.local/bin/xcodegen"
rm -rf "$HOME/.local/share/xcodegen"; cp -R "$tmp/xcodegen/share/xcodegen" "$HOME/.local/share/xcodegen"
echo "$HOME/.local/bin" >> "${GITHUB_PATH:-/dev/null}"
"$HOME/.local/bin/xcodegen" --version
