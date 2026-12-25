#!/usr/bin/env bash
# Release check: the tag equals MARKETING_VERSION (Config/Version.xcconfig) and the tagged commit is on main.
# Usage: scripts/check-version.sh <tag>      e.g. v0.1.0 or v0.1.0-rc1 (the -rcN suffix lives only in the tag)
# Test overrides: CHECK_VERSION_XCCONFIG, CHECK_VERSION_SKIP_ANCESTRY=1.
set -euo pipefail
tag="${1:?usage: check-version.sh <tag>}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
xcconfig="${CHECK_VERSION_XCCONFIG:-$ROOT/Config/Version.xcconfig}"

[[ "$tag" =~ ^v([0-9]+\.[0-9]+\.[0-9]+)(-rc[0-9]+)?$ ]] || { echo "tag '$tag' is not vMAJOR.MINOR.PATCH[-rcN]" >&2; exit 1; }
tag_version="${BASH_REMATCH[1]}"
marketing="$(sed -nE 's/^[[:space:]]*MARKETING_VERSION[[:space:]]*=[[:space:]]*([^[:space:]/]+).*/\1/p' "$xcconfig" | head -1)"
[ -n "$marketing" ] || { echo "MARKETING_VERSION not found in $xcconfig" >&2; exit 1; }
[ "$tag_version" = "$marketing" ] || { echo "tag $tag does not match MARKETING_VERSION $marketing" >&2; exit 1; }

if [ "${CHECK_VERSION_SKIP_ANCESTRY:-0}" != 1 ]; then
  git -C "$ROOT" fetch --quiet origin main
  git -C "$ROOT" merge-base --is-ancestor "$tag^{commit}" origin/main \
    || { echo "tag $tag is not an ancestor of origin/main" >&2; exit 1; }
fi
echo "version check OK: $tag = MARKETING_VERSION $marketing"
